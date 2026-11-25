# Comunicador

Aplicación Android de Comunicación Aumentativa y Alternativa (CAA).

## Objetivo

Crear un comunicador configurable para Android, inspirado en las necesidades de CAA, con:

- Tableros de pictogramas
- Texto a voz (TTS)
- Frases y palabras
- Categorías y navegación
- Botones configurables
- Editor de tableros
- Almacenamiento local
- Accesibilidad

## Estado

🚧 MVP funcional en Flutter, en desarrollo activo.

La aplicación Flutter vive en [`flutter_aac/`](flutter_aac/README.md) e incluye:

- Tablero principal de 7×8 con las categorías Fitzgerald, ocho carpetas y una fila de palabras rápidas (gracias, baño, necesito…).
- Ventana de mensaje blanca con botón para borrar la última palabra, barra de navegación negra con el nombre del tablero y barra inferior negra con Hablar, Escribir, Historial, Limpiar, Editar y Ajustes.
- Pictogramas ARASAAC incluidos y disponibles sin conexión.
- Historial de mensajes y entrada por teclado.
- Modo cuidador protegido con PIN, fotos propias y copias de seguridad en ZIP.

Consulta [`flutter_aac/CHANGELOG.md`](flutter_aac/CHANGELOG.md) para el estado de cada cambio.

## Tecnología

- Flutter (Dart) para Android
- Riverpod
- SQLite local (sqflite)
- TTS del sistema Android, sin conexión
