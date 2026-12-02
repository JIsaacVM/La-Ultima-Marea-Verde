class_name BarrilToxico
extends Area3D
## BARRIL TÓXICO: proyectil de la planta minera. Cae en un círculo rojo que
## avisa dónde va a explotar. Puedes esquivarlo (moverte o saltar) o destruirlo
## con una burbuja / el rayo solar antes de que caiga.

var _origen: Vector3
var _destino: Vector3
var _duracion: float = 1.8
var _t: float = 0.0
var _marca: MeshInstance3D
var _muerto: bool = false
var _malla: Node3D


func configurar(origen: Vector3, destino: Vector3, duracion: float = 1.8) -> void:
	_origen = origen
	_destino = Vector3(destino.x, 0.0, destino.z)
	_duracion = duracion


func _ready() -> void:
	add_to_group("proyectil_enemigo")
	collision_layer = 16
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var f := SphereShape3D.new()
	f.radius = 0.8
	cs.shape = f
	add_child(cs)
	var F := FabricaModelos
	var ac := F.Acumulador.new()
	ac.agregar(F._cil(0.45, 0.45, 0.85, 8), F.xf(), Color(0.72, 0.9, 0.12), 0.01, 1.0, 0.3)
	ac.agregar(F._cil(0.47, 0.47, 0.14, 8), F.xf(Vector3(0, 0.2, 0)), Color(0.12, 0.12, 0.12))
	ac.agregar(F._cil(0.47, 0.47, 0.14, 8), F.xf(Vector3(0, -0.2, 0)), Color(0.12, 0.12, 0.12))
	_malla = F._inst(ac.construir(), F.mat_vertex(0.5, Color(0.6, 1.0, 0.1), 0.9), "Barril")
	add_child(_malla)
	var luz := OmniLight3D.new()
	luz.light_color = Color(0.6, 1.0, 0.2)
	luz.omni_range = 6.0
	add_child(luz)
	# círculo de aviso en el piso
	_marca = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 2.4
	cm.bottom_radius = 2.4
	cm.height = 0.04
	cm.radial_segments = 20
	_marca.mesh = cm
	_marca.material_override = F.mat_solido(Color(1.0, 0.15, 0.1, 0.4), 1.0)
	_marca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(_marca)
	_marca.global_position = _destino + Vector3(0, 0.06, 0)
	global_position = _origen


func _physics_process(delta: float) -> void:
	if _muerto:
		return
	_t += delta
	var u := clampf(_t / _duracion, 0.0, 1.0)
	global_position = _origen.lerp(_destino, u) + Vector3(0, 9.0 * u * (1.0 - u) * 2.0, 0)
	_malla.rotation += Vector3(6.0, 3.0, 0) * delta
	_marca.scale = Vector3.ONE * lerpf(1.2, 0.6, u)
	if u >= 1.0:
		_explotar()


func _explotar() -> void:
	_muerto = true
	Sonidos.reproducir("explosion", -3.0, 1.2)
	var jug := get_tree().get_first_node_in_group("jugador")
	if jug:
		var d := Vector2(jug.global_position.x - _destino.x, jug.global_position.z - _destino.z).length()
		if d < 2.6 and jug.global_position.y < 1.5 and jug.has_method("recibir_danio"):
			jug.recibir_danio(1, "¡Barril tóxico!")
	_efecto(Color(0.7, 1.0, 0.2, 0.5), 3.4)


func destruir() -> void:
	if _muerto:
		return
	_muerto = true
	Sonidos.reproducir("impacto", -2.0, 0.8)
	_efecto(Color(0.9, 1.0, 0.7, 0.5), 1.8)


func _efecto(color: Color, tam: float) -> void:
	_marca.queue_free()
	_malla.visible = false
	monitorable = false
	var esfera := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 10
	sm.rings = 6
	esfera.mesh = sm
	esfera.material_override = FabricaModelos.mat_solido(color, 1.5)
	esfera.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(esfera)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(esfera, "scale", Vector3.ONE * tam, 0.35)
	tw.tween_property(esfera, "transparency", 1.0, 0.35)
	tw.chain().tween_callback(queue_free)
