import { window } from '@kit.ArkUI';

@ComponentV2
export struct CallTitleBar {
  @Param title: string = '';
  @Param subtitle: string = '';
  @Param avatar: string | null = null;
  @Param group: boolean = false;
  @Param showAdd: boolean = false;
  @Local statusBarHeight: number = 44;
  @Event onFloat: () => void = () => {
  };
  @Event onAdd: () => void = () => {
  };

  aboutToAppear(): void {
    window.getLastWindow(getContext(this)).then((currentWindow) => {
      this.statusBarHeight = px2vp(currentWindow.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM).topRect.height);
    });
  }

  build() {
    Column() {
      Row() {
        Row() {
          Image($r('app.media.callkit_float'))
            .width(34)
            .height(34)
            .objectFit(ImageFit.Contain)
        }
        .width(48)
        .height(48)
        .justifyContent(FlexAlign.Center)
        .onClick(this.onFloat)

        Image(this.avatar ? this.avatar : this.group ? $r('app.media.callkit_default_group_avatar') :
          $r('app.media.callkit_default_avatar'))
          .width(40)
          .height(40)
          .borderRadius(8)
          .objectFit(ImageFit.Cover)
          .margin({ left: 8 })
        Column({ space: 2 }) {
          Text(this.title)
            .fontSize(17)
            .fontWeight(FontWeight.Medium)
            .fontColor('#F9FAFA')
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(this.subtitle)
            .fontSize(13)
            .fontColor('#D8DDE0')
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        .margin({ left: 10, right: 8 })

        if (this.showAdd) {
          Image($r('app.media.callkit_invite'))
            .width(28)
            .height(28)
            .margin({ right: 16 })
            .onClick(this.onAdd)
        }
      }
      .width('100%')
      .height(48)
      .padding({ left: 14, right: 4 })
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .height(this.statusBarHeight + 48)
    .padding({ top: this.statusBarHeight })
    .backgroundColor('#80000000')
  }
}
