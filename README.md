# Comunicador

Aplicación Android de Comunicación Aumentativa y Alternativa (CAA), pensada para crear frases con tableros de pictogramas y reproducirlas con voz.

## Funciones disponibles

- Tableros y categorías navegables que funcionan sin conexión.
- Construcción de frases con controles para deshacer la última palabra, borrar la frase y hablar.
- Síntesis de voz de Android, con controles de velocidad y volumen.
- Ajuste inmediato del número de columnas del tablero.
- Edición de botones: nombre, texto hablado, emoji, pictograma o foto. La búsqueda de pictogramas incluye una biblioteca de 500 conceptos.
- Guardado local de tableros y preferencias.
- Gramática española opcional con conjugación básica de algunos verbos.
- Bloqueo opcional del modo de edición con PIN de adulto.

> La gramática es deliberadamente básica y la voz depende de los motores instalados en Android. Las ilustraciones de la biblioteca son esquemáticas; no son una colección de símbolos comerciales.

## Requisitos

- JDK 17
- Android SDK con Android 35 (API 35)
- Android Studio recomendado para ejecutar la aplicación en un dispositivo o emulador

## Compilar y probar

Desde la raíz del repositorio:

```bash
./gradlew :app:assembleDebug
./gradlew :app:testDebugUnitTest
```

El APK de depuración se genera en `app/build/outputs/apk/debug/app-debug.apk`. La integración continua de GitHub ejecuta las pruebas unitarias y compila ese APK en cada pull request hacia `main`.

## Tecnología

- Kotlin
- Jetpack Compose y Material 3
- Android TextToSpeech
- Gradle
