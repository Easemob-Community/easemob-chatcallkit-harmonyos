import { LengthMetrics } from '@ohos.arkui.node';
import { CallKitClient } from '../CallKitClient';
import { CallKitGroupInfo } from '../bean/CallKitGroupInfo';
import { CallKitUserInfo } from '../bean/CallKitUserInfo';
import { CallState } from '../bean/CallState';
import { CallType } from '../bean/CallType';
import { CallTitleBar } from '../components/CallTitleBar';
import { VideoCallControls } from '../components/CallControlPanels';
import { MultiVideoCallMemberView } from '../components/MultiVideoCallMemberView';
import { VideoSurface } from '../components/VideoSurface';
import { CallKitEvents, CallKitStateListener } from '../utils/CallKitEvents';
import { CallKitUtils } from '../utils/CallKitUtils';
import { CallKitWindow } from '../utils/CallKitWindow';

@ComponentV2
export struct MultiCallPage {
  pathStack: NavPathStack = new NavPathStack();
  @Local callState: CallState = CallKitClient.callState;
  @Local participants: CallKitUserInfo[] = [];
  @Local groupInfo: CallKitGroupInfo = new CallKitGroupInfo(CallKitClient.groupId);
  @Local localVideoMute: boolean = true;
  @Local localMicMute: boolean = false;
  @Local speakerOn: boolean = true;
  @Local frontCamera: boolean = true;
  @Local connectedTime: number = 0;
  @Local focusedUserId: string = '';
  @Local gridAreaWidth: number = 320;
  private appeared = false;
  private stateListener: CallKitStateListener = (): void => this.refreshState();

  aboutToAppear(): void {
    this.appeared = true;
    CallKitEvents.subscribe(this.stateListener);
    CallKitClient.rtcManager.initializeEngine();
    CallKitWindow.updateForCall(getContext(this));
    this.refreshState();
    CallKitClient.cache.getGroupInfoById(CallKitClient.groupId).then((group) => {
      if (group) {
        this.groupInfo = group;
      }
    });
  }

  aboutToDisappear(): void {
    this.appeared = false;
    CallKitEvents.unsubscribe(this.stateListener);
    CallKitWindow.reset(getContext(this));
  }

  private refreshState(): void {
    this.callState = CallKitClient.callState;
    this.participants = CallKitClient.rtcManager.participants;
    this.localVideoMute = CallKitClient.rtcManager.localVideoMute;
    this.localMicMute = CallKitClient.rtcManager.localMicMute;
    this.speakerOn = CallKitClient.rtcManager.isSpeakerOn;
    this.frontCamera = CallKitClient.rtcManager.isFrontCamera;
    this.connectedTime = CallKitClient.rtcManager.connectedTime;
    if (this.focusedUserId && !this.participants.some((user) => user.userId === this.focusedUserId)) {
      this.focusedUserId = '';
    }
    if (this.appeared && this.callState === CallState.CALL_IDLE) {
      this.pathStack.pop();
    }
  }

  private subtitle(): string {
    if (this.callState === CallState.CALL_ALERTING) {
      return '邀请您进行群通话';
    }
    if (this.callState === CallState.CALL_OUTGOING) {
      return '等待对方接受邀请…';
    }
    return CallKitUtils.timeFormat(this.connectedTime);
  }

  private focusedUser(): CallKitUserInfo {
    return this.participants.find((user) => user.userId === this.focusedUserId) ?? new CallKitUserInfo('');
  }

  private gridCols(): number {
    const count = this.participants.length;
    if (count <= 1) {
      return 1;
    }
    if (count <= 6) {
      return 2;
    }
    if (count <= 12) {
      return 3;
    }
    return 4;
  }

  private memberSize(): number {
    const count = this.participants.length;
    if (count === 0 || this.gridAreaWidth <= 0) {
      return 0;
    }
    const cols = this.gridCols();
    return (this.gridAreaWidth - 16 - 8 * (cols - 1)) / cols;
  }

  private endCall(): void {
    if (this.callState === CallState.CALL_ALERTING) {
      CallKitClient.signalingManager.refuseCall();
    } else {
      CallKitClient.signalingManager.endCall(CallType.GROUP_CALL);
    }
  }

  private showFloat(): void {
    CallKitClient.floatWindow.showFloatWindow().then((shown: boolean) => {
      if (shown) {
        this.pathStack.pop();
      }
    });
  }

  @Builder
  memberItem(user: CallKitUserInfo) {
    MultiVideoCallMemberView({ user: user })
      .onClick(() => {
        this.focusedUserId = this.focusedUserId === user.userId ? '' : user.userId;
      })
  }

  build() {
    NavDestination() {
      Column() {
        CallTitleBar({
          title: this.groupInfo.getName(), subtitle: this.subtitle(), avatar: this.groupInfo.groupAvatar,
          group: true, showAdd: this.callState !== CallState.CALL_ALERTING,
          onFloat: (): void => this.showFloat(),
          onAdd: (): void => this.pathStack.pushPathByName('SelectGroupMembersPage', null)
        })
        Stack({ alignContent: Alignment.Center }) {
          if (this.callState === CallState.CALL_ALERTING) {
            VideoSurface({
              componentId: 'group_incoming_local', uid: CallKitClient.rtcManager.localUid,
              isLocal: true, muted: this.localVideoMute
            })
          } else if (this.focusedUserId.length > 0) {
            Column() {
              MultiVideoCallMemberView({ user: this.focusedUser() })
                .aspectRatio(1)
                .onClick(() => this.focusedUserId = '')
              List({ space: 8 }) {
                ForEach(this.participants.filter((user) => user.userId !== this.focusedUserId),
                  (user: CallKitUserInfo) => {
                    ListItem() {
                      this.memberItem(user)
                    }
                    .width(72)
                    .height(72)
                  }, (user: CallKitUserInfo) => user.userId)
              }
              .listDirection(Axis.Horizontal)
              .height(80)
              .margin({ top: 8 })
            }
            .width('100%')
            .justifyContent(FlexAlign.Center)
          } else {
            Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center,
              space: { main: LengthMetrics.vp(8), cross: LengthMetrics.vp(8) } }) {
              ForEach(this.participants, (user: CallKitUserInfo) => {
                MultiVideoCallMemberView({ user: user })
                  .width(this.memberSize())
                  .height(this.memberSize())
                  .onClick(() => {
                    this.focusedUserId = this.focusedUserId === user.userId ? '' : user.userId;
                  })
              }, (user: CallKitUserInfo) => user.userId)
            }
            .width('100%')
            .padding({ left: 8, right: 8 })
          }
        }
        .layoutWeight(1)
        .margin({ left: 8, top: 8, right: 8, bottom: 8 })
        .onAreaChange((oldValue: Area, newValue: Area) => {
          const width = newValue.width as number;
          if (width > 16) {
            this.gridAreaWidth = width;
          }
        })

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
      }
      .width('100%')
      .height('100%')
    }
    .hideTitleBar(true)
    .backgroundColor('#000000')
    .backgroundImage($r('app.media.callkit_view_background'))
    .backgroundImageSize(ImageSize.Cover)
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
    .onBackPressed(() => {
      if (this.focusedUserId.length > 0) {
        this.focusedUserId = '';
        return true;
      }
      if (this.callState === CallState.CALL_ALERTING) {
        return false;
      }
      this.showFloat();
      return true;
    })
    .onReady((context: NavDestinationContext) => {
      this.pathStack = context.pathStack;
    })
  }
}

@Builder
export function MultiCallPageBuilder() {
  MultiCallPage()
}
