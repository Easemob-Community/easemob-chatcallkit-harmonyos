# 自定义 RTC 与事件监听

## 复用宿主已登录的 ChatClient

ChatCallKit 不持有独立的 IM 连接，全部信令走 `@easemob/chatsdk` 的 `ChatClient.getInstance()`。宿主先完成登录，再调用发起通话的接口即可；同一账号无需重复初始化第二个客户端。

## 自定义 RTC 运行时

ChatCallKit 通过 `RtcRuntimeProvider` 获取声网 RTC 运行时，业务侧在 `CallKitClient.init` 之前注入实现。仓库 `entry` 模块提供了完整示例：

```ts
// AgoraRuntimeProvider.ets
import { RtcEngine, VideoCanvas } from '@shengwang/rtc-full';
import {
  AgoraRuntime,
  RtcEngineStatic,
  RtcRuntimeProvider,
  VideoCanvasFactory
} from '@easemob/chatcallkit';

class AgoraVideoCanvasFactory implements VideoCanvasFactory {
  create(componentId: string): VideoCanvas {
    return new VideoCanvas(componentId);
  }
}

class DemoAgoraRuntime implements AgoraRuntime {
  RtcEngine: RtcEngineStatic = RtcEngine as RtcEngineStatic;
  VideoCanvas: VideoCanvasFactory = new AgoraVideoCanvasFactory();
}

export class AgoraRuntimeProvider implements RtcRuntimeProvider {
  getRuntime(): AgoraRuntime {
    return new DemoAgoraRuntime();
  }
}
```

```ts
CallKitClient.rtcRuntimeProvider = new AgoraRuntimeProvider() as RtcRuntimeProvider;
CallKitClient.init(this.context, new CallKitConfig());
```

`onRtcEngineCreated` 回调（见[通话事件监听](#通话事件监听)）可拿到引擎实例做二次配置。

## RTC 凭证体系

默认使用 `EasemobRTCConfigProvider`，通过环信服务自动获取 RTC App ID、Token、UID 及 UID 映射，无需额外配置。

需要自有 RTC 凭证体系时，实现 `RTCConfigProvider` 并赋值：

```ts
CallKitClient.rtcConfigProvider = {
  onSyncGetAppId(): string | null {
    return 'your-agora-app-id';
  },
  async onAsyncFetchRtcToken(channelName: string | null): Promise<RTCTokenInfo | null> {
    // 从业务服务端换取频道 Token 与 UID
  },
  async onAsyncFetchUserIdByUid(uids: number[]): Promise<Map<number, string> | null> {
    // 将 RTC UID 映射回环信用户 ID，用于展示远端成员
  }
};
```

若业务侧自建校验，可配合 `CallKitConfig.disableRTCTokenValidation` 关闭内置校验。

## 通话事件监听

实现 `CallKitListener` 接口并赋值给 `CallKitClient.callKitListener`，感知来电、接听与结束等事件：

```ts
CallKitClient.callKitListener = {
  onReceivedCall: (userId: string, callType: CallType, ext: object | null) => {
    // 收到来电，可在聊天页展示提示
  },
  onRemoteUserJoined: (userId: string, callType: CallType, channelName: string) => {
    // 远端成员加入频道
  },
  onRemoteUserLeft: (userId: string, callType: CallType, channelName: string) => {
    // 远端成员离开频道
  },
  onEndCallWithReason: (reason: CallEndReason, callInfo: CallInfo | null) => {
    // 通话结束，可记录通话时长
  },
  onCallError: (errorType: CallErrorType, errorCode: number, description?: string | null) => {
    // 通话异常
  },
  onRtcEngineCreated: (engine: RtcEngine) => {
    // RTC 引擎创建完成
  }
};
```

所有回调均可选，按需实现。接口与枚举的完整定义见 [API 文档](../api/listener)。

## 用户与群资料

通话页默认展示环信用户 ID。业务侧实现 `CallInfoProvider` 提供昵称、头像与群名称：

```ts
CallKitClient.callInfoProvider = {
  async asyncFetchUsers(userIds: string[]): Promise<CallKitUserInfo[]> {
    // 从业务通讯录批量查询，返回 userId / nickName / avatar
  },
  async asyncFetchGroupInfo(groupId: string): Promise<CallKitGroupInfo | null> {
    // 查询群名称与群头像
  }
};
```

## 铃声与通话超时

通过 `CallKitConfig` 定制提示音与超时时间：

```ts
const config = new CallKitConfig();
config.callTimeout = 30;                       // 邀请超时（秒），默认 30
config.incomingRingFile = 'rawfile://incoming.mp3'; // 来电铃声
config.outgoingRingFile = 'rawfile://outgoing.mp3'; // 去电铃声
config.dingRingFile = 'rawfile://ding.mp3';         // 结束提示音
CallKitClient.init(this.context, config);
```

完整字段见 [CallKitConfig 配置](../api/configuration)。

## 系统来电与权限

- 系统来电 UI：`CallKitConfig.enableSystemCallUI` 默认开启，需应用开通 Call Service Kit 并声明 `voip` 后台模式；未开通时置 `false` 即可，来电走应用内通话页。
- 权限申请：发起通话时 ChatCallKit 自动申请麦克风（语音）与摄像头（视频）权限，宿主只需在 `module.json5` 声明对应权限项。

## 悬浮窗与画中画

通话中的缩小窗口实现：

- 视频通话使用系统 PiP 画中画（`@ohos.PiPWindow`），无需 `ohos.permission.SYSTEM_FLOAT_WINDOW` 这类受限权限，普通 APL 应用即可使用，应用退到桌面后小窗保留。
- 语音通话使用应用内悬浮窗（`promptAction.openCustomDialog`），仅在应用进程内展示。
- 悬浮窗与来电顶部弹窗均拦截了返回键关闭，只能通过挂断或回到通话页显式关闭，避免误触丢失通话入口。
