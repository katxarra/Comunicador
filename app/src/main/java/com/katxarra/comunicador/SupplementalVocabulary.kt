package com.katxarra.comunicador

/** Extra Spanish vocabulary grouped into small, predictable folders. */
object SupplementalVocabulary {
    private val groups = linkedMapOf(
        "acciones7" to listOf("Conversar", "Narrar", "Describir", "Aconsejar", "Avisar", "Prometer", "Negar", "Aceptar", "Rechazar", "Agradecer"),
        "acciones8" to listOf("Sonreír", "Reír", "Llorar", "Gritar", "Susurrar", "Cantar", "Aplaudir", "Abrazar", "Besar", "Saludar"),
        "acciones9" to listOf("Empujar", "Tirar", "Levantar", "Lanzar", "Atrapar", "Golpear", "Patear", "Rodar", "Equilibrarse", "Agacharse"),
        "acciones10" to listOf("Encender", "Apagar", "Conectar", "Desconectar", "Cargar", "Descargar", "Imprimir", "Enviar", "Instalar", "Eliminar"),
        "acciones11" to listOf("Morder", "Masticar", "Tragar", "Probar", "Soplar", "Untar", "Pelar", "Servir", "Mezclar", "Hornear"),
        "acciones12" to listOf("Ponerse", "Quitarse", "Abrochar", "Desabrochar", "Atar", "Desatar", "Peinarse", "Afeitarse", "Maquillarse", "Perfumar"),
        "acciones13" to listOf("Entrenar", "Practicar", "Enseñar", "Explicar", "Repetir", "Copiar", "Contar", "Sumar", "Restar", "Resolver"),
        "acciones14" to listOf("Cruzar", "Girar", "Conducir", "Aparcar", "Montar", "Acelerar", "Frenar", "Remar", "Navegar", "Orientarse"),
        "acciones15" to listOf("Barrer", "Fregar", "Planchar", "Doblar", "Recoger", "Ordenar", "Tender", "Regar", "Alimentar", "Reparar"),
        "acciones16" to listOf("Respirar", "Estornudar", "Toser", "Bostezar", "Parpadear", "Moverse", "Estirarse", "Relajarse", "Desmayarse", "Temblar"),
        "acciones17" to listOf("Aparecer", "Desaparecer", "Crecer", "Cambiar", "Mejorar", "Empeorar", "Comenzar", "Terminar", "Continuar", "Intentar"),
        "acciones18" to listOf("Elegir", "Decidir", "Planear", "Preparar", "Organizar", "Construir", "Romper", "Arreglar", "Medir", "Pesar"),
        "comida3" to listOf("Pescado", "Carne", "Patata", "Zanahoria", "Tomate", "Lechuga", "Bocadillo", "Cereales", "Helado", "Mermelada"),
        "transporte2" to listOf("Metro", "Taxi", "Barco", "Camión", "Moto", "Patinete", "Tranvía", "Helicóptero", "Cohete", "Furgoneta"),
        "emociones3" to listOf("Decepcionado", "Frustrado", "Asqueado", "Agradecido", "Impaciente", "Ilusionado", "Aliviado", "Tenso", "Envidioso", "Esperanzado"),
        "colegio2" to listOf("Cuaderno", "Goma", "Regla", "Mochila", "Tijeras", "Pegamento", "Pizarra", "Recreo", "Examen", "Tarea"),
        "animales3" to listOf("Jirafa", "Cebra", "León", "Tigre", "Elefante", "Mono", "Oso", "Zorro", "Lobo", "Delfín"),
        "deportes" to listOf("Fútbol", "Baloncesto", "Tenis", "Natación", "Ciclismo", "Atletismo", "Gimnasia", "Escalar", "Patinar", "Esquiar"),
        "tecnologia2" to listOf("Teclado", "Ratón", "Pantalla", "Cámara", "Auriculares", "Altavoz", "Batería", "Contraseña", "Aplicación", "Internet"),
        "hogar2" to listOf("Interruptor", "Enchufe", "Toalla", "Jabón", "Esponja", "Cubo", "Escoba", "Aspiradora", "Cajón", "Armario"),
        "tiempo2" to listOf("Fin de semana", "Semana", "Mes", "Año", "Minuto", "Hora", "Temprano", "Anoche", "Mediodía", "Medianoche"),
        "social2" to listOf("Buenas tardes", "Hasta luego", "Encantado", "De nada", "Disculpa", "¿Qué tal?", "Te quiero", "Te ayudo", "No entiendo", "Estoy aquí"),
        "ropa2" to listOf("Camiseta", "Pantalón", "Calcetines", "Zapatos", "Abrigo", "Guantes", "Bufanda", "Gorro", "Vestido", "Pijama"),
        "naturaleza2" to listOf("Lluvia", "Nieve", "Viento", "Tormenta", "Río", "Lago", "Isla", "Desierto", "Bosque", "Cueva"),
        "ocio2" to listOf("Rompecabezas", "Cartas", "Bloques", "Pintura", "Pelota", "Instrumento", "Guitarra", "Tambor", "Televisión", "Videojuego")
    )

    val options: List<PictogramOption> = groups.flatMap { (category, words) ->
        words.mapIndexed { index, word ->
            PictogramOption("extra_${category}_${index + 1}", word, category)
        }
    }
}
