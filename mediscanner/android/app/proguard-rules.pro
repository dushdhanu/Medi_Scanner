# ProGuard rules for MedScan AI

# Flutter Wrapper
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Printing Plugin rules (prevents R8/ProGuard stripping of PrintDocumentAdapter & native converters)
-keep class net.nfet.printing.** { *; }
-keepclassmembers class net.nfet.printing.** { *; }
-dontwarn net.nfet.printing.**

# Flutter deferred components optional Play Core references
-dontwarn com.google.android.play.core.**

