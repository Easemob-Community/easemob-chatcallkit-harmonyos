# Easemob ChatCallKit HarmonyOS

环信 HarmonyOS 音视频通话组件，支持一对一视频、一对一语音和群视频通话。

## 模块

- `chatcallkit`：独立 HAR 模块，包名 `@easemob/chatcallkit`，包含通话信令、RTC、系统来电、音频策略和通话页面。
- `entry`：账号密码登录及通话测试应用，登录与三类通话入口位于同一页面。

## 环境

- DevEco Studio 5.0 及以上。
- HarmonyOS API 12 及以上。
- 环信 App Key。
- 声网 RTC 4.6.70-rc.2，位于 `chatcallkit/libs/AgoraRtcSdk.har`。

## 初始化

在 UIAbility 中先初始化 Chat SDK，再设置 RTC 运行时并初始化 ChatCallKit：

```typescript
const client = ChatClient.getInstance();
client.init(this.context, {
  appKey: 'your-app-key',
  isAutoLogin: false
});
CallKitClient.rtcRuntimeProvider = new AgoraRuntimeProvider();
CallKitClient.init(this.context, new CallKitConfig());
```

默认通过环信服务自动获取 RTC App ID、Token、UID 和 UID 映射。需要自有 RTC 凭证体系时，实现 `RTCConfigProvider` 并设置 `CallKitClient.rtcConfigProvider`。

## 登录与发起通话

```typescript
await ChatClient.getInstance().login(userId, password);
CallKitClient.pushManager.register();

CallKitClient.startSingleCall(CallType.SINGLE_VIDEO_CALL, remoteUserId);
CallKitClient.startSingleCall(CallType.SINGLE_VOICE_CALL, remoteUserId);
CallKitClient.startGroupCall(groupId);
```

调用前需要在页面设置导航与 UI 上下文：

```typescript
CallKitClient.setNavPathStack(this.pathStack);
CallKitClient.setUIContext(this.getUIContext());
```

## 权限与系统能力

测试应用已声明麦克风、摄像头、网络、振动和后台运行权限。`EntryAbility` 配置了 `voip`、`audioPlayback`、`audioRecording` 后台模式。

ChatCallKit 还包含：

- Call Service Kit 系统来电、接听、拒绝、挂断、静音及扬声器事件。
- 音频焦点、打断恢复、听筒/扬声器/蓝牙路由。
- 来电铃声、去电铃声、结束提示音和振动。
- `ChatLog.d` 流程日志和 `ChatLog.e` 错误日志，写入 Chat SDK 的 `core_log/easemob.log`。

## 构建

```shell
hvigorw assembleApp --no-daemon
```

签名 HAP 输出到 `entry/build/default/outputs/default/entry-default-signed.hap`。
