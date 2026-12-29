# 快速开始

在宿主工程中初始化 ChatCallKit，登录环信 IM 后即可发起通话，并在同一应用中接听来电。完成后，就可以在页面按钮里发起语音或视频通话。

如果应用已经登录环信 IM，可以[复用当前 ChatClient](./advanced#复用宿主已登录的-chatclient)。从新工程开始时，按下面的步骤初始化、登录和发起第一通电话。

## 1. 初始化 SDK

在 `EntryAbility.onCreate` 中先初始化环信 IM SDK，再设置 RTC 运行时并初始化 ChatCallKit：

```ts
// EntryAbility.ets
import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';
import { ChatClient } from '@easemob/chatsdk';
import { CallKitClient, CallKitConfig } from '@easemob/chatcallkit';
import { AgoraRuntimeProvider } from '../chatcallkit/AgoraRuntimeProvider';
import type { RtcRuntimeProvider } from '@easemob/chatcallkit';

export default class EntryAbility extends UIAbility {
  private appKey: string = 'your-app-key';

  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    const client = ChatClient.getInstance();
    client.init(this.context, {
      appKey: this.appKey,
      isAutoLogin: false
    });
    CallKitClient.rtcRuntimeProvider = new AgoraRuntimeProvider() as RtcRuntimeProvider;
    CallKitClient.init(this.context, new CallKitConfig());
  }

  onDestroy(): void {
    CallKitClient.cleanUp();
  }
}
```

::: info 依赖说明
`@easemob/chatsdk` 由宿主提供；`@easemob/chatcallkit` 为 HAR 模块。声网 RTC 使用随包提供的 HAR，默认 RTC 运行时通过 `AgoraRuntimeProvider` 注入（示例实现见[自定义 RTC 运行时](./advanced#自定义-rtc-运行时)）。
:::

## 2. 设置导航与 UI 上下文

通话页面由 ChatCallKit 通过 `NavPathStack` 打开，登录前在首页完成设置：

```ts
// Index.ets
import { CallKitClient } from '@easemob/chatcallkit';

@Entry
@ComponentV2
struct Index {
  private pathStack: NavPathStack = new NavPathStack();

  aboutToAppear(): void {
    CallKitClient.setNavPathStack(this.pathStack);
    CallKitClient.setUIContext(this.getUIContext());
  }

  build() {
    Navigation(this.pathStack) {
      // 登录与通话入口
    }
  }
}
```

## 3. 登录环信 IM

```ts
import { ChatClient } from '@easemob/chatsdk';
import { CallKitClient } from '@easemob/chatcallkit';

ChatClient.getInstance().login(userId, password).then(() => {
  CallKitClient.pushManager.register();
});
```

登录成功后调用 `CallKitClient.pushManager.register()` 注册推送，保证离线也能收到通话邀请。

## 4. 发起第一通电话

```ts
import { CallKitClient, CallType } from '@easemob/chatcallkit';

// 一对一视频通话
CallKitClient.startSingleCall(CallType.SINGLE_VIDEO_CALL, remoteUserId);

// 一对一语音通话
CallKitClient.startSingleCall(CallType.SINGLE_VOICE_CALL, remoteUserId);

// 群聊视频通话（先选择群成员，再发出邀请）
CallKitClient.startGroupCall(groupId);
```

主叫拨出后自动打开通话页并等待接听；被叫已登录且在前台时会收到来电页，可直接接听或拒绝。

## 5. 接听来电

ChatCallKit 默认接管来电展示：前台来电弹出全屏来电页，锁屏或通知栏可通过系统来电 UI 接听（需开通 Call Service Kit，见[接入方式与环境](./integration#系统来电call-service-kit)）。

需要感知来电事件（例如在聊天页显示通话记录）时，实现 `CallKitListener` 并赋值给 `CallKitClient.callKitListener`，详见[通话事件监听](./advanced#通话事件监听)。

## 完整示例

参考仓库 `entry` 模块：登录页、三类通话入口与 `AgoraRuntimeProvider` 示例均已提供，可运行体验全部通话类型。
