# Flutter and Dart bindings
-keep class io.flutter.** { *; }
-dontwarn io.flutter.**

# Keep your main entry point
-keep class com.example.matamuseo.MainActivity { *; }

# Firebase (Auth, Firestore, etc.)
-keep class com.google.firebase.** { *; }
-dontwarn com.google.firebase.**

# AndroidX Camera (CameraX)
-keep class androidx.camera.** { *; }
-dontwarn androidx.camera.**

# TensorFlow Lite and ML-related libraries (if used)
-keep class org.tensorflow.** { *; }
-dontwarn org.tensorflow.**

# PyTorch (if using pytorch_lite)
-keep class org.pytorch.** { *; }
-dontwarn org.pytorch.**
-keep class com.abdelaziz_mahdy.pytorch_lite.** { *; }

# Gson or other JSON parsers (sometimes used in ML models or Firebase)
-keep class com.google.gson.** { *; }
-dontwarn com.google.gson.**

# Prevent model file name compression (if using .ptl, .tflite, etc.)
-keepattributes Signature
-keepattributes *Annotation*

# General safety net for reflection
#-keepclassmembers class * {
#    @androidx.annotation.Keep *;
#}
#-keep @androidx.annotation.Keep class * { *; }

# Optional: If you’re using Retrofit or other network libraries
#-keep class retrofit2.** { *; }
#-dontwarn retrofit2.**

