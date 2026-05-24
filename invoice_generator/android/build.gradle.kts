////allprojects {
////    repositories {
////        google()
////        mavenCentral()
////    }
////}
////
////val newBuildDir: Directory =
////    rootProject.layout.buildDirectory
////        .dir("../../build")
////        .get()
////rootProject.layout.buildDirectory.value(newBuildDir)
////
////subprojects {
////    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
////    project.layout.buildDirectory.value(newSubprojectBuildDir)
////}
////subprojects {
////    project.evaluationDependsOn(":app")
////}
////
////tasks.register<Delete>("clean") {
////    delete(rootProject.layout.buildDirectory)
////}
//buildscript {
//    ext.kotlin_version = '1.9.0'
//    repositories {
//        google()
//        mavenCentral()
//    }
//    dependencies {
//        classpath 'com.android.tools.build:gradle:8.1.0'
//        classpath "org.jetbrains.kotlin:kotlin-gradle-plugin:$kotlin_version"
//    }
//}
//
//allprojects {
//    repositories {
//        google()
//        mavenCentral()
//    }
//}
//
//// ✅ Force all plugins (including 'printing') to use SDK 35
//subprojects {
//    afterEvaluate { project ->
//        if (project.hasProperty('android')) {
//            project.android {
//                compileSdkVersion 35
//            }
//        }
//    }
//}

import com.android.build.gradle.BaseExtension

buildscript {
    // 1. In Kotlin, use 'val' instead of 'ext' and double quotes for strings
    val kotlin_version = "1.9.0"
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        // 2. In Kotlin, method calls require parentheses () and double quotes ""
        classpath("com.android.tools.build:gradle:8.1.0")
        classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:$kotlin_version")
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// ✅ Force all plugins (including 'printing') to use SDK 35
subprojects {
    afterEvaluate {
        // 3. Kotlin requires specific typing to modify the 'android' block dynamically
        if (project.hasProperty("android")) {
            project.configure<BaseExtension> {
                compileSdkVersion(36)
            }
        }
    }
}