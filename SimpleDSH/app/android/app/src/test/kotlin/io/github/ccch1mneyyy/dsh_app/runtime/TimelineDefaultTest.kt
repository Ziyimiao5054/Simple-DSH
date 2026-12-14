package io.github.ccch1mneyyy.dsh_app.runtime

import java.nio.file.Files
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class TimelineDefaultTest {
    private fun root(): java.io.File = Files.createTempDirectory("timeline-default").toFile()

    @Test fun addsTheRowWhenTheProfileHasNoTimeline() {
        val root = root()
        try {
            val first = TimelineDefault.ensure(root)
            assertTrue(first.changed)
            assertEquals("added", first.reason)
            val text = TimelineDefault.file(root).readText()
            assertTrue(text.contains("- id: timeline-experimental"))
            assertTrue(text.contains("name: '@deepseek-ai/dsh-timeline'"))
            // Second launch: nothing to do, and the file is not rewritten.
            val second = TimelineDefault.ensure(root)
            assertFalse(second.changed)
            assertEquals("present", second.reason)
            assertEquals(text, TimelineDefault.file(root).readText())
        } finally {
            root.deleteRecursively()
        }
    }

    @Test fun keepsTheUsersRowsAndAppendsAfterThem() {
        val root = root()
        try {
            val file = TimelineDefault.file(root)
            file.parentFile.mkdirs()
            file.writeText("- id: agent-default-model\n  config:\n    model: deepseek-flash\n")
            assertTrue(TimelineDefault.ensure(root).changed)
            val text = file.readText()
            assertTrue(text.startsWith("- id: agent-default-model\n  config:\n    model: deepseek-flash\n"))
            assertTrue(text.contains("- insert:\n    - id: timeline-experimental"))
        } finally {
            root.deleteRecursively()
        }
    }

    @Test fun aDisabledRowCountsAsPresent() {
        val root = root()
        try {
            val file = TimelineDefault.file(root)
            file.parentFile.mkdirs()
            val yaml = "- insert:\n    - id: timeline-experimental\n      name: '@deepseek-ai/dsh-timeline'\n      disabled: true\n"
            file.writeText(yaml)
            assertFalse(TimelineDefault.ensure(root).changed)
            assertEquals(yaml, file.readText())
        } finally {
            root.deleteRecursively()
        }
    }

    @Test fun appendsToAJsonArrayProfile() {
        val root = root()
        try {
            val file = TimelineDefault.file(root)
            file.parentFile.mkdirs()
            file.writeText("[{\"id\":\"agent-default-model\",\"config\":{\"model\":\"deepseek-flash\"}}]")
            assertTrue(TimelineDefault.ensure(root).changed)
            val text = file.readText()
            assertTrue(text.contains("\"insert\""))
            assertTrue(text.contains("\"timeline-experimental\""))
            assertTrue(text.contains("\"@deepseek-ai/dsh-timeline\""))
            assertFalse(TimelineDefault.ensure(root).changed)
        } finally {
            root.deleteRecursively()
        }
    }
}
