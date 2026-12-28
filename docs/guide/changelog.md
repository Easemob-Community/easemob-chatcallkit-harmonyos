# 更新日志

## v1.0.0

首个正式版本，提供完整的 HarmonyOS 音视频通话能力：

- 一对一视频通话、一对一语音通话、群聊视频通话
- 通话信令：邀请、振铃、接听、拒绝、取消、挂断与超时处理
- Call Service Kit 系统来电，锁屏与通知栏接听、拒绝、挂断
- 通话中悬浮窗：视频通话 PiP 画中画、语音通话应用内悬浮窗
- 音频策略：听筒 / 扬声器 / 蓝牙路由、音频焦点与打断恢复
- 来电 / 去电铃声与振动提醒
- 群聊宫格布局随人数自适应，支持成员放大与通话中追加邀请
- 可扩展接口：`RtcRuntimeProvider`、`RTCConfigProvider`、`CallInfoProvider`、`CallKitListener`
