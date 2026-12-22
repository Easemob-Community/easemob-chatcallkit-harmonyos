@ComponentV2
export struct CallTitleBar {
  @Param title: string = '';
  @Param subtitle: string = '';
  @Param avatar: string | null = null;
  @Param group: boolean = false;
  @Param showAdd: boolean = false;
  @Event onFloat: () => void = () => {
  };
  @Event onAdd: () => void = () => {
  };

  build() {
    Row() {
      Image($r('app.media.callkit_float'))
        .width(24)
        .height(24)
        .padding(4)
        .borderRadius(8)
        .margin({ left: 8 })
        .onClick(this.onFloat)
      Image(this.avatar ? this.avatar : this.group ? $r('app.media.callkit_default_group_avatar') :
        $r('app.media.callkit_default_avatar'))
        .width(42)
        .height(42)
        .borderRadius(8)
        .objectFit(ImageFit.Cover)
        .margin({ left: 10 })
      Column({ space: 2 }) {
        Text(this.title)
          .fontSize(17)
          .fontWeight(FontWeight.Medium)
          .fontColor('#F9FAFA')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.subtitle)
          .fontSize(13)
          .fontColor('#C8CDD0')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .margin({ left: 10, right: 8 })

      if (this.showAdd) {
        Image($r('app.media.callkit_invite'))
          .width(26)
          .height(26)
          .margin({ right: 12 })
          .onClick(this.onAdd)
      }
    }
    .width('94%')
    .height(58)
    .margin({ top: 12 })
    .borderRadius(14)
    .backgroundColor('#59000000')
  }
}
