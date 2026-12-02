extends Area3D
## ENTRADA DEL CASTILLO: cuando la tortuga llega, el rey le habla, le da una
## pieza de la gema y se pasa al siguiente nivel.

@export var nombre_rey: String = "Rey del Pacífico (Tortuga Carey)"
@export_multiline var dialogo: String = "Has demostrado valentía al cruzar estas aguas contaminadas. Toma esta primera pieza de la gema."
@export var numero_pieza: int = 1
@export var color_gema: Color = Color(0.4, 0.95, 1.0)
@export var rey_ruta: NodePath

# Indicador para saber si ya se entregó la pieza para que no se repita
var nivel_completado: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	# Verificamos que sea la tortuga la que entra y que no se haya activado antes
	if body.is_in_group("jugador") and not nivel_completado:
		nivel_completado = true
		entregar_pieza_gema(body)


func entregar_pieza_gema(tortuga: Node3D) -> void:
	print("¡Has llegado con ", nombre_rey, "!")
	tortuga.detener()
	var hud: Hud = tortuga.hud
	Sonidos.reproducir("gema", -8.0)
	await hud.dialogo(nombre_rey, dialogo)

	# La pieza de gema vuela hasta la tortuga
	var gema := FabricaModelos.crear_gema(color_gema)
	get_parent().add_child(gema)
	var origen := global_position + Vector3(0, 0.5, -6.0)
	gema.global_position = origen
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(gema, "global_position", tortuga.global_position + Vector3(0, 0.9, 0), 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(gema, "rotation:y", TAU * 3.0, 1.3)
	await tw.finished
	gema.queue_free()
	tortuga.ganar_pieza_gema(numero_pieza)  # Aquí se guarda la pieza y se da la corona
	hud.flash(Color(0.6, 0.95, 1.0), 0.7, 1.0)
	hud.mensaje("¡Pieza %d de 4 obtenida!" % tortuga.piezas_gema, Color(0.6, 0.95, 1.0), 2.2)
	await get_tree().create_timer(1.6).timeout

	if tortuga.piezas_gema == 1:
		hud.mensaje("¡Corona de Algas y Corales!", Color(0.6, 1.0, 0.6), 2.0)
		await get_tree().create_timer(1.8).timeout
	if tortuga.piezas_gema >= 4:
		hud.mensaje("¡Armadura de Cristal Marino!", Color(0.5, 0.95, 1.0), 2.4)
		await get_tree().create_timer(2.4).timeout
	Juego.siguiente_nivel()
