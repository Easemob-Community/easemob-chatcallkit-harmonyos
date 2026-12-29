# 接入方式与环境

ChatCallKit 以 HAR 模块形式提供，宿主工程通过源码依赖或产物依赖引入 `@easemob/chatcallkit`。通话页面、信令、RTC、系统来电与音频策略全部封装在 HAR 内，业务侧只需初始化 SDK 并调用发起通话的接口。

## 环境要求

- DevEco Studio 5.0 及以上。
- HarmonyOS API 12 及以上（HAR 的 `compatibleSdkVersion` 为 5.0.0(12)）。
- 环信 IM SDK `@easemob/chatsdk` 1.8.0。
- 声网 RTC SDK `@shengwang/rtc-full`，直接使用随包提供的 `chatcallkit/libs/AgoraRtcSdk.har`，无需另行下载。
- 准备同一 AppKey 下的两个用户 ID 和各自登录密码，用于主叫与被叫联调。

## 引入模块

1. 将 `chatcallkit` 目录放入宿主工程（或引入编译产物 `chatcallkit.har`）。
2. 以 `entry` 模块为例，在其 `oh-package.json5` 中声明依赖：

```json5
{
  "dependencies": {
    "@easemob/chatsdk": "1.8.0",
    "@easemob/chatcallkit": "file:../chatcallkit",
    "@shengwang/rtc-full": "file:../chatcallkit/libs/AgoraRtcSdk.har"
  }
}
```

3. 同步（Sync）工程，完成依赖解析。

`@shengwang/rtc-full` 使用 ChatCallKit 随包提供的 HAR，无需另行下载。宿主需要直接声明该依赖，才能在 `AgoraRuntimeProvider` 中导入 RTC 类型并注入运行时。

## 权限与后台模式

ChatCallKit 内置了麦克风、摄像头权限的申请逻辑（`CallKitClient.requestCallPermissions`），发起通话时会自动向用户申请。宿主仍需在 `module.json5` 中声明以下权限：

```json5
{
  "requestPermissions": [
    { "name": "ohos.permission.INTERNET" },
    { "name": "ohos.permission.GET_NETWORK_INFO" },
    { "name": "ohos.permission.VIBRATE" },
    { "name": "ohos.permission.KEEP_BACKGROUND_RUNNING" },
    { "name": "ohos.permission.MICROPHONE" },
    { "name": "ohos.permission.CAMERA" }
  ]
}
```

通话需要应用退到后台后继续保持音视频，在 EntryAbility 中声明后台模式：

```json5
{
  "abilities": [
    {
      "name": "EntryAbility",
      "backgroundModes": ["voip", "audioPlayback", "audioRecording"]
    }
  ]
}
```

## 页面路由

ChatCallKit 内置四个页面：`SingleCallPage`（单聊通话）、`MultiCallPage`（群聊通话）、`SelectGroupMembersPage`（群成员选择）与 `FloatWindowPage`（悬浮窗）。页面通过 `Navigation` 的 `NavPathStack` 按名字跳转，HAR 内置的 `route_map.json` 会随模块合并进宿主，无需手动注册。宿主页面按如下方式挂载导航栈：

```ts
// Index.ets
struct Index {
  private pathStack: NavPathStack = new NavPathStack();

  aboutToAppear(): void {
    CallKitClient.setNavPathStack(this.pathStack);
    CallKitClient.setUIContext(this.getUIContext());
  }

  build() {
    Navigation(this.pathStack) {
      // 宿主页面内容
    }
  }
}
```

## 系统来电（Call Service Kit）

`CallKitConfig.enableSystemCallUI` 默认开启，来电时通过 Call Service Kit 上报 voip 通话，锁屏与通知栏可直接接听、拒绝和挂断。启用该能力需要：

1. 为应用申请 Call Service Kit 权限（联系华为开通）。
2. 声明 `voip` 后台模式（见上文）。
3. 按实际 ABILITY 配置 `CallKitConfig.callAbilityName` 与 `pushCertName`。

若未开通 Call Service Kit，将 `enableSystemCallUI` 置为 `false`，来电通过应用内通话页展示，功能不受影响。

## AppKey

初始化环信 IM SDK 时传入 AppKey。主叫与被叫需使用同一 AppKey 下注册的用户。
