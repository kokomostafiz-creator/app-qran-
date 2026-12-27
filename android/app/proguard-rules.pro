# Keep Firebase & Audio Service classes intact under R8 minification
-keepattributes *Annotation*
-keepattributes Signature
-keep class com.ryanheise.just_audio.** { *; }
-keep class com.ryanheise.audioservice.** { *; }
-keep class com.google.firebase.** { *; }
-dontwarn com.google.errorprone.annotations.**
