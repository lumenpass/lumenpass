allprojects {
    repositories {
        google()
        mavenCentral()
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
// Legacy plugins from the pub cache ship their own ancient Kotlin Gradle
// Plugin classpaths (e.g. 1.7.22) that cannot run under Gradle 9. Adding the
// current KGP to each plugin subproject's buildscript classpath makes Gradle's
// conflict resolution upgrade those old versions (highest version wins).
subprojects {
    if (name != "app") {
        buildscript {
            repositories {
                google()
                mavenCentral()
                gradlePluginPortal()
            }
            dependencies {
                classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:2.4.20")
            }
        }
    }
}

// Kotlin incremental compilation stores source paths relative to the root
// project directory. Plugin sources live in the pub cache on a different
// drive than the project on Windows, which breaks incremental compilation
// (KT-63983); disable it for subprojects outside the root directory.
subprojects {
    if (!projectDir.canonicalPath.startsWith(rootDir.canonicalPath)) {
        extra["kotlin.incremental"] = "false"
    }
}

// Plugins from the pub cache pin their own compileSdk (e.g. file_picker at
// 34), but Flutter 3.50 compiles flutter_plugin_android_lifecycle against
// SDK 36 and AGP's AAR metadata check requires consumers to compile against
// an equal or newer SDK. Raise any subproject below 36 to match.
subprojects {
    afterEvaluate {
        val androidExtension = extensions.findByName("android")
        if (androidExtension is com.android.build.api.dsl.LibraryExtension) {
            val currentSdk = androidExtension.compileSdk ?: 0
            if (currentSdk in 1..35) {
                androidExtension.compileSdk = 36
            }
        }
    }
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
