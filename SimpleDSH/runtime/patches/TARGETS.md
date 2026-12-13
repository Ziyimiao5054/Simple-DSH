# DSH 运行时补丁

每个引擎包只有一个同名 `.diff`，位于顶层。本仓库只保留 Android，也只保留顶层：伙伴扩展（`companion/`）与鸿蒙/iOS 特化（`ohos/`）已移除，`series` 只列顶层文件。目录仍决定目标，`pins.json` 的 `targetSets` 是记录时生成的元数据（上游包含 `companion/`、`ohos/` 的条目，本仓库不应用）。

`pins.json` 只保存 `0.3.0-rc.1` 的 before/after SHA256。每个补丁头部用 `#` 说明功能、上游仍缺什么及对应测试。补丁器保留严格唯一上下文匹配和精确字节摘要，支持无末尾换行的标准 unified diff。已知链中间状态可以继续，完整状态可重复运行；Android 不接受带 OHOS 修改的输入，也不自动回退平台覆盖。JSONL 包的删除接缝与 `runtime/session-deletion/core.mjs` 一起安装，模块内容进入构建指纹。

在未打补丁的完整 npm 前缀上，用 `python3 -I runtime/lib/rtbuild.py patch-dsh --prefix <prefix> --dsh-version 0.3.0-rc.1 --target android --record` 记录；正常应用省略 `--record`。目标必须显式指定；`--out` 输出已应用名字，`--target-report` 输出选择结果和输入指纹。改动 `series` 或任一补丁后需在完整应用顺序上重新记录，单片的原像摘要不能替代整条链。
