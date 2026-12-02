# ClassGoMobil

Aplicación móvil de **ClassGo** para estudiantes y tutores: agenda, tutorías,
pagos y notificaciones. Desarrollada en Flutter para Android e iOS.

## Requisitos

| Herramienta | Versión |
|---|---|
| Flutter | 3.27.0 (FVM) |
| Dart | >= 3.2.5 |
| Java | 17 |
| Android SDK | 34+ |

## Configuración

```bash
fvm flutter pub get
```

Firebase no se versiona. Antes de compilar, colocar los archivos del proyecto:

- `android/app/google-services.json`
- `lib/api_structure/config/firebase_options.dart`

Se pueden pedir al responsable del proyecto o generar con `flutterfire configure`.
La estructura esperada está en
`lib/api_structure/config/firebase_options.example.dart`.

```bash
fvm flutter run
```

## Estructura

| Carpeta | Contenido |
|---|---|
| `lib/view/` | Pantallas por rol: estudiante, tutor y administración |
| `lib/provider/` | Estado y lógica de presentación |
| `lib/services/` | Notificaciones, deep links y servicios externos |
| `lib/api_structure/` | Cliente HTTP, configuración y modelos de API |
| `lib/models/` | Entidades del dominio |
| `lib/widgets/` | Componentes reutilizables |
| `lib/l10n/` | Traducciones |

## Ramas

| Rama | Uso |
|---|---|
| `main` | Producción |
| `develop` | Integración |
| `diego` | Trabajo de Diego |

## Versión

`2.0.31+95`
