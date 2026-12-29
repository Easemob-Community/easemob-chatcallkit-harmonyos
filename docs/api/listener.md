# 回调与枚举

## CallKitListener

通话事件回调接口，全部方法可选。赋值给 `CallKitClient.callKitListener` 生效。

```ts
export interface CallKitListener {
  onEndCallWithReason?(reason: CallEndReason, callInfo: CallInfo | null): void;
  onCallError?(errorType: CallErrorType, errorCode: number, description?: string | null): void;
  onReceivedCall?(userId: string, callType: CallType, ext: object | null): void;
  onRemoteUserJoined?(userId: string, callType: CallType, channelName: string): void;
  onRemoteUserLeft?(userId: string, callType: CallType, channelName: string): void;
  onRtcEngineCreated?(engine: RtcEngine): void;
}
```

| 回调 | 触发时机 |
| --- | --- |
| `onReceivedCall` | 收到来电邀请 |
| `onRemoteUserJoined` | 远端成员加入 RTC 频道 |
| `onRemoteUserLeft` | 远端成员离开 RTC 频道 |
| `onEndCallWithReason` | 通话结束，携带结束原因与通话信息（含通话时长） |
| `onCallError` | 通话流程异常（业务错误 / RTC 错误 / IM 错误） |
| `onRtcEngineCreated` | RTC 引擎创建完成，可做引擎级二次配置 |

## CallType

```ts
export enum CallType {
  SINGLE_VOICE_CALL = 0,
  SINGLE_VIDEO_CALL = 1,
  GROUP_CALL = 2
}
```

## CallState

```ts
export enum CallState {
  CALL_IDLE = 0,      // 空闲
  CALL_OUTGOING = 1,  // 拨出中，等待接听
  CALL_ALERTING = 2,  // 来电振铃中
  CALL_ANSWERED = 3   // 已接通
}
```

## CallEndReason

```ts
export enum CallEndReason {
  CallEndReasonHangup = 0,            // 本地挂断
  CallEndReasonCancel = 1,            // 主叫取消邀请
  CallEndReasonRemoteCancel = 2,      // 远端取消邀请
  CallEndReasonRefuse = 3,            // 本地拒绝
  CallEndReasonRemoteRefuse = 4,      // 远端拒绝
  CallEndReasonBusy = 5,              // 线路忙
  CallEndReasonNoResponse = 6,        // 本地未接听超时
  CallEndReasonRemoteNoResponse = 7,  // 远端未接听超时
  CallEndReasonHandleOnOtherDevice = 8, // 在其他设备接听
  CallEndReasonRemoteDrop = 9         // 远端异常掉线
}
```

## 错误类型

```ts
export enum CallErrorType {
  BUSINESS_ERROR,  // 业务错误
  RTC_ERROR,       // RTC 错误
  IM_ERROR         // IM 错误
}

export enum CALL_BUSINESS_ERROR {
  CALL_STATE_BUSY_ERROR = 0,  // 已有通话进行中
  CALL_PARAM_ERROR = 1,       // 参数错误
  CALL_SIGNALING_ERROR = 2    // 信令错误
}
```

`onCallError` 回调携带 `errorType` 与 `errorCode`；业务错误码对应 `CALL_BUSINESS_ERROR`，IM 错误码沿用环信 IM SDK 错误码。

## CallInfo

通话信息结构，随 `onEndCallWithReason` 回调返回：

| 字段 | 类型 | 说明 |
| --- | --- | --- |
| `callId` | `string` | 通话 ID |
| `fromUser` | `string` | 对端用户 ID |
| `isComming` | `boolean` | 是否来电 |
| `channelName` | `string \| null` | RTC 频道名 |
| `callKitType` | `CallType` | 通话类型 |
| `callTime` | `number` | 通话时长（秒） |
| `ext` | `object \| null` | 邀请扩展字段 |
| `callerDevId` | `string` | 主叫设备 ID |
| `inviteMessage` | `ChatMessage \| null` | 邀请信令消息 |
