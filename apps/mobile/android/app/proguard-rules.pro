# Flutter engine and plugin registrants are discovered by Flutter's Gradle plugin.
# Keep Firebase and Google authentication runtime metadata used by reflection.
-keep class io.flutter.** { *; }
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.firebase.**
-dontwarn com.google.android.gms.**
