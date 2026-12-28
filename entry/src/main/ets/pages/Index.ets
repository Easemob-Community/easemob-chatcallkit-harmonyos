import { ChatClient, ChatError } from '@easemob/chatsdk';
import { CallKitClient, CallType } from '@easemob/chatcallkit';

@Entry
@ComponentV2
struct Index {
  private pathStack: NavPathStack = new NavPathStack();
  @Local userId: string = 'lp';
  @Local password: string = '1';
  @Local remoteUserId: string = 'lp1';
  @Local groupId: string = '';
  @Local loggedIn: boolean = false;
  @Local loggingIn: boolean = false;

  aboutToAppear(): void {
    this.loggedIn = ChatClient.getInstance().isLoggedIn();
    CallKitClient.setNavPathStack(this.pathStack);
    CallKitClient.setUIContext(this.getUIContext());
  }

  private showToast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message });
  }

  private login(): void {
    if (this.loggingIn) {
      return;
    }
    if (!this.userId.trim() || !this.password) {
      this.showToast('请输入账号和密码');
      return;
    }
    this.loggingIn = true;
    ChatClient.getInstance().login(this.userId.trim(), this.password).then(() => {
      this.loggedIn = true;
      this.password = '';
      CallKitClient.pushManager.register();
    }).catch((error: ChatError) => {
      this.showToast(`登录失败：${error.description}`);
    }).finally(() => {
      this.loggingIn = false;
    });
  }

  private logout(): void {
    CallKitClient.endCall();
    ChatClient.getInstance().logout().then(() => {
      this.loggedIn = false;
      this.remoteUserId = 'lp1';
      this.groupId = '';
    }).catch((error: ChatError) => {
      this.showToast(`退出失败：${error.description}`);
    });
  }

  private startSingleCall(type: CallType): void {
    if (!this.remoteUserId.trim()) {
      this.showToast('请输入对方用户 ID');
      return;
    }
    CallKitClient.startSingleCall(type, this.remoteUserId.trim());
  }

  private startGroupCall(): void {
    if (!this.groupId.trim()) {
      this.showToast('请输入群组 ID');
      return;
    }
    CallKitClient.startGroupCall(this.groupId.trim());
  }

  build() {
    Navigation(this.pathStack) {
      Scroll() {
        Column({ space: 16 }) {
          Text('ChatCallKit')
            .fontSize(30)
            .fontWeight(FontWeight.Bold)
            .fontColor('#171A1C')
            .margin({ top: 28, bottom: 8 })

          if (!this.loggedIn) {
            Text('账号密码登录')
              .fontSize(20)
              .fontColor('#171A1C')
              .alignSelf(ItemAlign.Start)
            TextInput({ placeholder: '账号', text: this.userId })
              .height(52)
              .onChange((value) => this.userId = value)
            TextInput({ placeholder: '密码', text: this.password })
              .type(InputType.Password)
              .height(52)
              .onChange((value) => this.password = value)
            Button(this.loggingIn ? '登录中…' : '登录', { type: ButtonType.Capsule })
              .width('100%')
              .height(48)
              .enabled(!this.loggingIn)
              .onClick(() => this.login())
          } else {
            Text(`当前账号：${ChatClient.getInstance().getCurrentUser()}`)
              .fontSize(18)
              .fontColor('#171A1C')
              .alignSelf(ItemAlign.Start)

            TextInput({ placeholder: '对方用户 ID', text: this.remoteUserId })
              .height(52)
              .onChange((value) => this.remoteUserId = value)
            Button('发起一对一视频通话', { type: ButtonType.Capsule })
              .width('100%')
              .height(48)
              .onClick(() => this.startSingleCall(CallType.SINGLE_VIDEO_CALL))
            Button('发起一对一语音通话', { type: ButtonType.Capsule })
              .width('100%')
              .height(48)
              .onClick(() => this.startSingleCall(CallType.SINGLE_VOICE_CALL))

            TextInput({ placeholder: '群组 ID', text: this.groupId })
              .height(52)
              .margin({ top: 12 })
              .onChange((value) => this.groupId = value)
            Button('发起群视频通话', { type: ButtonType.Capsule })
              .width('100%')
              .height(48)
              .onClick(() => this.startGroupCall())

            Button('退出登录', { type: ButtonType.Capsule })
              .width('100%')
              .height(48)
              .fontColor('#E34D59')
              .backgroundColor('#F1F2F3')
              .margin({ top: 20 })
              .onClick(() => this.logout())
          }
        }
        .width('100%')
        .padding({ left: 24, right: 24, bottom: 32 })
      }
      .width('100%')
      .height('100%')
    }
    .hideTitleBar(true)
    .id('callkit_navigation')
    .width('100%')
    .height('100%')
    .backgroundColor('#F9FAFA')
  }
}
