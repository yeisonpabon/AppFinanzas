# AppFinanzas

**Lleva el control de tus ingresos, gastos y presupuestos en un solo lugar.**

AppFinanzas es una aplicación de finanzas personales hecha con Flutter. Permite registrar movimientos, organizarlos por categorías y revisar en qué se va el dinero durante un periodo.

## Qué puedes hacer

- **Registrar ingresos y gastos** con fecha, monto, categoría y una nota opcional.
- **Consultar tu balance y el historial** de movimientos.
- **Crear presupuestos por categoría** y ver cuánto has usado del límite.
- **Analizar tus gastos** por día, semana, mes, año o un rango personalizado.
- **Exportar los movimientos a CSV** desde **Perfil → Cuenta → Exportar Datos**.

Por ejemplo, puedes crear un presupuesto para alimentación, registrar tus compras de la semana y consultar cuánto te queda disponible.

## Cómo está hecha

- **Flutter y Dart** para la aplicación.
- **Riverpod** para manejar el estado.
- **Drift y SQLite** para guardar los datos localmente.
- **Supabase** para el acceso con correo y contraseña y la sincronización de datos.

## Ejecutar en local

Usa **Flutter 3.41.2**, la versión registrada en el proyecto. La dependencia `lucide_icons` de esta versión del repositorio es incompatible con Flutter 3.44 y posteriores. [Descargas del SDK](https://docs.flutter.dev/install/archive) · [Cambio en IconData](https://docs.flutter.dev/release/breaking-changes/icondata-class-marked-final)

```bash
git clone https://github.com/yeisonpabon/AppFinanzas.git
cd AppFinanzas
flutter pub get
flutter run -d chrome
```

Para abrir la app en un teléfono, conecta el dispositivo y ejecuta `flutter run`. El registro, el inicio de sesión y la sincronización dependen del proyecto de Supabase configurado en la aplicación. Si utilizas una instancia propia, ajusta su URL y su clave pública de cliente y configura las tablas que usa el servicio de sincronización. [Configuración de Supabase](lib/core/services/supabase_service.dart) · [Servicio de sincronización](lib/core/services/sync_service.dart)
