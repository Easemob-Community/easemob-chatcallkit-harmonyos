@ComponentV2
export struct CallControlButton {
  @Param icon: Resource = $r('app.media.callkit_end');
  @Param label: ResourceStr = '';
  @Param active: boolean = false;
  @Param largeIcon: boolean = false;
  @Event onClickAction: () => void = () => {
  };

  build() {
    Column({ space: 6 }) {
      Image(this.icon)
        .width(this.largeIcon ? 60 : 50)
        .height(this.largeIcon ? 60 : 50)
        .padding(this.largeIcon ? 0 : 9)
        .objectFit(ImageFit.Contain)
        .borderRadius(this.largeIcon ? 30 : 25)
        .backgroundColor(this.largeIcon ? Color.Transparent : this.active ? '#E6FFFFFF' : '#59000000')
        .backdropBlur(this.largeIcon ? 0 : 18)
        .shadow(this.largeIcon ? {
          radius: 10, color: '#40000000', offsetX: 0, offsetY: 2
        } : { radius: 0, color: Color.Transparent, offsetX: 0, offsetY: 0 })
      Text(this.label)
        .fontSize(11)
        .fontColor('#F9FAFA')
        .textAlign(TextAlign.Center)
        .lineHeight(15)
        .maxLines(1)
        .textShadow({ radius: 3, color: '#4D000000', offsetX: 0, offsetY: 1 })
    }
    .width(this.largeIcon ? 60 : 62)
    .justifyContent(FlexAlign.Center)
    .onClick(() => this.onClickAction())
    .stateStyles({
      pressed: {
        .opacity(0.7)
        .scale({ x: 0.9, y: 0.9 })
      },
      normal: {
        .opacity(1)
        .scale({ x: 1, y: 1 })
      }
    })
    .animation({ duration: 120, curve: Curve.EaseOut })
  }
}
