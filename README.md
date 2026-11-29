# StockAlert

Aplicación móvil de control de inventario para pequeños negocios: productos,
movimientos de almacén, alertas de reposición y un dashboard con indicadores.

Flutter + Bloc sobre una API REST propia (`https://stockalert-beta.vercel.app/api`).

---

## Índice

1. [Arquitectura de software](#1-arquitectura-de-software)
2. [Almacenamiento](#2-almacenamiento)
3. [Consumo de APIs y networking](#3-consumo-de-apis-y-networking)
4. [Theming, UI, DI, rutas y componentes](#4-theming-ui-di-rutas-y-componentes)
5. [Seguridad](#5-seguridad)
6. [Testing](#6-testing)
7. [Permisos](#7-permisos)
8. [Versionado](#8-versionado)
9. [Liberación](#9-liberación)
10. [Distribución](#10-distribución)

---

## 1. Arquitectura de software

**Patrón: BLoC/Cubit con arquitectura en capas (Clean Architecture pragmática).**

```
lib/
├── presentation/     UI, Cubits, widgets  ->  depende de domain
├── domain/           entidades, repositorios (contratos), datasources
└── infrastructure/   implementaciones: Dio, mappers, storage, servicios
```

La regla es unidireccional: `presentation → domain ← infrastructure`. El dominio
no conoce a nadie; la infraestructura implementa sus contratos.

**Estado con Bloc.** Todas las pantallas son `StatelessWidget`; cualquier estado
vive en un `Cubit`. No se usa `setState` en ningún punto de la app.

| Cubit | Responsabilidad |
|---|---|
| `AuthCubit` | Login, logout, restauración, refresh del usuario |
| `SignupCubit` | Registro de negocio |
| `DashboardCubit` | Indicadores y cambio de periodo (3/6/12 meses) |
| `ProductosCubit` | Catálogo, búsqueda con debounce, filtros, paginación |
| `MovimientosCubit` | Bitácora con filtros por tipo y categoría |
| `AlertasCubit` | Alertas, resumen y transición a "atendida" |
| `NavigationCubit` | Pestaña activa del wrapper |
| `RouterSimpleCubit` | Instancia de `GoRouter` y helpers de navegación |

**Por qué Bloc y no Provider/setState.** El estado de cada pantalla tiene varios
subestados excluyentes (inicial, cargando, éxito, error), y Bloc los modela como
clases selladas: el `switch` sobre el estado obliga al compilador a cubrir todos
los casos. Además los Cubits son testeables sin widget tree, que es lo que
permite los 41 tests del punto 6.

**Inyección de dependencias.** Manual, por constructor, y expuesta con
`MultiBlocProvider` en `main.dart`. Evita un contenedor global opaco y mantiene
explícitas las dependencias de cada Cubit (recibe repositorios, no los crea).

## 2. Almacenamiento

| Dato | Dónde | Por qué |
|---|---|---|
| Access y refresh token | `flutter_secure_storage` (Keystore/Keychain, cifrado) | Credenciales: OWASP M9 |
| Usuario de la sesión (nombre, correo, rol) | `shared_preferences` | No sensible; permite restaurar sin red |
| Cache en memoria | `RefreshTokenService` | El interceptor necesita lectura síncrona |

Se descartaron Hive/sqflite/Firestore porque los datos son del servidor y no se
requiere persistencia offline de la lista: la app funciona con red y muestra
estados de error con reintento. El cache offline de catálogo queda como trabajo
futuro y sería el siguiente paso natural con Hive.

## 3. Consumo de APIs y networking

**Dio** con un `DioProvider` que centraliza la configuración:

- `baseUrl` única, timeouts de 30 s, `application/json`.
- **`AuthInterceptor`**: inyecta `Authorization: Bearer <token>` en cada
  petición (excepto login/registro/refresh/logout) y, ante un **401**, renueva
  el token y reintenta la petición original de forma transparente.
- Errores normalizados a `ApiException` con mensaje en español: distingue
  timeout, falta de conexión, error del servidor y mensaje del backend.

Endpoints consumidos: `/auth/login`, `/auth/registro`, `/auth/refresh`,
`/auth/logout`, `/auth/yo`, `/dashboard`, `/productos`, `/movimientos`,
`/alertas`, `/alertas/resumen`, `/categorias`.

Todas las respuestas paginadas se mapean a una entidad `Pagina<T>` común.

## 4. Theming, UI, DI, rutas y componentes

**Theming.** Tokens centralizados en `config/theme/`: `AppColors` (marca,
superficies, estados, series de gráficas), `AppFonts` (escala tipográfica con
Google Fonts Inter) y `AppTheme`. Ningún color hexadecimal vive en un widget.

**Rutas.** `go_router` detrás de `RouterSimpleCubit`, con helpers `goRoute`,
`pushRoute`, `goBack` y `goWrapper`. Rutas: `/` (wrapper), `/login`, `/signup`,
`/profile`.

**Componentes reutilizables** (`presentation/widgets/`): `StatCard`,
`DashboardSection`, `MiniLineChart` (CustomPainter, sin dependencias de
gráficas), `UserAvatar`, `EstadoStockBadge`, `TipoMovimientoBadge`,
`AlertaBadges`, `BuscadorCampo`, `PaginacionBarra`, `FiltrosSheetShell` y los
estados `EstadoVacioLista` / `EstadoErrorLista`.

**Servicios y repositorios.** `infrastructure/services/`: sesión, tokens,
almacenamiento seguro y clave-valor. Cada entidad tiene
`Repository` (contrato en domain) + `RepositoryImpl` + `Datasource` (Dio).

## 5. Seguridad

| Medida | Implementación |
|---|---|
| Tokens cifrados | `flutter_secure_storage`; migración automática de tokens antiguos en texto plano |
| Transporte | HTTPS únicamente |
| Credenciales en reposo en el código | Ninguna; `key.properties` y keystore están en `.gitignore` |
| Autenticación | JWT con expiración + refresh token rotativo |
| Validación de entrada | Formularios con validadores (correo con regex, longitud mínima de contraseña, confirmación) |
| Errores | No se filtran trazas al usuario; mensajes genéricos |
| Release | R8 activo (ofuscación + reducción), APK firmado con keystore propio |

**OWASP Mobile Top 10 — estado:**

- **M1 Credenciales inseguras** ✅ tokens cifrados, sin hardcodeo.
- **M2 Cadena de suministro** ⚠️ dependencias de pub.dev sin auditoría automatizada.
- **M3 Autenticación** ✅ JWT con expiración y refresh.
- **M4 Validación de entrada** ✅ validadores de formulario; el backend valida el resto.
- **M5 Comunicación** ✅ HTTPS.
- **M7 Binario** ✅ R8 + minify + shrinkResources.
- **M9 Almacenamiento** ✅ credenciales cifradas.
- **M10 Criptografía** ✅ delegada al Keystore del sistema, sin criptografía propia.

Firebase Auth **no** se usa: la autenticación la provee la API propia con JWT,
que cubre el requisito de mecanismo de seguridad sin añadir un proveedor externo.

## 6. Testing

```bash
flutter test
```

**41 pruebas**, todas verdes:

- **Unitarias** (`test/unit/`): formateo de números/moneda/fechas y folios;
  signos de cantidad por tipo de movimiento; `SessionService` (token válido,
  expirado, corrupto, migración desde SharedPreferences); `AuthCubit` (éxito,
  error, limpieza, toggle de contraseña, restauración).
- **Widgets** (`test/widget/`): `HomeScreen` (incluye regresión del bug de
  `Expanded` que rompía el Dashboard en release), `ProductosBody` (tarjetas,
  debounce del buscador, filtros, paginación, vacío), `AlertasBody` (resumen,
  marcar atendida, fallo del cambio, filtros).

Los tests usan repositorios falsos y `SharedPreferences.setMockInitialValues`,
sin red ni dispositivo.

CI en `.github/workflows/ci.yml`: formato, `flutter analyze` y `flutter test` en
cada push y pull request.

## 7. Permisos

| Permiso | Motivo |
|---|---|
| `android.permission.INTERNET` | Consumir la API REST |

Se aplica **mínimo privilegio**: no se piden cámara, ubicación, contactos ni
almacenamiento porque ninguna función los necesita. No hay `READ_EXTERNAL_STORAGE`
porque la app no lee archivos del usuario.

## 8. Versionado

**SemVer** (`MAJOR.MINOR.PATCH`) definido en `pubspec.yaml`:

```yaml
version: 1.0.0+1
#        ^     ^
#        |     versionCode (entero, se incrementa SIEMPRE en cada subida)
#        versionName (visible al usuario)
```

- **MAJOR**: cambios incompatibles o rediseño.
- **MINOR**: funcionalidad nueva compatible.
- **PATCH**: correcciones.

El historial de cambios vive en `CHANGELOG.md`. El `versionCode` debe crecer en
cada entrega; Play Store rechaza un APK con el mismo código que otro ya publicado.

## 9. Liberación

### Requisitos previos (una sola vez)

```bash
keytool -genkeypair -v -keystore android/upload-keystore.jks \
  -keyalg RSA -keysize 2048 -validity 10000 -alias stockalert
```

Crear `android/key.properties` ( **no se versiona** ):

```properties
storePassword=<tu-password>
keyPassword=<tu-password>
keyAlias=stockalert
storeFile=../upload-keystore.jks
```

### Compilar

```bash
# APK universal (todas las arquitecturas, ~48 MB)
flutter build apk --release

# Recomendado: un APK por arquitectura
flutter build apk --release --split-per-abi
#   app-arm64-v8a-release.apk     ~17 MB  <- la mayoría de móviles actuales
#   app-armeabi-v7a-release.apk   ~15 MB  <- equipos antiguos
#   app-x86_64-release.apk        ~18 MB  <- emuladores
```

### Verificar la firma

```bash
apksigner verify --print-certs build/app/outputs/flutter-apk/app-release.apk
# Debe mostrar: CN=StockAlert, O=StockAlert
```

Configuración en `android/app/build.gradle.kts`: `signingConfigs.release` lee
`key.properties`; si el archivo no existe, cae a la clave de debug con un warning
para no romper el build de terceros. R8 con `minifyEnabled` y
`shrinkResources`, reglas en `android/app/proguard-rules.pro`.

> ⚠️ El keystore y `key.properties` **nunca** se suben al repositorio
> (ver `.gitignore`). Si se pierde el keystore no se pueden publicar
> actualizaciones de la app.

## 10. Distribución

- **Repositorio**: [github.com/NahimBY/stockalert-app](https://github.com/NahimBY/stockalert-app)
- **CI**: GitHub Actions valida formato, análisis y pruebas en cada push.
- **Distribución del APK**: se publica como asset de un GitHub Release
  (`v1.0.0`). El usuario descarga `app-arm64-v8a-release.apk` y lo instala
  habilitando "Instalar apps de origen desconocido".

No se publica en Play Store: el `applicationId` sigue siendo
`com.example.stockalert_app`, que Play rechaza. Para publicar habría que
cambiarlo (es irreversible) y usar `flutter build appbundle`.

---

## Desarrollo

```bash
flutter pub get
flutter test
flutter run
```

Utilidades: `flutter analyze` y `dart format .`.

## Trabajo futuro

- Cache offline de catálogo con Hive y sincronización.
- Notificaciones push para alertas de stock.
- App Bundle y publicación en Play Store (requiere cambiar `applicationId`).
- Ampliar pruebas a `MovimientosCubit` y flujo de integración end-to-end.
