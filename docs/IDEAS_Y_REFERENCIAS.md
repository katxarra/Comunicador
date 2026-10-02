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
