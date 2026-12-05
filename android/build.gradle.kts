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

// file_picker 11 drops the Kotlin plugin on AGP 9, assuming built-in Kotlin.
// This app still sets android.builtInKotlin=false, so compile that module with KGP.
subprojects {
    if (name != "file_picker") {
        return@subprojects
    }
    pluginManager.withPlugin("com.android.library") {
        if (pluginManager.hasPlugin("org.jetbrains.kotlin.android")) {
            return@withPlugin
        }
        apply(plugin = "org.jetbrains.kotlin.android")
        extensions.configure<org.jetbrains.kotlin.gradle.dsl.KotlinAndroidProjectExtension>("kotlin") {
            compilerOptions.jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
        }
    }
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
