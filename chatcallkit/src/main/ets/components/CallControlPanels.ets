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

  @Builder
  controlButton(icon: Resource, label: ResourceStr, active: boolean, onAction: () => void) {
    Column() {
      CallControlButton({ icon: icon, label: label, active: active, onClickAction: onAction })
    }
    .layoutWeight(1)
  }

  build() {
    Column() {
      Row() {
        this.controlButton(this.frontCamera ? $r('app.media.callkit_camera_front') : $r('app.media.callkit_camera_back'),
          $r('app.string.callkit_flip'), false, this.onFlip)
        this.controlButton(this.localMicMute ? $r('app.media.callkit_mic_off') : $r('app.media.callkit_mic_on'),
          this.localMicMute ? $r('app.string.callkit_mike_off') : $r('app.string.callkit_mike_on'),
          !this.localMicMute, this.onMic)
        this.controlButton(this.speakerOn ? $r('app.media.callkit_speaker_on') : $r('app.media.callkit_speaker_off'),
          this.speakerOn ? $r('app.string.callkit_speaker_on') : $r('app.string.callkit_speaker_off'),
          this.speakerOn, this.onSpeaker)
        this.controlButton(this.localVideoMute ? $r('app.media.callkit_video_camera_off') : $r('app.media.callkit_video_camera_on'),
          this.localVideoMute ? $r('app.string.callkit_camera_off') : $r('app.string.callkit_camera_on'),
          !this.localVideoMute, this.onCamera)
        if (!this.incoming) {
          this.controlButton($r('app.media.callkit_end'), $r('app.string.callkit_end'), false, this.onEnd)
        }
      }
      .width('100%')
      .margin({ top: 20 })

      if (this.incoming) {
        Row() {
          CallControlButton({
            icon: $r('app.media.callkit_decline'), label: $r('app.string.callkit_decline'), largeIcon: true,
            onClickAction: this.onEnd
          })
          CallControlButton({
            icon: $r('app.media.callkit_accept_video_camera'), label: $r('app.string.callkit_accept'), largeIcon: true,
            onClickAction: this.onAccept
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

  @Builder
  voiceControlButton(icon: Resource, label: ResourceStr, active: boolean, largeIcon: boolean, onAction: () => void) {
    Column() {
      CallControlButton({ icon: icon, label: label, active: active, largeIcon: largeIcon, onClickAction: onAction })
    }
    .layoutWeight(1)
  }

  build() {
    if (this.incoming) {
      Row() {
        CallControlButton({
          icon: $r('app.media.callkit_decline'), label: $r('app.string.callkit_decline'), largeIcon: true,
          onClickAction: this.onEnd
        })
        CallControlButton({
          icon: $r('app.media.callkit_accept_tel'), label: $r('app.string.callkit_accept'), largeIcon: true,
          onClickAction: this.onAccept
        })
      }
      .width('70%')
      .justifyContent(FlexAlign.SpaceBetween)
      .margin({ top: 50, bottom: 50 })
    } else {
      Row() {
        this.voiceControlButton(this.localMicMute ? $r('app.media.callkit_mic_off') : $r('app.media.callkit_mic_on'),
          this.localMicMute ? $r('app.string.callkit_mike_off') : $r('app.string.callkit_mike_on'),
          !this.localMicMute, false, this.onMic)
        this.voiceControlButton($r('app.media.callkit_decline'), $r('app.string.callkit_decline'), false, true, this.onEnd)
        this.voiceControlButton(this.speakerOn ? $r('app.media.callkit_speaker_on') : $r('app.media.callkit_speaker_off'),
          this.speakerOn ? $r('app.string.callkit_speaker_on') : $r('app.string.callkit_speaker_off'),
          this.speakerOn, false, this.onSpeaker)
      }
      .width('100%')
      .margin({ top: 50, bottom: 50 })
    }
  }
}
