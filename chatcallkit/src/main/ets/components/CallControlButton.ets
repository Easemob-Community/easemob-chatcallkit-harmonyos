@ComponentV2
export struct CallControlButton {
  @Param icon: Resource = $r('app.media.callkit_end');
  @Param label: ResourceStr = '';
  @Param active: boolean = false;
  @Param largeIcon: boolean = false;
  @Event onClickAction: () => void = () => {
  };

  build() {
    Column({ space: 5 }) {
      Image(this.icon)
        .width(64)
        .height(64)
        .padding(6)
        .borderRadius(32)
        .backgroundColor(this.active ? '#F9FAFA' : '#50000000')
        .onClick(this.onClickAction)
      Text(this.label)
        .fontSize(this.largeIcon ? 14 : 12)
        .fontColor('#F9FAFA')
        .textAlign(TextAlign.Center)
        .maxLines(2)
    }
    .width(64)
    .justifyContent(FlexAlign.Center)
  }
}
