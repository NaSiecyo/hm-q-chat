# QQ Watch — 鸿蒙手表上的 QQ（NapCat 驱动）

一个跑在 HarmonyOS 手表上的 QQ 客户端：手表只做界面和收发，真正的 QQ 登录与协议由电脑（或服务器）上的
[NapCat](https://github.com/NapNeko/NapCatQQ) 负责，两端通过 OneBot 11 协议通信。

**一套 HAP，兼容 HarmonyOS 5.0（API 12）到 7.0（API 26）**：最低安装版本固定为 API 12，代码只使用
API 12 起就存在的接口，因此同一个安装包可以装到 5 / 6 / 7 各代手表上。

## 版本兼容

| 系统版本 | API | 状态 | 说明 |
| --- | --- | --- | --- |
| HarmonyOS 5.0 | 12 | 最低支持 | `compatibleSdkVersion` 锁定此版本 |
| HarmonyOS 5.1 | 18 | 兼容 | 无需额外配置 |
| HarmonyOS 6.0 | 20 | 兼容 | 无需额外配置 |
| HarmonyOS 7.0 | 26 | 兼容 | `targetSdkVersion` 仍为 12，按兼容行为运行 |

## 功能

**会话**
- 好友 / 群聊 / 最近消息合并排序，未读角标与未读总数，连接状态点
- 本地搜索：按会话名即时过滤
- 长按会话：置顶 / 消息免打扰 / 标记已读 / 删除会话
- 置顶会话带强调色竖条排在最前，免打扰会话带「静」标记

**消息**
- 文字收发；进入会话拉取最近 30 条历史，之后 WebSocket 实时推送
- 图片消息内联显示，点击全屏预览
- 语音消息点击播放（AVPlayer），播放中显示「■ 播放中」
- 语音发送（尽力）：输入区「＋ → 🎤 按住说话」录音，停止后以 base64 `record` 段发出；能否被接受取决于 NapCat 版本
- 引用回复：发送带 OneBot `reply` 段，本地显示引用条
- 转发：长按文字消息 →「转发」，选择当前账号下的另一个会话直接发出
- 合并转发：同一菜单「合并转发」以聊天记录卡片发出；收到的聊天记录卡片可点击查看内容
- 聊天记录搜索：会话菜单「搜索聊天记录」，按关键词过滤当前会话
- 撤回：自己的消息可撤回；收到 `friend_recall` / `group_recall` 通知后原消息变为「已撤回」
- 长按消息：复制 / 转发 / 回复 / ＠TA / 戳一戳 / 撤回 / 删除本地
- 群聊显示发送者名片，表情显示为 `[表情]`，文件 / 视频显示占位符

**群聊**
- 群成员列表：搜索成员、显示群主 / 管理身份
- @ 成员：消息菜单「＠TA」或「⋯ → 群成员」选择，发送时带 OneBot `at` 段，本地显示「＠昵称」角标
- @ 全体成员：群成员页顶部一键选择（服务端要求管理员权限）
- 群公告：会话菜单「群公告」查看最近公告

**多账号**
- 设置页可切换 / 新增 / 删除 / 重命名账号，每个账号独立保存 WebSocket、HTTP 地址与令牌
- 会话与消息缓存按账号隔离，切换账号时自动断开并重连、加载对应缓存

**输入与提醒**
- 快捷短语（收到 / 好的 / 稍等 / 在路上 / 哈哈 / 晚安）一键填入
- 常用 emoji 一键插入
- 新消息振动，免打扰会话不振动，可在设置页关闭
- 本地缓存：会话与最近 400 条消息写入 preferences，重启后仍在

## 界面设计

- **配色**：深色底（`#06070B`）+ 品牌蓝 `#2AA8FF` / 靛紫 `#6C5CE7` 渐变强调色，全部集中在
  `resources/base/element/color.json`。
- **头像**：按名称哈希取 6 种颜色之一（`common/Ui.ets`），同一会话颜色稳定，列表更容易扫读。
- **首页**：品牌头 + 状态光点 + 未读渐变胶囊 + 胶囊搜索框 + 56px 会话行；置顶有强调竖条，免打扰降透明度。
- **聊天页**：非对称气泡（自己的右下角收窄）、每 5 分钟一条时间分隔、引用条、图片卡片、胶囊输入框 + 圆形发送键。
- **设置页**：账号 / 连接 / 提醒 / 数据四张卡片，底部渐变主按钮。
- **弹层**：统一遮罩、圆角 22、顶部拖拽条、阴影，操作项等宽。

## 用到的 OneBot 11 接口

| 用途 | 接口 |
| --- | --- |
| 账号信息 | `get_login_info` |
| 联系人与群 | `get_friend_list`、`get_group_list` |
| 群成员 | `get_group_member_list` |
| 历史消息 | `get_friend_msg_history`、`get_group_msg_history` |
| 发送 | `send_private_msg`、`send_group_msg`（`message` 为分段数组：`text` / `reply` / `at` / `record`） |
| 撤回 | `delete_msg` |
| 合并转发 | `send_private_forward_msg`、`send_group_forward_msg`、`get_forward_msg` |
| 群公告 | `get_group_notice` |
| 戳一戳 | `send_poke` |
| 事件 | 正向 WebSocket：`post_type=message`、`post_type=notice`（`friend_recall` / `group_recall`） |

语音播放依赖 NapCat 在 `record` 段里给出的 `url`；没有 `url` 时显示为不可播放的占位。

## 多账号与缓存隔离

- 账号信息保存在 preferences 的 `profiles` 列表与 `activeProfile` 键中，旧版单账号配置会自动迁移成「默认账号」。
- 每个账号的会话 / 消息分别写入 `chats_<profileId>` 与 `messages_<profileId>`，切换账号只换 AppStorage 里的快照，互不覆盖。
- 切换后立即断开旧连接，若新账号地址完整则自动重连。

## 兼容性设计

- **只用 API 12 起可用的接口**：`@kit.NetworkKit`（webSocket / http）、`@kit.ArkData`（preferences）、
  `@kit.BasicServicesKit`（deviceInfo / pasteboard）、`@kit.SensorServiceKit`（vibrator）、
  `@kit.MediaKit`（AVPlayer）、`@kit.ArkUI`（promptAction / router）、`AppStorage`。
- **版本差异集中在一个文件**：[Compat.ets](entry/src/main/ets/common/Compat.ets) 负责系统 API 探测、
  Toast、剪贴板、振动、页面跳转。
- **运行时可观测**：设置页底部显示「系统 API xx · HarmonyOS x · 兼容 5.0–7.0」。

## 架构

```
┌────────────────────┐   WebSocket（正向，接收消息/撤回事件）   ┌──────────────────┐   NTQQ 协议   ┌────────┐
│  QQ Watch (手表)    │ ────────────────────────────────────▶ │  NapCat (电脑)    │ ───────────▶ │  QQ    │
│  ArkTS / ArkUI      │ ◀──────────────────────────────────── │  OneBot 11 实现   │ ◀─────────── │ 服务器  │
│  entry 模块         │   HTTP（发送/撤回/戳一戳/拉列表/历史）    │                  │              └────────┘
└────────────────────┘ ◀──────────────────────────────────── └──────────────────┘
```

## NapCat 侧配置

1. 安装并启动 NapCat（Windows 一键包或 Docker），扫码登录 QQ。
2. 打开 NapCat WebUI → **网络配置**，新建两个服务器（token 两处保持一致）：
   - **HTTP 服务器**：端口 `3000`
   - **正向 WebSocket 服务器**：端口 `3001`
3. 确认手表与电脑在同一局域网，并在电脑防火墙放行 `3000`、`3001`。
4. 手表 App → 右上角「设置」，填写 WebSocket / HTTP 地址与访问令牌。
5. 点「保存并连接」，返回首页即可看到好友与群。

多账号：在设置页「账号 → 切换」里新增账号，填另一个 NapCat 实例的地址即可。

> 手表端不走 QQ 登录，**登录态完全由 NapCat 持有**；手表只是 OneBot 11 的一个客户端。

## 构建与运行

1. 安装 **DevEco Studio 5.0** 及以上（API 12 SDK 就够）。
2. `File → Open` 选择本目录，等待 ohpm 同步完成。
3. `Project Structure → Signing Configs` 勾选自动签名（需要华为账号）。
4. 连接真机手表或选择 wearable 模拟器，运行 `entry`。

工程只声明 `deviceTypes: ["wearable"]`，手机 / 平板不会安装。

## 版本回归清单

| 版本 | 重点检查 |
| --- | --- |
| HarmonyOS 5.0 (API 12) | 连接 / 收发、键盘不遮挡输入框、语音播放、圆形表盘安全区 |
| HarmonyOS 5.1 (API 18) | 同上，另看 Toast、剪贴板、页面返回 |
| HarmonyOS 6.0 (API 20) | 冷启动、图标与启动页、断网重连、振动 |
| HarmonyOS 7.0 (API 26) | 页面跳转、深色主题、字体缩放、权限弹窗、图片与语音加载 |

## 目录结构

```
qq-watch/
├── AppScope/                      # 应用级配置与图标
├── build-profile.json5            # 兼容 5.0(12) ~ 7.0(26)，target 固定 5.0(12)
├── entry/
│   └── src/main/
│       ├── module.json5           # entry 模块、权限（INTERNET / VIBRATE / MICROPHONE）
│       ├── ets/
│       │   ├── entryability/      # 启动、恢复账号与缓存、发起连接
│       │   ├── model/Models.ets   # OneBot 11 数据结构 + 本地模型
│       │   ├── service/
│       │   │   ├── OneBotService.ets   # WS 事件流 + HTTP API + 重连 + 撤回/戳一戳/群成员
│       │   │   ├── ChatStore.ets       # 按账号隔离的会话/消息缓存
│       │   │   └── SettingsStore.ets   # 多账号配置与振动开关
│       │   ├── common/
│       │   │   ├── Compat.ets          # 5/6/7 差异 seam
│       │   │   ├── VoicePlayer.ets     # AVPlayer 语音播放
│       │   │   ├── VoiceRecorder.ets   # AVRecorder 录音 + base64
│       │   │   └── Format.ets
│       │   └── pages/             # Index / Chat / Settings / Members
│       └── resources/             # 字符串、颜色、图标
└── README.md
```

## 已知限制

- **实时语音（语音通话）不支持**：OneBot 11 和 NapCat 都没有通话信令接口，只能收发语音消息，
  无法建立实时语音/视频通话；这需要 QQ 官方客户端协议，超出了 NapCat 的能力范围。
- **图片只收不发**：手表端不提供相册选择。
- **语音只播放收到的**：依赖 NapCat 给出的 `record.url`；录音发送是**尽力尝试**——手表录 AAC/m4a、
  以 `base64://` 交给 NapCat，部分版本会拒收或不做 silk 转码，失败时提示「该 NapCat 不接受手表录音」。
- **合并转发是单节点**：一次转发一条文本，多选消息合并成一张卡片未实现。
- **群文件未支持**：NapCat 的群文件接口在各版本间不统一，暂不接入。
- 手机上自己发出的消息不会即时出现在手表会话里，重新进入会话时通过历史接口补齐。
- 访问令牌与消息缓存都以明文存放在应用 preferences 中；**不要把 NapCat 的端口暴露到公网**。

## 说明

本机没有 HarmonyOS SDK / DevEco 环境，工程未做编译验证；已完成的是工程结构、JSON/资源一致性、ArkTS
源码静态检查，以及 5 / 6 / 7 的 API 使用面审计。首次在 DevEco Studio 打开时如遇 SDK 小版本差异，
按提示修改即可。
