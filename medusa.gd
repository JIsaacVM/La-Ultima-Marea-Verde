extends Area3D
## MEDUSA: al tocarla la tortuga se la come (cada 10 = +1 vida).

var _t: float = randf() * 10.0
var _modelo: Node3D
var _tentaculos: Array[Node3D] = []
var _base_y: float = 0.0
var _comida: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	_modelo = FabricaModelos.modelo_para(self, "medusa")
	for k in 6:
		var n := _modelo.find_child("Tentaculo%d" % k, true, false) as Node3D
		if n:
			_tentaculos.append(n)
	_base_y = position.y


func _process(delta: float) -> void:
	_t += delta
	if _comida:
		return
	position.y = _base_y + sin(_t * 1.6) * 0.18
	var pulso := 1.0 + sin(_t * 3.2) * 0.07
	var campana := _modelo.get_node_or_null("Campana") as Node3D
	if campana:
		campana.scale = Vector3(pulso, 1.0 / pulso, pulso)
	for k in _tentaculos.size():
		_tentaculos[k].rotation = Vector3(sin(_t * 2.0 + k) * 0.18, 0, cos(_t * 1.7 + k * 1.3) * 0.18)


func _on_body_entered(body: Node3D) -> void:
	if _comida:
		return
	if body.has_method("recolectar_medusa"):
		_comida = true
		body.recolectar_medusa()
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector3.ONE * 0.05, 0.14)
		tw.tween_callback(queue_free) # Autodestruye la medusa al ser comida
