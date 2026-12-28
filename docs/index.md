---
layout: home
hero:
  name: Easemob ChatCallKit
  text: HarmonyOS 音视频通话
  tagline: 在 HarmonyOS 应用中接入语音和视频通话。环信 IM 传递邀请与接听消息，声网 RTC 传输音视频。
  actions:
    - theme: brand
      text: 快速开始
      link: /callkit-harmonyos/guide/quickstart
    - theme: alt
      text: 接入方式与环境
      link: /callkit-harmonyos/guide/integration
features:
  - title: 单聊通话
    details: 从聊天页发起语音或视频邀请。被叫可直接接听或拒绝，接通后可切换大小画面与前后摄像头。
  - title: 群聊通话
    details: 选择群成员发起多人视频通话，宫格布局随人数自适应，点按成员可放大查看。
  - title: 系统来电
    details: 基于 Call Service Kit 的 voip 来电，锁屏与通知栏可直接接听、拒绝和挂断。
  - title: 悬浮窗与画中画
    details: 通话中按返回键缩小为悬浮窗，视频通话支持 PiP 画中画，返回桌面也能继续通话。
  - title: 复用登录与资料
    details: 沿用已登录的环信 IM 客户端，通过 CallInfoProvider 从业务通讯录读取用户昵称、头像和群名称。
  - title: 界面定制
    details: 通话页面、铃声、通话超时均可配置，RTC 运行时与凭证体系可整体替换。
---

## 环境要求

| 项目 | 要求 |
| --- | --- |
| DevEco Studio | 5.0 及以上 |
| HarmonyOS | API 12 及以上 |
| 环信 IM SDK | `@easemob/chatsdk` 1.8.0 |
| 声网 RTC | `@shengwang/rtc-full`（使用随包提供的 HAR） |

先看[接入方式与环境](./guide/integration)，再按[快速开始](./guide/quickstart)登录并拨打第一通电话。已有聊天功能？可参考[复用登录连接](./guide/advanced#复用宿主已登录的-chatclient)与[通话事件](./guide/advanced#通话事件监听)。
