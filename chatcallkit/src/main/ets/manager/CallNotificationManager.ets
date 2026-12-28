import { AbilityLifecycleCallback, UIAbility, wantAgent } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { notificationManager } from '@kit.NotificationKit';
import notification from '@ohos.notification';
import { ChatLog } from '@easemob/chatsdk';
import { CallKitClient } from '../CallKitClient';
import { CallState } from '../bean/CallState';
import { CallType } from '../bean/CallType';

class CallLifecycleCallback extends AbilityLifecycleCallback {
  private manager: CallNotificationManager;

  constructor(manager: CallNotificationManager) {
    super();
    this.manager = manager;
  }

  onAbilityCreate(ability: UIAbility): void {
  }

  onWindowStageCreate(ability: UIAbility, windowStage: window.WindowStage): void {
  }

  onWindowStageActive(ability: UIAbility, windowStage: window.WindowStage): void {
  }

  onWindowStageInactive(ability: UIAbility, windowStage: window.WindowStage): void {
  }

  onWindowStageDestroy(ability: UIAbility, windowStage: window.WindowStage): void {
  }

  onAbilityDestroy(ability: UIAbility): void {
  }

  onAbilityForeground(ability: UIAbility): void {
    this.manager.onForeground();
  }

  onAbilityBackground(ability: UIAbility): void {
    this.manager.onBackground();
  }

  onAbilityContinue(ability: UIAbility): void {
  }
}

export class CallNotificationManager {
  private static readonly NOTIFICATION_ID = 4096;
  private context: Context | null = null;
  private callback: CallLifecycleCallback | null = null;
  private callbackId = -1;
  private backgrounded = false;
  private published = false;

  init(context: Context): void {
    this.context = context;
    this.callback = new CallLifecycleCallback(this);
    try {
      this.callbackId = context.getApplicationContext().on('abilityLifecycle', this.callback);
    } catch (error) {
      ChatLog.e(`CallKit register lifecycle error: ${JSON.stringify(error)}`);
    }
  }

  onForeground(): void {
    this.backgrounded = false;
    this.cancel();
  }

  onBackground(): void {
    this.backgrounded = true;
    this.refresh();
  }

  refresh(): void {
    if (this.backgrounded &&
      (CallKitClient.callState === CallState.CALL_ANSWERED || CallKitClient.callState === CallState.CALL_OUTGOING)) {
      this.publish();
    } else {
      this.cancel();
    }
  }

  private async publish(): Promise<void> {
    const context = this.context;
    if (!context || this.published) {
      return;
    }
    this.published = true;
    try {
      const agent = await wantAgent.getWantAgent({
        wants: [{
          bundleName: context.applicationInfo.name,
          abilityName: CallKitClient.callKitConfig.callAbilityName
        }],
        actionType: wantAgent.OperationType.START_ABILITY,
        requestCode: CallNotificationManager.NOTIFICATION_ID,
        actionFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG]
      });
      let title = CallKitClient.callState === CallState.CALL_OUTGOING ? '正在呼叫…' : '通话进行中';
      if (CallKitClient.callType === CallType.GROUP_CALL && CallKitClient.callState === CallState.CALL_ANSWERED) {
        title = '群通话进行中';
      }
      const request: notificationManager.NotificationRequest = {
        id: CallNotificationManager.NOTIFICATION_ID,
        content: {
          notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
          normal: {
            title: title,
            text: '点击返回通话'
          }
        },
        slotType: notification.SlotType.SERVICE_INFORMATION,
        wantAgent: agent
      };
      await notificationManager.publish(request);
      ChatLog.d('CallKit call notification published');
    } catch (error) {
      this.published = false;
      ChatLog.e(`CallKit publish call notification error: ${JSON.stringify(error)}`);
    }
  }

  cancel(): void {
    if (!this.published) {
      return;
    }
    this.published = false;
    notificationManager.cancel(CallNotificationManager.NOTIFICATION_ID)
      .catch((error: Object) => {
        ChatLog.e(`CallKit cancel call notification error: ${JSON.stringify(error)}`);
      });
  }

  cleanUp(): void {
    this.cancel();
    const appContext = this.context?.getApplicationContext();
    if (appContext && this.callbackId >= 0) {
      try {
        appContext.off('abilityLifecycle', this.callbackId)
          .catch((error: Object) => {
            ChatLog.e(`CallKit unregister lifecycle error: ${JSON.stringify(error)}`);
          });
      } catch (error) {
        ChatLog.e(`CallKit unregister lifecycle error: ${JSON.stringify(error)}`);
      }
    }
    this.callbackId = -1;
    this.callback = null;
    this.context = null;
    this.backgrounded = false;
  }
}
