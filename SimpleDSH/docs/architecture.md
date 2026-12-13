# 架构

SimpleDSH 是单端 Android 应用：Flutter 界面 + Dart 客户端 + 打补丁的 DSH 引擎（跑在 PRoot 的
Linux 运行时里），原生层用 Kotlin 提供文件、无障碍、通知与外壳能力。

## 分层

| 层 | 位置 | 职责 |
|---|---|---|
| 界面 | `app/lib/ui/` | 页面、抽屉、对话框、玻璃与动效；主题在 `app/lib/ui/theme/` |
| 状态 | `app/lib/state/` | Riverpod 控制器：会话、模型、设置、文件、手机操控 |
| 客户端 | `packages/dsh_client/` | 与引擎的 JSON-RPC 协议、Mux、文件字节流 |
| 桥 | `runtime/bridge/dsh-go-bridge/` | Node 侧桥接与打包 |
| 引擎 | `runtime/` | DSH 版本锁、补丁、运行时组装（PRoot rootfs + Node） |
| 原生 | `app/android/app/src/main/kotlin/` | 文件通道、无障碍、快捷方式、前台服务、桌面图标别名 |

## 关键通道

- `dsh/files`：宿主文件读写、`resolveGuest`、保存与分享、PDF 页
- 手机操控：无障碍服务 + 可选 Shizuku 特权虚拟屏；名单与「始终不打扰」在 `state/phone_*`
- 插件座位：`app/lib/plugins/seams/`（原生适配器 → Web 岛 → 打开网页）
- 快捷键与别名：`res/xml/shortcuts.xml` 与 manifest 的 `activity-alias`

## 设计文档索引

`docs/design/` 下的长期稿（过程稿不入库）：

| 文档 | 主题 |
|---|---|
| [bridge-contract.md](design/bridge-contract.md) | 桥与客户端的契约 |
| [delta-update.md](design/delta-update.md) | 增量更新 |
| [dsh-ui-live-cards.md](design/dsh-ui-live-cards.md) | 实时卡片 |
| [dsh-ui-rich-replies.md](design/dsh-ui-rich-replies.md) | 富文本回复 |
| [libraries-fx.md](design/libraries-fx.md) | 动效库与特效 |
| [media-generation.md](design/media-generation.md) | 图像与视频生成 |
| [native-plugins-protocol.md](design/native-plugins-protocol.md) | 原生插件协议 |
| [native-plugins-views.md](design/native-plugins-views.md) | 原生插件视图 |
| [phone-control.md](design/phone-control.md) | 手机操控 |
| [phone-runtime.md](design/phone-runtime.md) | 手机上的引擎运行时 |
| [plugin-config.md](design/plugin-config.md) | 插件配置表单 |
| [plugin-seams.md](design/plugin-seams.md) | 插件座位与缝合点 |
| [polish-guide.md](design/polish-guide.md) | 观感与打磨准则 |
| [sharing.md](design/sharing.md) | 分享、回放与外链 |
| [usage-metrics.md](design/usage-metrics.md) | 用量统计与令牌账本 |

以下设计稿描述的功能已从本仓库移除，仅作历史参考：[companion.md](design/companion.md)、
[companion-social.md](design/companion-social.md)、[pets.md](design/pets.md)、
[roleplay.md](design/roleplay.md)、[workshop.md](design/workshop.md)、
[whale-island.md](design/whale-island.md)、[theme-packs.md](design/theme-packs.md)、
[voice-speech.md](design/voice-speech.md)。
