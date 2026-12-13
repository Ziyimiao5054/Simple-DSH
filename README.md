<p align="center">
  <img src="docs/logo.svg" width="96" alt="SimpleDSH 图标">
</p>

<h1 align="center">SimpleDSH</h1>

<p align="center"><b>简体中文</b> · <a href="README.en.md">English</a></p>

把 DeepSeek Harness 装进 Android 手机。界面用 Flutter 写，引擎跑在 PRoot 里的
Linux 上，装一个 APK 就能使用。

- 系统：Android 8.0 起
- 权限：通知、前台服务、文件读写；手机操控另外要无障碍，虚拟屏要 Shizuku
- 开始用之前需要一个模型 API Key，DeepSeek 或别的兼容提供商都行

<table>
<tr>
<td align="center"><img src="docs/logo.svg" width="230" alt="主页"><br/><sub>主页</sub></td>
<td align="center"><img src="docs/logo.svg" width="230" alt="模型菜单"><br/><sub>模型与思考等级</sub></td>
<td align="center"><img src="docs/logo.svg" width="230" alt="会话抽屉"><br/><sub>会话抽屉</sub></td>
<td align="center"><img src="docs/logo.svg" width="230" alt="设置"><br/><sub>设置</sub></td>
</tr>
</table>

截图还没放进去，位置在 `docs/screenshots/`，按 `1-home.png`、`2-model.png`、`3-drawer.png`、
`4-settings.png` 命名即可替换。

## 和 dsh-go 的区别

从 [dsh-go](https://github.com/ccch1mneyyy/dsh-Go) 改出来的独立项目：去掉陪伴、社交和
STT/TTS等对技术人群无用途的功能，只留 agent 能力，并且重写了原版的伪玻璃页面，改用真实液态玻璃渲染，性能重做。

删掉的东西：

| 功能 | 现状 |
|---|---|
| 酒馆 | 包和入口都没了 |
| 论坛、社区页 | 页面和入口都删了 |
| 门廊社交、鲸屿、分享码 | 没文件也没入口 |
| 桌宠 | 没有渲染入口 |
| 更新检查 | 没有独立页面 |
| iOS、鸿蒙 | 工程和平台脚本都删了 |
| UI 测试与截图 | goldens 目录删了 |

代码里还留着的：

| 残留 | 说明 |
|---|---|
| 通知灵动岛 | `ui/plugins/islands/`，没接入口 |
| 主题包 | `themes/theme_pack.dart`，选择入口已关 |
| 语音通话、STT、TTS | 入口删了，协议层还在 |

## 界面

视觉照着 [FlClash](https://github.com/chen08209/FlClash) 做：液态玻璃、扁平回落、
按钮按下放大和拖动拉伸。分段切换可以点也可以拖着换。所有枚举型设置都改成了从当前值
上展开的菜单，模型直接平铺，思考等级收在二级。抽屉底部不再有「本机 · 运行中」那行，
空对话页的问候语改为dsh原版。

## 功能

- 对话：流式回答、思考过程折叠、工具调用与步骤详情、引用、复制
- 附件：图片、音视频、文档、工作区文件
- 会话：按工作区分组，置顶、归档、多选、全文搜索
- 模型：顶栏和输入框共用一份菜单
- 引擎：内置跑在 PRoot 里，也可以连远程主机；起不来时给原因，不白屏
- 手机操控：无障碍读屏和点击、截图、应用名单、不打扰模式、Android Shell、手机技能
- 其他：计划任务、插件、技能、子代理、用量统计、内置网页端

## 使用

1. 装 APK，选连本机引擎还是远程主机
2. 本机引擎按引导初始化一次运行时，然后填 API Key
3. 顶栏胶囊选模型和思考等级，输入框提问
4. 手机操控相关的功能要去系统设置里手动给无障碍权限

## 构建

Flutter 3.50 以上、JDK 21 以上，Android SDK 和 NDK 的版本见
`SimpleDSH/app/android/app/build.gradle.kts`。

```bash
cd SimpleDSH/app
flutter pub get
flutter analyze
flutter test

cd ..
bash tooling/build-apk.sh -f arm64 --no-companion
# 产物 SimpleDSH/app/build/app/outputs/flutter-apk/app-arm64-release.apk
```

引擎的 Linux 运行时（Ubuntu rootfs、Node、proot）要在 x86_64 的 Linux 上单独组，
放在 `SimpleDSH/runtime/out/arm64-v8a/`，仓库里不带这些二进制。

## 已知限制

- 本仓库引擎不再支持打包 armv7a 版本的安装包（Node 24 起不再提供 armv7l 的预编译二进制）。

## 贡献

如果您在使用本项目中出现了一些问题，请您通过 GitHub issue 提出。如果您有意愿参与贡献，请通过 GitHub 提交 pull request。

规范：为了保持本项目开发的初衷，请不要在 issue 提出任何加入娱乐性功能的要求，也不要提交任何添加娱乐功能的 PR。

## 参考

- [FlClash](https://github.com/chen08209/FlClash)：界面参考。`prism_ui`（GPL-3.0）以源码
  内嵌在 `SimpleDSH/packages/prism_ui/`
- [dsh-go](https://github.com/ccch1mneyyy/dsh-Go)：原项目
- [DeepSeek Harness](https://github.com/deepseek-ai)：引擎
- Phase（MIT，作者授权）：无障碍与虚拟屏
- 其余第三方组件见 `SimpleDSH/THIRD_PARTY_NOTICES.md`

## 许可证

[AGPL-3.0](LICENSE)。内嵌的 `prism_ui` 是 GPL-3.0，GPLv3 与 AGPLv3 可以组合，见 GPLv3 §13。

## 声明

个人项目，和 DeepSeek 官方无关联。DeepSeek、DeepSeek Harness、dsh-go这些名字归各自所有者。

---

出问题自己担。