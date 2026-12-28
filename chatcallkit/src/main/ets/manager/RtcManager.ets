import type {
  AudioVolumeInfo,
  IRtcEngineEventHandler,
  RtcEngine,
  RtcStats
} from './RtcTypes';


import { ChatClient, ChatLog } from '@easemob/chatsdk';
import { CallKitClient, CallErrorType } from '../CallKitClient';
import { CallEndReason } from '../bean/CallEndReason';
import { CallKitUserInfo } from '../bean/CallKitUserInfo';
import { CallState } from '../bean/CallState';
import { CallType } from '../bean/CallType';
import { NetworkQuality } from '../bean/NetworkQuality';
import { RTCTokenInfo } from '../interfaces/RTCConfigProvider';
import { CallKitEvents } from '../utils/CallKitEvents';


import type { AgoraRuntime } from '../interfaces/RtcRuntimeProvider';

export class RtcManager {
  rtcEngine: RtcEngine | null = null;
  remoteUid: number = 0;
  localUid: number = 0;
  remoteVideoMute: boolean = true;
  localVideoMute: boolean = false;
  localMicMute: boolean = false;
  remoteMicMute: boolean = false;
  audioInterrupted: boolean = false;
  isFrontCamera: boolean = true;
  isSpeakerOn: boolean = true;
  connectedTime: number = 0;
  isLocalShowInBigView: boolean = true;
  participants: CallKitUserInfo[] = [];
  private context: Context | null = null;
  private answeringTimer: number = -1;
  private eventHandler: IRtcEngineEventHandler;
  private agoraModule: AgoraRuntime | null = null;
  private engineInitialization: Promise<boolean> | null = null;
  private localVideoViews: Map<string, number> = new Map();
  private remoteVideoViews: Map<string, number> = new Map();

  constructor() {
    this.eventHandler = {
      onError: (error: number, message: string): void => {
        ChatLog.e(`CallKit RTC onError: code=${error}, message=${message}`);
        CallKitClient.callKitListener?.onCallError?.(CallErrorType.RTC_ERROR, error, message || 'RTC error');
        if (!CallKitClient.isComingCall && CallKitClient.callState === CallState.CALL_OUTGOING) {
          CallKitClient.signalingManager.cancelCall(CallKitClient.callType);
        } else {
          CallKitClient.exitCall();
        }
      },
      onJoinChannelSuccess: (channel: string, uid: number, elapsed: number): void => {
        ChatLog.d(`CallKit RTC join success: channel=${channel}, uid=${uid}`);
        this.localUid = uid;
        if (CallKitClient.callType === CallType.GROUP_CALL) {
          this.startAnsweringTimer();
        }
        this.setEnableSpeakerphone(true);
        this.addLocalUserToParticipants(uid);
        this.notify();
      },
      onUserJoined: (uid: number, elapsed: number): void => {
        ChatLog.d(`CallKit RTC remote joined: uid=${uid}`);
        this.addRemoteUserToParticipants(uid);
        if (CallKitClient.callType !== CallType.GROUP_CALL) {
          this.isLocalShowInBigView = false;
          this.startAnsweringTimer();
        }
        this.notify();
      },
      onUserOffline: (uid: number, reason: number): void => {
        ChatLog.d(`CallKit RTC remote offline: uid=${uid}, reason=${reason}`);
        this.onUserOfflineCallBack(uid, reason);
      },
      onRemoteVideoStateChanged: (uid: number, state: number, reason: number, elapsed: number): void => {
        ChatLog.d(`CallKit RTC remote video: uid=${uid}, state=${state}, reason=${reason}`);
        this.remoteUid = uid;
        const enabled = state !== 0;
        this.updateParticipantVideoState(uid, enabled);
        if (CallKitClient.callType !== CallType.GROUP_CALL) {
          this.remoteVideoMute = !enabled;
        }
        this.notify();
      },
      onUserMuteVideo: (uid: number, muted: boolean): void => {
        this.updateParticipantVideoState(uid, !muted);
        if (CallKitClient.callType !== CallType.GROUP_CALL) {
          this.remoteVideoMute = muted;
        }
        this.notify();
      },
      onRemoteAudioStateChanged: (uid: number, state: number, reason: number, elapsed: number): void => {
        ChatLog.d(`CallKit RTC remote audio: uid=${uid}, state=${state}, reason=${reason}`);
        this.remoteUid = uid;
        this.updateParticipantAudioState(uid, state !== 0);
      },
      onUserMuteAudio: (uid: number, muted: boolean): void => {
        this.updateParticipantAudioState(uid, !muted);
        if (CallKitClient.callType !== CallType.GROUP_CALL) {
          this.remoteMicMute = muted;
        }
        this.notify();
      },
      onLeaveChannel: (stats: RtcStats): void => {
        this.participants = [];
        this.notify();
      },
      onNetworkQuality: (uid: number, txQuality: number, rxQuality: number): void => {
        const value = Math.max(txQuality, rxQuality);
        let quality = NetworkQuality.NONE;
        if (value === 0) {
          quality = NetworkQuality.UNKNOWN;
        } else if (value <= 2) {
          quality = NetworkQuality.GOOD;
        } else if (value === 3) {
          quality = NetworkQuality.POOR;
        } else if (value === 4) {
          quality = NetworkQuality.WORSE;
        }
        this.updateParticipantNetworkQuality(uid, quality);
      },
      onAudioVolumeIndication: (speakers: AudioVolumeInfo[], totalVolume: number): void => {
        speakers.forEach((speaker) => {
          const uid = speaker.uid === 0 ? this.localUid : speaker.uid;
          this.updateParticipantSpeakingState(uid, speaker.volume > 10);
        });
      },
      onRequestToken: (): void => {
        this.refreshToken(true);
      },
      onTokenPrivilegeWillExpire: (token: string): void => {
        this.refreshToken(true);
      }
    };
  }

  init(context: Context): void {
    this.context = context;
  }

  isAgoraAppIdAvailable(): boolean {
    return this.getAppId().length > 0;
  }

  private getAppId(): string {
    const custom = CallKitClient.rtcConfigProvider?.onSyncGetAppId();
    if (custom) {
      return custom;
    }
    return ChatAppIdReader.get();
  }

  async initializeEngine(): Promise<boolean> {
    if (this.rtcEngine) {
      return true;
    }
    if (this.engineInitialization) {
      return this.engineInitialization;
    }
    this.engineInitialization = this.createEngine();
    const result = await this.engineInitialization;
    this.engineInitialization = null;
    return result;
  }

  private async createEngine(): Promise<boolean> {
    if (!this.context) {
      return false;
    }
    const appId = this.getAppId();
    if (appId.length === 0) {
      CallKitClient.callKitListener?.onCallError?.(CallErrorType.IM_ERROR, 0, 'Agora App ID is null or empty');
      CallKitClient.exitCall();
      return false;
    }
    try {
      const provider = CallKitClient.rtcRuntimeProvider;
      if (!provider) {
        CallKitClient.callKitListener?.onCallError?.(CallErrorType.RTC_ERROR, 0, 'RTC runtime provider is not set');
        return false;
      }
      this.agoraModule = provider.getRuntime();
      const agora = this.agoraModule;
      this.rtcEngine = agora.RtcEngine.createEngine(this.context, appId, this.eventHandler);
      ChatLog.d('CallKit RTC engine created');
      CallKitClient.audioController.prepareForCall();
      this.rtcEngine.setChannelProfile(1);
      this.rtcEngine.setClientRole(1);
      CallKitClient.callKitListener?.onRtcEngineCreated?.(this.rtcEngine);
      if (CallKitClient.callType !== CallType.SINGLE_VOICE_CALL) {
        this.rtcEngine.enableVideo();
        this.rtcEngine.startPreview();
        this.setLocalVideoMute(CallKitClient.callType === CallType.GROUP_CALL);
        if (CallKitClient.callType === CallType.GROUP_CALL) {
          this.rtcEngine.enableAudioVolumeIndication(500, 3, false);
        }

      }
      this.localVideoViews.forEach((uid, componentId) => this.setupLocalVideo(componentId, uid));
      this.remoteVideoViews.forEach((uid, componentId) => this.setupRemoteVideo(componentId, uid));
      CallKitEvents.notify();
      return true;
    } catch (error) {
      const info = error as Record<string, Object>;
      ChatLog.e(`CallKit initialize RTC error: ${String(error)}, code=${info['code']}, message=${info['message']}`);
      CallKitClient.callKitListener?.onCallError?.(CallErrorType.RTC_ERROR, 0, 'Failed to initialize RTC engine');
      return false;
    }
  }


  setupLocalVideo(componentId: string, uid: number = 0): void {
    this.localVideoViews.set(componentId, uid);
    if (!this.rtcEngine || !this.agoraModule) {
      return;
    }
    const canvas = this.agoraModule.VideoCanvas.create(componentId);
    canvas.uid = uid;
    canvas.renderMode = 1;
    canvas.mirrorMode = 0;
    const result = this.rtcEngine.setupLocalVideo(canvas);
    if (result !== 0) {
      ChatLog.e(`CallKit setup local video failed: ${result}`);
    } else {
      ChatLog.d(`CallKit local video bound: component=${componentId}, uid=${uid}`);
    }
  }

  setupRemoteVideo(componentId: string, uid: number): void {
    this.remoteVideoViews.set(componentId, uid);
    if (!this.rtcEngine || !this.agoraModule || uid === 0) {
      return;
    }
    const canvas = this.agoraModule.VideoCanvas.create(componentId);
    canvas.uid = uid;
    canvas.renderMode = 1;
    canvas.mirrorMode = 0;
    const result = this.rtcEngine.setupRemoteVideo(canvas);
    if (result !== 0) {
      ChatLog.e(`CallKit setup remote video failed: ${result}`);
    } else {
      ChatLog.d(`CallKit remote video bound: component=${componentId}, uid=${uid}`);
    }
  }

  async joinChannel(channelName: string): Promise<void> {
    if (!await this.initializeEngine() || !this.rtcEngine || !this.agoraModule) {
      return;
    }
    const engine = this.rtcEngine;
    const callId = CallKitClient.callID;
    const token = await this.getToken(channelName);
    if (engine !== this.rtcEngine || callId !== CallKitClient.callID || channelName !== CallKitClient.channelName) {
      return;
    }
    if (!token) {
      CallKitClient.callKitListener?.onCallError?.(CallErrorType.RTC_ERROR, 0, 'Failed to get RTC token');
      CallKitClient.exitCall();
      return;
    }
    const rtcToken = CallKitClient.callKitConfig.disableRTCTokenValidation || token.rtcToken.length === 0 ?
      null : token.rtcToken;
    ChatLog.d(`CallKit RTC join channel: channel=${channelName}, uid=${token.uid}`);
    const result = engine.joinChannel(rtcToken, channelName, '', token.uid);
    if (result !== 0) {
      ChatLog.e(`CallKit join channel failed: ${result}`);
    }
  }

  private async getToken(channelName: string | null): Promise<RTCTokenInfo | null> {
    const provider = CallKitClient.rtcConfigProvider;
    if (!provider) {
      return null;
    }
    const cached = CallKitClient.cache.rtcTokenInfo.get(CallKitClient.getCurrentUserID());
    if (cached) {
      return cached;
    }
    try {
      const token = await provider.onAsyncFetchRtcToken(channelName);
      if (token) {
        CallKitClient.cache.rtcTokenInfo.set(CallKitClient.getCurrentUserID(), token);
      }
      return token;
    } catch (error) {
      ChatLog.e(`CallKit RTC token error: ${JSON.stringify(error)}`);
      return null;
    }
  }

  private async refreshToken(clearCache: boolean): Promise<void> {
    if (clearCache) {
      CallKitClient.cache.rtcTokenInfo.delete(CallKitClient.getCurrentUserID());
    }
    const channel = CallKitClient.channelName;
    const engine = this.rtcEngine;
    const token = await this.getToken(channel);
    if (token && engine && engine === this.rtcEngine && channel === CallKitClient.channelName) {
      engine.renewToken(token.rtcToken);
    } else if (engine === this.rtcEngine && channel === CallKitClient.channelName) {
      CallKitClient.callKitListener?.onCallError?.(CallErrorType.RTC_ERROR, 0, 'Failed to renew token');
    }
  }

  private async addLocalUserToParticipants(uid: number): Promise<void> {
    const user = await CallKitClient.cache.getUserInfoById(CallKitClient.getCurrentUserID());
    user.uid = uid;
    user.isVideoEnabled = !this.localVideoMute;
    user.isMicEnabled = !this.localMicMute;
    user.connected = true;
    user.networkQuality = NetworkQuality.GOOD;
    this.upsertParticipant(user);
  }

  private async addRemoteUserToParticipants(uid: number): Promise<void> {
    const userId = await CallKitClient.getUserIdByUid(uid);
    if (!userId) {
      return;
    }
    const user = await CallKitClient.cache.getUserInfoById(userId);
    user.uid = uid;
    user.isVideoEnabled = CallKitClient.callType !== CallType.GROUP_CALL;
    user.isMicEnabled = true;
    user.connected = true;
    this.upsertParticipant(user);
    CallKitClient.callKitListener?.onRemoteUserJoined?.(userId, CallKitClient.callType,
      CallKitClient.channelName ?? '');
  }

  private upsertParticipant(user: CallKitUserInfo): void {
    const next = this.participants.map((item) => item.copy());
    const index = next.findIndex((item) => item.userId === user.userId);
    if (index >= 0) {
      next[index] = user;
    } else {
      next.push(user);
    }
    this.participants = next;
    this.notify();
  }

  onUserOfflineCallBack(uid: number, reason: number): void {
    const removed = this.participants.find((user) => user.uid === uid);
    this.participants = this.participants.filter((user) => user.uid !== uid);
    if (CallKitClient.callType === CallType.GROUP_CALL) {
      if (removed) {
        CallKitClient.callKitListener?.onRemoteUserLeft?.(removed.userId, CallKitClient.callType,
          CallKitClient.channelName ?? '');
      }
      this.notify();
      return;
    }
    if (CallKitClient.callState === CallState.CALL_IDLE) {
      return;
    }
    const endReason = reason === 1 ? CallEndReason.CallEndReasonRemoteDrop : CallEndReason.CallEndReasonHangup;
    CallKitClient.audioController.stopPlayRingAndPlayDing();
    CallKitClient.signalingManager.updateMessage(this.connectedTime, endReason);
    CallKitClient.callKitListener?.onEndCallWithReason?.(endReason, CallKitClient.signalingManager.callInfo);
    CallKitClient.exitCall();
  }

  private async updateParticipantVideoState(uid: number, enabled: boolean): Promise<void> {
    const userId = uid === this.localUid ? CallKitClient.getCurrentUserID() : await CallKitClient.getUserIdByUid(uid);
    if (!userId) {
      return;
    }
    this.participants = this.participants.map((user) => {
      const next = user.copy();
      if (next.userId === userId) {
        next.uid = uid;
        next.connected = true;
        next.isVideoEnabled = enabled;
      }
      return next;
    });
    this.notify();
  }

  private updateParticipantAudioState(uid: number, enabled: boolean): void {
    this.participants = this.participants.map((user) => {
      const next = user.copy();
      if (next.uid === uid) {
        next.isMicEnabled = enabled;
        if (!enabled) {
          next.isSpeaking = false;
        }
      }
      return next;
    });
    this.notify();
  }

  private updateParticipantSpeakingState(uid: number, speaking: boolean): void {
    this.participants = this.participants.map((user) => {
      const next = user.copy();
      if (next.uid === uid) {
        next.isSpeaking = speaking;
      }
      return next;
    });
    this.notify();
  }

  private updateParticipantNetworkQuality(uid: number, quality: NetworkQuality): void {
    this.participants = this.participants.map((user) => {
      const next = user.copy();
      if (next.uid === uid) {
        next.networkQuality = quality;
      }
      return next;
    });
    this.notify();
  }

  startAnsweringTimer(): void {
    if (this.answeringTimer >= 0) {
      return;
    }
    this.answeringTimer = setInterval(() => {
      this.connectedTime += 1;
      if (CallKitClient.signalingManager.callInfo) {
        CallKitClient.signalingManager.callInfo.callTime = this.connectedTime;
      }
      this.notify();
    }, 1000);
  }

  stopAnsweringTimer(): void {
    if (this.answeringTimer >= 0) {
      clearInterval(this.answeringTimer);
      this.answeringTimer = -1;
    }
  }

  switchCamera(): void {
    if (this.localVideoMute) {
      return;
    }
    this.isFrontCamera = !this.isFrontCamera;
    try {
      this.rtcEngine?.switchCamera();
    } catch (error) {
      ChatLog.e(`CallKit switch camera error: ${JSON.stringify(error)}`);
    }
    this.notify();
  }

  setEnableSpeakerphone(enabled: boolean): void {
    try {
      this.rtcEngine?.setEnableSpeakerphone(enabled);
      CallKitClient.audioController.setSpeakerphone(enabled);
    } catch (error) {
      ChatLog.e(`CallKit set speakerphone error: ${JSON.stringify(error)}`);
    }
    this.isSpeakerOn = enabled;
    CallKitClient.voipCallManager.reportAudioEvent(false, enabled);
    this.notify();
  }

  setAudioInterrupted(interrupted: boolean): void {
    if (this.audioInterrupted === interrupted) {
      return;
    }
    this.audioInterrupted = interrupted;
    this.rtcEngine?.muteLocalAudioStream(interrupted || this.localMicMute);
    this.rtcEngine?.muteAllRemoteAudioStreams(interrupted);
  }

  enableBackgroundMode(): void {
    if (CallKitClient.callType !== CallType.SINGLE_VOICE_CALL) {

    }
    this.rtcEngine?.setParameters('{"che.audio.enable.agc":false}');
  }

  enableForegroundMode(): void {
    if (CallKitClient.callType !== CallType.SINGLE_VOICE_CALL) {

      this.rtcEngine?.setDualStreamMode(-1);
      this.participants.forEach((user) => {
        if (user.userId !== CallKitClient.getCurrentUserID()) {
          this.rtcEngine?.setRemoteVideoStreamType(user.uid,
            CallKitClient.callType === CallType.SINGLE_VIDEO_CALL ? 0 : 1);
        }
      });
    }
    this.rtcEngine?.setParameters('{"che.audio.enable.agc":true}');
  }

  changeCameraStatus(): void {
    this.setLocalVideoMute(!this.localVideoMute);
  }

  setLocalVideoMute(mute: boolean): void {
    try {
      this.rtcEngine?.enableLocalVideo(!mute);
      this.rtcEngine?.muteLocalVideoStream(mute);
    } catch (error) {
      ChatLog.e(`CallKit set local video mute error: ${JSON.stringify(error)}`);
    }
    this.localVideoMute = mute;
    this.updateParticipantVideoState(this.localUid, !mute);
    this.notify();
  }

  changeMicStatus(): void {
    this.setLocalMicMute(!this.localMicMute);
  }

  setLocalMicMute(mute: boolean): void {
    this.localMicMute = mute;
    try {
      this.rtcEngine?.muteLocalAudioStream(mute || this.audioInterrupted);
    } catch (error) {
      ChatLog.e(`CallKit set local mic mute error: ${JSON.stringify(error)}`);
    }
    this.updateParticipantAudioState(this.localUid, !mute);
    CallKitClient.voipCallManager.reportAudioEvent(mute);
    this.notify();
  }

  switchVideoLayout(): void {
    this.isLocalShowInBigView = !this.isLocalShowInBigView;
    this.notify();
  }

  setParticipants(participants: CallKitUserInfo[]): void {
    this.participants = participants;
    this.notify();
  }

  removeParticipant(userId: string): void {
    this.participants = this.participants.filter((user) => user.userId !== userId);
    this.notify();
  }

  destroyEngine(): void {
    const engine = this.rtcEngine;
    this.rtcEngine = null;
    if (!engine) {
      return;
    }
    try {
      engine.leaveChannel();
    } catch (error) {
      ChatLog.e(`CallKit leave channel error: ${JSON.stringify(error)}`);
    }
    if (CallKitClient.callType !== CallType.SINGLE_VOICE_CALL) {
      try {
        engine.stopPreview();
      } catch (error) {
        ChatLog.e(`CallKit stop preview error: ${JSON.stringify(error)}`);
      }
    }
    if (this.agoraModule) {
      this.agoraModule.RtcEngine.destroy().catch((error: Object) => {
        ChatLog.e(`CallKit destroy RTC error: ${JSON.stringify(error)}`);
      });
    }
  }

  exitCall(): void {
    ChatLog.d('CallKit RTC exit call');
    this.stopAnsweringTimer();
    this.destroyEngine();
    this.localVideoMute = false;
    this.localMicMute = false;
    this.audioInterrupted = false;
    this.remoteUid = 0;
    this.localUid = 0;
    this.isLocalShowInBigView = true;
    this.remoteVideoMute = true;
    this.remoteMicMute = false;
    this.isFrontCamera = true;
    this.isSpeakerOn = true;
    this.connectedTime = 0;
    this.participants = [];
    this.localVideoViews.clear();
    this.remoteVideoViews.clear();
    this.notify();
  }

  private notify(): void {
    CallKitEvents.notify();
  }
}

class ChatAppIdReader {
  static get(): string {
    return ChatClient.getInstance().getOptions()?.getAppId() ?? '';
  }
}
