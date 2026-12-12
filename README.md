# Beat_Saber

Proyecto final para el curso de Interacción Humano Computador: un juego de ritmo cooperativo y asimétrico inspirado en Beat Saber, hecho en Godot 4.7.

- **Jugador 1 (P1)** usa gafas VR y corta enemigos al ritmo de la música con dos espadas. Un Kinect sigue sus brazos, así que no necesita controles en las manos.
- **Jugador 2 (P2)** se conecta por red desde otra PC y lo defiende con torretas y un escudo, usando teclado y mouse.


## Niveles

| Tutorial | Nivel 1 |
|:---:|:---:|
| ![Tutorial](docs/img/tutorial.jpg) | ![Nivel 1](docs/img/nivel1_p1.jpg) |
| **Nivel 2** | **Nivel 3** |
| ![Nivel 2](docs/img/nivel2_p1.jpg) | ![Nivel 3](docs/img/nivel3_p1.jpg) |

Cada nivel se desbloquea al completar el anterior.

## Cómo se juega

Los dos comparten el combo y la barra de fallos. Un acierto de P1 vacía la barra; si se llena, el nivel se reinicia.

| Amenaza | Quién la resuelve |
|---|---|
| Enemigo normal | P1 lo corta con la espada |
| Enemigo amarillo | Solo P2 puede destruirlo, disparándole |
| Enemigo blindado (morado) | P2 le rompe la armadura y luego P1 lo corta |
| Láser del jefe | P2 activa el escudo a tiempo; si no, la barra sube 8 puntos de 20 |
| Ataque a la torreta | P2 cambia de torreta antes de que explote |

P2 también dispara a los potenciadores: munición, cadencia y puntos dobles. Además, cada corte de P1 tiene un 30 % de probabilidad de darle 2 balas a P2.

| Enemigo blindado, visto por P1 | Torreta de P2 |
|---|---|
| ![Enemigo blindado morado](docs/img/enemigo_blindado.jpg) | ![Vista de la torreta](docs/img/p2_torreta.jpg) |
| **El escudo detiene el láser** | **Aviso para cambiar de torreta** |
| ![Escudo bloqueando el láser](docs/img/p2_escudo.jpg) | ![Aviso de peligro](docs/img/p2_peligro.jpg) |

### Controles

| Jugador | Acción | Control |
|---|---|---|
| P1 | Cortar y pulsar botones | Mover los brazos (Kinect) |
| P1 | Pausar | Juntar las manos durante 1,5 s |
| P2 | Apuntar, disparar, zoom | Mouse, clic izquierdo, clic derecho |
| P2 | Escudo | `Espacio` |
| P2 | Recargar | `R` |
| P2 | Cambiar de torreta | `1` `2` `3` o flechas izquierda / derecha |

## Qué hicimos para que funcione mejor

### Seguimiento del cuerpo
- `external/main.py` lee el Kinect y envía por UDP local solo las 9 articulaciones que usa el juego.
- En cada paquete, el cuerpo se alinea con la cámara de las gafas, para que las manos aparezcan donde el jugador las siente.
- La espada se orienta con la dirección del codo a la mano, sin depender de la rotación de la muñeca.

### Red y cooperación
- **Inicio sincronizado:** la canción empieza cuando ambos jugadores terminaron de cargar el nivel.
- **El servidor decide:** P1 es el anfitrión y resuelve puntaje, fallos y láser, para que ambos vean el mismo resultado.
- **Desconexiones:** se envían señales cada 0,5 s y, tras 5 s sin respuesta, se da por perdida la conexión. P2 intenta reconectarse durante 30 s y P1 recibe un aviso.
- **Estado visible:** un indicador de señal muestra la calidad de la conexión según el ping.
- **Menos tráfico:** la posición de la torreta se envía como máximo 12 veces por segundo, y solo si cambió.
- **Conexión más simple:** el menú muestra la IP del anfitrión y P2 la escribe en un teclado numérico que valida el formato.

### Interacción y claridad
- Los botones se usan con las espadas y la pausa con un gesto, así P1 no tiene que quitarse las gafas.
- La pausa muestra un anillo de progreso para evitar activaciones accidentales.
- El láser avisa en dos fases, con color, sonido y luz, antes de disparar.
- El tutorial presenta las mecánicas de a poco, y los errores de P2 no cuentan mientras practica.
- Las transiciones entre escenas usan fundidos para evitar cortes bruscos en VR.

### Dificultad
- Los enemigos amarillos y blindados avanzan al 75 % de la velocidad normal, para dar tiempo a P2.
- El láser solo aparece si P2 está conectado, porque P1 no puede bloquearlo.

### Métricas de uso
Cada partida guarda datos en `user://metricas_partidas.jsonl`: tiempo en los menús, tiempo hasta la primera acción de cada tipo, fallos por jugador y causa, y combo máximo.

## Cómo ejecutarlo

**Necesitas:** Godot 4.7 y, para P1, gafas compatibles con OpenXR, un Kinect v2 con su SDK y Python con `pykinect2`.

1. Clonar el repositorio y abrir el proyecto en Godot.
2. En la PC de P1, inicia el seguimiento:
   ```bash
   python external/main.py
   ```
3. En la PC de P1, ejecuta el juego. Se inicia como anfitrión en el puerto UDP 8910.
4. En la PC de P2, conectada a la misma red, ejecuta el juego como cliente y escribe la IP que aparece en el menú de P1.


![Menú principal](docs/img/menu.jpg)

## Estructura

| Carpeta | Contenido |
|---|---|
| `src/core` | Arranque, lógica de nivel y torretas |
| `src/managers` | Red, escenas, puntaje, audio, progreso y métricas |
| `src/enemies` | Generadores, enemigos, láser y potenciadores |
| `src/player` | Jugador VR, cuerpo y espadas |
| `src/ui` | Menús, avisos y HUD |
| `levels_data/data` | Escena, canción y notas de cada nivel |
| `external` | Seguimiento con Kinect y conversor de mapas |


## Integrantes del grupo

- Cornejo Castro, José Gabriel
- Hidalgo Machaca, Diego Alejandro
- Huarcaya Lizarraga, Astrid Judith
