extends Area3D
## GUSANO DE FUEGO: recarga la barra de temperatura (nivel 2, Ártico).

var _t: float = randf() * 10.0
var _tomado: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	FabricaModelos.modelo_para(self, "gusano_fuego")
	if get_node_or_null("Luz") == null:
		var luz := OmniLight3D.new()
		luz.name = "Luz"
		luz.light_color = Color(1.0, 0.5, 0.15)
		luz.light_energy = 1.2
		luz.omni_range = 5.0
		add_child(luz)


func _process(delta: float) -> void:
	_t += delta
	rotation.y = sin(_t * 2.0) * 0.6
	scale = Vector3(1, 1, 1) * (1.0 + sin(_t * 6.0) * 0.04)


func _on_body_entered(body: Node3D) -> void:
	if _tomado:
		return
	if body.has_method("recolectar_gusano"):
		_tomado = true
		body.recolectar_gusano()
		queue_free()
