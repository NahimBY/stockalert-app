# Changelog

Formato basado en [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/)
y versionado [SemVer](https://semver.org/lang/es/).

## [1.0.0] - 2026-11-29

Primera versión funcional de StockAlert para Android.

### Añadido

- **Autenticación**: login, registro de negocio, restauración de sesión al
  arrancar, renovación automática del access token y cierre de sesión.
- **Dashboard**: indicadores de stock bajo, unidades vendidas con variación
  contra el periodo anterior, categoría más vendida, gráfica de entradas y
  salidas por mes, unidades por categoría y productos por reponer.
- **Productos**: catálogo paginado con búsqueda, filtros por estado de stock y
  categoría.
- **Movimientos**: listado paginado de entradas, salidas y ajustes con filtros
  por tipo y categoría.
- **Alertas**: resumen de pendientes y total, filtros por estado y tipo, y
  acción para marcar una alerta como atendida.
- **Navegación**: wrapper con las cuatro secciones principales sobre
  `IndexedStack`, conservando el estado de cada pestaña.
- **Perfil**: datos del usuario, actualización desde el servidor y cierre de
  sesión.

### Seguridad

- Tokens de sesión almacenados cifrados con el Keystore de Android
  (`flutter_secure_storage`), con migración transparente desde
  SharedPreferences en instalaciones existentes.
- Comunicación exclusivamente por HTTPS.
- Release firmado con keystore propio y ofuscación R8.

### Calidad

- 41 pruebas automatizadas: unitarias (formato, sesión, cubits) y de widgets
  (login, dashboard, productos, alertas).
- Integración continua en GitHub Actions: formato, análisis y pruebas.
