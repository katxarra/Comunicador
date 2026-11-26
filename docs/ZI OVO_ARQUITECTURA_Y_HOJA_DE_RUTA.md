# Ziovo — arquitectura, decisiones de producto y hoja de ruta

> Documento de dirección del producto. El nombre comercial definitivo está pendiente; **Ziovo** es el nombre de trabajo. Este documento registra las decisiones aprobadas y define una evolución incremental de la aplicación Android nativa.

- **Repositorio:** `katxarra/Comunicador`
- **Rama de referencia:** `feature/kotlin-compose-migration`
- **Rama de documentación:** `docs/ziovo-accessibility-offline-roadmap`
- **Fecha:** 26 de noviembre de 2026
- **Estado:** estrategia aprobada; implementación pendiente de auditoría y desarrollo por fases.

---

## 1. Decisiones confirmadas

| Área | Decisión |
|---|---|
| Marca | Se decidirá más adelante; Ziovo es nombre provisional |
| Tecnología Android | Kotlin + Jetpack Compose |
| Público inicial | Familias y una persona usuaria de CAA por licencia |
| Licencia familiar | Una licencia de por vida para una persona usuaria, en hasta dos dispositivos familiares |
| Voces | Ambas: voces preparadas y voces personalizadas |
| IA | Procesamiento local en el dispositivo |
| Sincronización | Local, sin depender de servicios en la nube |
| Diferenciador principal | Accesibilidad, facilidad y fiabilidad de la comunicación |
| Operación | Offline-first; las funciones esenciales no necesitan Internet |
| Empresa prevista | Sociedad española, con ventas internacionales |
| Presupuesto inicial | Menos de 500 €; presupuesto extremadamente limitado |
| Precio de referencia | 59,99 € de lanzamiento (promoción limitada) y 79,99 € precio estándar propuesto |

Los precios son hipótesis comerciales, no precios definitivos ni asesoramiento fiscal. Antes de vender deben validarse impuestos, comisiones de distribución, derechos de consumo, licencias de recursos y costes de mantenimiento.

## 2. Principios no negociables

1. **La comunicación siempre tiene prioridad.** Un fallo de IA, sincronización, copia de seguridad, voz neuronal o personalización no puede bloquear el tablero ni impedir utilizar una voz alternativa.
2. **Offline-first real.** Las funciones esenciales —tableros, selección de palabras, frases, voz disponible localmente, perfiles y ajustes— deben funcionar sin conexión.
3. **La persona controla el mensaje.** La IA puede sugerir, pero nunca hablar en nombre del usuario, cambiar su vocabulario o alterar su mensaje sin una acción explícita.
4. **Accesibilidad como requisito de diseño.** No es un ajuste cosmético que se añade al final.
5. **Privacidad por defecto.** Las frases, perfiles, fotografías, grabaciones y modelos de voz permanecen localmente, salvo una exportación local iniciada por el cuidador.
6. **Compatibilidad y continuidad.** No eliminar el proyecto Flutter de referencia ni realizar migraciones destructivas hasta validar la paridad y las copias de seguridad.
7. **Sin promesas no verificadas.** No anunciar clonación de voz infantil, idiomas, funcionamiento en dispositivos o tiempos de respuesta hasta validarlos técnicamente.

## 3. Situación del repositorio y estrategia de migración

La rama `feature/kotlin-compose-migration` contiene la línea nativa Kotlin + Jetpack Compose y documentación técnica previa sobre voz neuronal offline y entrenamiento/importación de voces. La rama `main` conserva referencias a la anterior implementación Flutter. Por tanto:

- Continuar el trabajo Android sobre la rama Kotlin.
- Mantener `flutter_aac/` como referencia funcional hasta superar las pruebas de paridad.
- No sobrescribir ni borrar carpetas de otros proyectos.
- No cambiar la rama por defecto ni fusionar cambios sin revisión.
- Auditar el estado real de código, pruebas, CI y APK antes de cada fase.

### Componentes ya documentados en la rama Kotlin

- Integración prevista/implementada en el código de `SpeechManager` con sherpa-onnx y Supertonic 3 INT8.
- Voz multilingüe genérica con identificadores de speaker; estos identificadores **no equivalen** a voces infantiles ni a una voz clonada del niño.
- Preparación local del modelo y verificación de checksums durante el proceso de desarrollo/compilación.
- Persistencia de tableros y ajustes en stores existentes; la documentación de migración indica que la persistencia de tableros aún requiere evolución hacia Room.
- Documentación existente sobre entrenamiento de voces e importación de paquetes `.aacvoice`.

Estos puntos describen el estado registrado en la documentación de la rama, no certifican que todas las funciones estén terminadas o validadas en una tablet física.

Documentos relacionados:
- `docs/KOTLIN_MIGRATION_PLAN.md`
- `docs/OFFLINE_TTS_INTEGRATION.md`
- `docs/VOICE_TRAINING_AND_IMPORT.md`
- `docs/IDEAS_Y_REFERENCIAS.md`

## 4. Arquitectura objetivo

La arquitectura se debe alcanzar gradualmente. No convertir de golpe el prototipo actual en decenas de módulos Gradle: primero separar responsabilidades dentro del código existente, añadir pruebas y extraer módulos cuando exista una frontera estable.

### Capas lógicas

| Capa | Responsabilidad |
|---|---|
| Presentación | Compose, navegación, estados de pantalla, accesibilidad visual |
| Dominio | Perfiles, tableros, frases, reglas gramaticales, casos de uso |
| Datos | Repositorios, Room, DataStore, ficheros locales, copias |
| Motores | Voz, IA local, escaneo accesible, transferencia local |
| Seguridad | PIN cuidador, cifrado, importación validada, licencias |

### Paquetes objetivo

```text
com.ziovo.app/
  core/
    common/
    designsystem/
    accessibility/
    audio/
    security/
    storage/
  domain/
    model/
    repository/
    usecase/
  data/
    database/
    preferences/
    repository/
    backup/
    transfer/
  feature/
    onboarding/
    profiles/
    communication/
    sentencebuilder/
    vocabulary/
    routines/
    emotions/
    voice/
    family/
    settings/
  engine/
    speech/
    voicepack/
    localai/
    scanning/
```

La estructura anterior es una dirección objetivo, no una afirmación de que esos paquetes ya existan. Las dependencias deben mantenerse justificadas y ligeras.

### Contratos principales

- `SpeechEngine`: inicializar, preparar, hablar, detener, informar estado y liberar recursos.
- `VoiceCatalog`: enumerar voces disponibles, idioma, backend, compatibilidad y licencia.
- `ProfileRepository`: guardar, cargar, exportar y restaurar perfiles.
- `BoardRepository`: consultar y modificar tableros y botones sin acoplarlos a Compose.
- `LocalSuggestionEngine`: sugerencias opcionales y explicables sin red.
- `LocalTransferManager`: emparejar, exportar, importar y validar paquetes localmente.

El motor de voz debe tener adaptadores separados para:
- TTS neuronal integrado.
- Grabaciones reales de frases y mensajes.
- Voces personalizadas importadas.
- Voz alternativa de respaldo cuando el motor principal no esté disponible.

## 5. Sistema de voz: ambas opciones

### 5.1 Voces preparadas

Ofrecer un catálogo de voces disponibles localmente, con etiquetas honestas:
- Idioma y variante regional.
- Voz o estilo de speaker.
- Backend y tamaño del paquete.
- Estado instalado/no instalado.
- Compatibilidad con el dispositivo.
- Licencia y atribución.

No etiquetar una voz como infantil, juvenil o de una región concreta sin validación humana de su sonido y pronunciación.

### 5.2 Mensajes grabados y voz familiar

Permitir que el cuidador grabe frases frecuentes y mensajes personales. Cada grabación debe:
- Asociarse a un perfil y a un idioma.
- Reproducirse inmediatamente desde almacenamiento local.
- Tener controles para volver a grabar, escuchar y borrar.
- Poder incluirse en una copia cifrada opcional.
- No requerir ningún modelo neuronal.

Esta función es una forma práctica de personalización y puede ofrecer una voz familiar auténtica sin clonar a nadie.

### 5.3 Voz neuronal personalizada

Mantener el trabajo previo de entrenamiento en PC e importación local mediante un paquete versionado `.aacvoice`. La tablet solo ejecutará inferencia; no necesita subir grabaciones ni entrenar modelos.

Antes de habilitar la función comercial:
- Elegir backend/modelo Android compatible.
- Validar idioma, inteligibilidad, latencia, RAM, almacenamiento y consumo.
- Validar licencias del modelo, datos y herramientas de entrenamiento.
- Validar el formato de paquete, hashes y archivos obligatorios.
- Permitir volver a una voz preparada con un toque.
- Probar el funcionamiento en modo avión en dispositivos objetivo.

La posibilidad de crear una voz sintética propia del niño o una tercera voz a partir de referencias autorizadas de familiares es una línea de investigación, no una capacidad garantizada. No se debe afirmar que combinar dos grabaciones produce automáticamente una voz infantil natural.

### 5.4 Consentimiento y protección

La personalización vocal exige consentimiento verificable del hablante o de su representante legal cuando corresponda. Para voces de menores:
- Explicar de forma clara qué se crea y cómo se utiliza.
- No publicar grabaciones ni modelos por defecto.
- Mantener muestras y modelos en almacenamiento privado.
- Ofrecer eliminación de muestras y modelos derivados.
- No permitir la creación de voces de terceros sin autorización.
- Mantener un registro local de procedencia, consentimiento y licencia cuando sea necesario.

## 6. Motor de voz y rendimiento

La latencia de voz es un requisito crítico debido a los retrasos iniciales de varios segundos observados en iteraciones anteriores.

### Reglas de implementación

1. Inicializar y preparar el motor fuera del hilo principal.
2. No crear un motor nuevo por pulsación ni por cambio de pantalla.
3. Precargar el modelo y la voz elegida antes de habilitar el tablero cuando sea posible.
4. Mantener una caché limitada de grabaciones y frases frecuentes.
5. Cancelar correctamente el audio anterior cuando el usuario elija una nueva frase.
6. Dar prioridad a la respuesta de botones sobre tareas secundarias.
7. Gestionar audio focus, interrupciones, liberación de recursos y errores.
8. Exponer estados `LOADING`, `READY` y `ERROR` a la interfaz.
9. Si la voz neuronal falla, ofrecer una voz alternativa o grabaciones disponibles; nunca bloquear la comunicación.

### Objetivos de medición

- Frases grabadas en caché: objetivo de inicio de reproducción inferior a 100 ms en dispositivos de referencia.
- TTS ya inicializado: objetivo inicial inferior a 300 ms para empezar una frase corta, sujeto a medición por dispositivo.
- Primer uso: preparar el motor durante el arranque/onboarding y medir por separado carga fría y reproducción caliente.
- Medir p50 y p95, no solo el mejor resultado.
- Medir en tablet física de gama baja y media, con almacenamiento ocupado y tras reiniciar.
- No presentar objetivos como resultados hasta tener pruebas repetibles.

## 7. Accesibilidad: diferenciador principal

### Acceso táctil y visual

- Tamaño, separación, número de columnas y distribución configurables.
- Objetivos táctiles amplios y consistentes.
- Alto contraste y temas legibles.
- Texto ajustable, pictogramas visibles y etiquetas accesibles.
- Respuesta visual inmediata y feedback háptico/sonoro opcional.
- Prevención de pulsaciones accidentales y tiempo de pulsación configurable.
- Interfaz estable: evitar mover botones automáticamente o cambiar ubicaciones sin permiso.

### Acceso por escaneo y pulsadores

- Escaneo por filas y columnas.
- Escaneo automático con velocidad y pausa configurables.
- Selección mediante teclado o pulsadores HID compatibles.
- Indicador visual claro de elemento seleccionado.
- Ajuste del número de ciclos, velocidad, pausa y repetición.
- Pruebas con dispositivos reales; no asumir que todos los pulsadores Bluetooth se comportan igual.

### Lectores de pantalla y semántica

- Etiquetas semánticas Compose para cada botón.
- Orden de foco lógico.
- Estados seleccionados y acciones anunciados correctamente.
- Compatibilidad con TalkBack y tamaño de fuente del sistema.
- No transmitir información solo mediante color.
- Pruebas manuales con tecnologías de asistencia.

### Accesibilidad futura

El seguimiento ocular y otras interfaces avanzadas quedan fuera de la primera entrega hasta identificar hardware compatible, API disponible, calibración y pruebas con usuarios. No se debe prometer compatibilidad universal.

## 8. IA local y personalización

La IA debe ser una ayuda opcional, nunca una condición para comunicarse.

### Funciones iniciales sin LLM

- Accesos rápidos configurables.
- Favoritos y frases frecuentes.
- Ordenación elegida por el cuidador o el usuario.
- Reglas gramaticales locales por idioma.
- Sugerencias basadas en preferencias explícitas.
- Rutinas visuales y secuencias configuradas por la familia.

### Funciones avanzadas

Evaluar un modelo pequeño local solo cuando una función no pueda resolverse de forma más simple. Antes de incorporar un LLM:
- Definir tarea y beneficio medible.
- Medir RAM, almacenamiento, batería y latencia.
- Comprobar licencia comercial.
- Garantizar que se puede desactivar y que el tablero sigue funcionando.
- Evitar inferir diagnósticos, emociones, capacidades o intenciones.
- No modificar el mensaje final sin confirmación del usuario.

La app no debe subir frases, historial, audio o perfil a una API. No debe incluir permiso de Internet salvo una decisión futura explícita, revisada y separada de las funciones esenciales.

## 9. Perfiles, idioma y gramática

Cada persona tendrá un perfil independiente con:
- Nombre visible o alias.
- Idiomas y variantes.
- Voz principal y voz alternativa.
- Preferencias de vocabulario.
- Tamaño de botones, contraste y acceso.
- Modo de escaneo y pulsadores.
- Tableros, favoritos y rutinas.
- Preferencias gramaticales.

El género gramatical será opcional, editable y no inferido automáticamente. La concordancia se aplicará por idioma y preferencia elegida; por ejemplo, «estoy cansado/cansada» o «eu sou lindo/linda». Debe existir un modo libre que no imponga correcciones gramaticales.

La interfaz traducida no equivale a una localización completa. Cada idioma debe validar vocabulario, gramática, voz, pronunciación y materiales de ayuda con hablantes nativos.

## 10. Datos locales y sincronización entre dos dispositivos

### Almacenamiento

- Room para perfiles, tableros, botones, vocabulario, rutinas y metadatos.
- DataStore para preferencias sencillas.
- Archivos privados para audio, fotos, pictogramas y modelos.
- Android Keystore para proteger claves.
- Migraciones versionadas y pruebas de conservación de datos.

No migrar desde el almacenamiento actual hasta:
1. Inventariar el formato real y todas las versiones.
2. Crear exportación de seguridad.
3. Implementar migración idempotente.
4. Probar con copias reales anonimizadas.
5. Verificar que ningún tablero, foto o ajuste desaparece.
6. Mantener ruta de recuperación.

### Transferencia local

Primera versión:
- Exportar paquete cifrado desde el dispositivo de origen.
- Emparejar mediante QR o código de un solo uso.
- Transferir archivo por Android Sharesheet, almacenamiento local o conexión directa compatible.
- Importar mediante Storage Access Framework.
- Validar firma/hash, versión, tamaño, archivos y esquema.
- Mostrar resumen y pedir confirmación antes de reemplazar datos.

Evolución posterior:
- Transferencia directa por Wi-Fi local o Bluetooth.
- Cifrado de extremo a extremo durante la transferencia.
- Detección de conflictos y elección explícita de la versión.
- Nunca sincronizar silenciosamente cambios contradictorios.

Un QR solo inicia o autoriza el emparejamiento; no debe transportar modelos de voz, fotografías ni datos privados.

## 11. Licencia familiar y modelo comercial

### Licencia

Una licencia de por vida para una persona usuaria de CAA, activable en hasta dos dispositivos familiares. La licencia no permite dos usuarios AAC distintos ni uso compartido de una licencia por un centro con múltiples usuarios.

### Precio propuesto

- Edición Start gratuita con límites claros y utilidad real.
- Family: 59,99 € en promoción de lanzamiento limitada.
- Family: 79,99 € como precio estándar propuesto.
- Complementos de voz solo si los derechos de distribución lo permiten.
- Licencia profesional separada en el futuro.

### Principios de activación

- La licencia no debe bloquear la comunicación offline.
- Guardar una autorización local verificable.
- Permitir sustitución de un dispositivo averiado mediante un procedimiento de recuperación.
- Evitar una comprobación de servidor en cada inicio.
- Definir claramente qué significa «de por vida», qué actualizaciones incluye y qué servicios externos quedan excluidos.

### Presupuesto

El presupuesto inicial inferior a 500 € obliga a priorizar:
1. Producto fiable y pruebas con familias.
2. Revisión legal y de privacidad imprescindible.
3. Registro y distribución solo cuando se pueda mantener la empresa y sus obligaciones.
4. Web sencilla y materiales de demostración de bajo coste.
5. Nada de campañas publicitarias relevantes antes de validar el producto.

La constitución de una sociedad, contabilidad, Seguridad Social, fiscalidad y asesoramiento pueden superar el presupuesto inicial. Obtener una estimación de un gestor antes de comprometerse con gastos recurrentes.

## 12. Hoja de ruta de implementación

### Fase 0 — Auditoría y protección de la versión actual

- [ ] Revisar ramas, commits, estructura, CI y estado real de Kotlin.
- [ ] Identificar funciones que ya existen y no duplicarlas.
- [ ] Ejecutar pruebas y compilación reproducible.
- [ ] Crear copia de seguridad y comprobar restauración.
- [ ] Registrar rendimiento actual de voz en tablet física.
- [ ] No borrar Flutter ni carpetas ajenas.

**Salida:** informe de estado, lista de deuda técnica y línea base de rendimiento.

### Fase 1 — Comunicación fiable y accesibilidad básica

- [ ] Corregir latencia de primera pulsación y reproducción repetida.
- [ ] Preparar voz durante el inicio sin bloquear la interfaz.
- [ ] Asegurar stop, cancelación y liberación de recursos.
- [ ] Probar tablero, frases, favoritos y perfil sin Internet.
- [ ] Ajustar botones, contraste, texto y semántica TalkBack.
- [ ] Añadir pruebas unitarias y UI para las rutas principales.

**Criterio de salida:** el usuario puede construir y pronunciar frases repetidamente, sin bloqueos, con el dispositivo en modo avión.

### Fase 2 — Perfiles y voz personal

- [ ] Perfiles separados y preferencias persistentes.
- [ ] Selector de voces preparadas.
- [ ] Grabación y reproducción de mensajes familiares.
- [ ] Biblioteca local de grabaciones.
- [ ] Borrado seguro y exportación.
- [ ] Recuperación ante voz o modelo no disponible.

**Criterio de salida:** cambiar de perfil cambia la voz y preferencias sin mezclar datos entre personas.

### Fase 3 — Persistencia y transferencia

- [ ] Diseñar migración segura a Room.
- [ ] Mantener compatibilidad con copias antiguas.
- [ ] Exportar e importar paquetes validados.
- [ ] Emparejamiento QR.
- [ ] Transferencia local y pruebas de restauración.
- [ ] Probar sustitución de dispositivo.

**Criterio de salida:** migrar o transferir un perfil no pierde tableros, imágenes, grabaciones ni ajustes.

### Fase 4 — Acceso avanzado

- [ ] Escaneo por filas y columnas.
- [ ] Escaneo automático.
- [ ] Teclado y pulsadores HID compatibles.
- [ ] Ajustes de velocidad, pausa y selección.
- [ ] Pruebas con personas usuarias y cuidadores voluntarios.
- [ ] Resolver problemas de foco, selección y activación accidental.

**Criterio de salida:** completar una secuencia de comunicación sin depender de gestos táctiles precisos.

### Fase 5 — IA local y voz neuronal personalizada

- [ ] Sugerencias locales simples y explicables.
- [ ] Gramática por idioma y preferencia.
- [ ] Evaluar modelo local solo para tareas justificadas.
- [ ] Definir backend de voz personalizada y requisitos del dispositivo.
- [ ] Validar paquete `.aacvoice`, licencias y consentimiento.
- [ ] Evaluar inteligibilidad, naturalidad y latencia con hablantes autorizados.
- [ ] Mantener voz alternativa preparada.

**Criterio de salida:** cada función neuronal es opcional, funciona sin Internet y no afecta a la disponibilidad del comunicador.

### Fase 6 — Validación comercial

- [ ] Piloto con familias.
- [ ] Pruebas de usabilidad y accesibilidad.
- [ ] Revisar privacidad, GDPR, datos de menores y política de Google Play.
- [ ] Verificar derechos de pictogramas, voces, modelos y fotografías.
- [ ] Definir soporte, términos, licencia y devoluciones.
- [ ] Lanzar primero en mercados e idiomas que estén realmente validados.

**Criterio de salida:** producto, soporte, impuestos y derechos preparados para ventas reales.

## 13. Pruebas y puertas de calidad

Cada pull request debe ejecutar, cuando proceda:
- Pruebas unitarias.
- Pruebas de repositorios y migraciones.
- Pruebas de UI Compose.
- Lint y compilación Debug.
- Verificación de permisos y ausencia de dependencias de red no aprobadas.
- Inspección del APK y de los modelos/ABI empaquetados.
- Comprobación de que los modelos no se descargan al abrir la app.

Pruebas físicas obligatorias antes de release:
- Modo avión y reinicio.
- Primera voz después de instalación.
- Primera voz después de reiniciar.
- Pulsaciones rápidas y repetidas.
- Detener audio mientras se reproduce.
- Cambiar de perfil y de idioma.
- Recuperar copia de seguridad.
- Importar y exportar entre dos dispositivos.
- TalkBack, tamaño de fuente y alto contraste.
- Escaneo y pulsador compatible.
- Actualización conservando los datos.

No marcar una tarea como terminada solo porque compila. Diferenciar siempre entre «implementado», «compila», «probado en emulador» y «validado en tablet física».

## 14. Reglas de trabajo para agentes y colaboradores

- Trabajar en ramas cortas y descriptivas; no hacer commits directamente en la rama estable.
- Leer documentación y código existente antes de cambiar arquitectura.
- No duplicar motores, stores o funciones existentes.
- No eliminar carpetas, recursos, Flutter, historial ni datos de usuario para liberar espacio.
- No hacer force-push.
- No cambiar licencias, modelos, dependencias principales o esquema de datos sin explicar el impacto.
- Pedir aprobación antes de migraciones destructivas, borrado de funciones/datos, publicación, firma de release o merge a la rama estable.
- Añadir pruebas a cada función nueva.
- En cada entrega informar: archivos modificados, comportamiento, pruebas ejecutadas, resultado de build y riesgos pendientes.

## 15. Riesgos que deben mantenerse visibles

| Riesgo | Mitigación |
|---|---|
| Voz neuronal lenta o pesada | Perfilado en dispositivos objetivo; fallback |
| Voz no apropiada para edad/idioma | Etiquetado honesto y validación humana |
| Pérdida de datos en migración | Exportación previa, migraciones probadas y rollback |
| Sincronización sobrescribe cambios | Confirmación y resolución explícita |
| Modelo o pictograma sin derechos comerciales | Auditoría de licencia y procedencia |
| Datos de menores expuestos | Minimización, almacenamiento local y consentimiento |
| Presupuesto insuficiente para SL y obligaciones | Cotización profesional antes de constituir y vender |
| IA propone palabras incorrectas | Sugerencias opcionales, nunca envío automático |

---

## Resultado que buscamos

Ziovo debe ser un comunicador AAC Android accesible, rápido, personalizable y realmente offline. Su ventaja principal será que cada persona pueda comunicarse con el método de acceso, vocabulario, idioma y voz que mejor le funcione, manteniendo el control de sus datos y de su mensaje.

**Prioridad de producto:** accesibilidad y fiabilidad primero; voces personalizadas e IA avanzada después, sin poner nunca en riesgo la comunicación básica.
