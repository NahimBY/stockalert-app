# Reglas de ProGuard/R8 para el release de StockAlert.
#
# Flutter inyecta sus propias reglas; aquí solo cubrimos lo que R8 podría
# eliminar y necesita en tiempo de ejecución.

# Flutter embedding
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.**

# Plugins usados por la app
-keep class com.it_nomads.fluttersecurestorage.** { *; }
-dontwarn com.it_nomads.fluttersecurestorage.**

# Dio / OkHttp (stack de red)
-dontwarn okhttp3.**
-dontwarn okio.**
-dontwarn javax.annotation.**

# JWT decoder usa reflexión sobre los mapas decodificados
-keep class com.auth0.jwt.** { *; }
-dontwarn com.auth0.jwt.**
