import {
  ChatClient,
  ChatLog,
  ChatMessage,
  ChatMessageListener,
  ChatType,
  CmdMessageBody,
  ConnectionListener,
  MessageExtType,
  TextMessageBody
} from '@easemob/chatsdk';
import { CallKitClient, CALL_BUSINESS_ERROR, CallErrorType } from '../CallKitClient';
import { CallAction, callActionFrom, callActionValue } from '../bean/CallAction';
import { CallEndReason } from '../bean/CallEndReason';
import { CallInfo } from '../bean/CallInfo';
import { CallKitGroupInfo } from '../bean/CallKitGroupInfo';
import { CallKitUserInfo } from '../bean/CallKitUserInfo';
import { CallState } from '../bean/CallState';
import { CallType, callTypeFrom } from '../bean/CallType';
import { Constant } from '../bean/Constant';
import { NetworkQuality } from '../bean/NetworkQuality';
import {
  AlertEvent,
  AnswerEvent,
  BaseEvent,
  CallCancelEvent,
  ConfirmCallEvent,
  ConfirmRingEvent,
  LeaveEvent
} from '../event/BaseEvent';
import { RingType } from './AudioController';
import { CallKitUtils } from '../utils/CallKitUtils';

class EmptyExtension {
}

class PushExtension {
  type: string = 'call';
  custom: Record<string, Object>;

  constructor(custom: Record<string, Object>) {
    this.custom = custom;
  }
}

class ApnsExtension {
  em_push_type: string = 'voip';
}

export class SignalingManager {
  callInfo: CallInfo | null = null;
  private callInfoMap: Map<string, CallInfo> = new Map();
  private inviteUserMap: Map<string, number> = new Map();
  private messageListener: ChatMessageListener | null = null;
  private connectionListener: ConnectionListener | null = null;
  private listening = false;
  private confirmRing = false;
  private answering = false;
  private commonTimer: number = -1;
  private alertTimer: number = -1;

  startListening(): void {
    if (this.listening) {
      return;
    }
    this.messageListener = {
      onMessageReceived: (messages: ChatMessage[]): void => {
        messages.forEach((message) => this.handleCallMessage(message));
      },
      onCmdMessageReceived: (messages: ChatMessage[]): void => {
        messages.forEach((message) => this.handleCallCmdMessage(message));
      }
    };
    this.connectionListener = {
      onConnected: (): void => {
      },
      onDisconnected: (errorCode: number): void => {
      },
      onLogout: (errorCode: number): void => {
        CallKitClient.endCall();
      }
    };
    ChatClient.getInstance().chatManager()?.addMessageListener(this.messageListener);
    ChatClient.getInstance().addConnectionListener(this.connectionListener);
    this.listening = true;
  }

  stopListening(): void {
    if (!this.listening) {
      return;
    }
    if (this.messageListener) {
      ChatClient.getInstance().chatManager()?.removeMessageListener(this.messageListener);
    }
    if (this.connectionListener) {
      ChatClient.getInstance().removeConnectionListener(this.connectionListener);
    }
    this.messageListener = null;
    this.connectionListener = null;
    this.listening = false;
  }

  startCommonTimer(timeout: number = CallKitClient.callKitConfig.callTimeout): void {
    this.stopCommonTimer();
    let timePassed = 0;
    this.commonTimer = setInterval(() => {
      timePassed += 1;
      if (CallKitClient.callType === CallType.GROUP_CALL) {
        if (!CallKitClient.isComingCall) {
          const now = Date.now();
          const expired: string[] = [];
          this.inviteUserMap.forEach((deadline, userId) => {
            if (now >= deadline) {
              expired.push(userId);
            }
          });
          expired.forEach((userId) => {
            this.sendCmdMsg(new CallCancelEvent(), userId);
            this.inviteUserMap.delete(userId);
            CallKitClient.rtcManager.removeParticipant(userId);
          });
          if (this.inviteUserMap.size === 0) {
            this.stopCommonTimer();
            CallKitClient.audioController.stopPlayRing();
          }
        } else if (timePassed === timeout) {
          this.updateMessage(0, CallEndReason.CallEndReasonRemoteNoResponse);
          CallKitClient.callKitListener?.onEndCallWithReason?.(CallEndReason.CallEndReasonRemoteNoResponse, this.callInfo);
          this.stopCommonTimer();
          CallKitClient.audioController.stopPlayRingAndPlayDing();
          CallKitClient.exitCall();
        }
      } else if (timePassed === timeout) {
        CallKitClient.audioController.stopPlayRingAndPlayDing();
        if (!CallKitClient.isComingCall) {
          const event = new CallCancelEvent();
          event.cancel = false;
          event.remoteTimeout = true;
          this.sendCmdMsg(event, CallKitClient.fromUserId);
        } else {
          const reason = timeout === Constant.CALL_INVITE_INTERVAL ? CallEndReason.CallEndReasonNoResponse :
            CallEndReason.CallEndReasonRemoteNoResponse;
          this.updateMessage(0, reason);
          CallKitClient.callKitListener?.onEndCallWithReason?.(reason, this.callInfo);
          CallKitClient.exitCall();
        }
        this.stopCommonTimer();
      }
    }, 1000);
  }

  startAlertTimer(): void {
    this.stopAlertTimer();
    this.alertTimer = setTimeout(() => {
      CallKitClient.setCallState(CallState.CALL_IDLE);
      this.updateMessage(0, CallEndReason.CallEndReasonRemoteNoResponse);
      CallKitClient.callKitListener?.onCallError?.(CallErrorType.BUSINESS_ERROR,
        CALL_BUSINESS_ERROR.CALL_SIGNALING_ERROR, 'incoming call timeout');
      this.stopAlertTimer();
    }, Constant.CALL_INVITED_INTERVAL * 1000);
  }

  stopCommonTimer(): void {
    if (this.commonTimer >= 0) {
      clearInterval(this.commonTimer);
      this.commonTimer = -1;
    }
  }

  stopAlertTimer(): void {
    if (this.alertTimer >= 0) {
      clearTimeout(this.alertTimer);
      this.alertTimer = -1;
    }
  }

  stopAllTimers(): void {
    this.stopCommonTimer();
    this.stopAlertTimer();
  }

  private handleCallMessage(message: ChatMessage): void {
    if (this.stringAttribute(message, Constant.CALL_MSG_TYPE) !== Constant.CALL_MSG_INFO ||
      message.getFrom() === CallKitClient.getCurrentUserID()) {
      return;
    }
    const action = callActionFrom(this.stringAttribute(message, Constant.CALL_ACTION));
    if (action !== CallAction.CALL_INVITE) {
      return;
    }
    const callerDevId = this.stringAttribute(message, Constant.CALL_DEVICE_ID);
    const callId = this.stringAttribute(message, Constant.CLL_ID);
    const fromUser = message.getFrom();
    const channel = this.stringAttribute(message, Constant.CALL_CHANNELNAME);
    if (!callerDevId || !callId || !fromUser || !channel) {
      CallKitClient.callKitListener?.onCallError?.(CallErrorType.BUSINESS_ERROR,
        CALL_BUSINESS_ERROR.CALL_SIGNALING_ERROR, 'receive message error');
      return;
    }
    if (CallKitClient.callState !== CallState.CALL_IDLE) {
      const event = new AnswerEvent();
      event.result = Constant.CALL_ANSWER_BUSY;
      event.callerDevId = callerDevId;
      event.callId = callId;
      event.calleeDevId = CallKitClient.deviceId;
      this.sendCmdMsg(event, fromUser);
      return;
    }
    const type = callTypeFrom(this.numberAttribute(message, Constant.CALL_TYPE));
    const ext = this.objectAttribute(message, Constant.CALL_INVITE_EXT);
    const info = new CallInfo(fromUser, callerDevId, callId, type, channel, true, ext, message);
    this.callInfoMap.set(callId, info);
    ChatLog.d(`CallKit incoming invite: callId=${callId}, from=${fromUser}, type=${type}`);
    const userInfo = this.userInfoFromMessage(fromUser, message);
    CallKitClient.cache.insertUser(userInfo);
    if (type === CallType.GROUP_CALL) {
      const group = this.objectAttribute(message, Constant.CALL_GROUPINFO) as Record<string, Object> | null;
      if (group) {
        const groupId = this.objectString(group, Constant.CALL_GROUP_ID);
        CallKitClient.groupId = groupId;
        CallKitClient.cache.insertGroup(groupId, new CallKitGroupInfo(groupId,
          this.objectString(group, Constant.CALL_GROUP_NAME), this.objectString(group, Constant.CALL_GROUP_AVATAR)));
      }
    }
    const alert = new AlertEvent();
    alert.callerDevId = callerDevId;
    alert.callId = callId;
    alert.calleeDevId = CallKitClient.deviceId;
    this.sendCmdMsg(alert, fromUser);
    this.startAlertTimer();
  }

  private handleCallCmdMessage(message: ChatMessage): void {
    if (this.stringAttribute(message, Constant.CALL_MSG_TYPE) !== Constant.CALL_MSG_INFO ||
      message.getFrom() === CallKitClient.getCurrentUserID()) {
      return;
    }
    const action = callActionFrom(this.stringAttribute(message, Constant.CALL_ACTION));
    const callerDevId = this.stringAttribute(message, Constant.CALL_DEVICE_ID);
    const callId = this.stringAttribute(message, Constant.CLL_ID);
    const fromUser = message.getFrom();
    switch (action) {
      case CallAction.CALL_CANCEL:
        this.handleCancel(callId, fromUser);
        break;
      case CallAction.CALL_ALERT:
        this.handleAlert(message, callerDevId, callId, fromUser);
        break;
      case CallAction.CALL_CONFIRM_RING:
        this.handleConfirmRing(message, callerDevId, callId, fromUser);
        break;
      case CallAction.CALL_CONFIRM_CALLEE:
        this.handleConfirmCallee(message, callId);
        break;
      case CallAction.CALL_ANSWER:
        this.handleAnswer(message, callerDevId, callId, fromUser);
        break;
      case CallAction.CALL_END:
        if (callId === CallKitClient.callID && CallKitClient.callState === CallState.CALL_ANSWERED) {
          const user = CallKitClient.cache.getUser(fromUser);
          if (user) {
            CallKitClient.rtcManager.onUserOfflineCallBack(user.uid, 0);
          } else if (CallKitClient.callType !== CallType.GROUP_CALL) {
            CallKitClient.callKitListener?.onEndCallWithReason?.(CallEndReason.CallEndReasonHangup, this.callInfo);
            CallKitClient.exitCall();
          }
        }
        break;
      default:
        break;
    }
  }

  private handleCancel(callId: string, fromUser: string): void {
    if (callId !== CallKitClient.callID || CallKitClient.callState !== CallState.CALL_ALERTING) {
      return;
    }
    CallKitClient.audioController.stopPlayRingAndPlayDing();
    this.updateMessage(0, CallEndReason.CallEndReasonRemoteCancel);
    CallKitClient.callKitListener?.onEndCallWithReason?.(CallEndReason.CallEndReasonRemoteCancel, this.callInfo);
    CallKitClient.exitCall();
  }

  private handleAlert(message: ChatMessage, callerDevId: string, callId: string, fromUser: string): void {
    if (callerDevId !== CallKitClient.deviceId) {
      return;
    }
    const calleeDevId = this.stringAttribute(message, Constant.CALLED_DEVICE_ID);
    const event = new ConfirmRingEvent();
    event.calleeDevId = calleeDevId;
    event.callId = callId;
    event.userId = fromUser;
    event.valid = callId === CallKitClient.callID &&
      (CallKitClient.callType === CallType.GROUP_CALL ? this.inviteUserMap.has(fromUser) :
        CallKitClient.callState !== CallState.CALL_ANSWERED);
    this.sendCmdMsg(event, fromUser);
    this.confirmRing = true;
  }

  private handleConfirmRing(message: ChatMessage, callerDevId: string, callId: string, fromUser: string): void {
    if (this.stringAttribute(message, Constant.CALLED_DEVICE_ID) !== CallKitClient.deviceId) {
      return;
    }
    this.stopAlertTimer();
    if (!this.booleanAttribute(message, Constant.CALL_STATUS)) {
      return;
    }
    this.startCommonTimer();
    if (CallKitClient.callState !== CallState.CALL_IDLE) {
      const busy = new AnswerEvent();
      busy.result = Constant.CALL_ANSWER_BUSY;
      busy.callerDevId = callerDevId;
      busy.callId = callId;
      busy.calleeDevId = CallKitClient.deviceId;
      this.sendCmdMsg(busy, fromUser);
      return;
    }
    const info = this.callInfoMap.get(callId);
    if (!info) {
      return;
    }
    this.callInfo = info;
    CallKitClient.callerDevId = callerDevId;
    CallKitClient.callID = callId;
    CallKitClient.channelName = info.channelName;
    CallKitClient.callType = info.callKitType;
    CallKitClient.fromUserId = info.fromUser;
    CallKitClient.inviteExt = info.ext;
    CallKitClient.isComingCall = true;
    CallKitClient.setCallState(CallState.CALL_ALERTING);
    ChatLog.d(`CallKit incoming ring confirmed: callId=${callId}`);
    CallKitClient.audioController.playRing(RingType.INCOMING);
    CallKitClient.voipCallManager.reportIncomingCall(callId).then((displayed) => {
      if (!displayed && CallKitClient.callState === CallState.CALL_ALERTING && CallKitClient.callID === callId) {
        if (!CallKitClient.incomingCallTopWindow.showIncomingCallTopWindow()) {
          CallKitClient.startCallActivity();
        }
      }
    });
    CallKitClient.callKitListener?.onReceivedCall?.(CallKitClient.fromUserId, CallKitClient.callType,
      CallKitClient.inviteExt);
  }

  private handleConfirmCallee(message: ChatMessage, callId: string): void {
    const result = this.stringAttribute(message, Constant.CALL_RESULT);
    const calledDevId = this.stringAttribute(message, Constant.CALLED_DEVICE_ID);
    this.stopCommonTimer();
    if (calledDevId === CallKitClient.deviceId) {
      if (result === Constant.CALL_ANSWER_ACCEPT) {
        CallKitClient.setCallState(CallState.CALL_ANSWERED);
        this.joinChannel();
      } else if (result === Constant.CALL_ANSWER_REFUSE) {
        this.updateMessage(0, CallEndReason.CallEndReasonRefuse);
        CallKitClient.callKitListener?.onEndCallWithReason?.(CallEndReason.CallEndReasonRefuse, this.callInfo);
        CallKitClient.exitCall();
      }
      return;
    }
    let reason: CallEndReason | null = null;
    if (result === Constant.CALL_ANSWER_ACCEPT || result === Constant.CALL_ANSWER_REFUSE ||
      result === Constant.CALL_ANSWER_BUSY) {
      reason = CallEndReason.CallEndReasonHandleOnOtherDevice;
    }
    if (reason !== null) {
      this.updateMessage(0, reason);
      CallKitClient.callKitListener?.onEndCallWithReason?.(reason, this.callInfo);
    }
    CallKitClient.exitCall();
  }

  private handleAnswer(message: ChatMessage, callerDevId: string, callId: string, fromUser: string): void {
    if (callerDevId !== CallKitClient.deviceId) {
      return;
    }
    const result = this.stringAttribute(message, Constant.CALL_RESULT);
    const calledDevId = this.stringAttribute(message, Constant.CALLED_DEVICE_ID);
    const event = new ConfirmCallEvent();
    event.calleeDevId = calledDevId;
    event.callerDevId = callerDevId;
    event.result = result;
    event.callId = callId;
    if (CallKitClient.callType !== CallType.GROUP_CALL) {
      if (!CallKitClient.isComingCall || calledDevId === CallKitClient.deviceId) {
        this.stopCommonTimer();
        if (result === Constant.CALL_ANSWER_BUSY) {
          CallKitClient.audioController.stopPlayRingAndPlayDing();
          if (this.confirmRing) {
            this.sendCmdMsg(event, CallKitClient.fromUserId);
          }
          this.updateMessage(0, CallEndReason.CallEndReasonBusy);
          CallKitClient.callKitListener?.onEndCallWithReason?.(CallEndReason.CallEndReasonBusy, this.callInfo);
          setTimeout(() => CallKitClient.exitCall(), 1000);
        } else if (result === Constant.CALL_ANSWER_ACCEPT) {
          CallKitClient.audioController.stopPlayRingForAnswer();
          CallKitClient.setCallState(CallState.CALL_ANSWERED);
          this.sendCmdMsg(event, CallKitClient.fromUserId);
        } else if (result === Constant.CALL_ANSWER_REFUSE) {
          CallKitClient.audioController.stopPlayRingAndPlayDing();
          this.sendCmdMsg(event, CallKitClient.fromUserId);
        }
      }
      return;
    }
    this.inviteUserMap.delete(fromUser);
    if (result === Constant.CALL_ANSWER_BUSY) {
      if (this.confirmRing) {
        this.sendCmdMsg(event, fromUser);
      } else {
        CallKitClient.rtcManager.removeParticipant(fromUser);
      }
    } else if (result === Constant.CALL_ANSWER_ACCEPT) {
      CallKitClient.audioController.stopPlayRingForAnswer();
      CallKitClient.setCallState(CallState.CALL_ANSWERED);
      this.sendCmdMsg(event, fromUser);
    } else if (result === Constant.CALL_ANSWER_REFUSE) {
      this.sendCmdMsg(event, fromUser);
      CallKitClient.rtcManager.removeParticipant(fromUser);
    }
  }

  joinChannel(): void {
    if (CallKitClient.channelName) {
      CallKitClient.rtcManager.joinChannel(CallKitClient.channelName);
    }
  }

  sendCmdMsg(event: BaseEvent, toID: string, receiverList: string[] | null = null): void {
    event.callId = event.callId ?? CallKitClient.callID;
    event.callerDevId = event.callerDevId ?? CallKitClient.deviceId;
    const chatType = receiverList ? ChatType.GroupChat : ChatType.Chat;
    const message = ChatMessage.createSendMessage(toID, new CmdMessageBody('rtcCall'), chatType);
    if (receiverList) {
      message.setReceiverList(receiverList);
    }
    const offline = event.callAction === CallAction.CALL_CONFIRM_RING || event.callAction === CallAction.CALL_CANCEL ||
      event.callAction === CallAction.CALL_CONFIRM_CALLEE || event.callAction === CallAction.CALL_END;
    message.deliverOnlineOnly(!offline);
    const ext = this.baseEventExt(event);
    if (event instanceof ConfirmRingEvent) {
      ext.set(Constant.CALL_STATUS, event.valid);
    } else if (event instanceof ConfirmCallEvent) {
      ext.set(Constant.CALL_RESULT, event.result ?? '');
    } else if (event instanceof AnswerEvent) {
      ext.set(Constant.CALL_RESULT, event.result ?? '');
      ext.set(Constant.CALL_DEVICE_ID, event.callerDevId ?? '');
      ext.set(Constant.CALLED_TRANSE_VOICE, event.transVoice);
    } else if (event instanceof AlertEvent) {
      ext.set(Constant.CALL_DEVICE_ID, event.callerDevId ?? '');
    }
    message.setExt(ext);
    message.setMessageStatusCallback({
      onSuccess: (): void => this.cmdMessageCallbackOnSuccess(event),
      onError: (code: number, error: string): void => {
        CallKitClient.callKitListener?.onCallError?.(CallErrorType.IM_ERROR, code, error);
        if (event.callAction === CallAction.CALL_CANCEL && CallKitClient.callType !== CallType.GROUP_CALL) {
          CallKitClient.exitCall();
        } else if (event instanceof ConfirmCallEvent && event.result !== Constant.CALL_ANSWER_ACCEPT) {
          CallKitClient.exitCall();
        }
      }
    });
    ChatClient.getInstance().chatManager()?.sendMessage(message);
  }

  private baseEventExt(event: BaseEvent): Map<string, MessageExtType> {
    const ext = new Map<string, MessageExtType>();
    ext.set(Constant.CALL_ACTION, callActionValue(event.callAction));
    ext.set(Constant.CALL_DEVICE_ID, event.callerDevId ?? CallKitClient.deviceId);
    ext.set(Constant.CLL_ID, event.callId ?? '');
    ext.set(Constant.CLL_TIMESTRAMEP, Date.now());
    ext.set(Constant.CALL_MSG_TYPE, Constant.CALL_MSG_INFO);
    ext.set(Constant.CALLED_DEVICE_ID, event.calleeDevId ?? '');
    return ext;
  }

  private cmdMessageCallbackOnSuccess(event: BaseEvent): void {
    if (event instanceof CallCancelEvent && CallKitClient.callType !== CallType.GROUP_CALL) {
      const reason = event.cancel ? CallEndReason.CallEndReasonCancel : CallEndReason.CallEndReasonRemoteNoResponse;
      this.updateMessage(0, reason);
      CallKitClient.callKitListener?.onEndCallWithReason?.(reason, this.callInfo);
      CallKitClient.exitCall();
    } else if (event instanceof ConfirmCallEvent && CallKitClient.callType !== CallType.GROUP_CALL &&
      event.result !== Constant.CALL_ANSWER_ACCEPT) {
      if (event.result === Constant.CALL_ANSWER_REFUSE) {
        this.updateMessage(0, CallEndReason.CallEndReasonRemoteRefuse);
        CallKitClient.callKitListener?.onEndCallWithReason?.(CallEndReason.CallEndReasonRemoteRefuse, this.callInfo);
      }
      CallKitClient.exitCall();
    } else if (event instanceof AnswerEvent && event.result !== Constant.CALL_ANSWER_BUSY) {
      this.startCommonTimer(Constant.CALL_INVITED_INTERVAL);
    }
  }

  sendAnswerMessage(): void {
    const event = new AnswerEvent();
    event.result = Constant.CALL_ANSWER_ACCEPT;
    event.callId = CallKitClient.callID;
    event.callerDevId = CallKitClient.callerDevId;
    event.calleeDevId = CallKitClient.deviceId;
    this.sendCmdMsg(event, CallKitClient.fromUserId);
  }

  sendRefuseMessage(): void {
    const event = new AnswerEvent();
    event.result = Constant.CALL_ANSWER_REFUSE;
    event.callId = CallKitClient.callID;
    event.callerDevId = CallKitClient.callerDevId;
    event.calleeDevId = CallKitClient.deviceId;
    this.sendCmdMsg(event, CallKitClient.fromUserId);
  }

  sendCancelMessage(callType: CallType): void {
    const event = new CallCancelEvent();
    event.callId = CallKitClient.callID;
    if (callType === CallType.GROUP_CALL) {
      this.sendCmdMsg(event, CallKitClient.groupId, Array.from(this.inviteUserMap.keys()));
    } else {
      this.sendCmdMsg(event, CallKitClient.fromUserId);
    }
  }

  async sendInviteMsg(userList: string[], callType: CallType): Promise<void> {
    if (userList.length === 0) {
      return;
    }
    this.startCommonTimer();
    this.confirmRing = false;
    const currentUser = await CallKitClient.cache.getUserInfoById(CallKitClient.getCurrentUserID());
    currentUser.isVideoEnabled = callType === CallType.SINGLE_VIDEO_CALL;
    currentUser.connected = true;
    if (currentUser.uid === -1) {
      currentUser.uid = 0;
    }
    if (callType === CallType.GROUP_CALL) {
      const invited = await CallKitClient.cache.getUserInfosByIds(userList);
      invited.forEach((user) => {
        user.uid = -1;
        user.connected = false;
        user.isVideoEnabled = false;
        user.isMicEnabled = true;
        user.isSpeaking = false;
        user.networkQuality = NetworkQuality.UNKNOWN;
      });
      const allUsers = invited.slice();
      CallKitClient.rtcManager.participants.forEach((existing) => {
        if (!allUsers.some((user) => user.userId === existing.userId)) {
          allUsers.unshift(existing);
        }
      });
      if (!allUsers.some((user) => user.userId === currentUser.userId)) {
        allUsers.unshift(currentUser);
      }
      CallKitClient.rtcManager.setParticipants(allUsers);
    }
    const to = callType === CallType.GROUP_CALL ? CallKitClient.groupId : userList[0];
    const content = callType === CallType.GROUP_CALL ? '邀请您进行群通话' :
      callType === CallType.SINGLE_VIDEO_CALL ? '邀请您进行视频通话' : '邀请您进行语音通话';
    const message = ChatMessage.createTextSendMessage(to, content);
    if (!message) {
      return;
    }
    if (callType === CallType.GROUP_CALL) {
      message.setChatType(ChatType.GroupChat);
      message.setReceiverList(userList);
    }
    CallKitClient.callID = CallKitClient.callID ?? CallKitUtils.getRandomString(10);
    CallKitClient.voipCallManager.reportOutgoingCall(CallKitClient.callID);
    const ext = new Map<string, MessageExtType>();
    ext.set(Constant.CALL_ACTION, callActionValue(CallAction.CALL_INVITE));
    ext.set(Constant.CALL_CHANNELNAME, CallKitClient.channelName ?? '');
    ext.set(Constant.CALL_TYPE, callType);
    ext.set(Constant.CALL_DEVICE_ID, CallKitClient.deviceId);
    ext.set(Constant.CALL_INVITE_EXT, CallKitClient.inviteExt ?? new EmptyExtension());
    ext.set(Constant.CLL_ID, CallKitClient.callID);
    ext.set(Constant.CLL_TIMESTRAMEP, Date.now());
    ext.set(Constant.CALL_MSG_TYPE, Constant.CALL_MSG_INFO);
    if (callType === CallType.GROUP_CALL) {
      const group = await CallKitClient.cache.getGroupInfoById(CallKitClient.groupId);
      const groupInfo: Record<string, string> = {
        'groupId': group?.groupID ?? '',
        'groupName': group?.groupName ?? '',
        'groupAvatar': group?.groupAvatar ?? ''
      };
      ext.set(Constant.CALL_GROUPINFO, groupInfo);
    }
    const userExt: Record<string, string> = {
      'nickname': currentUser.nickName ?? '',
      'avatarURL': currentUser.avatar ?? ''
    };
    ext.set(Constant.MESSAGE_EXT_USER_INFO_KEY, userExt);
    const customExt: Record<string, Object> = {};
    ext.forEach((value, key) => customExt[key] = value as Object);
    customExt[Constant.CALL_CALLER_NICKNAME] = currentUser.nickName ?? '';
    ext.set(Constant.EM_PUSH_EXT, new PushExtension(customExt));
    ext.set(Constant.EM_APNS_EXT, new ApnsExtension());
    message.setExt(ext);
    userList.forEach((userId) => {
      this.inviteUserMap.set(userId, Date.now() + CallKitClient.callKitConfig.callTimeout * 1000);
    });
    message.setMessageStatusCallback({
      onSuccess: (): void => {
        ChatLog.d(`CallKit invite sent: callId=${CallKitClient.callID}`);
        if (CallKitClient.callState === CallState.CALL_IDLE) {
          return;
        }
        if (CallKitClient.callState !== CallState.CALL_ANSWERED) {
          CallKitClient.audioController.playRing(RingType.OUTGOING);
          this.joinChannel();
        }
      },
      onError: (code: number, error: string): void => {
        ChatLog.e(`CallKit invite send failed: code=${code}, message=${error}`);
        CallKitClient.callKitListener?.onCallError?.(CallErrorType.IM_ERROR, code, error);
      }
    });
    ChatClient.getInstance().chatManager()?.sendMessage(message);
    this.callInfo = new CallInfo(CallKitClient.fromUserId, CallKitClient.deviceId, CallKitClient.callID,
      callType, CallKitClient.channelName, false, CallKitClient.inviteExt, message);
    CallKitClient.inviteeUsers = [];
  }

  updateMessage(callDuration: number, reason: CallEndReason): void {
    const message = this.callInfo?.inviteMessage;
    if (!message) {
      return;
    }
    const body = message.getBody();
    if (body instanceof TextMessageBody) {
      try {
        message.setBody(new TextMessageBody(CallKitUtils.endReasonText(reason, callDuration)));
        ChatClient.getInstance().chatManager()?.updateMessage(message);
      } catch (error) {
        ChatLog.e(`CallKit update call message error: ${JSON.stringify(error)}`);
      }
    }
  }

  refuseCall(): void {
    ChatLog.d(`CallKit refuse call: callId=${CallKitClient.callID}`);
    this.updateMessage(0, CallEndReason.CallEndReasonRefuse);
    CallKitClient.audioController.stopPlayRingAndPlayDing();
    this.sendRefuseMessage();
    CallKitClient.exitCall();
  }

  answerCall(): void {
    if (this.answering || CallKitClient.callState !== CallState.CALL_ALERTING) {
      return;
    }
    ChatLog.d(`CallKit answer call: callId=${CallKitClient.callID}`);
    this.answering = true;
    CallKitClient.audioController.stopPlayRingForAnswer();
    CallKitClient.requestCallPermissions(CallKitClient.callType !== CallType.SINGLE_VOICE_CALL).then((granted) => {
      if (CallKitClient.callState !== CallState.CALL_ALERTING) {
        this.answering = false;
        return;
      }
      if (!granted) {
        CallKitClient.callKitListener?.onCallError?.(CallErrorType.BUSINESS_ERROR,
          CALL_BUSINESS_ERROR.CALL_PARAM_ERROR, 'Microphone or camera permission was denied');
        this.sendRefuseMessage();
        CallKitClient.exitCall();
        return;
      }
      CallKitClient.rtcManager.initializeEngine().then((initialized) => {
        if (CallKitClient.callState !== CallState.CALL_ALERTING) {
          this.answering = false;
          return;
        }
        if (!initialized) {
          CallKitClient.exitCall();
          return;
        }
        this.sendAnswerMessage();
        this.answering = false;
      });
    });
  }

  endCall(callType: CallType): void {
    ChatLog.d(`CallKit hang up: callId=${CallKitClient.callID}, type=${callType}`);
    CallKitClient.audioController.stopPlayRingAndPlayDing();
    this.updateMessage(CallKitClient.rtcManager.connectedTime, CallEndReason.CallEndReasonHangup);
    CallKitClient.callKitListener?.onEndCallWithReason?.(CallEndReason.CallEndReasonHangup, this.callInfo);
    if (callType === CallType.GROUP_CALL) {
      this.sendCancelMessage(CallType.GROUP_CALL);
    }
    this.sendLeaveCallMessage();
    CallKitClient.exitCall();
  }

  private sendLeaveCallMessage(): void {
    if (CallKitClient.callState !== CallState.CALL_ANSWERED) {
      return;
    }
    const event = new LeaveEvent();
    event.callId = CallKitClient.callID;
    event.callerDevId = CallKitClient.callerDevId;
    event.calleeDevId = CallKitClient.deviceId;
    if (CallKitClient.callType === CallType.GROUP_CALL) {
      const receivers = CallKitClient.rtcManager.participants.filter((user) =>
        user.userId !== CallKitClient.getCurrentUserID()).map((user) => user.userId);
      this.sendCmdMsg(event, CallKitClient.groupId, receivers);
    } else {
      this.sendCmdMsg(event, CallKitClient.fromUserId);
    }
  }

  cancelCall(callType: CallType): void {
    CallKitClient.audioController.stopPlayRingAndPlayDing();
    this.updateMessage(0, CallEndReason.CallEndReasonCancel);
    this.sendCancelMessage(callType);
    CallKitClient.exitCall();
  }

  exitCall(): void {
    this.stopAllTimers();
    this.answering = false;
    this.inviteUserMap.clear();
    this.callInfoMap.clear();
  }

  private stringAttribute(message: ChatMessage, key: string): string {
    const value = message.ext().get(key);
    return typeof value === 'string' ? value : value === undefined ? '' : String(value);
  }

  private numberAttribute(message: ChatMessage, key: string): number {
    const value = message.ext().get(key);
    return typeof value === 'number' ? value : Number(value ?? 0);
  }

  private booleanAttribute(message: ChatMessage, key: string): boolean {
    const value = message.ext().get(key);
    return typeof value === 'boolean' ? value : value === 'true';
  }

  private objectAttribute(message: ChatMessage, key: string): object | null {
    const value = message.ext().get(key);
    if (typeof value === 'string') {
      try {
        return JSON.parse(value) as object;
      } catch (error) {
        return null;
      }
    }
    return typeof value === 'object' ? value : null;
  }

  private objectString(object: Record<string, Object>, key: string): string {
    const value = object[key];
    return typeof value === 'string' ? value : '';
  }

  private userInfoFromMessage(userId: string, message: ChatMessage): CallKitUserInfo {
    const ext = this.objectAttribute(message, Constant.MESSAGE_EXT_USER_INFO_KEY) as Record<string, Object> | null;
    return new CallKitUserInfo(userId, ext ? this.objectString(ext, Constant.MESSAGE_EXT_USER_INFO_NICKNAME_KEY) : null,
      ext ? this.objectString(ext, Constant.MESSAGE_EXT_USER_INFO_AVATAR_KEY) : null);
  }
}
