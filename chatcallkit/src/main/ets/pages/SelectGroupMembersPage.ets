import { ChatClient, ChatLog, CursorResult } from '@easemob/chatsdk';
import { CallKitClient } from '../CallKitClient';
import { CallKitUserInfo } from '../bean/CallKitUserInfo';
import { CallType } from '../bean/CallType';
import { Constant } from '../bean/Constant';
import { CallKitWindow } from '../utils/CallKitWindow';

@ComponentV2
export struct SelectGroupMembersPage {
  pathStack: NavPathStack = new NavPathStack();
  @Local members: CallKitUserInfo[] = [];
  @Local selectedMembers: string[] = [];
  @Local loading: boolean = true;
  private existingMembers: string[] = [];
  private newCall: boolean = false;

  aboutToAppear(): void {
    if (CallKitWindow.isCallActive()) {
      CallKitWindow.updateForLightPage(getContext(this));
    }
    this.newCall = CallKitClient.rtcManager.participants.length === 0;
    this.existingMembers = this.newCall ? [CallKitClient.getCurrentUserID()] :
      CallKitClient.rtcManager.participants.map((user) => user.userId);
    this.loadMembers();
  }

  aboutToDisappear(): void {
    if (CallKitWindow.isCallActive()) {
      CallKitWindow.updateForCall(getContext(this));
    }
  }

  private async loadMembers(): Promise<void> {
    const manager = ChatClient.getInstance().groupManager();
    if (!manager) {
      this.loading = false;
      return;
    }
    const userIds: string[] = [];
    let cursor = '';
    try {
      do {
        const result: CursorResult<string> = await manager.fetchGroupMembers(CallKitClient.groupId, 50, cursor);
        result.getResult().forEach((userId) => {
          if (!userIds.includes(userId)) {
            userIds.push(userId);
          }
        });
        cursor = result.getNextCursor();
      } while (cursor.length > 0);
      this.members = await CallKitClient.cache.getUserInfosByIds(userIds);
    } catch (error) {
      ChatLog.e(`CallKit load group members error: ${JSON.stringify(error)}`);
      this.getUIContext().getPromptAction().showToast({ message: '群成员加载失败' });
    }
    this.loading = false;
  }

  private toggle(userId: string): void {
    if (this.existingMembers.includes(userId)) {
      return;
    }
    if (this.selectedMembers.includes(userId)) {
      this.selectedMembers = this.selectedMembers.filter((id) => id !== userId);
    } else {
      this.selectedMembers = this.selectedMembers.concat(userId);
    }
  }

  private submit(): void {
    if (this.selectedMembers.length === 0) {
      return;
    }
    if (this.selectedMembers.length + this.existingMembers.length > Constant.MAX_NUMBER_OF_CHANNEL) {
      this.getUIContext().getPromptAction().showToast({
        message: `超过最大限制人数${Constant.MAX_NUMBER_OF_CHANNEL}`
      });
      return;
    }
    if (this.newCall) {
      CallKitClient.inviteeUsers = this.selectedMembers.slice();
      CallKitClient.sendInviteMsg();
      this.pathStack.replacePathByName('MultiCallPage', null);
    } else {
      CallKitClient.isComingCall = false;
      CallKitClient.signalingManager.sendInviteMsg(this.selectedMembers, CallType.GROUP_CALL);
      this.pathStack.pop();
    }
  }

  private back(): void {
    if (this.newCall) {
      CallKitClient.exitCall();
    }
    this.pathStack.pop();
  }

  build() {
    NavDestination() {
      Column() {
        Row() {
          Image($r('app.media.callkit_array_left'))
            .width(28)
            .height(28)
            .onClick(() => this.back())
          Text('选择群成员')
            .fontSize(20)
            .fontColor('#171A1C')
            .margin({ left: 16 })
            .layoutWeight(1)
          Button(`${this.newCall ? '呼叫' : '添加'}(${this.selectedMembers.length})`)
            .enabled(this.selectedMembers.length > 0)
            .backgroundColor(this.selectedMembers.length > 0 ? '#009EFF' : '#C8CDD0')
            .onClick(() => this.submit())
        }
        .width('100%')
        .height(56)
        .padding({ left: 16, right: 16 })
        .margin({ top: 44 })

        if (this.loading) {
          LoadingProgress()
            .width(40)
            .height(40)
            .margin({ top: 80 })
        } else {
          List() {
            Repeat<CallKitUserInfo>(this.members)
              .each((member: RepeatItem<CallKitUserInfo>) => {
                ListItem() {
                  Row() {
                    Image(member.item.avatar ? member.item.avatar : $r('app.media.callkit_default_avatar'))
                      .width(44)
                      .height(44)
                      .borderRadius(4)
                      .objectFit(ImageFit.Cover)
                    Text(member.item.getName())
                      .fontSize(16)
                      .fontColor('#171A1C')
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                      .layoutWeight(1)
                      .margin({ left: 12 })
                    Image(this.existingMembers.includes(member.item.userId) ? $r('app.media.callkit_checkbox_available') :
                      this.selectedMembers.includes(member.item.userId) ? $r('app.media.callkit_checkbox_select') :
                        $r('app.media.callkit_checkbox_unselect'))
                      .width(24)
                      .height(24)
                  }
                  .width('100%')
                  .height(64)
                  .padding({ left: 16, right: 16 })
                  .onClick(() => this.toggle(member.item.userId))
                }
              })
              .key((user: CallKitUserInfo) => user.userId)
              .virtualScroll()
          }
          .layoutWeight(1)
          .divider({ strokeWidth: 0.5, color: '#E3E6E8', startMargin: 72, endMargin: 16 })
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#F9FAFA')
    }
    .hideTitleBar(true)
    .onBackPressed(() => {
      this.back();
      return true;
    })
    .onReady((context: NavDestinationContext) => {
      this.pathStack = context.pathStack;
    })
  }
}

@Builder
export function SelectGroupMembersPageBuilder() {
  SelectGroupMembersPage()
}
