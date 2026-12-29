import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Where the release key is, and its password. Git ignores this file, and only
// whoever publishes the app has it.
val keyDetails = rootProject.file("key.properties")
val releaseKey =
    if (keyDetails.exists()) {
        Properties().apply { keyDetails.reader().use(::load) }
    } else {
        null
    }

android {
    namespace = "me.sajitha.magpence"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "me.sajitha.magpence"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["appName"] = "Magpence"
    }

    signingConfigs {
        if (releaseKey != null) {
            create("release") {
                fun detail(name: String) =
                    releaseKey.getProperty(name)?.takeIf { it.isNotBlank() }
                        ?: throw GradleException("android/key.properties has no $name")
                storeFile = file(detail("storeFile"))
                storePassword = detail("password")
                keyAlias = detail("keyAlias")
                keyPassword = detail("password")
            }
        }
    }

    buildTypes {
        release {
            // Without the release key the app still builds, but Android won't
            // install it over a published version.
            signingConfig =
                signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")
        }
        // Versions for development are an app of their own, so that they never
        // touch the records in the published one.
        for (name in listOf("debug", "profile")) {
            getByName(name) {
                applicationIdSuffix = ".dev"
                manifestPlaceholders["appName"] = "Magpence Dev"
            }
        }
    }
}

// Says so when a release is built without its key.
if (releaseKey == null) {
    gradle.taskGraph.whenReady {
        if (allTasks.any { it.project == project && it.name in listOf("packageRelease", "bundleRelease") }) {
            // Flutter runs Gradle quietly, which hides anything less than this.
            logger.error(
                "WARNING: There is no android/key.properties, so this release is signed with the " +
                    "debug key. Don't publish it: it can't update Magpence.",
            )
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

// Run these with `gradlew :app:testDebugUnitTest` in the android folder.
dependencies {
    testImplementation("org.jetbrains.kotlin:kotlin-test-junit5:2.3.20")
    testRuntimeOnly("org.junit.jupiter:junit-jupiter-engine:5.10.1")
    testRuntimeOnly("org.junit.platform:junit-platform-launcher:1.10.1")
}

tasks.withType<Test> { useJUnitPlatform() }
