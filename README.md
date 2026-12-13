<p align="center">
  <img src="docs/logo.svg" width="96" alt="SimpleDSH 图标">
</p>

<h1 align="center">SimpleDSH · 手机上的 DeepSeek Harness</h1>

<p align="center"><b>简体中文</b> · <a href="README.en.md">English</a></p>

Android 应用，把 DeepSeek Harness 连同它需要的 Linux 运行时一起装进口袋：
Flutter 写的界面、Dart 写的客户端、跑在 PRoot 里的引擎，一个 APK 装完即用。

- 适用设备：Android 手机 / 平板（arm64-v8a 真机已验证），x64 仅模拟器
- 最低系统：Android 8.0（`minSdk 26`）
- 需要权限：通知、前台服务、文件读写；手机操控另需无障碍与（可选）Shizuku
- 前置条件：一个可用的模型 API Key（DeepSeek 或其他兼容渠道）

<table>
<tr>
<td align="center"><img src="docs/logo.svg" width="230" alt="主页（截图待补）"><br/><sub>主页 · 待补图</sub></td>
<td align="center"><img src="docs/logo.svg" width="230" alt="模型菜单（截图待补）"><br/><sub>模型与思考等级 · 待补图</sub></td>
<td align="center"><img src="docs/logo.svg" width="230" alt="会话抽屉（截图待补）"><br/><sub>会话抽屉 · 待补图</sub></td>
<td align="center"><img src="docs/logo.svg" width="230" alt="设置（截图待补）"><br/><sub>设置 · 待补图</sub></td>
</tr>
</table>

> 截图按 `docs/screenshots/1-home.png`、`2-model.png`、`3-drawer.png`、`4-settings.png` 预留位置，文件放进去即可替换。

## 与原项目 dsh-go 的差异

本仓库基于 [dsh-go](https://github.com/ccch1mneyyy/dsh-Go) 改造为独立项目：**删掉陪伴类与社交功能、STT/TTS 与 iOS/鸿蒙两端，只保留 agent 能力，同时重写界面、优化性能**。下面逐项列清改了什么——包括**还没清干净的残留**，不粉饰。

### 已删除

| 功能 | 现在的情况 |
|---|---|
| 酒馆（tavern） | 整个 Dart 包与全部入口移除；`ui/`、`state/` 下已无相关文件 |
| 论坛 | 页面文件与「全部功能」里的入口一并删除 |
| 社区页 | 同论坛，页面与入口都不在了 |
| 门廊社交 | 无文件、无入口 |
| 鲸屿 | 无文件、无入口 |
| 分享码 | 无文件、无入口 |
| 桌宠 | 无渲染入口（只剩一个 seam 适配器 `plugins/seams/adapters/pet_adapter.dart`，不参与 UI） |
| 更新检查 | 无独立页面与入口 |
| iOS 端 | `app/ios`、`tooling/ios` 移除 |
| 鸿蒙端 | `app/ohos`、`tooling/ohos` 移除 |
| UI 测试与截图 | `app/goldens`、`app/test/goldens` 已删 |

### 还没清干净的残留（后续清理）

| 残留 | 说明 |
|---|---|
| `runtime/ios`、`runtime/ohos` | 只剩运行时脚本（78 + 328 个文件），UI 完全不引用 |
| 通知灵动岛 | `ui/plugins/islands/*` 仍在，未接入口 |
| 主题包 | `themes/theme_pack.dart` 仍在 |
| 语音通话 / STT / TTS | 顶栏 Call 键与「+」菜单里的通话项仍在，需语音插件才出现 |
| 精简模式 | `feature_catalog.dart` 里仍有它的取用逻辑（社区已被拿掉） |

### 优化

- **玻璃改成一次捕获**：从「每块玻璃各跑一遍高斯模糊」改成 FlClash 的做法——整棵树每帧只捕获一次背景，每块玻璃在自己的着色器里采样。`lib` 里现在只剩 1 个 `BackdropFilter`（Skia 回落路径），Impeller 下走 `progressive_blur.frag`。
- **抽屉不再掉帧**：整屏抽屉面板不再是玻璃（`blurSigma: 0`），滑入与滚动不再每帧重捕获整屏——这是之前掉到约 10fps 的直接原因。
- **设置卡片零开销**：分组卡片与行改成纯色面，不建 pane、不采样、不投影，一个设置页少掉 N 次捕获。
- **滑块不再卡顿**：分段切换的滑块从玻璃件改成画出来的扁平玻璃，拖动时只是搬一个矩形；拖动途中不再 `setState`。
- **按压手感对齐参考实现**：放大倍数按按钮自身的边长算（`min(25%, 16/边长)`），松手等抬起量涨满再落，在列表里按下也不再延迟 90ms。
- **刷新率不再掉回 60Hz**：空闲时也保持 120Hz（`max` / `auto` / `system` 三档可选），实测 `mActiveModeId` 稳定为 2。
- **按钮少一层合成**：可用态不再套 `Opacity`，玻璃采样基准干净一层。

### UI 重写

- **视觉语言换成 FlClash 那一套**：液态玻璃、扁平回落、只留一道发丝描边（去掉顶边高光）、按钮按下放大 + 拖动拉伸。
- **分段切换可拖**：类 iOS 的滑块可以点、也可以按住拖动切换，6dp 即跟手。
- **全部改成菜单**：语言、字号、刷新率、玻璃效果、启动模式、Linux 代理、引擎枚举字段、新建对话的「模式 / 权限」——都从当前值上展开菜单，不再另开页面或面板。
- **模型选择菜单化**：模型直接平铺在第一层，**思考等级**收在二级展开。
- **抽屉重做**：删掉底部「本机 · 运行中」整行；「新对话」保持原来的蓝底、只加外层描边；两颗圆钮换成玻璃按钮。
- **空对话页**：删掉「今天想做点什么？」这类问候语，保留建议卡与工作区胶囊。
- **搜索框**：从阴影样式改成只描边 + 高光的扁平玻璃。

### 保留

- 会话、消息、流式输出、思考过程折叠
- 工具调用与权限审批
- 终端与文件（工作区浏览、文件分享）
- 手机控制：无障碍读屏与点击、浮层、应用名单、不打扰模式（Shizuku）、Android Shell、手机技能
- 远程主机与连接管理
- 模型与渠道管理、用量统计
- 插件、技能、子代理、计划任务、网页端
- 上面没列出的 DeepSeek Harness 原生功能

## 功能

### 对话

- 流式回答、思考过程折叠、工具调用与步骤详情、消息引用与复制。
- 附件：图片、音视频、文档与工作区文件；发送前可预览与移除。
- 会话：抽屉里按工作区分组，支持置顶、归档、多选批量移动/删除、全文搜索。
- 输入框下方一颗胶囊显示当前模型与思考等级，点开即是菜单。

### 模型与思考等级

- 顶栏与输入框共用一份菜单：**模型直接平铺**，点一下即切换；**思考等级**收在二级，展开选档。
- 换模型时保留原档位（新模型支持的话），否则用它自己的默认档。
- 完整模型面板（渠道、描述、价格、只读状态）仍可从菜单进入。

### 引擎

- 引擎随包内置，跑在 PRoot 的 Linux 环境里；也可以连远程主机。
- 设置里可改模型渠道与 Key、Linux 环境、引擎自身的字段（按 schema 生成表单）。
- 安全模式：引擎起不来时给出可操作的原因，而不是一片空白。

### 手机操控

- 无障碍读屏与点击、屏幕截图、应用名单与「始终允许」。
- 不打扰模式（特权虚拟屏），需要 Shizuku。
- Android Shell、手机技能、解除限制引导。

### 界面

- 液态玻璃：顶栏、按钮、搜索框、对话框；玻璃关闭时退回描边 + 纯色填充。
- 按压手感：按下放大、按住拖动跟手拉伸、松手回弹。
- 类 iOS 的分段切换：可点、可拖动切换，滑块跟手。
- 抽屉、弹层、页面切换都有统一的动效语言；性能档可整体降级。

### 其他

- 计划任务、插件管理（清单 / 市场 / 详情）、技能、子代理、用量统计。
- 网页端：内置 Web 界面，可在浏览器里操作同一个引擎。

## 使用

1. 安装 APK，首次启动会让你选择连接方式（内置引擎 / 远程主机）。
2. 内置引擎：按引导完成运行时初始化，然后填入模型 API Key。
3. 进入对话，顶栏胶囊选模型与思考等级，输入框开始提问。
4. 手机操控相关功能需要在系统设置里手动授予无障碍权限；不打扰模式还需要 Shizuku。

## 兼容性

| 项目 | 说明 |
|---|---|
| 目标设备（已验证） | arm64-v8a Android 手机（Redmi K60 / HyperOS，1440×3200 @120Hz） |
| 系统版本 | Android 8.0 及以上 |
| 分发方式 | 非 Google Play（`targetSdk 28` 是刻意选择，见 `SimpleDSH/docs/architecture.md`） |
| 其他架构 | x64 仅用于模拟器调试 |
| 其他机型 | 未逐一验证，手机操控依赖厂商无障碍实现，可能不可用 |

## 构建

需要 Flutter 3.50 及以上（Dart SDK `^3.13.4`）、JDK 21 及以上、Android SDK 与 NDK（版本见 `SimpleDSH/app/android/app/build.gradle.kts`）。

```bash
cd SimpleDSH/app
flutter pub get
flutter analyze
flutter test

# 打包（release，arm64；versionCode 取构建分钟，可覆盖安装）
cd ..
bash tooling/build-apk.sh -f arm64 --no-companion
# 产物：app/build/app/outputs/flutter-apk/app-arm64-release.apk
```

引擎的 Linux 运行时包（Ubuntu rootfs + Node + proot）需要在 x86_64 Linux 上单独组装，产物放在 `runtime/out/arm64-v8a/`；仓库里不含这些二进制。

## 已知限制

- 只有 Android 端。iOS / 鸿蒙的代码已从树中移除。
- 手机操控需要真机与厂商无障碍实现，模拟器上只能验证界面。
- 引擎字段的可用性取决于所连主机的 schema，界面按 schema 生成，不做硬编码。
- 部分设置项（刷新率、后台保活）与具体 ROM 相关，行为以实测为准。

## 路线图

- [x] Flutter 界面 + Dart 客户端 + 内置引擎整包
- [x] 液态玻璃与弹性按压的统一动效
- [x] 模型 / 思考等级 / 设置项全部改菜单
- [x] 会话抽屉、搜索、批量管理
- [x] 手机操控（无障碍、Shizuku、不丢静模式、Shell）
- [ ] 首页截图与英文文档补全
- [ ] 更多机型验证

## 参考与致谢

- **UI 参考：[FlClash](https://github.com/chen08209/FlClash)**
  界面的视觉语言、液态玻璃与弹性按压的实现思路都来自这个项目。其中 `prism_ui`（GPL-3.0）以源码内嵌方式放在 `SimpleDSH/packages/prism_ui/`，不是外部引用。
- **原项目：[dsh-go](https://github.com/ccch1mneyyy/dsh-Go)**
  本仓库是它的精简重写版：只保留 Android 一端，界面按 FlClash 的语言重做，并去掉了与手机无关的部分。
- **[DeepSeek Harness](https://github.com/deepseek-ai)**：引擎本体。
- **Phase**（MIT，作者授权）：手机操控部分的无障碍与虚拟屏实现。
- 界面图标来自 Material Symbols；字体与其余第三方组件见 `SimpleDSH/THIRD_PARTY_NOTICES.md`。

## 许可证

本项目以 [AGPL-3.0](LICENSE) 发布。内嵌的第三方代码按各自许可使用：

- `SimpleDSH/packages/prism_ui/`：GPL-3.0（GPLv3 与 AGPLv3 可组合，见 GPLv3 §13）
- Phase：MIT（作者授权）
- 其余见 `SimpleDSH/THIRD_PARTY_NOTICES.md`

## 声明

本项目为个人独立开发，与 DeepSeek 官方不存在隶属、合作、授权或背书关系。
「DeepSeek」「DeepSeek Harness」等名称归其所有者所有，此处仅用于说明软件用途。

---

使用本软件产生的任何设备、数据或账号损失，由使用者自行承担。
