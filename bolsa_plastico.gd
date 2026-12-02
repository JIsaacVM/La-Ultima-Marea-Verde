extends Area3D
## BOLSA DE PLÁSTICO: cada 3 choques se pierde 1 vida.

var _t: float = randf() * 10.0
var _usada: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	var nueva := get_node_or_null("Modelo") == null
	var m := FabricaModelos.modelo_para(self, "bolsa")
	if nueva:
		m.rotation.y = randf() * TAU


func _process(delta: float) -> void:
	_t += delta
	rotation.z = sin(_t * 1.3) * 0.06


func _on_body_entered(body: Node3D) -> void:
	if _usada:
		return
	if body.has_method("chocar_con_plastico"):
		_usada = true
		body.chocar_con_plastico()
		queue_free() # Elimina la bolsa del camino al chocar
