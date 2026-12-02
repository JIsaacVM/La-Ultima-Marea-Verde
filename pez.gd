extends Area3D
## PEZ DE ARRECIFE: hidrata a la tortuga (nivel 3). En la batalla final lo
## lanzan las focas y devuelve 1 vida.

var _t: float = randf() * 10.0
var _cola: Node3D
var _base_y: float = 0.0
var _vuelo: bool = false
var _p0: Vector3
var _p1: Vector3
var _tv: float = 1.5
var _tt: float = 0.0
var _tomado: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	var m := FabricaModelos.modelo_para(self, "pez")
	_cola = m.find_child("Cola", true, false) as Node3D
	_base_y = position.y


func lanzar(origen: Vector3, destino: Vector3, tiempo: float = 1.5) -> void:
	_vuelo = true
	_p0 = origen
	_p1 = destino
	_tv = tiempo
	global_position = origen
	get_tree().create_timer(tiempo + 9.0).timeout.connect(func():
		if is_instance_valid(self):
			queue_free())


func _process(delta: float) -> void:
	_t += delta
	if _cola:
		_cola.rotation.y = sin(_t * 12.0) * 0.5
	if _vuelo:
		_tt += delta
		var u := clampf(_tt / _tv, 0.0, 1.0)
		global_position = _p0.lerp(_p1, u) + Vector3(0, 4.0 * 3.5 * u * (1.0 - u), 0)
		rotation.x = lerpf(0.5, -0.5, u)
		if u >= 1.0:
			_vuelo = false
			rotation.x = 0.0
	else:
		if _base_y != 0.0 or not _vuelo:
			rotation.y = sin(_t * 1.5) * 0.5


func _on_body_entered(body: Node3D) -> void:
	if _tomado or _vuelo:
		return
	if body.has_method("recolectar_pez"):
		_tomado = true
		body.recolectar_pez()
		queue_free()
