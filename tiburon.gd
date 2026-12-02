extends Area3D
## TIBURÓN (nivel 4): patrulla de lado a lado del camino. Si te toca, pierdes 1 vida.

@export var x_min: float = -3.0
@export var x_max: float = 3.0
@export var velocidad: float = 3.5
var _dir: float = 1.0
var _t: float = 0.0
var _cola: Node3D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	var m := FabricaModelos.modelo_para(self, "tiburon")
	_cola = m.find_child("Cola", true, false) as Node3D
	_dir = 1.0 if randf() < 0.5 else -1.0
	_t = randf() * 5.0


func _process(delta: float) -> void:
	_t += delta
	position.x += _dir * velocidad * delta
	if position.x > x_max:
		_dir = -1.0
	elif position.x < x_min:
		_dir = 1.0
	# El modelo mira hacia -Z; lo giramos hacia donde nada
	rotation.y = lerp_angle(rotation.y, -_dir * PI * 0.5, 6.0 * delta)
	if _cola:
		_cola.rotation.y = sin(_t * 6.0) * 0.4


func _on_body_entered(body: Node3D) -> void:
	if body.has_method("golpe_tiburon"):
		body.golpe_tiburon(global_position)
