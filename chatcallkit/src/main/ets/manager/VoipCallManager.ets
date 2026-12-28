import { voipCall } from '@kit.CallServiceKit';
import { image } from '@kit.ImageKit';
import { ChatLog } from '@easemob/chatsdk';
import { CallKitClient } from '../CallKitClient';
import { CallState } from '../bean/CallState';
import { CallType } from '../bean/CallType';

export class VoipCallManager {
  private context: Context | null = null;
  private listening = false;
  private reportedCallId: string | null = null;
  private defaultProfile: Promise<image.PixelMap> | null = null;
  private readonly uiEventCallback = (info: voipCall.VoipCallUiEventInfo): void => {
    ChatLog.d(`CallKit system UI event: callId=${info.callId}, event=${info.voipCallUiEvent}, reason=${info.errorReason}`);
    if (info.callId !== CallKitClient.callID || CallKitClient.callState === CallState.CALL_IDLE) {
      return;
    }
    switch (info.voipCallUiEvent) {
      case voipCall.VoipCallUiEvent.VOIP_CALL_EVENT_VOICE_ANSWER:
        if (CallKitClient.callType === CallType.SINGLE_VIDEO_CALL) {
          CallKitClient.callType = CallType.SINGLE_VOICE_CALL;
          CallKitClient.notifyStateChanged();
        }
        CallKitClient.startCallActivity();
        CallKitClient.signalingManager.answerCall();
        break;
      case voipCall.VoipCallUiEvent.VOIP_CALL_EVENT_VIDEO_ANSWER:
        CallKitClient.startCallActivity();
        CallKitClient.signalingManager.answerCall();
        break;
      case voipCall.VoipCallUiEvent.VOIP_CALL_EVENT_REJECT:
        if (!CallKitClient.floatWindow.isFloatWindowShowing() && !CallKitClient.piPCallWindow.isShowing()) {
          CallKitClient.signalingManager.refuseCall();
        }
        break;
      case voipCall.VoipCallUiEvent.VOIP_CALL_EVENT_HANGUP:
        if (!CallKitClient.floatWindow.isFloatWindowShowing() && !CallKitClient.piPCallWindow.isShowing()) {
          CallKitClient.endCall();
        }
        break;
      case voipCall.VoipCallUiEvent.VOIP_CALL_EVENT_MUTED:
        CallKitClient.rtcManager.setLocalMicMute(true);
        break;
      case voipCall.VoipCallUiEvent.VOIP_CALL_EVENT_UNMUTED:
        CallKitClient.rtcManager.setLocalMicMute(false);
        break;
      case voipCall.VoipCallUiEvent.VOIP_CALL_EVENT_SPEAKER_ON:
        CallKitClient.rtcManager.setEnableSpeakerphone(true);
        break;
      case voipCall.VoipCallUiEvent.VOIP_CALL_EVENT_SPEAKER_OFF:
        CallKitClient.rtcManager.setEnableSpeakerphone(false);
        break;
      case 9:
        CallKitClient.audioController.stopPlayRing();
        break;
      default:
        break;
    }
  };

  init(context: Context): void {
    this.context = context;
    if (this.listening || !CallKitClient.callKitConfig.enableSystemCallUI) {
      return;
    }
    try {
      voipCall.on('voipCallUiEvent', this.uiEventCallback);
      this.listening = true;
    } catch (error) {
      ChatLog.e(`CallKit register system call UI error: ${JSON.stringify(error)}`);
    }
  }

  async reportOutgoingCall(callId: string): Promise<void> {
    if (!this.enabled()) {
      return;
    }
    try {
      const attributes = await this.createAttributes(callId, voipCall.VoipCallState.VOIP_CALL_STATE_DIALING);
      if (CallKitClient.callID !== callId || CallKitClient.callState === CallState.CALL_IDLE) {
        return;
      }
      this.reportedCallId = callId;
      const result = await voipCall.reportOutgoingCall(attributes);
      ChatLog.d(`CallKit system outgoing report: callId=${callId}, result=${result}`);
      if (result === voipCall.ErrorReason.ERROR_NONE && CallKitClient.callID !== callId) {
        voipCall.reportCallStateChange(callId, voipCall.VoipCallState.VOIP_CALL_STATE_DISCONNECTED);
      } else if (result !== voipCall.ErrorReason.ERROR_NONE) {
        if (this.reportedCallId === callId) {
          this.reportedCallId = null;
        }
        ChatLog.e(`CallKit report outgoing call failed: ${result}`);
      }
    } catch (error) {
      ChatLog.e(`CallKit report outgoing call error: ${JSON.stringify(error)}`);
    }
  }

  async reportIncomingCall(callId: string): Promise<boolean> {
    if (!this.enabled()) {
      return false;
    }
    try {
      const attributes = await this.createAttributes(callId, voipCall.VoipCallState.VOIP_CALL_STATE_RINGING);
      if (CallKitClient.callID !== callId || CallKitClient.callState !== CallState.CALL_ALERTING) {
        return true;
      }
      this.reportedCallId = callId;
      const result = await voipCall.reportIncomingCall(attributes);
      ChatLog.d(`CallKit system incoming report: callId=${callId}, result=${result}`);
      if (result === voipCall.ErrorReason.ERROR_NONE) {
        if (CallKitClient.callID !== callId) {
          voipCall.reportCallStateChange(callId, voipCall.VoipCallState.VOIP_CALL_STATE_DISCONNECTED);
        }
        return true;
      }
      if (this.reportedCallId === callId) {
        this.reportedCallId = null;
      }
      ChatLog.e(`CallKit report incoming call failed: ${result}`);
    } catch (error) {
      ChatLog.e(`CallKit report incoming call error: ${JSON.stringify(error)}`);
    }
    return false;
  }

  reportCallAnswered(): void {
    const callId = this.reportedCallId;
    if (!callId || callId !== CallKitClient.callID) {
      return;
    }
    const callType = CallKitClient.callType === CallType.SINGLE_VOICE_CALL ?
      voipCall.VoipCallType.VOIP_CALL_VOICE : voipCall.VoipCallType.VOIP_CALL_VIDEO;
    voipCall.reportCallStateChange(callId, voipCall.VoipCallState.VOIP_CALL_STATE_ACTIVE, callType)
      .catch((error: Object) => {
        ChatLog.e(`CallKit report active call error: ${JSON.stringify(error)}`);
      });
  }

  reportAudioEvent(muted: boolean): void;
  reportAudioEvent(muted: boolean, speakerOn: boolean): void;
  reportAudioEvent(muted: boolean, speakerOn?: boolean): void {
    const callId = this.reportedCallId;
    if (!callId || callId !== CallKitClient.callID) {
      return;
    }
    let event: voipCall.CallAudioEvent;
    if (speakerOn === undefined) {
      event = muted ? voipCall.CallAudioEvent.AUDIO_EVENT_MUTED : voipCall.CallAudioEvent.AUDIO_EVENT_UNMUTED;
    } else {
      event = speakerOn ? voipCall.CallAudioEvent.AUDIO_EVENT_SPEAKER_ON :
        voipCall.CallAudioEvent.AUDIO_EVENT_SPEAKER_OFF;
    }
    voipCall.reportCallAudioEventChange(callId, event).catch((error: Object) => {
      ChatLog.e(`CallKit report audio event error: ${JSON.stringify(error)}`);
    });
  }

  exitCall(): void {
    const callId = this.reportedCallId;
    this.reportedCallId = null;
    if (!callId) {
      return;
    }
    voipCall.reportCallStateChange(callId, voipCall.VoipCallState.VOIP_CALL_STATE_DISCONNECTED)
      .catch((error: Object) => {
        ChatLog.e(`CallKit report disconnected call error: ${JSON.stringify(error)}`);
      });
  }

  suspendSystemCallUI(): void {
    const callId = this.reportedCallId;
    this.reportedCallId = null;
    if (!callId) {
      return;
    }
    ChatLog.d(`CallKit suspend system call UI: callId=${callId}`);
    voipCall.reportCallStateChange(callId, voipCall.VoipCallState.VOIP_CALL_STATE_DISCONNECTED)
      .catch((error: Object) => {
        ChatLog.e(`CallKit suspend system call UI error: ${JSON.stringify(error)}`);
      });
  }

  cleanUp(): void {
    this.exitCall();
    if (this.listening) {
      voipCall.off('voipCallUiEvent', this.uiEventCallback);
      this.listening = false;
    }
    this.defaultProfile = null;
    this.context = null;
  }

  private enabled(): boolean {
    return this.context !== null && CallKitClient.callKitConfig.enableSystemCallUI;
  }

  private async createAttributes(callId: string,
    state: voipCall.VoipCallState): Promise<voipCall.VoipCallAttribute> {
    const context = this.context;
    if (!context) {
      throw new Error('CallKit context is unavailable');
    }
    const user = await CallKitClient.cache.getUserInfoById(CallKitClient.fromUserId);
    const profile = await this.getDefaultProfile(context);
    return {
      callId: callId,
      voipCallType: CallKitClient.callType === CallType.SINGLE_VOICE_CALL ?
        voipCall.VoipCallType.VOIP_CALL_VOICE : voipCall.VoipCallType.VOIP_CALL_VIDEO,
      userName: user.getName(),
      userProfile: profile,
      abilityName: CallKitClient.callKitConfig.callAbilityName,
      voipCallState: state,
      showBannerForIncomingCall: true,
      isConferenceCall: CallKitClient.callType === CallType.GROUP_CALL,
      isVoiceAnswerSupported: false,
      isUserMuteRingToneAllowed: true
    };
  }

  private getDefaultProfile(context: Context): Promise<image.PixelMap> {
    if (!this.defaultProfile) {
      this.defaultProfile = this.createDefaultProfile(context);
    }
    return this.defaultProfile;
  }

  private async createDefaultProfile(context: Context): Promise<image.PixelMap> {
    const bytes = await context.resourceManager.getMediaContent($r('app.media.callkit_default_avatar').id);
    const source = image.createImageSource(bytes.buffer);
    try {
      return await source.createPixelMap({ desiredSize: { width: 112, height: 112 } });
    } finally {
      await source.release();
    }
  }
}
