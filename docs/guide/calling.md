# 单聊与群聊通话

## 通话状态流转

通话状态由 `CallKitClient.callState` 维护，取值见 [CallState 枚举](../api/listener#callstate)：

```text
CALL_IDLE ──拨出──▶ CALL_OUTGOING ──对方接听──▶ CALL_ANSWERED ──挂断──▶ CALL_IDLE
    │                                            ▲
    └──────收到来电──▶ CALL_ALERTING ──接听──────┘
```

状态变化会同步刷新通话页面与悬浮窗；业务侧也可订阅 `CallKitEvents` 感知刷新时机。

## 单聊通话

```ts
import { CallKitClient, CallType } from '@easemob/chatcallkit';

CallKitClient.startSingleCall(CallType.SINGLE_VIDEO_CALL, remoteUserId);
CallKitClient.startSingleCall(CallType.SINGLE_VOICE_CALL, remoteUserId);
```

- 主叫在 `CALL_OUTGOING` 状态等待对方接听，超时时间由 `CallKitConfig.callTimeout` 控制。
- 被叫收到来电进入 `CALL_ALERTING`，来电页提供接听与拒绝。
- 视频通话接通后，点击小窗可切换大小画面，控制栏可切换前后摄像头。

## 群聊通话

```ts
CallKitClient.startGroupCall(groupId);
```

拨出后先打开 `SelectGroupMembersPage` 选择群成员，确认后向选中的成员发出邀请。群聊页面按人数自适应宫格布局，点按成员放大查看，再次点按回到宫格。通话中可通过标题栏「添加」按钮追加邀请成员。

## 通话中操作

| 操作 | 说明 |
| --- | --- |
| 静音 / 取消静音 | 控制栏麦克风按钮，`CallKitClient.rtcManager.changeMicStatus()` |
| 关闭 / 打开摄像头 | 控制栏摄像头按钮，`CallKitClient.rtcManager.changeCameraStatus()` |
| 切换前后摄像头 | `CallKitClient.rtcManager.switchCamera()` |
| 免提 / 听筒 | `CallKitClient.rtcManager.setEnableSpeakerphone(enabled)` |
| 缩小为悬浮窗 | 按返回键或标题栏缩小按钮 |
| 结束通话 | `CallKitClient.endCall()`，控制栏挂断按钮同样调用 |

## 悬浮窗与画中画

通话中按返回键不会结束通话：

- 视频通话：进入 PiP 画中画小窗，返回桌面通话继续，点按小窗可回到全屏通话页。
- 语音通话：进入应用内悬浮窗，显示通话时长与麦克风状态，点按悬浮窗回到通话页。

悬浮窗仅能通过显式挂断或回到通话页关闭，按返回键不会误关（详见[实现说明](./advanced#悬浮窗与画中画)）。

## 结束通话

```ts
CallKitClient.endCall();
```

`endCall` 按当前状态自动选择正确的信令：拨出中取消邀请、响铃中拒绝来电、通话中挂断。通话结束原因通过 `CallKitListener.onEndCallWithReason` 回调，取值见 [CallEndReason 枚举](../api/listener#callendreason)。
