# Flutter-specific rules
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep interface io.flutter.plugins.** { *; }

# Suppress warnings for optional/unused classes
-dontwarn com.google.android.play.core.**
-dontwarn java.lang.invoke.StringConcatFactory

# Kotlin
-keep class kotlin.** { *; }
-keepclassmembers class kotlin.** { *; }

# Kotlin reflection
-keep class kotlin.reflect.** { *; }
-keepclassmembers class kotlin.reflect.** { *; }

# App-specific classes
-keep class com.example.kisanai.** { *; }
-keepclassmembers class com.example.kisanai.** { *; }

# PyTorch Lite
-keep class com.abdelaziz_mahdy.pytorch_lite.** { *; }
-keepclassmembers class com.abdelaziz_mahdy.pytorch_lite.** { *; }
-keep class org.pytorch.** { *; }
-keepclassmembers class org.pytorch.** { *; }

# Material Design
-keep class com.google.android.material.** { *; }
-keepclassmembers class com.google.android.material.** { *; }

# Keep line numbers for crash reports
-keepattributes SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile

# Keep enums
-keepclassmembers enum * {
    public static **[] values();
    public static ** valueOf(java.lang.String);
}

# Keep custom application classes
-keep class * extends android.app.Activity
-keep class * extends android.app.Service
-keep class * extends android.app.Application
-keep class * extends android.content.ContentProvider
-keep class * extends android.content.BroadcastReceiver

# Remove verbose logging in release builds
-assumenosideeffects class android.util.Log {
    public static *** d(...);
    public static *** v(...);
    public static *** i(...);
}
