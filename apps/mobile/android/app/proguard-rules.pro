# Preserve Flutter plugin entry points; Firebase and Google libraries ship their own consumer rules.
-keep class io.flutter.plugins.** { *; }
-dontwarn javax.annotation.**
