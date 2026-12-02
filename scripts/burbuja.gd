class_name Burbuja
extends Area3D
## BURBUJA DE RESONANCIA CORALINA (ataque básico).
## Avanza hacia adelante; daña los puntos débiles de la planta minera y
## destruye proyectiles enemigos.

var velocidad: float = 34.0
var vida: float = 2.2


func _ready() -> void:
	collision_layer = 0
	collision_mask = 8 | 16
	var cs := CollisionShape3D.new()
	var f := SphereShape3D.new()
	f.radius = 0.45
	cs.shape = f
	add_child(cs)
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.32
	sm.height = 0.64
	sm.radial_segments = 10
	sm.rings = 6
	mi.mesh = sm
	mi.material_override = FabricaModelos.mat_solido(Color(0.7, 0.95, 1.0, 0.55), 1.2)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	area_entered.connect(_on_area_entered)


var _dir: Vector3 = Vector3(0, 0, -1)


func _physics_process(delta: float) -> void:
	# Puntería asistida: se curva suavemente hacia el punto débil más cercano al frente
	var mejor: Node3D = null
	var d_min := 1e9
	for p in get_tree().get_nodes_in_group("punto_debil"):
		var n := p as Node3D
		if n == null or n.global_position.z > global_position.z:
			continue
		var d := n.global_position.distance_to(global_position)
		if d < d_min:
			d_min = d
			mejor = n
	if mejor != null:
		var hacia := (mejor.global_position - global_position).normalized()
		_dir = _dir.lerp(hacia, clampf(3.0 * delta, 0.0, 1.0)).normalized()
	global_position += _dir * velocidad * delta
	vida -= delta
	if vida <= 0.0:
		queue_free()


func _on_area_entered(a: Area3D) -> void:
	if a.is_in_group("punto_debil") and a.has_method("recibir_danio"):
		a.recibir_danio(2.5)
		var t := get_tree().get_first_node_in_group("jugador")
		if t and t.has_method("sumar_carga_gema"):
			t.sumar_carga_gema(5.0)
		Sonidos.reproducir("impacto", -6.0, 1.4)
		queue_free()
	elif a.is_in_group("proyectil_enemigo") and a.has_method("destruir"):
		a.destruir()
		queue_free()
