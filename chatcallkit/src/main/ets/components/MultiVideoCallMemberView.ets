import { CallKitClient } from '../CallKitClient';
import { CallKitUserInfo } from '../bean/CallKitUserInfo';
import { NetworkQuality } from '../bean/NetworkQuality';
import { VideoSurface } from './VideoSurface';

@ComponentV2
export struct MultiVideoCallMemberView {
  @Param user: CallKitUserInfo = new CallKitUserInfo('');

  private networkIcon(): Resource {
    switch (this.user.networkQuality) {
      case NetworkQuality.GOOD:
        return $r('app.media.callkit_network_good');
      case NetworkQuality.POOR:
        return $r('app.media.callkit_network_poor');
      case NetworkQuality.WORSE:
        return $r('app.media.callkit_network_worse');
      case NetworkQuality.NONE:
        return $r('app.media.callkit_network_none');
      default:
        return $r('app.media.callkit_network_good');
    }
  }

  build() {
    Stack() {
      VideoSurface({
        componentId: `member_${this.user.userId}`, uid: this.user.uid < 0 ? 0 : this.user.uid,
        isLocal: this.user.userId === CallKitClient.getCurrentUserID(), muted: !this.user.isVideoEnabled,
        avatar: this.user.avatar
      })
      if (!this.user.connected) {
        Stack() {
          Image($r('app.media.callkit_connecting'))
            .width('50%')
            .aspectRatio(1)
        }
        .width('100%')
        .height('100%')
        .backgroundColor('#50000000')
      }
      Column() {
        Image(this.networkIcon())
          .width(16)
          .height(16)
          .padding(2)
          .backgroundColor('#80000000')
          .borderRadius(6)
          .margin(4)
          .alignSelf(ItemAlign.End)
        Blank()
          .layoutWeight(1)
        Row({ space: 2 }) {
          Text(this.user.getName())
            .fontSize(10)
            .fontColor('#F9FAFA')
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
          if (!this.user.isMicEnabled) {
            Image($r('app.media.callkit_mic_off_small')).width(12).height(12)
          }
          if (this.user.isSpeaking) {
            Image($r('app.media.callkit_speaker_wave')).width(12).height(12)
          }
        }
        .constraintSize({ maxWidth: '90%' })
        .height(16)
        .padding({ left: 2, right: 2 })
        .backgroundColor('#80000000')
        .borderRadius(6)
        .margin({ left: 6, bottom: 6 })
        .alignSelf(ItemAlign.Start)
      }
      .width('100%')
      .height('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#2F3437')
    .borderRadius(12)
    .clip(true)
  }
}
