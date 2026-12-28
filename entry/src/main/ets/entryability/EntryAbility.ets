import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { ChatClient } from '@easemob/chatsdk';
import { CallKitClient, CallKitConfig } from '@easemob/chatcallkit';
import { AgoraRuntimeProvider } from '../chatcallkit/AgoraRuntimeProvider';
import type { RtcRuntimeProvider } from '@easemob/chatcallkit';


export default class EntryAbility extends UIAbility {
  private appKey: string = ''; // TODO: 填入你的 appKey

  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(0x0000, 'testTag', '%{public}s', 'Ability onCreate');
    this.initSDK();
  }

  initSDK() {
    let client = ChatClient.getInstance();
    client.init(this.context, {
      appKey: this.appKey,
      isAutoLogin: false
    });
    CallKitClient.rtcRuntimeProvider = new AgoraRuntimeProvider() as RtcRuntimeProvider;
    let config = new CallKitConfig();
    config.callTimeout = 180; // TODO test: restore to 30
    CallKitClient.init(this.context, config);

  }

  onDestroy(): void {
    CallKitClient.cleanUp();
    hilog.info(0x0000, 'testTag', '%{public}s', 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    // Main window is created, set main page for this ability
    hilog.info(0x0000, 'testTag', '%{public}s', 'Ability onWindowStageCreate');

    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(0x0000, 'testTag', 'Failed to load the content. Cause: %{public}s', JSON.stringify(err) ?? '');
        return;
      }
      hilog.info(0x0000, 'testTag', 'Succeeded in loading the content.');
    });
  }

  onWindowStageDestroy(): void {
    // Main window is destroyed, release UI related resources
    hilog.info(0x0000, 'testTag', '%{public}s', 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    CallKitClient.rtcManager.enableForegroundMode();
    hilog.info(0x0000, 'testTag', '%{public}s', 'Ability onForeground');
  }

  onBackground(): void {
    CallKitClient.rtcManager.enableBackgroundMode();
    hilog.info(0x0000, 'testTag', '%{public}s', 'Ability onBackground');
  }
}
