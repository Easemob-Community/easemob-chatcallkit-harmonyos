# API 总览

ChatCallKit 对外暴露的 API 集中在 `@easemob/chatcallkit` 包的 `Index.ets` 导出面，按用途分为四类：

| 类别 | 入口 | 说明 |
| --- | --- | --- |
| 核心客户端 | [CallKitClient](./callkit-client) | 初始化、发起 / 结束通话、状态与上下文 |
| 配置 | [CallKitConfig](./configuration) | 铃声、超时、系统来电开关等 |
| 回调与枚举 | [CallKitListener 与枚举](./listener) | 通话事件回调、通话类型、状态、结束原因与错误码 |
| 扩展接口 | `RtcRuntimeProvider` / `RTCConfigProvider` / `CallInfoProvider` | 自定义 RTC 运行时、RTC 凭证与用户资料，用法见[进阶指南](/callkit-harmonyos/guide/advanced) |

## 常用方法速览

```ts
import { CallKitClient, CallType } from '@easemob/chatcallkit';

CallKitClient.init(context, config);                       // 初始化
CallKitClient.setNavPathStack(pathStack);                  // 设置导航栈
CallKitClient.setUIContext(uiContext);                     // 设置 UI 上下文
CallKitClient.startSingleCall(CallType.SINGLE_VIDEO_CALL, userId); // 发起单聊
CallKitClient.startGroupCall(groupId);                     // 发起群聊
CallKitClient.endCall();                                   // 结束通话
CallKitClient.cleanUp();                                   // 资源清理
```
