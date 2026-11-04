/**
 * Every action the NapCat public API index documents, with a JSON parameter
 * template. The debug page renders this list, so any endpoint the running
 * NapCat exposes can be called from the watch even without a dedicated screen.
 */
export class ApiItem {
  action: string;
  title: string;
  params: string;

  constructor(action: string, title: string, params: string) {
    this.action = action;
    this.title = title;
    this.params = params;
  }
}

export class ApiCatalog {
  /** Flat catalog grouped only for readability in source. */
  static all(): ApiItem[] {
    return [
      // 账号
      new ApiItem('get_login_info', '登录信息', '{}'),
      new ApiItem('get_status', '在线状态', '{}'),
      new ApiItem('get_version_info', '版本信息', '{}'),
      new ApiItem('bot_exit', '退出机器人', '{}'),
      new ApiItem('clean_cache', '清除缓存', '{}'),
      new ApiItem('set_self_longnick', '设置个性签名', '{"longNick": ""}'),
      new ApiItem('set_online_status', '设置在线状态', '{"status": 10}'),
      new ApiItem('set_qq_profile', '设置 QQ 资料', '{"nickname": ""}'),
      new ApiItem('set_qq_avatar', '设置 QQ 头像', '{"file": ""}'),
      new ApiItem('set_input_status', '设置输入状态', '{"user_id": 0, "event_type": 1}'),
      new ApiItem('get_clientkey', '客户端密钥', '{}'),
      new ApiItem('get_cookies', '获取 Cookies', '{}'),
      new ApiItem('get_csrf_token', '获取 CSRF Token', '{}'),
      new ApiItem('get_credentials', '获取凭证', '{}'),
      new ApiItem('get_rkey', '获取 Rkey', '{}'),
      new ApiItem('get_online_clients', '在线客户端', '{}'),

      // 好友
      new ApiItem('get_friend_list', '好友列表', '{}'),
      new ApiItem('get_friends_with_category', '分类好友列表', '{}'),
      new ApiItem('send_private_msg', '发送私聊', '{"user_id": 0, "message": "hi"}'),
      new ApiItem('send_like', '好友点赞', '{"user_id": 0, "times": 10}'),
      new ApiItem('set_friend_remark', '设置好友备注', '{"user_id": 0, "remark": ""}'),
      new ApiItem('delete_friend', '删除好友', '{"user_id": 0}'),
      new ApiItem('get_unidirectional_friend_list', '单向好友', '{}'),
      new ApiItem('friend_poke', '好友戳一戳', '{"user_id": 0}'),
      new ApiItem('get_friend_msg_history', '私聊历史', '{"user_id": 0, "count": 20}'),
      new ApiItem('mark_private_msg_as_read', '私聊已读', '{"user_id": 0}'),
      new ApiItem('forward_friend_single_msg', '转发好友单条', '{"user_id": 0, "message_id": ""}'),
      new ApiItem('get_profile_like', '资料点赞信息', '{}'),
      new ApiItem('fetch_emoji_like', '表情点赞信息', '{}'),
      new ApiItem('get_stranger_info', '陌生人信息', '{"user_id": 0}'),
      new ApiItem('set_friend_add_request', '处理好友申请', '{"flag": "", "approve": true}'),

      // 群
      new ApiItem('get_group_list', '群列表', '{}'),
      new ApiItem('get_group_info', '群信息', '{"group_id": 0}'),
      new ApiItem('get_group_info_ex', '群扩展信息', '{"group_id": 0}'),
      new ApiItem('send_group_msg', '发送群消息', '{"group_id": 0, "message": "hi"}'),
      new ApiItem('get_group_member_list', '群成员列表', '{"group_id": 0}'),
      new ApiItem('get_group_member_info', '群成员信息', '{"group_id": 0, "user_id": 0}'),
      new ApiItem('get_group_honor_info', '群荣誉', '{"group_id": 0}'),
      new ApiItem('get_group_shut_list', '群禁言列表', '{"group_id": 0}'),
      new ApiItem('get_group_at_all_remain', '剩余@全体次数', '{"group_id": 0}'),
      new ApiItem('get_group_system_msg', '群系统消息', '{}'),
      new ApiItem('get_group_ignored_notifies', '群通知忽略列表', '{}'),
      new ApiItem('set_group_kick', '踢出群成员', '{"group_id": 0, "user_id": 0}'),
      new ApiItem('set_group_ban', '群禁言', '{"group_id": 0, "user_id": 0, "duration": 600}'),
      new ApiItem('set_group_whole_ban', '全员禁言', '{"group_id": 0, "enable": true}'),
      new ApiItem('set_group_admin', '设置管理员', '{"group_id": 0, "user_id": 0, "enable": true}'),
      new ApiItem('set_group_card', '设置群名片', '{"group_id": 0, "user_id": 0, "card": ""}'),
      new ApiItem('set_group_name', '设置群名称', '{"group_id": 0, "group_name": ""}'),
      new ApiItem('set_group_leave', '退出群聊', '{"group_id": 0}'),
      new ApiItem('set_group_special_title', '专属头衔', '{"group_id": 0, "user_id": 0, "special_title": ""}'),
      new ApiItem('set_group_remark', '设置群备注', '{"group_id": 0, "remark": ""}'),
      new ApiItem('set_group_sign', '群签到', '{"group_id": 0}'),
      new ApiItem('group_poke', '群内戳一戳', '{"group_id": 0, "user_id": 0}'),
      new ApiItem('mark_group_msg_as_read', '群消息已读', '{"group_id": 0}'),
      new ApiItem('forward_group_single_msg', '转发群单条', '{"group_id": 0, "message_id": ""}'),
      new ApiItem('get_group_msg_history', '群历史消息', '{"group_id": 0, "count": 20}'),
      new ApiItem('set_group_portrait', '设置群头像', '{"group_id": 0, "file": ""}'),
      new ApiItem('get_essence_msg_list', '精华消息列表', '{"group_id": 0}'),
      new ApiItem('set_essence_msg', '设为精华', '{"message_id": 0}'),
      new ApiItem('delete_essence_msg', '取消精华', '{"message_id": 0}'),
      new ApiItem('get_group_ignore_add_request', '群申请忽略列表', '{}'),
      new ApiItem('set_group_add_request', '处理群申请', '{"flag": "", "approve": true}'),

      // 群公告（NapCat 带下划线）
      new ApiItem('_get_group_notice', '获取群公告', '{"group_id": 0}'),
      new ApiItem('_send_group_notice', '发布群公告', '{"group_id": 0, "content": ""}'),
      new ApiItem('_del_group_notice', '删除群公告', '{"group_id": 0, "notice_id": ""}'),

      // 消息
      new ApiItem('send_msg', '发送消息', '{"message_type": "private", "user_id": 0, "message": "hi"}'),
      new ApiItem('delete_msg', '撤回消息', '{"message_id": 0}'),
      new ApiItem('get_msg', '获取消息', '{"message_id": 0}'),
      new ApiItem('get_forward_msg', '合并转发内容', '{"message_id": ""}'),
      new ApiItem('send_private_forward_msg', '合并转发(私聊)', '{"user_id": 0, "messages": []}'),
      new ApiItem('send_group_forward_msg', '合并转发(群)', '{"group_id": 0, "messages": []}'),
      new ApiItem('send_poke', '戳一戳', '{"user_id": 0}'),
      new ApiItem('set_msg_emoji_like', '表情回应', '{"message_id": 0, "emoji_id": "128077"}'),
      new ApiItem('get_recent_contact', '最近联系人', '{"count": 10}'),
      new ApiItem('mark_msg_as_read', '标记消息已读', '{"message_id": 0}'),
      new ApiItem('_mark_all_as_read', '全部已读', '{}'),
      new ApiItem('get_record', '获取语音', '{"file": ""}'),
      new ApiItem('get_image', '获取图片', '{"file": ""}'),
      new ApiItem('can_send_image', '能否发图', '{}'),
      new ApiItem('can_send_record', '能否发语音', '{}'),
      new ApiItem('get_file', '获取文件', '{"file": "", "type": ""}'),
      new ApiItem('ocr_image', '图片 OCR', '{"image": ""}'),

      // 文件
      new ApiItem('get_group_root_files', '群根目录文件', '{"group_id": 0}'),
      new ApiItem('get_group_files_by_folder', '群子目录文件', '{"group_id": 0, "folder_id": ""}'),
      new ApiItem('get_group_file_system_info', '群文件系统信息', '{"group_id": 0}'),
      new ApiItem('get_group_file_url', '群文件链接', '{"group_id": 0, "file_id": "", "busid": 0}'),
      new ApiItem('upload_group_file', '上传群文件', '{"group_id": 0, "file": "", "name": ""}'),
      new ApiItem('delete_group_file', '删除群文件', '{"group_id": 0, "file_id": "", "busid": 0}'),
      new ApiItem('create_group_file_folder', '创建群文件夹', '{"group_id": 0, "name": ""}'),
      new ApiItem('delete_group_folder', '删除群文件夹', '{"group_id": 0, "folder_id": ""}'),
      new ApiItem('move_group_file', '移动群文件', '{"group_id": 0, "file_id": "", "target_dir": ""}'),
      new ApiItem('rename_group_file', '重命名群文件', '{"group_id": 0, "file_id": "", "current_parent_directory": "", "new_name": ""}'),
      new ApiItem('upload_private_file', '上传私聊文件', '{"user_id": 0, "file": "", "name": ""}'),
      new ApiItem('get_private_file_url', '私聊文件链接', '{"file_id": ""}'),
      new ApiItem('download_file', '下载文件', '{"url": ""}'),

      // AI / 其他
      new ApiItem('get_ai_characters', 'AI 角色列表', '{}'),
      new ApiItem('get_ai_record', 'AI 语音', '{"character": "", "group_id": 0, "text": ""}'),
      new ApiItem('send_group_ai_record', '发送群 AI 语音', '{"character": "", "group_id": 0, "text": ""}'),
      new ApiItem('ArkSharePeer', '分享联系人', '{"user_id": ""}'),
      new ApiItem('ArkShareGroup', '分享群', '{"group_id": ""}'),
      new ApiItem('get_mini_app_ark', '小程序卡片', '{}'),
      new ApiItem('get_doubt_friends_add_request', '可疑好友申请', '{}'),
      new ApiItem('get_collection_list', '收藏列表', '{}'),
      new ApiItem('create_collection', '创建收藏', '{}'),
      new ApiItem('fetch_custom_face', '自定义表情', '{}'),
      new ApiItem('get_guild_list', '频道列表', '{}'),
      new ApiItem('check_url_safely', 'URL 安全检查', '{"url": ""}'),
      new ApiItem('translate_en2zh', '英文翻译', '{"text": ""}'),
      new ApiItem('nc_get_user_status', '用户状态', '{"user_id": 0}'),
      new ApiItem('nc_get_packet_status', '数据包状态', '{}'),
      new ApiItem('get_robot_uin_range', '机器人 UIN 范围', '{}')
    ];
  }
}
