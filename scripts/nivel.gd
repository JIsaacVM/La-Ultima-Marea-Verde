class_name Nivel
extends Node3D
## NIVEL DE OCÉANO (Pacífico, Ártico, Índico, Atlántico)
## Este script ARMA TODO el escenario al iniciar: agua, luz, pista de arena,
## corales, algas, rocas, medusas, bolsas, castillo con el rey y la tortuga.
## Cada escena escenario_oceano_*.tscn solo cambia los valores de abajo
## (los puedes editar en el Inspector sin tocar código).

const T_MEDUSA := preload("res://medusa.tscn")
const T_BOLSA := preload("res://bolsa_plastico.tscn")
const T_PEZ := preload("res://pez.tscn")
const T_GUSANO := preload("res://gusano_fuego.tscn")
const T_TIBURON := preload("res://tiburon.tscn")
const T_TORTUGA := preload("res://tortuga.tscn")

const PROFUNDIDAD_FONDO := -4.5

## true = la escena ya trae todos sus nodos (pista, corales, medusas...) guardados.
## false = el nivel se arma por código al iniciar (lo usa el "horneador").
@export var horneado: bool = false
@export var indice_nivel: int = 0
@export var nombre_oceano: String = "Océano Pacífico"
@export_enum("pacifico", "artico", "indico", "atlantico", "final") var tema: String = "pacifico"
@export var longitud: float = 600.0
@export var ancho_pista: float = 7.0
@export var semilla: int = 1
@export var velocidad_avance: float = 12.0
@export var usa_temperatura: bool = false
@export var usa_hidratacion: bool = false
@export var hay_tiburones: bool = false
@export_range(0.3, 2.0) var densidad_obstaculos: float = 1.0
@export_group("Rey del océano")
@export_enum("carey", "laud", "boba", "kemp") var rey: String = "carey"
@export var nombre_rey: String = "Rey del Pacífico (Tortuga Carey)"
@export_multiline var dialogo_rey: String = "Has demostrado valentía al cruzar estas aguas contaminadas. Toma esta primera pieza de la gema."
@export var color_gema: Color = Color(0.4, 0.95, 1.0)

const TEMAS := {
	"pacifico": {
		"arena": Color(0.95, 0.62, 0.2), "arena_lado": Color(0.92, 0.6, 0.28),
		"corales": [Color(0.75, 0.30, 0.88), Color(1.0, 0.42, 0.6), Color(1.0, 0.58, 0.25), Color(0.25, 0.82, 0.85)],
		"algas": [Color(0.45, 0.75, 0.2), Color(0.36, 0.66, 0.26), Color(0.6, 0.82, 0.3)],
		"roca": Color(0.38, 0.38, 0.68),
		"cielo_arriba": Color(0.12, 0.62, 0.98), "cielo_horizonte": Color(0.2, 0.55, 0.9), "fondo": Color(0.04, 0.25, 0.65),
		"niebla": Color(0.04, 0.34, 0.8), "densidad": 0.015, "ambiente": Color(0.55, 0.75, 1.0),
		"luz": Color(1.0, 0.97, 0.85), "castillo": Color(0.93, 0.86, 0.98), "musica": "pacifico",
	},
	"artico": {
		"arena": Color(0.88, 0.96, 1.0), "arena_lado": Color(0.62, 0.82, 0.92),
		"corales": [Color(0.55, 0.88, 1.0), Color(0.86, 0.96, 1.0), Color(0.45, 0.7, 0.95), Color(0.7, 0.85, 1.0)],
		"algas": [Color(0.2, 0.58, 0.58), Color(0.25, 0.5, 0.62), Color(0.3, 0.66, 0.6)],
		"roca": Color(0.68, 0.8, 0.95),
		"cielo_arriba": Color(0.3, 0.72, 0.82), "cielo_horizonte": Color(0.45, 0.78, 0.85), "fondo": Color(0.1, 0.35, 0.45),
		"niebla": Color(0.35, 0.68, 0.78), "densidad": 0.014, "ambiente": Color(0.75, 0.92, 1.0),
		"luz": Color(0.85, 0.95, 1.0), "castillo": Color(0.9, 0.97, 1.0), "musica": "artico",
	},
	"indico": {
		"arena": Color(1.0, 0.76, 0.4), "arena_lado": Color(0.9, 0.52, 0.25),
		"corales": [Color(1.0, 0.3, 0.55), Color(1.0, 0.85, 0.2), Color(0.2, 0.85, 0.8), Color(0.9, 0.4, 0.9)],
		"algas": [Color(0.6, 0.82, 0.2), Color(0.45, 0.72, 0.25), Color(0.75, 0.88, 0.3)],
		"roca": Color(0.62, 0.36, 0.34),
		"cielo_arriba": Color(0.1, 0.82, 0.78), "cielo_horizonte": Color(0.15, 0.75, 0.75), "fondo": Color(0.0, 0.38, 0.42),
		"niebla": Color(0.05, 0.62, 0.65), "densidad": 0.011, "ambiente": Color(0.7, 0.95, 0.9),
		"luz": Color(1.0, 0.95, 0.8), "castillo": Color(1.0, 0.9, 0.8), "musica": "indico",
	},
	"atlantico": {
		"arena": Color(0.76, 0.78, 0.55), "arena_lado": Color(0.55, 0.58, 0.4),
		"corales": [Color(0.55, 0.65, 0.3), Color(0.7, 0.52, 0.3), Color(0.35, 0.58, 0.55), Color(0.78, 0.6, 0.42)],
		"algas": [Color(0.36, 0.52, 0.2), Color(0.42, 0.58, 0.25), Color(0.3, 0.46, 0.26)],
		"roca": Color(0.3, 0.36, 0.52),
		"cielo_arriba": Color(0.06, 0.32, 0.7), "cielo_horizonte": Color(0.08, 0.3, 0.62), "fondo": Color(0.0, 0.1, 0.32),
		"niebla": Color(0.03, 0.22, 0.52), "densidad": 0.016, "ambiente": Color(0.5, 0.65, 0.95),
		"luz": Color(0.9, 0.95, 1.0), "castillo": Color(0.8, 0.85, 0.95), "musica": "atlantico",
	},
	"final": {
		"arena": Color(0.62, 0.6, 0.5), "arena_lado": Color(0.45, 0.45, 0.4),
		"corales": [Color(0.5, 0.5, 0.48), Color(0.42, 0.45, 0.42), Color(0.55, 0.5, 0.45), Color(0.4, 0.42, 0.45)],
		"algas": [Color(0.35, 0.42, 0.25), Color(0.3, 0.38, 0.28), Color(0.4, 0.45, 0.3)],
		"roca": Color(0.35, 0.36, 0.42),
		"cielo_arriba": Color(0.22, 0.4, 0.45), "cielo_horizonte": Color(0.25, 0.4, 0.4), "fondo": Color(0.05, 0.15, 0.18),
		"niebla": Color(0.22, 0.36, 0.34), "densidad": 0.012, "ambiente": Color(0.65, 0.75, 0.75),
		"luz": Color(0.95, 0.92, 0.8), "castillo": Color(0.7, 0.7, 0.7), "musica": "final",
	},
}

var _rng := RandomNumberGenerator.new()
var cfg: Dictionary = {}
var env: Environment
var luz: DirectionalLight3D
var tortuga: CharacterBody3D
var ambiente: Node3D
var objetos: Node3D


func _ready() -> void:
	_rng.seed = semilla
	cfg = TEMAS[tema]
	if has_meta("hornear"):
		# Lo usa la herramienta herramientas/hornear.gd: solo arma el escenario.
		construir_estatico()
		return
	if horneado:
		_enlazar_escenario()
	else:
		construir_estatico()
	_crear_tortuga()
	_crear_controles_tactiles()
	_al_empezar()


## Arma el escenario completo (todo menos la tortuga y la interfaz).
func construir_estatico() -> void:
	_crear_entorno()
	objetos = Node3D.new()
	objetos.name = "Objetos"
	add_child(objetos)
	_construir_mundo()
	_crear_ambiente()


## Si la escena ya trae sus nodos, solo se buscan para poder usarlos.
func _enlazar_escenario() -> void:
	var we := get_node("Entorno") as WorldEnvironment
	we.environment = we.environment.duplicate(true)  # para no modificar el recurso original
	env = we.environment
	luz = get_node_or_null("Sol") as DirectionalLight3D
	objetos = get_node("Objetos")
	ambiente = get_node("Ambiente")
	var previa := get_node_or_null("PreviaTortuga")
	if previa:
		previa.queue_free()  # solo sirve para ver dónde empieza la tortuga en el editor
	var rey_n := get_node_or_null("Rey") as Node3D
	if rey_n:
		FabricaModelos.modelo_para(rey_n, "tortuga_" + rey)  # usa tu .glb si lo pusiste en modelos/


## Los niveles 1-4 construyen una pista; la batalla final lo sobrescribe.
func _construir_mundo() -> void:
	_crear_pista()
	_decorar()
	_crear_obstaculos()
	_crear_castillo()


func _al_empezar() -> void:
	Sonidos.musica("res://cancion_nivel_%d.ogg" % (indice_nivel + 1))
	tortuga.hud.titulo_nivel(nombre_oceano, "Nivel %d" % (indice_nivel + 1))


func _process(_delta: float) -> void:
	if tortuga and ambiente:
		ambiente.global_position = Vector3(0.0, 0.0, tortuga.global_position.z)


# ====================================================================== Entorno
func _crear_entorno() -> void:
	env = Environment.new()
	var cielo_mat := ProceduralSkyMaterial.new()
	cielo_mat.sky_top_color = cfg["cielo_arriba"]
	cielo_mat.sky_horizon_color = cfg["cielo_horizonte"]
	cielo_mat.ground_bottom_color = cfg["fondo"]
	cielo_mat.ground_horizon_color = cfg["cielo_horizonte"]
	cielo_mat.sky_curve = 0.25
	var cielo := Sky.new()
	cielo.sky_material = cielo_mat
	env.background_mode = Environment.BG_SKY
	env.sky = cielo
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = cfg["ambiente"]
	env.ambient_light_energy = 0.34
	env.fog_enabled = true
	env.fog_light_color = cfg["niebla"]
	env.fog_density = cfg["densidad"]
	env.fog_sky_affect = 0.4
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.1
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.85
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.25
	var we := WorldEnvironment.new()
	we.name = "Entorno"
	we.environment = env
	add_child(we)

	luz = DirectionalLight3D.new()
	luz.name = "Sol"
	luz.rotation_degrees = Vector3(-62, 28, 0)
	luz.light_color = cfg["luz"]
	luz.light_energy = 0.62
	luz.shadow_enabled = true
	luz.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	luz.directional_shadow_max_distance = 45.0
	add_child(luz)


func _crear_ambiente() -> void:
	# Todo esto sigue a la tortuga para que siempre haya agua alrededor.
	ambiente = Node3D.new()
	ambiente.name = "Ambiente"
	add_child(ambiente)
	# superficie del mar vista desde abajo
	var sup := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(500, 500)
	sup.mesh = pm
	var ms := ShaderMaterial.new()
	ms.shader = load("res://shaders/superficie_agua.gdshader")
	ms.set_shader_parameter("intensidad", 0.5)
	sup.material_override = ms
	sup.position = Vector3(0, 26, -140)
	sup.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ambiente.add_child(sup)
	# rayos de sol
	var qm := QuadMesh.new()
	qm.size = Vector2(5.0, 48.0)
	var rayos := Node3D.new()
	rayos.name = "Rayos"
	ambiente.add_child(rayos)
	for k in 14:
		var r := MeshInstance3D.new()
		r.mesh = qm
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/rayos_luz.gdshader")
		m.set_shader_parameter("fase", float(k) * 1.7)
		m.set_shader_parameter("intensidad", _rng.randf_range(0.16, 0.32))
		r.material_override = m
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.position = Vector3(_rng.randf_range(-32, 32), 4.0, -_rng.randf_range(15, 120))
		r.rotation_degrees = Vector3(0, 0, _rng.randf_range(10, 22))
		r.scale = Vector3(_rng.randf_range(0.7, 1.8), 1, 1)
		rayos.add_child(r)
	# burbujas
	var burbujas := GPUParticles3D.new()
	burbujas.name = "Burbujas"
	burbujas.amount = 110
	burbujas.lifetime = 14.0
	burbujas.preprocess = 10.0
	burbujas.local_coords = false
	burbujas.visibility_aabb = AABB(Vector3(-40, -10, -140), Vector3(80, 60, 200))
	var pp := ParticleProcessMaterial.new()
	pp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pp.emission_box_extents = Vector3(16, 0.5, 45)
	pp.direction = Vector3(0, 1, 0)
	pp.spread = 6.0
	pp.initial_velocity_min = 0.9
	pp.initial_velocity_max = 2.0
	pp.gravity = Vector3.ZERO
	pp.scale_min = 0.4
	pp.scale_max = 1.5
	burbujas.process_material = pp
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.32
	sm.radial_segments = 8
	sm.rings = 4
	sm.material = FabricaModelos.mat_solido(Color(0.8, 0.95, 1.0, 0.4), 0.4)
	burbujas.draw_pass_1 = sm
	burbujas.position = Vector3(0, -3.5, -35)
	ambiente.add_child(burbujas)


# ====================================================================== Pista
func _crear_pista() -> void:
	var z_ini := 14.0
	var z_fin := -(longitud + 60.0)
	var mi := FabricaModelos._inst(
		FabricaModelos.malla_pista(z_ini, z_fin, ancho_pista, cfg["arena"], cfg["arena_lado"]),
		FabricaModelos.mat_vertex(0.95), "Pista")
	add_child(mi)
	var suelo := StaticBody3D.new()
	suelo.name = "SueloPista"
	suelo.collision_layer = 1
	suelo.collision_mask = 0
	var cs := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(ancho_pista, 0.5, absf(z_ini - z_fin))
	cs.shape = caja
	suelo.add_child(cs)
	suelo.position = Vector3(0, -0.3, (z_ini + z_fin) * 0.5)
	add_child(suelo)
	# fondo marino profundo (solo visual)
	var fondo := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(360, longitud + 360)
	fondo.mesh = pm
	fondo.material_override = FabricaModelos.mat_solido(Color(0.05, 0.2, 0.5).lerp(Color(cfg["arena"]), 0.12), 0.0, 1.0)
	fondo.position = Vector3(0, PROFUNDIDAD_FONDO, -longitud * 0.5)
	add_child(fondo)


# ====================================================================== Decoración
func _decorar() -> void:
	var mitad := ancho_pista * 0.5
	var mallas := {}
	for v in 4:
		mallas["c%d" % v] = FabricaModelos.malla_coral(v, cfg["corales"], semilla)
	for v in 3:
		mallas["a%d" % v] = FabricaModelos.malla_alga(v, cfg["algas"], semilla)
	for v in 3:
		mallas["r%d" % v] = FabricaModelos.malla_roca(v + semilla, cfg["roca"])
	for v in 2:
		mallas["p%d" % v] = FabricaModelos.malla_roca(v + 10 + semilla, Color(cfg["roca"]).lightened(0.12), 0.5)
	var deco := Node3D.new()
	deco.name = "Decoracion"
	add_child(deco)
	var carpetas := {}
	for nombre in ["Corales", "Algas", "Rocas", "Piedritas", "RocasLejanas"]:
		var n := Node3D.new()
		n.name = nombre
		deco.add_child(n)
		carpetas[nombre] = n
	var mat_normal := FabricaModelos.mat_vertex(0.9)
	var mat_alga := ShaderMaterial.new()
	mat_alga.shader = load("res://shaders/balanceo.gdshader")
	var z := 25.0
	var z_fin := -(longitud + 70.0)
	while z > z_fin:
		z -= _rng.randf_range(2.0, 4.0)
		for lado: float in [-1.0, 1.0]:
			var r := _rng.randf()
			var clave := ""
			var esc := 1.0
			var x := lado * (mitad + _rng.randf_range(2.5, 15.0))
			if r < 0.30:
				clave = "c%d" % _rng.randi_range(0, 3)
				esc = _rng.randf_range(2.0, 3.6)
			elif r < 0.66:
				clave = "a%d" % _rng.randi_range(0, 2)
				esc = _rng.randf_range(1.4, 2.4)
			elif r < 0.82:
				clave = "r%d" % _rng.randi_range(0, 2)
				x = lado * (mitad + _rng.randf_range(7.0, 28.0))
				esc = _rng.randf_range(3.0, 7.0)
			if clave != "":
				_colocar_deco(carpetas, mallas, mat_normal, mat_alga, clave, x, PROFUNDIDAD_FONDO, z, esc)
		if _rng.randf() < 0.55:  # piedritas sobre la arena
			_colocar_deco(carpetas, mallas, mat_normal, mat_alga, "p%d" % _rng.randi_range(0, 1), _rng.randf_range(-mitad * 0.88, mitad * 0.88), -0.04, z, _rng.randf_range(0.25, 0.5))
		if _rng.randf() < 0.2:   # peñascos lejanos
			var l2 := -1.0 if _rng.randf() < 0.5 else 1.0
			_colocar_deco(carpetas, mallas, mat_normal, mat_alga, "L%d" % _rng.randi_range(0, 2), l2 * _rng.randf_range(34.0, 62.0), PROFUNDIDAD_FONDO - 1.0, z, _rng.randf_range(10.0, 20.0))


## Crea UN nodo de decoración (se puede mover, girar o borrar en el editor).
func _colocar_deco(carpetas: Dictionary, mallas: Dictionary, mat_normal: Material, mat_alga: Material, clave: String, x: float, y: float, z: float, esc: float) -> void:
	var carpeta := "Corales"
	var prefijo := "Coral"
	var malla_id := clave
	match clave[0]:
		"a":
			carpeta = "Algas"
			prefijo = "Alga"
		"r":
			carpeta = "Rocas"
			prefijo = "Roca"
		"p":
			carpeta = "Piedritas"
			prefijo = "Piedra"
		"L":
			carpeta = "RocasLejanas"
			prefijo = "Penasco"
			malla_id = "r" + clave.substr(1)
	var padre: Node3D = carpetas[carpeta]
	var mi := MeshInstance3D.new()
	mi.name = "%s_%03d" % [prefijo, padre.get_child_count() + 1]
	mi.mesh = mallas[malla_id]
	mi.material_override = mat_alga if clave[0] == "a" else mat_normal
	var b := Basis.from_euler(Vector3(0, _rng.randf() * TAU, 0)) * Basis.from_scale(Vector3.ONE * esc)
	mi.transform = Transform3D(b, Vector3(x, y, z))
	mi.visibility_range_end = 170.0
	if clave[0] == "p" or clave[0] == "a":
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(mi)


# ====================================================================== Obstáculos y premios
func _poner(escena: PackedScene, x: float, y: float, z: float) -> Node3D:
	var n := escena.instantiate() as Node3D
	n.position = Vector3(x, y, z)
	objetos.add_child(n, true)
	return n


func _crear_obstaculos() -> void:
	var carriles := [-2.0, 0.0, 2.0]
	var z := -32.0
	var paso := 10.0
	var k := 0
	while z > -(longitud - 30.0):
		var r := _rng.randf()
		var c: float = carriles[_rng.randi() % 3]
		if r < 0.34 * densidad_obstaculos + 0.1:
			# línea de medusas (algunas en arco para saltar a comerlas)
			var arco := _rng.randf() < 0.45
			for j in 3:
				var y := 1.0
				if arco:
					y = 1.0 + 1.0 * (1.0 - absf(j - 1.0))
				_poner(T_MEDUSA, c, y + 0.2, z - j * 3.5)
		elif r < 0.72:
			_poner(T_BOLSA, c, 0.55, z)
			if _rng.randf() < 0.3 * densidad_obstaculos:
				var c2: float = carriles[(carriles.find(c) + 1) % 3]
				_poner(T_BOLSA, c2, 0.55, z - 2.0)
		# premios y peligros especiales de cada océano
		if k % 4 == 2:
			var cs: float = carriles[_rng.randi() % 3]
			if usa_temperatura:
				_poner(T_GUSANO, cs, 0.75, z - 5.0)
			if usa_hidratacion:
				_poner(T_PEZ, cs, 0.9, z - 5.0)
		if hay_tiburones and k % 5 == 3:
			var t := _poner(T_TIBURON, 0.0, 0.7, z - 4.0)
			t.set("x_min", -ancho_pista * 0.5 + 0.9)
			t.set("x_max", ancho_pista * 0.5 - 0.9)
			t.position.x = _rng.randf_range(-2.0, 2.0)
		z -= paso
		k += 1


# ====================================================================== Castillo y rey
func _crear_castillo() -> void:
	var F := FabricaModelos
	var zc := -(longitud + 14.0)
	var muro: Color = cfg["castillo"]
	var coral_c := Color(1.0, 0.45, 0.52)
	var ac := F.Acumulador.new()
	var ven := F.Acumulador.new()
	for s: float in [-1.0, 1.0]:
		ac.agregar(F._caja(Vector3(2.4, 10.0, 3.2)), F.xf(Vector3(3.7 * s, 5.0, 0)), muro, 0.03, 1.0, 0.3)
		ac.agregar(F._caja(Vector3(6.0, 6.5, 2.6)), F.xf(Vector3(8.4 * s, 3.25, -0.3)), muro.darkened(0.06), 0.03, 2.0, 0.3)
		ac.agregar(F._cil(2.3, 2.7, 15.0, 8), F.xf(Vector3(13.5 * s, 7.5, -0.5)), muro.lightened(0.05), 0.03, 3.0, 0.2)
		ac.agregar(F._cil(0.0, 3.3, 5.0, 8), F.xf(Vector3(13.5 * s, 17.5, -0.5)), coral_c, 0.0, 0.0, 0.3)
		ac.agregar(F._esfera(0.55, 6, 4), F.xf(Vector3(13.5 * s, 20.3, -0.5)), Color(1.0, 0.9, 0.4))
		for w in 3:
			ven.agregar(F._caja(Vector3(0.7, 1.2, 0.3)), F.xf(Vector3(13.5 * s, 4.0 + w * 3.6, 1.95)), Color(1.0, 0.88, 0.45))
		for a in 4:
			ac.agregar(F._caja(Vector3(1.0, 1.0, 2.4)), F.xf(Vector3((6.0 + a * 1.8) * s, 7.2, -0.3)), muro.lightened(0.08), 0.02, 4.0)
		# corales decorando las torres
		ac.agregar(F._esfera(0.9, 6, 4), F.xf(Vector3(11.5 * s, 14.0, 1.8)), Color(0.75, 0.3, 0.88), 0.1, 5.0)
		ac.agregar(F._esfera(0.7, 6, 4), F.xf(Vector3(15.3 * s, 11.0, 1.9)), Color(1.0, 0.58, 0.25), 0.1, 6.0)
	ac.agregar(F._caja(Vector3(9.6, 2.4, 3.2)), F.xf(Vector3(0, 11.2, 0)), muro, 0.03, 7.0, 0.3)
	for a in 5:
		ac.agregar(F._caja(Vector3(1.1, 1.1, 3.0)), F.xf(Vector3(-3.6 + a * 1.8, 13.0, 0)), muro.lightened(0.1), 0.02, 8.0)
	ac.agregar(F._prisma_aleta(), F.xf(Vector3(0, 15.0, 0), Vector3.ZERO, Vector3(14, 12, 6)), coral_c)
	var castillo := Node3D.new()
	castillo.name = "Castillo"
	castillo.position = Vector3(0, 0, zc)
	castillo.add_child(F._inst(ac.construir(), F.mat_vertex(0.85), "Muros"))
	castillo.add_child(F._inst(ven.construir(), F.mat_vertex(0.5, Color(1.0, 0.85, 0.4), 1.5), "Ventanas"))
	var brillo := F._inst(F._caja(Vector3(5.0, 10.0, 0.3)), F.mat_solido(Color(1.0, 0.85, 0.5), 1.2), "FondoPuerta")
	brillo.position = Vector3(0, 5, -1.6)
	castillo.add_child(brillo)
	var luz_puerta := OmniLight3D.new()
	luz_puerta.light_color = Color(1.0, 0.85, 0.55)
	luz_puerta.light_energy = 2.0
	luz_puerta.omni_range = 30.0
	luz_puerta.position = Vector3(0, 5, 4)
	castillo.add_child(luz_puerta)
	add_child(castillo)

	# --- Rey en su pedestal ---
	var zr := -(longitud - 1.0)
	var pedestal_ac := F.Acumulador.new()
	pedestal_ac.agregar(F._cil(2.4, 2.6, 0.4, 10), F.xf(Vector3(0, 0.2, 0)), Color(1.0, 0.82, 0.3), 0.01, 1.0, 0.3)
	var pedestal := F._inst(pedestal_ac.construir(), F.mat_vertex(0.4, Color(1, 0.7, 0.2), 0.3), "Pedestal")
	pedestal.position = Vector3(0, 0, zr)
	add_child(pedestal)
	var rey_n := Node3D.new()
	rey_n.name = "Rey"
	var rey_modelo := F.crear("tortuga_" + rey)
	rey_modelo.name = "Modelo"
	rey_n.add_child(rey_modelo)
	rey_n.position = Vector3(0, 0.35, zr)
	rey_n.rotation_degrees = Vector3(0, 180, 0)
	add_child(rey_n)
	var et := Label3D.new()
	et.name = "NombreRey"
	et.text = nombre_rey
	et.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	et.font_size = 48
	et.pixel_size = 0.012
	et.outline_size = 14
	et.modulate = Color(1.0, 0.92, 0.5)
	et.position = Vector3(0, 4.2, zr)
	et.no_depth_test = true
	add_child(et)

	# --- Zona de entrega de la pieza (usa area_3d.gd) ---
	var meta := Area3D.new()
	meta.name = "EntradaCastillo"
	meta.set_script(load("res://area_3d.gd"))
	meta.set("nombre_rey", nombre_rey)
	meta.set("dialogo", dialogo_rey)
	meta.set("numero_pieza", 1)
	meta.set("color_gema", color_gema)
	meta.set("rey_ruta", rey_n.get_path() if rey_n.is_inside_tree() else NodePath(""))
	var cs := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(ancho_pista + 6.0, 8.0, 2.0)
	cs.shape = caja
	meta.add_child(cs)
	meta.position = Vector3(0, 3.0, -(longitud - 8.0))
	add_child(meta)


# ====================================================================== Tortuga
func _crear_tortuga() -> void:
	tortuga = T_TORTUGA.instantiate() as CharacterBody3D
	tortuga.name = "Tortuga"
	_configurar_tortuga(tortuga)
	add_child(tortuga)


func _configurar_tortuga(t: CharacterBody3D) -> void:
	t.position = Vector3(0, 0.6, 0)
	t.set("velocidad_avance", velocidad_avance)
	t.set("limite_izq", -ancho_pista * 0.5 - 1.0)
	t.set("limite_der", ancho_pista * 0.5 + 1.0)
	t.set("y_caida", -3.5)
	t.set("usa_temperatura", usa_temperatura)
	t.set("usa_hidratacion", usa_hidratacion)
	t.set("nombre_nivel", nombre_oceano)


# ====================================================================== Controles táctiles (Android)
const TAM_TACTIL := 110

var _tactiles: Array = []   # [boton, esquina (0 = izq, 1 = der), centro relativo a la esquina]
var _texturas_tactiles := {}


func _crear_controles_tactiles() -> void:
	if tortuga == null or not (OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()):
		return
	var capa := CanvasLayer.new()
	capa.name = "ControlesTactiles"
	capa.layer = 15
	add_child(capa)
	# [acción, flecha dibujada, texto, esquina, centro desde la esquina inferior, deslizable]
	var lista := []
	if tortuga.get("modo_combate"):
		lista = [
			["ui_left", Vector2.LEFT, "", 0, Vector2(90, -170), true],
			["ui_right", Vector2.RIGHT, "", 0, Vector2(250, -170), true],
			["arriba", Vector2.UP, "", 0, Vector2(170, -250), true],
			["abajo", Vector2.DOWN, "", 0, Vector2(170, -90), true],
			["ui_accept", Vector2.ZERO, "Saltar", 1, Vector2(-100, -100), false],
			["disparar", Vector2.ZERO, "Burbuja", 1, Vector2(-240, -90), false],
			["rayo", Vector2.ZERO, "Rayo", 1, Vector2(-90, -240), false],
			["escudo", Vector2.ZERO, "Escudo", 1, Vector2(-225, -225), false],
		]
	else:
		lista = [
			["ui_left", Vector2.LEFT, "", 0, Vector2(100, -100), true],
			["ui_right", Vector2.RIGHT, "", 0, Vector2(240, -100), true],
			["ui_accept", Vector2.UP, "", 1, Vector2(-110, -110), false],
		]
	for d in lista:
		var b := TouchScreenButton.new()
		b.action = d[0]
		b.passby_press = d[5]
		b.texture_normal = _textura_tactil(d[1], false)
		b.texture_pressed = _textura_tactil(d[1], true)
		var forma := CircleShape2D.new()
		forma.radius = TAM_TACTIL * 0.5
		b.shape = forma
		if d[2] != "":
			var l := Label.new()
			l.text = d[2]
			l.size = Vector2(TAM_TACTIL, TAM_TACTIL)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.add_theme_font_size_override("font_size", 22)
			l.add_theme_color_override("font_outline_color", Color(0, 0.05, 0.15, 0.9))
			l.add_theme_constant_override("outline_size", 5)
			b.add_child(l)
		capa.add_child(b)
		_tactiles.append([b, d[3], d[4]])
	# Pausa: arriba a la derecha, debajo de las barras de estado. Sigue activo con
	# el juego en pausa, así un segundo toque reanuda (lo maneja Hud._unhandled_input).
	var pausa := TouchScreenButton.new()
	pausa.action = "pausa"
	pausa.process_mode = Node.PROCESS_MODE_ALWAYS
	pausa.texture_normal = _textura_tactil(Vector2.ZERO, false, true)
	pausa.texture_pressed = _textura_tactil(Vector2.ZERO, true, true)
	var forma_p := CircleShape2D.new()
	forma_p.radius = TAM_TACTIL * 0.5
	pausa.shape = forma_p
	pausa.scale = Vector2.ONE * 0.65
	capa.add_child(pausa)
	_tactiles.append([pausa, 1, Vector2.ZERO])  # su posición se calcula en _colocar_tactiles
	get_viewport().size_changed.connect(_colocar_tactiles)
	_colocar_tactiles()


## Recalcula las posiciones (la pantalla del móvil puede tener otra proporción o girar).
func _colocar_tactiles() -> void:
	var pantalla := get_viewport().get_visible_rect().size
	for t in _tactiles:
		var esquina := Vector2(0.0 if t[1] == 0 else pantalla.x, pantalla.y)
		var b := t[0] as TouchScreenButton
		var centro: Vector2 = t[2]
		if b.action == "pausa":
			centro = Vector2(-60, -pantalla.y + 250)  # medido desde arriba
		b.position = esquina + centro - Vector2.ONE * TAM_TACTIL * 0.5 * b.scale.x


## Círculo semitransparente con borde y (opcional) una flecha, generado por código.
func _textura_tactil(flecha: Vector2, presionado: bool, icono_pausa: bool = false) -> ImageTexture:
	var clave := "%s%s%s" % [flecha, presionado, icono_pausa]
	if _texturas_tactiles.has(clave):
		return _texturas_tactiles[clave]
	var img := Image.create(TAM_TACTIL, TAM_TACTIL, false, Image.FORMAT_RGBA8)
	var c := Vector2.ONE * TAM_TACTIL * 0.5
	var r := TAM_TACTIL * 0.5 - 1.0
	var a := 1.0 if presionado else 0.6
	var punta := c + flecha * r * 0.45
	var lado := Vector2(-flecha.y, flecha.x) * r * 0.38
	var base := c - flecha * r * 0.3
	for y in TAM_TACTIL:
		for x in TAM_TACTIL:
			var q := Vector2(x + 0.5, y + 0.5)
			var dist := q.distance_to(c)
			if dist > r:
				continue
			var col := Color(0.05, 0.2, 0.4, 0.45 * a)
			if dist > r - 4.0:
				col = Color(1, 1, 1, 0.75 * a)
			elif flecha != Vector2.ZERO and Geometry2D.point_is_inside_triangle(q, punta, base + lado, base - lado):
				col = Color(1, 1, 1, 0.9 * a)
			elif icono_pausa and absf(q.y - c.y) < r * 0.4 and absf(absf(q.x - c.x) - r * 0.22) < r * 0.11:
				col = Color(1, 1, 1, 0.9 * a)  # dos barras "II"
			img.set_pixel(x, y, col)
	var tex := ImageTexture.create_from_image(img)
	_texturas_tactiles[clave] = tex
	return tex
