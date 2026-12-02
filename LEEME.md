# La última marea verde (Godot 4.7)

Abre la carpeta con Godot 4.7 -> Importar -> `project.godot` -> F5.

## Controles
| Acción | Teclas |
|---|---|
| Mover | A / D o flechas (en el nivel final también W / S) |
| Saltar | ESPACIO |
| Burbuja de Resonancia (nivel 5) | Z, J o clic izquierdo |
| Rayo de Luz Solar (la barra se llena SOLO con burbujas que aciertan a la planta) | X, K o clic derecho |
| Escudo de Caparazón | C, L o Shift |
| Pausa | ESC |

## Qué incluye (según tus Proyectos 1 y 2)
- 4 océanos (Pacífico, Ártico, Índico, Atlántico) + batalla final.
- Medusas (10 = +1 vida), bolsas (3 = -1 vida), caída al vacío (reaparece al inicio).
- Ártico: barra de temperatura + gusanos de fuego. Índico: hidratación + peces.
  Atlántico: tiburones.
- Rey de cada océano (Carey, Laúd, Boba, Kemp) que entrega la pieza de gema.
- Corona de algas y corales (tras el nivel 1) y Armadura de Cristal (4 piezas).
- Batalla final: planta minera, 3 armas, focas que lanzan peces.
- Menú con personalización de color, pausa, game over, victoria, sonidos y música
  (generados por código, sin archivos de audio).

## Los escenarios ya son nodos reales
Abre `escenario_oceano_pacifico.tscn` (o cualquier otro) en Godot y verás en el árbol de nodos:
`Entorno` (WorldEnvironment), `Sol` (luz), `Pista` + `SueloPista` (StaticBody3D con su colisión),
`Decoracion` (carpetas Corales, Algas, Rocas, Piedritas: cada una es un MeshInstance3D que puedes mover,
girar, escalar o borrar), `Objetos` (medusas, bolsas, gusanos, peces, tiburones), `Castillo`, `Pedestal`,
`Rey`, `EntradaCastillo`, `Ambiente` (superficie, rayos de luz, burbujas) y `PreviaTortuga`
(solo marca dónde empieza; desaparece al jugar). Las mallas están en la carpeta `mallas/`.

- Mueve/borra lo que quieras y pulsa F5: se respeta tu cambio.
- Para añadir otra medusa: arrastra `medusa.tscn` dentro de `Objetos`.
- `herramientas/hornear.gd` + `herramientas/generadores/` regeneran los escenarios desde cero
  (esto SOBRESCRIBE tus cambios manuales; úsalo solo si quieres empezar de nuevo).

## Archivos
- `scripts/nivel.gd`: lógica de cada nivel; sus propiedades (Inspector) cambian colores, longitud, rey, etc.
- `scripts/fabrica_modelos.gd`: dibuja todos los personajes y decoraciones.
- `tortuga.gd`, `medusa.gd`, `bolsa_plastico.gd`, `area_3d.gd`: tus scripts originales, ampliados.
- `modelos/LEEME.txt`: cómo usar tus .glb de Sketchfab / Poly Pizza.
