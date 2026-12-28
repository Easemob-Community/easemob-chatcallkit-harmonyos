import { abilityAccessCtrl, Permissions } from '@kit.AbilityKit';
import { ChatClient, ChatLog } from '@easemob/chatsdk';
import { CallKitConfig } from './CallKitConfig';
import { CallInfo } from './bean/CallInfo';
import { CallKitUserInfo } from './bean/CallKitUserInfo';
import { CallState } from './bean/CallState';
import { CallType } from './bean/CallType';
import { CallKitListener } from './interfaces/CallKitListener';
import { CallInfoProvider } from './interfaces/CallInfoProvider';
import { EasemobRTCConfigProvider, RTCConfigProvider } from './interfaces/RTCConfigProvider';
import { RtcRuntimeProvider } from './interfaces/RtcRuntimeProvider';
import { AudioController } from './manager/AudioController';
import { CallBackgroundManager } from './manager/CallBackgroundManager';
import { CallKitPushManager } from './manager/CallKitPushManager';
import { CallNotificationManager } from './manager/CallNotificationManager';
import { CallKitPostureManager } from './manager/CallKitPostureManager';
import { FloatWindow } from './manager/FloatWindow';
import { IncomingCallTopWindow } from './manager/IncomingCallTopWindow';
import { PiPCallWindow } from './manager/PiPCallWindow';
import { RtcManager } from './manager/RtcManager';
import { SignalingManager } from './manager/SignalingManager';
import { VoipCallManager } from './manager/VoipCallManager';
import { CallKitCache } from './utils/CallKitCache';
import { CallKitEvents } from './utils/CallKitEvents';
import { CallKitUtils } from './utils/CallKitUtils';

export enum CallErrorType {
  BUSINESS_ERROR,
  RTC_ERROR,
  IM_ERROR
}

export enum CALL_BUSINESS_ERROR {
  CALL_STATE_BUSY_ERROR = 0,
  CALL_PARAM_ERROR = 1,
  CALL_SIGNALING_ERROR = 2
}

export class CallKitClient {
  static callKitListener: CallKitListener | null = null;
  static callInfoProvider: CallInfoProvider | null = null;
  static rtcConfigProvider: RTCConfigProvider | null = new EasemobRTCConfigProvider();
  static rtcRuntimeProvider: RtcRuntimeProvider | null = null;
  static isComingCall: boolean = true;
  static channelName: string | null = null;
  static inviteExt: object | null = null;
  static fromUserId: string = '';
  static inviteeUsers: string[] = [];
  static deviceId: string = `harmony_${CallKitUtils.getRandomString(16)}`;
  static callerDevId: string | null = null;
  static callID: string | null = null;
  static callType: CallType = CallType.SINGLE_VIDEO_CALL;
  static callState: CallState = CallState.CALL_IDLE;
  static groupId: string = '';
  static readonly signalingManager: SignalingManager = new SignalingManager();
  static readonly rtcManager: RtcManager = new RtcManager();
  static readonly audioController: AudioController = new AudioController();
  static readonly backgroundManager: CallBackgroundManager = new CallBackgroundManager();
  static readonly callNotificationManager: CallNotificationManager = new CallNotificationManager();
  static readonly postureManager: CallKitPostureManager = new CallKitPostureManager();
  static readonly pushManager: CallKitPushManager = new CallKitPushManager();
  static readonly voipCallManager: VoipCallManager = new VoipCallManager();
  static readonly floatWindow: FloatWindow = new FloatWindow();
  static readonly piPCallWindow: PiPCallWindow = new PiPCallWindow();
  static readonly incomingCallTopWindow: IncomingCallTopWindow = new IncomingCallTopWindow();
  static readonly cache: CallKitCache = new CallKitCache();
  static readonly callKitConfig: CallKitConfig = new CallKitConfig();
  private static context: Context | null = null;
  private static initialized = false;
  private static navPathStack: NavPathStack | null = null;
  private static uiContext: UIContext | null = null;
  private static exitingCall = false;

  static init(context: Context, config: CallKitConfig): boolean {
    if (CallKitClient.initialized) {
      return true;
    }
    CallKitClient.context = context;
    CallKitClient.callKitConfig.copyFrom(config);
    CallKitClient.cache.provider = CallKitClient.callInfoProvider;
    CallKitClient.signalingManager.startListening();
    CallKitClient.audioController.init(context, CallKitClient.callKitConfig);
    CallKitClient.backgroundManager.init(context);
    CallKitClient.callNotificationManager.init(context);
    CallKitClient.voipCallManager.init(context);
    CallKitClient.rtcManager.init(context);
    CallKitClient.floatWindow.init(context);
    CallKitClient.piPCallWindow.init(context);
    CallKitClient.incomingCallTopWindow.init(context);
    CallKitClient.cache.init();
    CallKitClient.initialized = true;
    ChatLog.d('CallKit initialized');
    return true;
  }

  static setNavPathStack(pathStack: NavPathStack): void {
    CallKitClient.navPathStack = pathStack;
  }

  static setUIContext(context: UIContext): void {
    CallKitClient.uiContext = context;
  }

  static getUIContext(): UIContext | null {
    return CallKitClient.uiContext;
  }

  static async requestCallPermissions(video: boolean): Promise<boolean> {
    const context = CallKitClient.context;
    if (!context) {
      return false;
    }
    const permissions: Permissions[] = ['ohos.permission.MICROPHONE'];
    if (video) {
      permissions.push('ohos.permission.CAMERA');
    }
    const manager = abilityAccessCtrl.createAtManager();
    try {
      const missing = permissions.filter((permission) =>
        manager.checkAccessTokenSync(context.applicationInfo.accessTokenId, permission) !==
        abilityAccessCtrl.GrantStatus.PERMISSION_GRANTED);
      if (missing.length === 0) {
        return true;
      }
      const result = await manager.requestPermissionsFromUser(context, missing);
      return result.authResults.length === missing.length &&
        result.authResults.every((status) => status === abilityAccessCtrl.GrantStatus.PERMISSION_GRANTED);
    } catch (error) {
      ChatLog.e(`CallKit permission request error: ${JSON.stringify(error)}`);
      return false;
    }
  }

  static startSingleCall(type: CallType, userID: string, ext: object | null = null): void {
    if (!ChatClient.getInstance().isLoggedIn()) {
      CallKitClient.reportError(CallErrorType.IM_ERROR, 201, 'startSingleCall user not login, please login first');
      return;
    }
    if (CallKitClient.callState !== CallState.CALL_IDLE) {
      CallKitClient.reportError(CallErrorType.BUSINESS_ERROR, CALL_BUSINESS_ERROR.CALL_STATE_BUSY_ERROR,
        `startSingleCall current state: ${CallKitClient.callState} is busy`);
      return;
    }
    if (type === CallType.GROUP_CALL || userID.length === 0) {
      CallKitClient.reportError(CallErrorType.BUSINESS_ERROR, CALL_BUSINESS_ERROR.CALL_PARAM_ERROR,
        'startSingleCall invalid call type or empty userID');
      return;
    }
    if (!CallKitClient.rtcManager.isAgoraAppIdAvailable()) {
      CallKitClient.reportError(CallErrorType.IM_ERROR, 0, 'Agora App ID is null or empty');
      return;
    }
    CallKitClient.callType = type;
    CallKitClient.fromUserId = userID;
    CallKitClient.inviteExt = ext;
    CallKitClient.isComingCall = false;
    CallKitClient.channelName = CallKitUtils.getRandomString(10);
    CallKitClient.setCallState(CallState.CALL_OUTGOING);
    ChatLog.d(`CallKit start single call: type=${type}, remoteUser=${userID}`);
    CallKitClient.prepareOutgoingCall(type === CallType.SINGLE_VIDEO_CALL, (): void => {
      CallKitClient.sendInviteMsg();
      CallKitClient.startCallActivity();
    });
  }

  static startGroupCall(groupId: string, ext: object | null = null): void {
    if (!ChatClient.getInstance().isLoggedIn()) {
      CallKitClient.reportError(CallErrorType.IM_ERROR, 201, 'startGroupCall user not login, please login first');
      return;
    }
    if (CallKitClient.callState !== CallState.CALL_IDLE) {
      CallKitClient.reportError(CallErrorType.BUSINESS_ERROR, CALL_BUSINESS_ERROR.CALL_STATE_BUSY_ERROR,
        `startGroupCall current state: ${CallKitClient.callState} is busy`);
      return;
    }
    if (groupId.length === 0) {
      CallKitClient.reportError(CallErrorType.BUSINESS_ERROR, CALL_BUSINESS_ERROR.CALL_PARAM_ERROR,
        'startGroupCall groupId is empty');
      return;
    }
    if (!CallKitClient.rtcManager.isAgoraAppIdAvailable()) {
      CallKitClient.reportError(CallErrorType.IM_ERROR, 0, 'Agora App ID is null or empty');
      return;
    }
    CallKitClient.callType = CallType.GROUP_CALL;
    CallKitClient.isComingCall = false;
    CallKitClient.groupId = groupId;
    CallKitClient.inviteExt = ext;
    CallKitClient.channelName = CallKitClient.channelName ?? CallKitUtils.getRandomString(10);
    CallKitClient.setCallState(CallState.CALL_OUTGOING);
    CallKitClient.prepareOutgoingCall(true, (): void => {
      CallKitClient.navPathStack?.pushPathByName('SelectGroupMembersPage', null);
    });
  }

  private static async prepareOutgoingCall(video: boolean, onReady: () => void): Promise<void> {
    ChatLog.d(`CallKit prepare outgoing call: video=${video}`);
    const granted = await CallKitClient.requestCallPermissions(video);
    ChatLog.d(`CallKit permission result: ${granted}`);
    if (CallKitClient.callState !== CallState.CALL_OUTGOING) {
      return;
    }
    if (!granted) {
      CallKitClient.reportError(CallErrorType.BUSINESS_ERROR, CALL_BUSINESS_ERROR.CALL_PARAM_ERROR,
        'Microphone or camera permission was denied');
      CallKitClient.exitCall();
      return;
    }
    const initialized = await CallKitClient.rtcManager.initializeEngine();
    if (CallKitClient.callState !== CallState.CALL_OUTGOING) {
      return;
    }
    if (!initialized) {
      CallKitClient.exitCall();
      return;
    }
    onReady();
  }

  static sendInviteMsg(): void {
    const users = CallKitClient.callType === CallType.GROUP_CALL ? CallKitClient.inviteeUsers : [CallKitClient.fromUserId];
    CallKitClient.signalingManager.sendInviteMsg(users, CallKitClient.callType);
  }

  static startCallActivity(): void {
    CallKitClient.incomingCallTopWindow.hideIncomingCallTopWindow();
    CallKitClient.floatWindow.hideFloatWindow();
    CallKitClient.piPCallWindow.stopPiP();
    const page = CallKitClient.callType === CallType.GROUP_CALL ? 'MultiCallPage' : 'SingleCallPage';
    const stack = CallKitClient.navPathStack;
    if (stack && stack.getParamByName(page).length === 0) {
      stack.pushPathByName(page, null);
    }
  }

  static getCache(): CallKitCache {
    return CallKitClient.cache;
  }

  static getCurrentUserInfo(): Promise<CallKitUserInfo> {
    return CallKitClient.cache.getUserInfoById(CallKitClient.getCurrentUserID());
  }

  static getCurrentUserID(): string {
    return ChatClient.getInstance().getCurrentUser();
  }

  static async getUserIdByUid(uid: number): Promise<string | null> {
    if (uid === CallKitClient.rtcManager.localUid || uid === 0 && CallKitClient.callState === CallState.CALL_OUTGOING) {
      return CallKitClient.getCurrentUserID();
    }
    const provider = CallKitClient.rtcConfigProvider;
    if (provider) {
      try {
        const mapping = await provider.onAsyncFetchUserIdByUid([uid]);
        const userId = mapping?.get(uid);
        if (userId) {
          return userId;
        }
      } catch (error) {
        ChatLog.e(`CallKit uid mapping error: ${JSON.stringify(error)}`);
      }
    }
    const cached = CallKitClient.cache.getUserByUid(uid);
    if (cached) {
      return cached.userId;
    }
    return CallKitClient.callType === CallType.GROUP_CALL ? null : CallKitClient.fromUserId;
  }

  static setCallState(state: CallState): void {
    if (CallKitClient.callState === state) {
      return;
    }
    CallKitClient.callState = state;
    ChatLog.d(`CallKit state changed: state=${state}, callId=${CallKitClient.callID}`);
    if (state === CallState.CALL_ANSWERED) {
      CallKitClient.voipCallManager.reportCallAnswered();
      CallKitClient.backgroundManager.start();
    }
    CallKitClient.callNotificationManager.refresh();
    CallKitEvents.notify();
  }

  static notifyStateChanged(): void {
    CallKitEvents.notify();
  }

  static endCall(): void {
    ChatLog.d(`CallKit end call: state=${CallKitClient.callState}, callId=${CallKitClient.callID}`);
    if (CallKitClient.callState === CallState.CALL_OUTGOING) {
      CallKitClient.signalingManager.cancelCall(CallKitClient.callType);
    } else if (CallKitClient.callState === CallState.CALL_ANSWERED) {
      CallKitClient.signalingManager.endCall(CallKitClient.callType);
    } else if (CallKitClient.callState === CallState.CALL_ALERTING) {
      CallKitClient.signalingManager.refuseCall();
    }
  }

  static exitCall(): void {
    if (CallKitClient.exitingCall) {
      return;
    }
    CallKitClient.exitingCall = true;
    ChatLog.d(`CallKit exit call: state=${CallKitClient.callState}, callId=${CallKitClient.callID}`);
    try {
      CallKitClient.voipCallManager.exitCall();
      CallKitClient.backgroundManager.stop();
      CallKitClient.signalingManager.exitCall();
      CallKitClient.rtcManager.exitCall();
      CallKitClient.floatWindow.exitCall();
      CallKitClient.piPCallWindow.exitCall();
      CallKitClient.incomingCallTopWindow.exitCall();
      CallKitClient.callState = CallState.CALL_IDLE;
      CallKitClient.audioController.exitCall();
      CallKitClient.callID = null;
      CallKitClient.callerDevId = null;
      CallKitClient.fromUserId = '';
      CallKitClient.channelName = null;
      CallKitClient.groupId = '';
      CallKitClient.isComingCall = true;
      CallKitClient.inviteExt = null;
      CallKitClient.cache.resetData();
      CallKitClient.inviteeUsers = [];
      CallKitClient.callNotificationManager.refresh();
      CallKitEvents.notify();
    } finally {
      CallKitClient.exitingCall = false;
    }
  }

  static cleanUp(): void {
    CallKitClient.exitCall();
    CallKitClient.cache.cleanUp();
    CallKitClient.signalingManager.stopListening();
    CallKitClient.audioController.cleanUp();
    CallKitClient.voipCallManager.cleanUp();
    CallKitClient.backgroundManager.cleanUp();
    CallKitClient.callNotificationManager.cleanUp();
    CallKitClient.postureManager.cleanUp();
    CallKitClient.initialized = false;
    CallKitClient.navPathStack = null;
    CallKitClient.uiContext = null;
  }

  private static reportError(type: CallErrorType, code: number, message: string): void {
    ChatLog.e(`CallKit ${type}: ${code}, ${message}`);
    CallKitClient.callKitListener?.onCallError?.(type, code, message);
  }
}
