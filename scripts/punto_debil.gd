class_name PuntoDebil
extends Area3D
## PUNTO DÉBIL de la planta minera (esfera roja brillante). Las burbujas y el
## rayo solar le restan vida a la planta a través de la señal "golpeado".

signal golpeado(cant: float)

var pivote: Node3D


func _init() -> void:
	collision_layer = 8
	collision_mask = 0
	add_to_group("punto_debil")


func _ready() -> void:
	if pivote == null:
		pivote = get_node_or_null("Pivote") as Node3D


func recibir_danio(c: float) -> void:
	golpeado.emit(c)
	if pivote:
		pivote.scale = Vector3.ONE * 1.25
		create_tween().tween_property(pivote, "scale", Vector3.ONE, 0.12)
