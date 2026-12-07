allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

rootProject.layout.buildDirectory.set(File(rootProject.projectDir, "../build"))
subprojects {
    project.layout.buildDirectory.set(File(rootProject.layout.buildDirectory.get().asFile, project.name))
}

// Force all subproject plugins (like flutter_tts) to compile against SDK 36
subprojects {
    afterEvaluate {
        extensions.findByName("android")?.let { ext ->
            if (ext is com.android.build.gradle.BaseExtension) {
                ext.compileSdkVersion(36)
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}