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

La aplicación Flutter vive en la raíz del repositorio (`lib/`, `test/`, `assets/`) e incluye:

- Tablero principal con **niveles de vocabulario progresivos**: el nivel 1 es una rejilla de 3×5 con las 15 palabras básicas, y los niveles 2 a 5 la recortan a 4×6, 5×7, 6×8 y 7×8 (56 palabras) sin mover ni perder ninguna. Las carpetas llegan al nivel 4 y las palabras rápidas (gracias, baño, necesito…) al nivel 5.
- Colores pastel por tipo de palabra sobre página blanca y texto casi negro: mantequilla para pronombres, menta para verbos, cielo para sustantivos, melocotón para descriptores, rosa para palabras sociales, lavanda para preguntas y arena para palabras cortas. Las carpetas son gris medio con etiqueta blanca y una flecha. Sin bordes: relleno plano, sombra suave y pulsación que oscurece y encoge ligeramente.
- Barra de frase blanca con una ficha por palabra (cada una con su ×), cursor que borra solo la última palabra, papelera para vaciar la frase y botón redondo verde **Hablar** que se convierte en Parar.
- Barra de navegación gris clara con el nombre del tablero como texto plano y el nivel activo a la derecha, y barra inferior gris clara con iconos oscuros (Hablar, Escribir, Historial, Limpiar, Editar y Ajustes).
- El nombre del tablero abre un selector en tarjetas y **Ajustes → Nivel de vocabulario** (con PIN del cuidador) cambia las cinco rejillas; las palabras por encima del nivel se guardan pero no se dibujan.
- Opción de tablero solo con símbolos (Ajustes → Mostrar etiquetas bajo los símbolos) que agranda los pictogramas y oculta las palabras.
- Pictogramas ARASAAC incluidos y disponibles sin conexión.
- Historial de mensajes y entrada por teclado.
- Modo cuidador protegido con PIN, fotos propias y copias de seguridad en ZIP.

Consulta [`CHANGELOG.md`](CHANGELOG.md) para el estado de cada cambio y [`docs/flutter-app.md`](docs/flutter-app.md) para la documentación técnica de la app.

## Tecnología

- Flutter (Dart) para Android
- Riverpod
- SQLite local (sqflite)
- TTS del sistema Android, sin conexión
