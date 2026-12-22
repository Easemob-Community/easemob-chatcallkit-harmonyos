import { ChatClient, ChatLog, Group } from '@easemob/chatsdk';
import { CallKitGroupInfo } from '../bean/CallKitGroupInfo';
import { CallKitUserInfo } from '../bean/CallKitUserInfo';
import { RTCTokenInfo } from '../interfaces/RTCConfigProvider';
import { CallInfoProvider } from '../interfaces/CallInfoProvider';

export class CallKitCache {
  private userInfoMap: Map<string, CallKitUserInfo> = new Map();
  private groupInfoMap: Map<string, CallKitGroupInfo> = new Map();
  rtcTokenInfo: Map<string, RTCTokenInfo> = new Map();
  provider: CallInfoProvider | null = null;

  init(): void {
    this.cleanUp();
  }

  insertUser(user: CallKitUserInfo | null): void {
    if (user) {
      this.userInfoMap.set(user.userId, user);
    }
  }

  insertGroup(groupId: string, groupInfo: CallKitGroupInfo | null): void {
    if (groupId.length > 0 && groupInfo) {
      this.groupInfoMap.set(groupId, groupInfo);
    }
  }

  getUser(userId: string | null): CallKitUserInfo | null {
    return userId ? this.userInfoMap.get(userId) ?? null : null;
  }

  getUserByUid(uid: number): CallKitUserInfo | null {
    for (const user of this.userInfoMap.values()) {
      if (user.uid === uid) {
        return user;
      }
    }
    return null;
  }

  updateGroup(groups: CallKitGroupInfo[]): void {
    groups.forEach((group) => this.groupInfoMap.set(group.groupID, group));
  }

  updateUserInfo(users: CallKitUserInfo[]): void {
    users.forEach((user) => this.userInfoMap.set(user.userId, user));
  }

  async getUserInfoById(userId: string): Promise<CallKitUserInfo> {
    const cached = this.getUser(userId);
    if (cached) {
      return cached;
    }
    if (this.provider && userId.length > 0) {
      try {
        const users = await this.provider.asyncFetchUsers([userId]);
        this.updateUserInfo(users);
        const fetched = this.getUser(userId);
        if (fetched) {
          return fetched;
        }
      } catch (error) {
        ChatLog.e(`CallKit fetch user error: ${JSON.stringify(error)}`);
      }
    }
    const fallback = new CallKitUserInfo(userId);
    this.insertUser(fallback);
    return fallback;
  }

  async getUserInfosByIds(userIds: string[]): Promise<CallKitUserInfo[]> {
    const result: CallKitUserInfo[] = [];
    const missing: string[] = [];
    userIds.forEach((userId) => {
      const user = this.getUser(userId);
      if (user) {
        result.push(user);
      } else {
        missing.push(userId);
      }
    });
    if (missing.length > 0 && this.provider) {
      try {
        const fetched = await this.provider.asyncFetchUsers(missing);
        this.updateUserInfo(fetched);
      } catch (error) {
        ChatLog.e(`CallKit fetch users error: ${JSON.stringify(error)}`);
      }
    }
    missing.forEach((userId) => {
      const user = this.getUser(userId) ?? new CallKitUserInfo(userId);
      this.insertUser(user);
      result.push(user);
    });
    return result;
  }

  async getGroupInfoById(groupId: string): Promise<CallKitGroupInfo | null> {
    const cached = this.groupInfoMap.get(groupId);
    if (cached) {
      return cached;
    }
    if (this.provider) {
      try {
        const group = await this.provider.asyncFetchGroupInfo(groupId);
        if (group) {
          this.insertGroup(groupId, group);
          return group;
        }
      } catch (error) {
        ChatLog.e(`CallKit fetch group error: ${JSON.stringify(error)}`);
      }
    }
    const manager = ChatClient.getInstance().groupManager();
    const local = manager?.getGroup(groupId);
    if (local) {
      return this.saveGroup(local);
    }
    try {
      const remote = await manager?.fetchGroupFromServer(groupId);
      return remote ? this.saveGroup(remote) : null;
    } catch (error) {
      ChatLog.e(`CallKit fetch remote group error: ${JSON.stringify(error)}`);
      return null;
    }
  }

  private saveGroup(group: Group): CallKitGroupInfo {
    const info = new CallKitGroupInfo(group.groupId(), group.groupName(), group.groupAvatar());
    this.insertGroup(info.groupID, info);
    return info;
  }

  resetData(): void {
    this.userInfoMap.clear();
    this.rtcTokenInfo.clear();
  }

  cleanUp(): void {
    this.userInfoMap.clear();
    this.groupInfoMap.clear();
    this.rtcTokenInfo.clear();
  }
}
