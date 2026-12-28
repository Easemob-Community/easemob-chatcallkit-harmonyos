import { CallControlButton } from './CallControlButton';

@ComponentV2
export struct VideoCallControls {
  @Param incoming: boolean = false;
  @Param localVideoMute: boolean = false;
  @Param localMicMute: boolean = false;
  @Param speakerOn: boolean = true;
  @Param frontCamera: boolean = true;
  @Event onFlip: () => void = () => {
  };
  @Event onMic: () => void = () => {
  };
  @Event onSpeaker: () => void = () => {
  };
  @Event onCamera: () => void = () => {
  };
  @Event onEnd: () => void = () => {
  };
  @Event onAccept: () => void = () => {
  };

  build() {
    Column() {
      Row({ space: 8 }) {
        CallControlButton({
          icon: this.frontCamera ? $r('app.media.callkit_camera_back') : $r('app.media.callkit_camera_front'),
          label: $r('app.string.callkit_flip'),
          active: this.frontCamera,
          onClickAction: (): void => this.onFlip()
        })
        CallControlButton({
          icon: this.localMicMute ? $r('app.media.callkit_mic_off') : $r('app.media.callkit_mic_on'),
          label: this.localMicMute ? $r('app.string.callkit_mike_off') : $r('app.string.callkit_mike_on'),
          active: !this.localMicMute,
          onClickAction: (): void => this.onMic()
        })
        CallControlButton({
          icon: this.speakerOn ? $r('app.media.callkit_speaker_on') : $r('app.media.callkit_speaker_off'),
          label: this.speakerOn ? $r('app.string.callkit_speaker_on') : $r('app.string.callkit_speaker_off'),
          active: this.speakerOn,
          onClickAction: (): void => this.onSpeaker()
        })
        CallControlButton({
          icon: this.localVideoMute ? $r('app.media.callkit_video_camera_off') : $r('app.media.callkit_video_camera_on'),
          label: this.localVideoMute ? $r('app.string.callkit_camera_off') : $r('app.string.callkit_camera_on'),
          active: !this.localVideoMute,
          onClickAction: (): void => this.onCamera()
        })
        if (!this.incoming) {
          CallControlButton({
            icon: $r('app.media.callkit_end'), label: $r('app.string.callkit_end'), largeIcon: true,
            onClickAction: (): void => this.onEnd()
          })
        }
      }
      .width('94%')
      .justifyContent(FlexAlign.SpaceEvenly)
      .margin({ top: 20 })

      if (this.incoming) {
        Row() {
          CallControlButton({
            icon: $r('app.media.callkit_decline'), label: $r('app.string.callkit_decline'), largeIcon: true,
            onClickAction: (): void => this.onEnd()
          })
          CallControlButton({
            icon: $r('app.media.callkit_accept_video_camera'), label: $r('app.string.callkit_accept'), largeIcon: true,
            onClickAction: (): void => this.onAccept()
          })
        }
        .width('70%')
        .justifyContent(FlexAlign.SpaceBetween)
        .margin({ top: 56, bottom: 50 })
      } else {
        Blank().height(54)
      }
    }
    .width('100%')
    .onClick(() => {
    })
  }
}

@ComponentV2
export struct VoiceCallControls {
  @Param incoming: boolean = false;
  @Param localMicMute: boolean = false;
  @Param speakerOn: boolean = true;
  @Event onMic: () => void = () => {
  };
  @Event onSpeaker: () => void = () => {
  };
  @Event onEnd: () => void = () => {
  };
  @Event onAccept: () => void = () => {
  };

  build() {
    Column() {
      if (this.incoming) {
        Row() {
          CallControlButton({
            icon: $r('app.media.callkit_decline'), label: $r('app.string.callkit_decline'), largeIcon: true,
            onClickAction: (): void => this.onEnd()
          })
          CallControlButton({
            icon: $r('app.media.callkit_accept_tel'), label: $r('app.string.callkit_accept'), largeIcon: true,
            onClickAction: (): void => this.onAccept()
          })
        }
        .width('70%')
        .justifyContent(FlexAlign.SpaceBetween)
        .margin({ top: 50, bottom: 50 })
      } else {
        Row({ space: 12 }) {
          CallControlButton({
            icon: this.localMicMute ? $r('app.media.callkit_mic_off') : $r('app.media.callkit_mic_on'),
            label: this.localMicMute ? $r('app.string.callkit_mike_off') : $r('app.string.callkit_mike_on'),
            active: !this.localMicMute,
            onClickAction: (): void => this.onMic()
          })
          CallControlButton({
            icon: $r('app.media.callkit_decline'), label: $r('app.string.callkit_decline'), largeIcon: true,
            onClickAction: (): void => this.onEnd()
          })
          CallControlButton({
            icon: this.speakerOn ? $r('app.media.callkit_speaker_on') : $r('app.media.callkit_speaker_off'),
            label: this.speakerOn ? $r('app.string.callkit_speaker_on') : $r('app.string.callkit_speaker_off'),
            active: this.speakerOn,
            onClickAction: (): void => this.onSpeaker()
          })
        }
        .width('88%')
        .justifyContent(FlexAlign.SpaceEvenly)
        .margin({ top: 50, bottom: 50 })
      }
    }
    .width('100%')
    .onClick(() => {
    })
  }
}
