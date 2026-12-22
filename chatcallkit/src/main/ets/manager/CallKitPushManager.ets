import { pushService } from '@kit.PushKit';
import { ChatClient, ChatLog } from '@easemob/chatsdk';
import { CallKitClient } from '../CallKitClient';

export class CallKitPushManager {
  async register(): Promise<boolean> {
    const certName = CallKitClient.callKitConfig.pushCertName;
    if (!certName || !ChatClient.getInstance().isLoggedIn()) {
      return false;
    }
    try {
      const token = await pushService.getToken();
      await ChatClient.getInstance().pushManager()?.uploadPushToken(token, certName);
      ChatLog.d('CallKit push token registered');
      return true;
    } catch (error) {
      ChatLog.e(`CallKit register push token error: ${JSON.stringify(error)}`);
      return false;
    }
  }

  async unregister(): Promise<void> {
    const certName = CallKitClient.callKitConfig.pushCertName;
    if (!certName) {
      return;
    }
    try {
      await ChatClient.getInstance().pushManager()?.unbindPushToken(certName);
    } catch (error) {
      ChatLog.e(`CallKit unregister push token error: ${JSON.stringify(error)}`);
    }
  }
}
