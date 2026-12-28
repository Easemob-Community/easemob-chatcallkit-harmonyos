import { CallKitClient } from '../CallKitClient';
import { CallKitUserInfo } from '../bean/CallKitUserInfo';
import { CallState } from '../bean/CallState';
import { CallType } from '../bean/CallType';
import { CallTitleBar } from '../components/CallTitleBar';
import { VideoCallControls, VoiceCallControls } from '../components/CallControlPanels';
import { VideoSurface } from '../components/VideoSurface';
import { CallKitEvents, CallKitStateListener } from '../utils/CallKitEvents';
import { CallKitUtils } from '../utils/CallKitUtils';
import { CallKitWindow } from '../utils/CallKitWindow';
import { CallPiPXComponentController } from '../manager/PiPCallWindow';

@ComponentV2
export struct SingleCallPage {
  pathStack: NavPathStack = new NavPathStack();
  @Local callState: CallState = CallKitClient.callState;
  @Local callType: CallType = CallKitClient.callType;
  @Local remoteUser: CallKitUserInfo = new CallKitUserInfo(CallKitClient.fromUserId);
  @Local localVideoMute: boolean = false;
  @Local localMicMute: boolean = false;
  @Local remoteVideoMute: boolean = true;
  @Local speakerOn: boolean = true;
  @Local frontCamera: boolean = true;
  @Local localBig: boolean = true;
  @Local connectedTime: number = 0;
  @Local screenClean: boolean = false;
  private appeared = false;
  private xCompController: CallPiPXComponentController = new CallPiPXComponentController();
  private stateListener: CallKitStateListener = (): void => this.refreshState();

  aboutToAppear(): void {
    this.appeared = true;
    CallKitEvents.subscribe(this.stateListener);
    CallKitClient.rtcManager.initializeEngine();
    CallKitWindow.updateForCall(getContext(this));
    this.xCompController.setSurfaceCreatedListener((surfaceId: string) => {
      this.rebindBigViewVideo();
    });
    CallKitClient.piPCallWindow.setNavigationId('callkit_navigation');
    this.refreshState();
    CallKitClient.cache.getUserInfoById(CallKitClient.fromUserId).then((user) => {
      this.remoteUser = user;
    });
  }

  aboutToDisappear(): void {
    this.appeared = false;
    CallKitEvents.unsubscribe(this.stateListener);
    CallKitWindow.reset(getContext(this));
  }

  private refreshState(): void {
    this.callState = CallKitClient.callState;
    this.callType = CallKitClient.callType;
    this.localVideoMute = CallKitClient.rtcManager.localVideoMute;
    this.localMicMute = CallKitClient.rtcManager.localMicMute;
    this.remoteVideoMute = CallKitClient.rtcManager.remoteVideoMute;
    this.speakerOn = CallKitClient.rtcManager.isSpeakerOn;
    this.frontCamera = CallKitClient.rtcManager.isFrontCamera;
    this.localBig = CallKitClient.rtcManager.isLocalShowInBigView;
    this.connectedTime = CallKitClient.rtcManager.connectedTime;
    if (this.appeared && this.callState === CallState.CALL_IDLE) {
      this.pathStack.pop();
    }
  }

  private subtitle(): string {
    if (this.callState === CallState.CALL_ANSWERED) {
      return CallKitUtils.timeFormat(this.connectedTime);
    }
    if (this.callState === CallState.CALL_OUTGOING) {
      return '等待对方接受邀请…';
    }
    return this.callType === CallType.SINGLE_VIDEO_CALL ? '邀请您进行视频通话' : '邀请您进行语音通话';
  }

  private endCall(): void {
    if (this.callState === CallState.CALL_ALERTING) {
      CallKitClient.signalingManager.refuseCall();
    } else if (this.callState === CallState.CALL_OUTGOING) {
      CallKitClient.signalingManager.cancelCall(this.callType);
    } else {
      CallKitClient.signalingManager.endCall(this.callType);
    }
  }

  private showFloat(): void {
    if (this.callType === CallType.SINGLE_VIDEO_CALL && this.callState !== CallState.CALL_ALERTING) {
      this.showPiP();
    } else {
      CallKitClient.floatWindow.showFloatWindow().then((shown: boolean) => {
        if (shown) {
          this.pathStack.pop();
        }
      });
    }
  }

  private rebindBigViewVideo(): void {
    const uid = this.localBig ? CallKitClient.rtcManager.localUid : CallKitClient.rtcManager.remoteUid;
    if (this.localBig) {
      CallKitClient.rtcManager.setupLocalVideo('single_big', uid);
    } else {
      CallKitClient.rtcManager.setupRemoteVideo('single_big', uid);
    }
  }

  private async showPiP(): Promise<void> {
    if (this.remoteVideoMute !== this.localBig) {
      CallKitClient.rtcManager.switchVideoLayout();
    }
    CallKitClient.piPCallWindow.bindXComponentController(this.xCompController);
    CallKitClient.piPCallWindow.setVideoRebind(() => this.rebindBigViewVideo());
    if (await CallKitClient.piPCallWindow.showVideoPiP()) {
      CallKitClient.voipCallManager.suspendSystemCallUI();
      CallKitClient.piPCallWindow.moveAbilityToBackground();
    } else {
      CallKitClient.floatWindow.showFloatWindow().then((shown: boolean) => {
        if (shown) {
          this.pathStack.pop();
        }
      });
    }
  }

  private toggleScreenClean(): void {
    if (this.callState === CallState.CALL_ANSWERED) {
      this.screenClean = !this.screenClean;
    }
  }

  build() {
    NavDestination() {
      Stack() {
        if (this.callType === CallType.SINGLE_VIDEO_CALL) {
          VideoSurface({
            componentId: 'single_big', uid: this.localBig ? CallKitClient.rtcManager.localUid : CallKitClient.rtcManager.remoteUid,
            isLocal: this.localBig, muted: this.localBig ? this.localVideoMute : this.remoteVideoMute,
            avatar: this.localBig ? null : this.remoteUser.avatar, controller: this.xCompController
          })
        }

        Column() {
          if (!this.screenClean) {
            CallTitleBar({
              title: this.remoteUser.getName(), subtitle: this.subtitle(), avatar: this.remoteUser.avatar,
              onFloat: (): void => this.showFloat()
            })
          }

          Stack({ alignContent: Alignment.TopEnd }) {
            if (this.callType === CallType.SINGLE_VIDEO_CALL && this.callState === CallState.CALL_ANSWERED) {
              Stack() {
                VideoSurface({
                  componentId: 'single_small', uid: this.localBig ? CallKitClient.rtcManager.remoteUid : CallKitClient.rtcManager.localUid,
                  isLocal: !this.localBig, muted: this.localBig ? this.remoteVideoMute : this.localVideoMute,
                  avatar: this.localBig ? this.remoteUser.avatar : null
                })
              }
              .width(108)
              .height(192)
              .borderRadius(12)
              .clip(true)
              .margin({ top: 8, right: 12 })
              .onClick(() => CallKitClient.rtcManager.switchVideoLayout())
            }
          }
          .layoutWeight(1)
          .width('100%')

          if (!this.screenClean) {
            if (this.callType === CallType.SINGLE_VIDEO_CALL) {
              VideoCallControls({
                incoming: this.callState === CallState.CALL_ALERTING,
                localVideoMute: this.localVideoMute, localMicMute: this.localMicMute,
                speakerOn: this.speakerOn, frontCamera: this.frontCamera,
                onFlip: (): void => CallKitClient.rtcManager.switchCamera(),
                onMic: (): void => CallKitClient.rtcManager.changeMicStatus(),
                onSpeaker: (): void => CallKitClient.rtcManager.setEnableSpeakerphone(!this.speakerOn),
                onCamera: (): void => CallKitClient.rtcManager.changeCameraStatus(),
                onEnd: (): void => this.endCall(),
                onAccept: (): void => CallKitClient.signalingManager.answerCall()
              })
            } else {
              VoiceCallControls({
                incoming: this.callState === CallState.CALL_ALERTING,
                localMicMute: this.localMicMute, speakerOn: this.speakerOn,
                onMic: (): void => CallKitClient.rtcManager.changeMicStatus(),
                onSpeaker: (): void => CallKitClient.rtcManager.setEnableSpeakerphone(!this.speakerOn),
                onEnd: (): void => this.endCall(),
                onAccept: (): void => CallKitClient.signalingManager.answerCall()
              })
            }
          }
        }
        .width('100%')
        .height('100%')
      }
      .width('100%')
      .height('100%')
      .onClick(() => this.toggleScreenClean())
    }
    .hideTitleBar(true)
    .onBackPressed((): boolean => {
      if (this.callState === CallState.CALL_ALERTING) {
        return false;
      }
      this.showFloat();
      return true;
    })
    .backgroundColor(this.callType === CallType.SINGLE_VIDEO_CALL ? '#000000' : '#F9FAFA')
    .backgroundImage(this.callType === CallType.SINGLE_VIDEO_CALL ? $r('app.media.callkit_transparent') :
      $r('app.media.callkit_view_background'))
    .backgroundImageSize(ImageSize.Cover)
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
    .onReady((context: NavDestinationContext) => {
      this.pathStack = context.pathStack;
    })
  }
}

@Builder
export function SingleCallPageBuilder() {
  SingleCallPage()
}
