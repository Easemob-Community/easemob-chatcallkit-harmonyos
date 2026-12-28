import { display } from '@kit.ArkUI';
import { CallKitClient } from '../CallKitClient';
import { CallKitUserInfo } from '../bean/CallKitUserInfo';
import { CallState } from '../bean/CallState';
import { CallType } from '../bean/CallType';
import { GripPosition } from '../manager/CallKitPostureManager';
import { CallKitEvents, CallKitStateListener } from '../utils/CallKitEvents';
import { CallKitUtils } from '../utils/CallKitUtils';
import { VideoSurface } from './VideoSurface';


@ComponentV2
export struct FloatWindowContent {
  @Local x: number = 260;
  @Local y: number = 200;
  @Local callState: CallState = CallKitClient.callState;
  @Local connectedTime: number = 0;
  @Local localVideoMute: boolean = false;
  @Local remoteVideoMute: boolean = true;
  @Local remoteUid: number = CallKitClient.rtcManager.remoteUid;
  @Local remoteUser: CallKitUserInfo = new CallKitUserInfo(CallKitClient.fromUserId);
  private startX = 0;
  private startY = 0;
  private dragging = false;
  private listener: CallKitStateListener = (): void => this.refresh();

  aboutToAppear(): void {
    CallKitEvents.subscribe(this.listener);
    this.refresh();
    CallKitClient.cache.getUserInfoById(CallKitClient.fromUserId).then((user) => {
      this.remoteUser = user;
    });
  }

  aboutToDisappear(): void {
    CallKitEvents.unsubscribe(this.listener);
  }

  private refresh(): void {
    this.callState = CallKitClient.callState;
    this.connectedTime = CallKitClient.rtcManager.connectedTime;
    this.localVideoMute = CallKitClient.rtcManager.localVideoMute;
    this.remoteVideoMute = CallKitClient.rtcManager.remoteVideoMute;
    this.remoteUid = CallKitClient.rtcManager.remoteUid;
    if (this.callState === CallState.CALL_IDLE) {
      CallKitClient.floatWindow.hideFloatWindow();
    }
  }

  private floatWidth(): number {
    return CallKitClient.callType === CallType.SINGLE_VIDEO_CALL ? 108 : 69;
  }

  private floatHeight(): number {
    return CallKitClient.callType === CallType.SINGLE_VIDEO_CALL ? 192 : 64;
  }

  private returnToCall(): void {
    if (this.dragging) {
      return;
    }
    CallKitClient.rtcManager.enableForegroundMode();
    CallKitClient.floatWindow.returnToCall();
  }

  private duration(): string {
    if (this.callState === CallState.CALL_ANSWERED) {
      return CallKitUtils.timeFormat(this.connectedTime);
    }
    return this.callState === CallState.CALL_ALERTING ? '待接听' : '呼叫中';
  }

  build() {
    Stack() {
      if (CallKitClient.callType === CallType.SINGLE_VIDEO_CALL) {
        if (this.callState === CallState.CALL_ANSWERED) {
          VideoSurface({
            componentId: 'float_big', uid: this.remoteUid, isLocal: false,
            muted: this.remoteVideoMute, avatar: this.remoteUser.avatar
          })
        } else if (this.callState === CallState.CALL_OUTGOING || this.callState === CallState.CALL_ALERTING) {
          VideoSurface({
            componentId: 'float_big', uid: CallKitClient.rtcManager.localUid, isLocal: true,
            muted: this.localVideoMute
          })
        } else {
          Image($r('app.media.callkit_video_default'))
            .width('100%')
            .height('100%')
            .objectFit(ImageFit.Cover)
        }
      } else {
        Column() {
          Image($r('app.media.callkit_phone_pick')).width(28).height(28).margin({ top: 8 })
          Text(this.duration()).fontSize(12).fontColor('#00FF95')
        }
      }
    }
    .width(this.floatWidth())
    .height(this.floatHeight())
    .backgroundColor(CallKitClient.callType === CallType.SINGLE_VIDEO_CALL ? Color.Transparent : '#CC2F3437')
    .borderRadius(CallKitClient.callType === CallType.SINGLE_VIDEO_CALL ? 12 : 8)
    .clip(true)
    .position({ x: CallKitClient.floatWindow.isGlobalWindow() ? 0 : this.x, y: CallKitClient.floatWindow.isGlobalWindow() ? 0 : this.y })
    .onClick(() => this.returnToCall())
    .gesture(PanGesture()
      .onActionStart((event: GestureEvent) => {
        this.startX = this.x;
        this.startY = this.y;
        this.dragging = false;
      })
      .onActionUpdate((event: GestureEvent) => {
        if (Math.abs(event.offsetX) > 10 || Math.abs(event.offsetY) > 10) {
          this.dragging = true;
        }
        if (this.dragging) {
          const width = this.getUIContext().px2vp(display.getDefaultDisplaySync().width);
          const height = this.getUIContext().px2vp(display.getDefaultDisplaySync().height);
          this.x = Math.max(0, Math.min(width - this.floatWidth(), this.startX + event.offsetX));
          this.y = Math.max(0, Math.min(height - this.floatHeight(), this.startY + event.offsetY));
          if (CallKitClient.floatWindow.isGlobalWindow()) {
            CallKitClient.floatWindow.moveTo(this.x, this.y);
          }
        }
      })
      .onActionEnd(() => {
        if (this.dragging) {
          const width = this.getUIContext().px2vp(display.getDefaultDisplaySync().width);
          this.x = this.x + this.floatWidth() / 2 < width / 2 ? 12 : width - this.floatWidth() - 12;
          if (CallKitClient.floatWindow.isGlobalWindow()) {
            CallKitClient.floatWindow.moveTo(this.x, this.y);
          }
          setTimeout(() => this.dragging = false, 100);
        }
      }))
  }
}

@Builder
export function FloatWindowBuilder() {
  FloatWindowContent()
}

@ComponentV2
struct IncomingCallTopContent {
  @Local remoteUser: CallKitUserInfo = new CallKitUserInfo(CallKitClient.fromUserId);
  @Local buttonsLeft: boolean = false;
  private startY = 0;
  private dragging = false;
  private listener: CallKitStateListener = (): void => this.refresh();

  aboutToAppear(): void {
    CallKitEvents.subscribe(this.listener);
    this.refresh();
    CallKitClient.cache.getUserInfoById(CallKitClient.fromUserId).then((user) => {
      this.remoteUser = user;
    });
  }

  aboutToDisappear(): void {
    CallKitEvents.unsubscribe(this.listener);
  }

  private refresh(): void {
    this.buttonsLeft = CallKitClient.postureManager.posture === GripPosition.LEFT;
  }

  private description(): string {
    if (CallKitClient.callType === CallType.SINGLE_VIDEO_CALL) {
      return '邀请您进行视频通话';
    }
    return CallKitClient.callType === CallType.SINGLE_VOICE_CALL ? '邀请您进行语音通话' : '邀请您进行群通话';
  }

  private openCall(): void {
    if (this.dragging) {
      return;
    }
    CallKitClient.incomingCallTopWindow.hideIncomingCallTopWindow();
    CallKitClient.startCallActivity();
  }

  build() {
    Row() {
      if (this.buttonsLeft) {
        Image($r('app.media.callkit_accept_tel'))
          .width(36)
          .height(36)
          .margin({ left: 16, right: 8 })
          .onClick(() => {
            CallKitClient.signalingManager.answerCall();
            CallKitClient.incomingCallTopWindow.hideIncomingCallTopWindow();
            CallKitClient.startCallActivity();
          })
        Image($r('app.media.callkit_decline'))
          .width(36)
          .height(36)
          .margin({ right: 8 })
          .onClick(() => {
            CallKitClient.signalingManager.refuseCall();
            CallKitClient.incomingCallTopWindow.hideIncomingCallTopWindow();
          })
      }
      Image(this.remoteUser.avatar ? this.remoteUser.avatar : $r('app.media.callkit_default_avatar'))
        .width(40)
        .height(40)
        .borderRadius(4)
        .objectFit(ImageFit.Cover)
        .margin({ left: this.buttonsLeft ? 8 : 16 })
      Column({ space: 2 }) {
        Text(this.remoteUser.getName())
          .fontSize(16)
          .fontColor('#F9FAFA')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.description())
          .fontSize(14)
          .fontColor('#75828A')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .margin({ left: 8, right: 8 })

      if (!this.buttonsLeft) {
        Image($r('app.media.callkit_decline'))
          .width(36)
          .height(36)
          .margin({ right: 16 })
          .onClick(() => {
            CallKitClient.signalingManager.refuseCall();
            CallKitClient.incomingCallTopWindow.hideIncomingCallTopWindow();
          })
        Image($r('app.media.callkit_accept_tel'))
          .width(36)
          .height(36)
          .margin({ right: 20 })
          .onClick(() => {
            CallKitClient.signalingManager.answerCall();
            CallKitClient.incomingCallTopWindow.hideIncomingCallTopWindow();
            CallKitClient.startCallActivity();
          })
      }
    }
    .width('92%')
    .height(72)
    .backgroundColor('#F22F3437')
    .borderRadius(12)
    .position({ x: '4%', y: 52 })
    .onClick(() => this.openCall())
    .gesture(PanGesture()
      .onActionStart(() => {
        this.dragging = false;
      })
      .onActionUpdate((event: GestureEvent) => {
        if (Math.abs(event.offsetY) > 30 || Math.abs(event.offsetX) > 30) {
          this.dragging = true;
        }
        if (event.offsetY < -60) {
          CallKitClient.incomingCallTopWindow.hideIncomingCallTopWindow();
          CallKitClient.floatWindow.showFloatWindow();
        }
      })
      .onActionEnd(() => {
        setTimeout(() => this.dragging = false, 100);
      }))
  }
}

@Builder
export function IncomingCallTopBuilder() {
  IncomingCallTopContent()
}
