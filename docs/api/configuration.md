# 配置 CallKitConfig

`CallKitConfig` 在 `CallKitClient.init` 时传入，控制铃声、超时与系统来电等行为。全部字段都有默认值，可按需覆盖。

```ts
const config = new CallKitConfig();
config.callTimeout = 30;
CallKitClient.init(this.context, config);
```

## 字段

| 字段 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `callTimeout` | `number` | `30` | 通话邀请超时时间（秒），超时未接听自动取消 |
| `incomingRingFile` | `string \| null` | `null` | 来电铃声，如 `'rawfile://incoming.mp3'` |
| `outgoingRingFile` | `string \| null` | `null` | 去电铃声 |
| `dingRingFile` | `string \| null` | `null` | 通话结束提示音 |
| `enableSystemCallUI` | `boolean` | `true` | 是否启用 Call Service Kit 系统来电 UI（锁屏 / 通知栏接听）。需应用开通 Call Service Kit；未开通时置 `false`，来电走应用内通话页 |
| `disableRTCTokenValidation` | `boolean` | `false` | 关闭内置 RTC Token 校验，配合自建 RTC 凭证体系使用 |
| `callAbilityName` | `string` | `'EntryAbility'` | 系统来电接听时拉起的 Ability 名称 |
| `pushCertName` | `string` | `''` | 推送证书名称，配合离线推送配置 |
