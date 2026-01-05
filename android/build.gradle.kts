import org.gradle.api.file.Directory

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// 1. Move the subprojects SDK forcing block HERE
subprojects {
    // Check if the project is an Android project before applying
    afterEvaluate {
        if (project.extensions.findByName("android") != null) {
            val android = project.extensions.getByName("android") as com.android.build.gradle.BaseExtension
            android.compileSdkVersion(36)
            android.defaultConfig {
                targetSdkVersion(36)
            }
        }
    }
}

// Keep your custom build directory logic 
val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()

rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

// Required by Flutter 
subprojects {
    evaluationDependsOn(":app")
}

// Clean task 
tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}