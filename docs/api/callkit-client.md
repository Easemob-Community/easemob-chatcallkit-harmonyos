# CallKitClient 核心 API

`CallKitClient` 是 ChatCallKit 的统一入口，全部成员为静态成员。除下文的公开静态属性外，`rtcManager`（RTC 控制）、`signalingManager`（信令）、`audioController`（音频策略）、`floatWindow`（悬浮窗）、`piPCallWindow`（画中画）、`incomingCallTopWindow`（来电顶部弹窗）、`cache`（资料缓存）等管理器也通过静态只读字段暴露，供进阶场景使用。

## 初始化与清理

### init(context, config)

初始化 ChatCallKit。需在环信 IM SDK 初始化完成、并已设置 `rtcRuntimeProvider` 之后调用。

```ts
static init(context: Context, config: CallKitConfig): boolean
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| context | `Context` | 应用上下文，通常传入 `EntryAbility` 的 `this.context` |
| config | `CallKitConfig` | 配置项，见 [CallKitConfig](./configuration) |

重复调用不会重复初始化，返回 `true`。

### cleanUp()

释放全部资源：退出通话、停止信令监听、清理音频与后台管理器。在 `UIAbility.onDestroy` 中调用。

```ts
static cleanUp(): void
```

## 上下文

### setNavPathStack(pathStack)

设置宿主导航栈，通话页面通过它打开。在首页 `aboutToAppear` 中调用。

```ts
static setNavPathStack(pathStack: NavPathStack): void
```

### setUIContext(context)

设置 UI 上下文，悬浮窗与来电弹窗依赖它创建。

```ts
static setUIContext(context: UIContext): void
```

### getUIContext()

返回当前 UI 上下文，未设置时为 `null`。

## 发起通话

### startSingleCall(type, userID, ext?)

发起一对一语音或视频通话。要求已登录、当前无进行中的通话。

```ts
static startSingleCall(type: CallType, userID: string, ext: object | null = null): void
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| type | `CallType` | `SINGLE_VIDEO_CALL` 或 `SINGLE_VOICE_CALL` |
| userID | `string` | 被叫环信用户 ID |
| ext | `object \| null` | 随邀请信令携带的扩展字段 |

### startGroupCall(groupId, ext?)

发起群聊视频通话。拨出后打开 `SelectGroupMembersPage` 选择成员并发出邀请。

```ts
static startGroupCall(groupId: string, ext: object | null = null): void
```

### endCall()

按当前状态结束通话：`CALL_OUTGOING` 取消邀请、`CALL_ALERTING` 拒绝来电、`CALL_ANSWERED` 挂断。

```ts
static endCall(): void
```

### exitCall()

立即退出通话流程并重置内部状态，不区分当前状态。

```ts
static exitCall(): void
```

## 状态与查询

| 成员 | 类型 | 说明 |
| --- | --- | --- |
| `callState` | `CallState` | 当前通话状态，见 [CallState](./listener#callstate) |
| `callType` | `CallType` | 当前通话类型，见 [CallType](./listener#calltype) |
| `fromUserId` | `string` | 单聊对端用户 ID |
| `groupId` | `string` | 群聊群组 ID |
| `inviteeUsers` | `string[]` | 群聊被邀请成员 |
| `callID` | `string \| null` | 当前通话 ID |

### getCurrentUserID()

返回当前登录的环信用户 ID。

```ts
static getCurrentUserID(): string
```

### getCurrentUserInfo()

异步获取当前登录用户的资料（昵称、头像），依赖 `CallInfoProvider`。

```ts
static getCurrentUserInfo(): Promise<CallKitUserInfo>
```

### getUserIdByUid(uid)

将 RTC UID 映射为环信用户 ID，依次查询 `RTCConfigProvider` 映射服务与本地缓存。

```ts
static getUserIdByUid(uid: number): Promise<string | null>
```

### notifyStateChanged()

通知状态监听者刷新（通话状态变更时内部自动调用）。

## 权限

### requestCallPermissions(video)

申请麦克风权限（`video` 为 `true` 时同时申请摄像头权限）。发起通话时内部自动调用。

```ts
static requestCallPermissions(video: boolean): Promise<boolean>
```
