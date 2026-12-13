allprojects {
    repositories {
        if (System.getenv("DSH_MAVEN_MIRRORS") != "0") {
            maven { url = uri("https://maven.aliyun.com/repository/google") }
            maven { url = uri("https://maven.aliyun.com/repository/central") }
        }
        google()
        mavenCentral()
        // libadb-android (不打扰模式 self-ADB path) is published on JitPack only.
        maven { url = uri("https://jitpack.io") }
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}

// AGP 9.3.1 的 lint 在部分插件（image_picker_android 等）上会崩，而 lint 不参与
// APK 产物：release 构建时把所有模块的 lint 任务关掉。
subprojects {
    tasks.matching { it.name.startsWith("lint") }.configureEach {
        enabled = false
    }
}
