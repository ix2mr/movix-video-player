import java.io.File

plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.movix.movix_player"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.movix.movix_player"
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }

    packaging {
        jniLibs {
            // Compress .so libraries inside the APK (cuts libmpv/libflutter/libapp size by ~60%)
            useLegacyPackaging = true
            // Prevent AGP from failing when full Android NDK is absent; stripped via llvm-strip below
            keepDebugSymbols.add("**/*.so")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

// Strip massive DWARF debug symbols from libflutter.so (162MB -> ~10MB) using available llvm-strip
tasks.configureEach {
    if (name.startsWith("strip") && name.endsWith("DebugSymbols")) {
        doLast {
            val candidates = listOf(
                File("C:/Program Files/Microsoft Visual Studio/18/Professional/VC/Tools/Llvm/x64/bin/llvm-strip.exe"),
                File("C:/Program Files/Microsoft Visual Studio/2022/Community/VC/Tools/Llvm/x64/bin/llvm-strip.exe"),
                File("/usr/bin/llvm-strip"),
                File("/usr/bin/strip")
            )
            val stripExe = candidates.firstOrNull { it.exists() }
            if (stripExe != null) {
                outputs.files.forEach { outRoot ->
                    if (outRoot.exists()) {
                        outRoot.walkTopDown().filter { it.isFile && it.extension == "so" }.forEach { soFile ->
                            val beforeMb = soFile.length() / (1024.0 * 1024.0)
                            if (beforeMb > 15.0) {
                                val proc = ProcessBuilder(
                                    stripExe.absolutePath,
                                    "--strip-unneeded",
                                    soFile.absolutePath
                                ).redirectErrorStream(true).start()
                                proc.waitFor()
                                val afterMb = soFile.length() / (1024.0 * 1024.0)
                                println("MOVIX strip: ${soFile.name} ${"%.1f".format(beforeMb)}MB -> ${"%.1f".format(afterMb)}MB")
                            }
                        }
                    }
                }
            }
        }
    }
}
