# Ideas y referencias de diseño

Estas capturas se utilizan como referencia funcional y de diseño para definir futuras versiones de Comunicador.

## Ideas observadas

### Tablero de comunicación
- Cuadrícula de pictogramas con botones grandes.
- Categorías y subtableros.
- Barra superior para construir la frase.
- Botón visible para reproducir la frase.
- Navegación sencilla entre tableros.
- Posibilidad de seleccionar una palabra y editar sus propiedades.

### Editor
- Crear, modificar y mover botones.
- Cambiar imagen/pictograma.
- Cambiar nombre y texto que se pronuncia.
- Añadir acciones a los botones.
- Buscar y seleccionar símbolos alternativos.
- Configuración visual del tablero.

### Entrada de texto
- Teclado para escribir cuando sea necesario.
- Sugerencias de palabras.
- Combinación de escritura y pictogramas.

### Mejoras que queremos considerar para Comunicador
- Edición cómoda desde Android.
- Edición desde PC mediante una interfaz web.
- Sincronización entre dispositivos.
- Copias de seguridad y restauración.
- Bloqueo opcional del modo edición.
- Interfaz de administración sencilla.
- Configuración de tamaño de botones y número de columnas.
- Perfiles de usuario.
- TTS configurable.
- Funcionamiento offline.
- Importación/exportación de tableros.
- Accesibilidad y navegación simplificada.

## Referencia

Las capturas aportadas por el usuario corresponden a la interfaz, funciones y comentarios sobre Proloquo2Go que queremos estudiar como referencia. No se pretende copiar sus recursos propietarios; Comunicador tendrá su propia implementación, interfaz y recursos.

## Referencia implementada (noviembre 2026)

La captura del tablero de 7×7 ya está llevada a la aplicación, con recursos propios:

- Ventana de mensaje blanca, barra de navegación negra con el nombre del tablero y barra inferior negra con Hablar, Escribir, Historial, Limpiar, Editar y Ajustes.
- Tablero principal de 7 columnas × 8 filas (56 casillas) con pronombres, verbos, adjetivos, preguntas, palabras sociales, palabras cortas, una fila de carpetas y una fila final de palabras rápidas (gracias, perdón, baño, necesito, diferente, sentir, espera).
- Categorías Fitzgerald ampliadas a ocho: pronombre (amarillo), verbo (verde), nombre (naranja), adjetivo (azul), pregunta (violeta), social (rosa), palabra corta (beige) y carpeta (crema).
- Pictogramas ARASAAC (Gobierno de Aragón, CC BY-NC-SA 4.0) incluidos en la aplicación y disponibles sin conexión; no se copian los símbolos comerciales de las capturas.
- Historial de mensajes y entrada por teclado.

Los pictogramas son de ARASAAC y su atribución debe mantenerse visible en Ajustes. Si en el futuro se usa un conjunto de símbolos con licencia comercial, basta con sustituir los archivos de `assets/pictograms/`.

## Principio del proyecto

La prioridad será construir una herramienta de CAA flexible, configurable y fácil de editar, intentando evitar las dificultades de edición y sincronización señaladas en las reseñas mostradas.


## Gramática y conjugación (opcional)

La aplicación deberá poder activar/desactivar un sistema de gramática para construir frases de forma natural.

### Objetivo
- Modo simple: los botones añaden directamente palabras o frases.
- Modo gramática: Comunicador analiza las palabras seleccionadas y adapta la forma gramatical cuando corresponda.

### Ejemplos
- Infinitivo: **querer** → **quiero**, **quieres**, **quiere**...
- Infinitivo: **comer** → **como**, **comes**, **come**...
- Tiempo: presente, pasado y futuro.
- Persona: yo, tú, él/ella, nosotros, vosotros, ellos.
- Número y género cuando sea necesario.
- Concordancia básica entre sujeto, verbo y complementos.

### Diseño
La gramática será una opción configurable. No debe obligar a utilizarla: cada usuario podrá trabajar en modo libre o con asistencia gramatical.

La lógica gramatical deberá estar separada del tablero visual para poder ampliar posteriormente los idiomas y las reglas.


## Voz personalizada neural (futura)

Una funcionalidad futura será crear una **tercera voz personalizada para el niño o la niña**, a partir de muestras de voz autorizadas del padre y de la madre.

### Concepto

La voz final **no será la voz del padre ni la voz de la madre**. El objetivo es generar una voz sintética nueva que combine determinadas características vocales de ambas referencias y esté adaptada al perfil de la persona que utiliza el comunicador.

Flujo conceptual:

```
Voz del padre ─────┐
                   ├──> Modelo de voz ──> Voz sintética propia del niño/niña
Voz de la madre ───┘
```

### Características previstas

- Grabación guiada de muestras de voz de ambos progenitores.
- Creación de un perfil vocal independiente.
- Voz final nueva, no una reproducción directa de ninguna de las dos voces.
- Posibilidad de seleccionar un perfil infantil.
- Ajuste de edad vocal, tono y velocidad.
- Idioma y pronunciación configurables.
- Uso de la voz personalizada como salida principal del comunicador.
- Posibilidad futura de crear diferentes perfiles vocales.
- Funcionamiento local cuando la tecnología lo permita, evitando enviar grabaciones innecesariamente a servidores.

### Evolución técnica

La primera versión podrá utilizar el TTS disponible en Android y una arquitectura preparada para perfiles de voz.

En una fase posterior se podrá integrar un **motor neural de síntesis de voz más avanzado**, capaz de producir una voz mucho más natural y personalizada a partir de las referencias autorizadas.

La aplicación deberá separar:

- `VoiceProfile`: configuración e identidad del perfil.
- `VoiceSample`: muestras utilizadas para crear el perfil.
- `VoiceEngine`: interfaz abstracta para el motor de síntesis.
- `AndroidTtsVoiceEngine`: implementación inicial.
- `NeuralVoiceEngine`: implementación futura para síntesis neural.

### Privacidad y consentimiento

Las grabaciones de voz deberán tratarse como datos sensibles. El proyecto deberá contemplar consentimiento explícito, almacenamiento seguro, eliminación de muestras y transparencia sobre si el procesamiento se realiza localmente o mediante un servicio externo.

**Idea reservada para implementación futura:** voz neural personalizada creada a partir de referencias combinadas del padre y de la madre, generando una tercera voz propia para el niño o la niña.


## Pictograma obligatorio por palabra

Cada palabra o concepto comunicativo deberá tener siempre un **apoyo visual/pictograma** asociado. No queremos un tablero compuesto únicamente por texto.

### Regla de diseño

- Cada botón comunicativo debe mostrar:
  - pictograma/dibujo
  - nombre escrito
  - texto que se pronuncia
- Los emojis que utilizamos actualmente son **provisionales** para el prototipo.
- La arquitectura debe permitir sustituirlos por imágenes/pictogramas reales.
- Al crear un botón nuevo, el editor deberá pedir o seleccionar un pictograma.
- Debe existir una opción para buscar/seleccionar un símbolo alternativo.
- El mismo concepto podrá tener diferentes pictogramas según el perfil o preferencias.
- Los pictogramas deberán poder funcionar sin conexión cuando estén instalados localmente.

### Evolución prevista

El modelo de botón deberá poder evolucionar de un simple emoji a una referencia de recurso visual, por ejemplo:

```
CommunicationButton
├── label
├── speech
├── pictogram
│   ├── type
│   ├── resourceId / localPath
│   └── fallback
└── targetBoardId
```

Esto permitirá empezar con emojis durante el desarrollo y posteriormente incorporar una biblioteca propia de pictogramas, fotografías o símbolos autorizados sin cambiar la lógica de comunicación.
