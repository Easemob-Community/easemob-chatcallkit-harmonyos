export class CallKitGroupInfo {
  groupID: string;
  groupName: string | null;
  groupAvatar: string | null;

  constructor(groupID: string, groupName: string | null = null, groupAvatar: string | null = null) {
    this.groupID = groupID;
    this.groupName = groupName;
    this.groupAvatar = groupAvatar;
  }

  getName(): string {
    return this.groupName && this.groupName.length > 0 ? this.groupName : this.groupID;
  }
}
