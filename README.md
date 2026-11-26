# Comunicador

Aplicación Android de Comunicación Aumentativa y Alternativa (CAA), desarrollada con **Kotlin + Jetpack Compose**.

## Dirección técnica

La implementación nativa Android es ahora la línea principal de desarrollo. El proyecto Flutter anterior se conserva temporalmente en `flutter_aac/` como referencia funcional y respaldo durante la migración; no se elimina ni se considera la versión Android definitiva.

## Objetivos del producto

- Tableros AAC con pictogramas y fotografías locales.
- Construcción de frases con controles de hablar, repetir, detener y borrar.
- Categorías y subtableros, con una pantalla de inicio optimizada para tablet en horizontal.
- Interfaz y vocabulario en español, inglés y portugués.
- Editor protegido para cuidadores mediante PIN.
- Almacenamiento local y funcionamiento sin conexión.
- Voz incluida en la aplicación: no depender de las voces instaladas en Android ni de servicios en la nube.
- Modo quiosco Android opcional mediante Device Owner / Lock Task, desactivado por defecto.
- Importación y exportación local de tableros.

## Tecnología

- Kotlin
- Jetpack Compose + Material 3
- Android SDK
- Room/SQLite (migración de almacenamiento pendiente)
- Voz neural local Supertonic 3 integrada en `SpeechManager`, con español, inglés y portugués; la calidad de pronunciación regional y el audio deben validarse en una tablet física.

## Dirección de producto Ziovo

Consulta [`docs/ZIOVO_ARQUITECTURA_Y_HOJA_DE_RUTA.md`](docs/ZIOVO_ARQUITECTURA_Y_HOJA_DE_RUTA.md) para las decisiones aprobadas, arquitectura offline-first, accesibilidad, voces, IA local, sincronización y hoja de ruta.

## Estructura

- `app/`: aplicación nativa Kotlin.
- `flutter_aac/`: implementación Flutter anterior, conservada durante la migración.
- `docs/KOTLIN_MIGRATION_PLAN.md`: plan de paridad y criterios de aceptación.
- `docs/OFFLINE_TTS_INTEGRATION.md`: decisión técnica y verificaciones de voz neuronal sin conexión.
- `docs/VOICE_TRAINING_AND_IMPORT.md`: entrenamiento de voces en PC, formato propuesto `.aacvoice`, importación local y salvaguardas.
- `docs/IDEAS_Y_REFERENCIAS.md`: requisitos y referencias de diseño.

## Estado de migración

La rama `feature/kotlin-compose-migration` inicia la migración. La existencia de código Kotlin previo no significa que todas las funciones estén migradas ni verificadas. Consulta el plan de migración y las ejecuciones de GitHub Actions antes de instalar una compilación.

## Desarrollo

Requisitos: Android Studio/JDK 17, Android SDK 35 y Python 3.

Antes de compilar, prepara el runtime Android y el modelo de voz. El script descarga las versiones fijadas, verifica sus SHA-256 y coloca los archivos en carpetas locales ignoradas por Git. La app instalada no descarga nada y no necesita permiso `INTERNET`.

En Windows:

```powershell
py -3 scripts\prepare_sherpa_android.py
.\gradlew.bat test
.\gradlew.bat assembleDebug
```

En macOS/Linux:

```bash
python3 scripts/prepare_sherpa_android.py
./gradlew test
./gradlew assembleDebug
```

La aplicación debe seguir sin permiso `INTERNET`. Las pruebas de funcionamiento real, audio sin conexión, modo quiosco y actualización de datos deben realizarse también en una tablet física.
