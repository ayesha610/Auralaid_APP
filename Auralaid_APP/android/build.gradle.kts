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
subprojects {
    project.evaluationDependsOn(":app")
}

// vosk_flutter 0.3.48 has no `android { namespace }` (required by AGP 8+). Match AndroidManifest package.
// Do not call `afterEvaluate` if this subproject is already evaluated (can happen with evaluationDependsOn).
subprojects {
    if (name != "vosk_flutter") return@subprojects

    fun Project.applyVoskNamespace() {
        val androidExt = extensions.findByName("android") ?: return
        val current =
            runCatching {
                androidExt.javaClass.getMethod("getNamespace").invoke(androidExt) as? String
            }.getOrNull()
        if (!current.isNullOrBlank()) return
        runCatching {
            androidExt.javaClass
                .getMethod("setNamespace", String::class.java)
                .invoke(androidExt, "org.vosk.vosk_flutter")
        }.onFailure {
            logger.warn("Could not set namespace for vosk_flutter: ${it.message}")
        }
    }

    if (state.executed) {
        applyVoskNamespace()
    } else {
        afterEvaluate { applyVoskNamespace() }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
