import { wantAgent } from '@kit.AbilityKit';
import { backgroundTaskManager } from '@kit.BackgroundTasksKit';
import { ChatLog } from '@easemob/chatsdk';
import { CallKitClient } from '../CallKitClient';

export class CallBackgroundManager {
  private context: Context | null = null;
  private active = false;
  private requestId = 0;

  init(context: Context): void {
    this.context = context;
  }

  async start(): Promise<void> {
    const context = this.context;
    if (!context || this.active) {
      return;
    }
    this.active = true;
    const requestId = ++this.requestId;
    try {
      const agent = await wantAgent.getWantAgent({
        wants: [{
          bundleName: context.applicationInfo.name,
          abilityName: CallKitClient.callKitConfig.callAbilityName
        }],
        actionType: wantAgent.OperationType.START_ABILITY,
        requestCode: 1001,
        actionFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG]
      });
      try {
        await backgroundTaskManager.startBackgroundRunning(context, backgroundTaskManager.BackgroundMode.VOIP, agent);
      } catch (error) {
        await backgroundTaskManager.startBackgroundRunning(context, ['audioPlayback', 'audioRecording'], agent);
      }
      ChatLog.d('CallKit background task started');
      if (requestId !== this.requestId) {
        await backgroundTaskManager.stopBackgroundRunning(context);
      }
    } catch (error) {
      if (requestId === this.requestId) {
        this.active = false;
      }
      ChatLog.e(`CallKit start background task error: ${JSON.stringify(error)}`);
    }
  }

  async stop(): Promise<void> {
    const context = this.context;
    this.requestId += 1;
    if (!context || !this.active) {
      return;
    }
    this.active = false;
    try {
      await backgroundTaskManager.stopBackgroundRunning(context);
      ChatLog.d('CallKit background task stopped');
    } catch (error) {
      ChatLog.e(`CallKit stop background task error: ${JSON.stringify(error)}`);
    }
  }

  cleanUp(): void {
    this.stop();
    this.context = null;
  }
}
