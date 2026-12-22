import { http } from '@kit.NetworkKit';
import { ChatClient, ChatLog } from '@easemob/chatsdk';

export class RTCTokenInfo {
  rtcToken: string;
  uid: number;

  constructor(rtcToken: string, uid: number) {
    this.rtcToken = rtcToken;
    this.uid = uid;
  }
}

export interface RTCConfigProvider {
  onSyncGetAppId(): string | null;
  onAsyncFetchRtcToken(channelName: string | null): Promise<RTCTokenInfo | null>;
  onAsyncFetchUserIdByUid(uids: number[]): Promise<Map<number, string> | null>;
}

interface RtcTokenResponse {
  app_id: string;
  rtc_token: string;
  channel_name: string;
  rtcUid: number;
  expires_in: number;
}

interface RtcMapperResponse {
  data: Record<string, string>;
}

export class EasemobRTCConfigProvider implements RTCConfigProvider {
  onSyncGetAppId(): string | null {
    return ChatClient.getInstance().getOptions()?.getAppId() ?? null;
  }

  async onAsyncFetchRtcToken(channelName: string | null): Promise<RTCTokenInfo | null> {
    const client = ChatClient.getInstance();
    const path = this.appPath();
    if (!path || !client.isLoggedIn()) {
      return null;
    }
    const userId = encodeURIComponent(client.getCurrentUser());
    const channel = encodeURIComponent(channelName ?? '*');
    const request = http.createHttp();
    try {
      const response = await request.request(
        `https://a1.easemob.com/${path}/users/${userId}/token/rtc?channelName=${channel}`, {
          method: http.RequestMethod.GET,
          header: {
            'Authorization': `Bearer ${client.getAccessToken()}`,
            'Content-Type': 'application/json'
          },
          expectDataType: http.HttpDataType.OBJECT,
          connectTimeout: 15000,
          readTimeout: 15000
        });
      if (response.responseCode !== 200 || typeof response.result !== 'object') {
        ChatLog.e(`CallKit fetch RTC token failed: ${response.responseCode}`);
        return null;
      }
      const data = response.result as RtcTokenResponse;
      ChatLog.d(`CallKit RTC token fetched: channel=${channel}, uid=${data.rtcUid}`);
      return new RTCTokenInfo(data.rtc_token, data.rtcUid);
    } catch (error) {
      ChatLog.e(`CallKit fetch RTC token error: ${JSON.stringify(error)}`);
      return null;
    } finally {
      request.destroy();
    }
  }

  async onAsyncFetchUserIdByUid(uids: number[]): Promise<Map<number, string> | null> {
    const client = ChatClient.getInstance();
    const path = this.appPath();
    if (!path || !client.isLoggedIn() || uids.length === 0) {
      return null;
    }
    const request = http.createHttp();
    try {
      const response = await request.request(`https://a1.easemob.com/${path}/rtc_mapper/batch/get`, {
        method: http.RequestMethod.POST,
        header: {
          'Authorization': `Bearer ${client.getAccessToken()}`,
          'Content-Type': 'application/json'
        },
        extraData: JSON.stringify({ data: uids }),
        expectDataType: http.HttpDataType.OBJECT,
        connectTimeout: 15000,
        readTimeout: 15000
      });
      if (response.responseCode !== 200 || typeof response.result !== 'object') {
        return null;
      }
      const data = response.result as RtcMapperResponse;
      const result = new Map<number, string>();
      uids.forEach((uid) => {
        const userId = data.data[`${uid}`];
        if (userId) {
          result.set(uid, userId);
        }
      });
      return result;
    } catch (error) {
      ChatLog.e(`CallKit fetch RTC user mapping error: ${JSON.stringify(error)}`);
      return null;
    } finally {
      request.destroy();
    }
  }

  private appPath(): string | null {
    const appKey = ChatClient.getInstance().getOptions()?.getAppKey() ?? '';
    const separator = appKey.indexOf('#');
    if (separator <= 0 || separator === appKey.length - 1) {
      return null;
    }
    return `${appKey.substring(0, separator)}/${appKey.substring(separator + 1)}`;
  }
}
