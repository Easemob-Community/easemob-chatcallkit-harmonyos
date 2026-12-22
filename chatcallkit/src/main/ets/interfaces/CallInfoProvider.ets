import { CallKitGroupInfo } from '../bean/CallKitGroupInfo';
import { CallKitUserInfo } from '../bean/CallKitUserInfo';

export interface CallInfoProvider {
  asyncFetchUsers(userIds: string[]): Promise<CallKitUserInfo[]>;
  asyncFetchGroupInfo(groupId: string): Promise<CallKitGroupInfo | null>;
}
