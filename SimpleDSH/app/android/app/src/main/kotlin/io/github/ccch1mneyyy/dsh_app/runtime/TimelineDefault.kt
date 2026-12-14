package io.github.ccch1mneyyy.dsh_app.runtime

import io.github.ccch1mneyyy.dsh_app.files.GuestFiles
import org.json.JSONArray
import org.json.JSONObject
import java.io.File

/**
 * 时间线（DSH 0.3 的 `@deepseek-ai/dsh-timeline`）默认打开。
 *
 * DSH 带着这个包，但它的 patch 不插那一行，所以只有 profile 里写了 insert，输入框上方才会
 * 有进度条。App 在每次正常启动前把这一行补进 web profile 的 `cordis.patch.yml`：文件里
 * 已经有这个插件（按 id 或包名认，`disabled: true` 也算）就一个字都不动。
 *
 * 走 profile 层而不是像搜索、语音那样再挂一个 `--patch` overlay：同一个 id 插两次，
 * `@deepseek-ai/dsh-timeline` 的那行会让 Cordis 报
 * `entry timeline-experimental already exists in the target tree`，引擎就起不来了。
 * 安全模式不跑（那时 profile 从模板重建、插件全关）。
 */
object TimelineDefault {
    const val PROFILE_PATCH = "/root/.dsh/profiles/web/cordis.patch.yml"
    const val ID = "timeline-experimental"
    const val NAME = "@deepseek-ai/dsh-timeline"

    // l10n:keep guest config comment
    const val BLOCK = """# dsh-app: 时间线（任务树与进度）。App 启动前缺了就补，已有就不动；想关掉请把下面那行改成 disabled: true。
- insert:
    - id: $ID
      name: '$NAME'
"""

    /** [changed] 为真表示这次补上了；[reason] 给日志用。 */
    data class Outcome(val changed: Boolean, val reason: String)

    fun file(rootfs: File) = File(rootfs, PROFILE_PATCH.removePrefix("/"))

    /** 缺这一行就补上；已经有、读不了或写不进都不动文件，也不抛异常。 */
    fun ensure(rootfs: File): Outcome {
        val target = file(rootfs)
        val source = target.takeIf { it.isFile }
            ?: GuestFiles.resolve(rootfs, PROFILE_PATCH, PhoneStorage.GUEST_PATH)
            ?: target
        val text = try {
            if (source.isFile) source.readText() else ""
        } catch (_: Exception) {
            return Outcome(false, "unreadable")
        }
        if (text.contains(ID) || text.contains(NAME)) return Outcome(false, "present")
        val next = try {
            append(text)
        } catch (_: Exception) {
            return Outcome(false, "invalid")
        }
        return try {
            val dir = target.parentFile ?: return Outcome(false, "no-parent")
            if (!dir.isDirectory && !dir.mkdirs()) return Outcome(false, "no-dir")
            SafeMode.writeAtomic(target, next)
            Outcome(true, "added")
        } catch (_: Exception) {
            Outcome(false, "unwritable")
        }
    }

    /** 追加到 YAML 列表（多半是 `- id: …` 开头）；JSON 数组就加一个对象。 */
    internal fun append(text: String): String {
        if (text.trimStart().startsWith("[")) {
            val array = JSONArray(text)
            array.put(
                JSONObject().put(
                    "insert",
                    JSONArray().put(JSONObject().put("id", ID).put("name", NAME)),
                ),
            )
            return array.toString(2) + "\n"
        }
        if (text.isEmpty()) return BLOCK
        val separator = if (text.endsWith("\n")) "\n" else "\n\n"
        return text + separator + BLOCK
    }
}
