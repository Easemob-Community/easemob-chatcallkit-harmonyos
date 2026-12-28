
import { CallKitClient } from '../CallKitClient';


@ComponentV2
export struct VideoSurface {
  @Param componentId: string = '';
  @Param uid: number = 0;
  @Param isLocal: boolean = false;
  @Param muted: boolean = false;
  @Param avatar: string | null = null;
  @Param controller: XComponentController | null = null;

  @Monitor('uid', 'isLocal', 'muted')
  onVideoChanged(monitor: IMonitor): void {
    this.setupVideo();
  }

  private setupVideo(): void {
    if (this.muted || this.componentId.length === 0) {
      return;
    }
    if (this.isLocal) {
      CallKitClient.rtcManager.setupLocalVideo(this.componentId, this.uid);
    } else {
      CallKitClient.rtcManager.setupRemoteVideo(this.componentId, this.uid);
    }
  }

  build() {
    Stack() {
      if (this.muted) {
        Image(this.avatar ? this.avatar : $r('app.media.callkit_video_default'))
          .width('100%')
          .height('100%')
          .objectFit(ImageFit.Cover)
      } else {
        XComponent({
          id: this.componentId,
          type: 'surface',
          libraryname: 'agora_rtc_sdk',
          controller: this.controller ?? undefined
        })
          .width('100%')
          .height('100%')
          .onLoad(() => this.setupVideo())
      }

    }
    .width('100%')
    .height('100%')
  }
}
