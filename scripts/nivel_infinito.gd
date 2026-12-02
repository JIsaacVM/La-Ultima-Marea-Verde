extends Nivel
## MODO INFINITO
## Usa el océano que eligió el jugador (Juego.oceano_infinito) y copia sus
## ajustes del Inspector (tema, tiburones, temperatura, etc.) directamente de
## su escena escenario_oceano_*.tscn. La pista se arma por TRAMOS: los de
## adelante se generan y los de atrás se borran, así nunca se acaba y la
## memoria no crece. No hay castillo ni meta: se juega hasta perder las vidas.

const LARGO_TRAMO := 128.0        # múltiplo de 1.6 (paso de malla_pista)
const DISTANCIA_ADELANTE := 380.0 # cuánta pista existe por delante de la tortuga
const DISTANCIA_ATRAS := 60.0     # se borra lo que quede más atrás de esto
const METROS_DIFICULTAD_MAX := 3000.0  # a esta distancia la dificultad llega a su tope

# Probabilidad de cada "hueco" de la pista al inicio y en la dificultad máxima.
const P_MEDUSAS := Vector2(0.28, 0.13)        # línea de 3 medusas (baja: vidas más difíciles)
const P_BOLSA := Vector2(0.38, 0.66)          # al menos una bolsa (sube)
const P_BOLSA_DOBLE := Vector2(0.15, 0.45)    # de esas, cuántas tapan 2 carriles
const PASO_OBSTACULOS := Vector2(10.0, 7.5)   # metros entre huecos (se acercan)
const VELOCIDAD_MAX := 1.45                   # multiplicador de velocidad al tope

var _tramos: Array[Node3D] = []
var _z_siguiente := 14.0          # donde empieza el próximo tramo a generar
var _z_obstaculo := -32.0         # donde va el próximo obstáculo
var _k_obstaculo := 0
var _densidad_base := 1.0
var _velocidad_base := 12.0
var _distancia := 0.0
var _fondo: MeshInstance3D
var _mallas := {}
var _mat_normal: Material
var _mat_alga: ShaderMaterial


func _ready() -> void:
	_copiar_ajustes_del_oceano(Juego.NIVELES[Juego.oceano_infinito]["escena"])
	horneado = false
	super()


## Lee las propiedades guardadas en la raíz de la escena del océano sin instanciarla.
func _copiar_ajustes_del_oceano(ruta: String) -> void:
	var estado := (load(ruta) as PackedScene).get_state()
	for i in estado.get_node_property_count(0):
		var nombre := estado.get_node_property_name(0, i)
		if nombre in ["script", "horneado", "longitud"]:
			continue
		if nombre in self:
			set(nombre, estado.get_node_property_value(0, i))


func _construir_mundo() -> void:
	_rng.randomize()  # cada partida es distinta
	_densidad_base = densidad_obstaculos
	_velocidad_base = velocidad_avance
	_preparar_decoracion()
	_fondo = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(360, 760)
	_fondo.mesh = pm
	_fondo.material_override = FabricaModelos.mat_solido(Color(0.05, 0.2, 0.5).lerp(Color(cfg["arena"]), 0.12), 0.0, 1.0)
	_fondo.position = Vector3(0, PROFUNDIDAD_FONDO, -200.0)
	add_child(_fondo)
	_generar_tramos(0.0)


func _al_empezar() -> void:
	Sonidos.musica("res://cancion_nivel_%d.ogg" % (indice_nivel + 1))
	tortuga.hud.titulo_nivel(nombre_oceano, "Modo infinito")
	tortuga.hud.activar_modo_infinito(Juego.record_infinito(Juego.oceano_infinito))


func _process(delta: float) -> void:
	super(delta)
	if tortuga == null:
		return
	var z := tortuga.global_position.z
	_fondo.position.z = z - 200.0
	_generar_tramos(z)
	_borrar_tramos_viejos(z)

	if tortuga.is_on_floor():
		# Si cae al vacío, reaparece aquí (no al inicio de la pista).
		tortuga.posicion_inicial = Vector3(0.0, tortuga.global_position.y + 0.4, z)
	_distancia = maxf(_distancia, -z)
	Juego.distancia_infinito = int(_distancia)
	tortuga.hud.set_distancia(int(_distancia))

	tortuga.velocidad_avance = _velocidad_base * lerpf(1.0, VELOCIDAD_MAX, _dificultad())


## 0.0 al empezar → 1.0 a METROS_DIFICULTAD_MAX. Se usa la distancia del
## obstáculo que se está generando (está unos 380 m por delante de la tortuga).
func _dificultad(metros: float = _distancia) -> float:
	return clampf(metros / METROS_DIFICULTAD_MAX, 0.0, 1.0)


# ====================================================================== Tramos
func _generar_tramos(z_tortuga: float) -> void:
	while _z_siguiente > z_tortuga - DISTANCIA_ADELANTE:
		_crear_tramo(_z_siguiente, _z_siguiente - LARGO_TRAMO)
		_z_siguiente -= LARGO_TRAMO


func _borrar_tramos_viejos(z_tortuga: float) -> void:
	while _tramos.size() > 1 and float(_tramos[0].get_meta("z_fin")) > z_tortuga + DISTANCIA_ATRAS:
		_tramos.pop_front().queue_free()


func _crear_tramo(z_ini: float, z_fin: float) -> void:
	var tramo := Node3D.new()
	tramo.name = "Tramo"
	tramo.set_meta("z_fin", z_fin)
	add_child(tramo, true)
	_tramos.append(tramo)

	# pista visible
	tramo.add_child(FabricaModelos._inst(
		FabricaModelos.malla_pista(z_ini, z_fin, ancho_pista, cfg["arena"], cfg["arena_lado"]),
		FabricaModelos.mat_vertex(0.95), "Pista"))
	# suelo (un poco más largo para que no haya huecos entre tramos)
	var suelo := StaticBody3D.new()
	suelo.collision_layer = 1
	suelo.collision_mask = 0
	var cs := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(ancho_pista, 0.5, LARGO_TRAMO + 1.0)
	cs.shape = caja
	suelo.add_child(cs)
	suelo.position = Vector3(0, -0.3, (z_ini + z_fin) * 0.5)
	tramo.add_child(suelo)

	_decorar_tramo(tramo, z_ini, z_fin)
	_obstaculos_tramo(tramo, z_fin)


# ====================================================================== Decoración
func _preparar_decoracion() -> void:
	for v in 4:
		_mallas["c%d" % v] = FabricaModelos.malla_coral(v, cfg["corales"], semilla)
	for v in 3:
		_mallas["a%d" % v] = FabricaModelos.malla_alga(v, cfg["algas"], semilla)
	for v in 3:
		_mallas["r%d" % v] = FabricaModelos.malla_roca(v + semilla, cfg["roca"])
	for v in 2:
		_mallas["p%d" % v] = FabricaModelos.malla_roca(v + 10 + semilla, Color(cfg["roca"]).lightened(0.12), 0.5)
	_mat_normal = FabricaModelos.mat_vertex(0.9)
	_mat_alga = ShaderMaterial.new()
	_mat_alga.shader = load("res://shaders/balanceo.gdshader")


## Igual que Nivel._decorar(), pero solo entre z_ini y z_fin y dentro del tramo.
func _decorar_tramo(tramo: Node3D, z_ini: float, z_fin: float) -> void:
	var mitad := ancho_pista * 0.5
	var carpetas := {}
	for nombre in ["Corales", "Algas", "Rocas", "Piedritas", "RocasLejanas"]:
		var n := Node3D.new()
		n.name = nombre
		tramo.add_child(n)
		carpetas[nombre] = n
	var z := z_ini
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
				_colocar_deco(carpetas, _mallas, _mat_normal, _mat_alga, clave, x, PROFUNDIDAD_FONDO, z, esc)
		if _rng.randf() < 0.55:
			_colocar_deco(carpetas, _mallas, _mat_normal, _mat_alga, "p%d" % _rng.randi_range(0, 1), _rng.randf_range(-mitad * 0.88, mitad * 0.88), -0.04, z, _rng.randf_range(0.25, 0.5))
		if _rng.randf() < 0.2:
			var l2 := -1.0 if _rng.randf() < 0.5 else 1.0
			_colocar_deco(carpetas, _mallas, _mat_normal, _mat_alga, "L%d" % _rng.randi_range(0, 2), l2 * _rng.randf_range(34.0, 62.0), PROFUNDIDAD_FONDO - 1.0, z, _rng.randf_range(10.0, 20.0))


# ====================================================================== Obstáculos
func _poner_en(tramo: Node3D, escena: PackedScene, x: float, y: float, z: float) -> Node3D:
	var n := escena.instantiate() as Node3D
	n.position = Vector3(x, y, z)
	tramo.add_child(n, true)
	return n


## Como Nivel._crear_obstaculos(), pero continuo entre tramos y con dificultad
## progresiva: las bolsas aumentan, las medusas disminuyen y los huecos se acercan.
## Nunca se tapan los 3 carriles a la vez.
func _obstaculos_tramo(tramo: Node3D, z_fin: float) -> void:
	var carriles := [-2.0, 0.0, 2.0]
	while _z_obstaculo > z_fin + 8.0:
		var z := _z_obstaculo
		var k := _k_obstaculo
		var d := _dificultad(-z)
		var p_medusas := lerpf(P_MEDUSAS.x, P_MEDUSAS.y, d)
		var p_bolsa := lerpf(P_BOLSA.x, P_BOLSA.y, d) * _densidad_base
		var r := _rng.randf()
		var c: float = carriles[_rng.randi() % 3]
		if r < p_medusas:
			var arco := _rng.randf() < 0.45
			for j in 3:
				var y := 1.0
				if arco:
					y = 1.0 + 1.0 * (1.0 - absf(j - 1.0))
				_poner_en(tramo, T_MEDUSA, c, y + 0.2, z - j * 2.4)
		elif r < p_medusas + p_bolsa:
			_poner_en(tramo, T_BOLSA, c, 0.55, z)
			if _rng.randf() < lerpf(P_BOLSA_DOBLE.x, P_BOLSA_DOBLE.y, d):
				var c2: float = carriles[(carriles.find(c) + (1 if _rng.randf() < 0.5 else 2)) % 3]
				_poner_en(tramo, T_BOLSA, c2, 0.55, z)
		if k % 4 == 2:
			var cs: float = carriles[_rng.randi() % 3]
			if usa_temperatura:
				_poner_en(tramo, T_GUSANO, cs, 0.75, z - 4.0)
			if usa_hidratacion:
				_poner_en(tramo, T_PEZ, cs, 0.9, z - 4.0)
		if hay_tiburones and k % (5 - int(d * 2.0)) == 0:  # cada 5 huecos → cada 3
			var t := _poner_en(tramo, T_TIBURON, 0.0, 0.7, z - 3.5)
			t.set("x_min", -ancho_pista * 0.5 + 0.9)
			t.set("x_max", ancho_pista * 0.5 - 0.9)
			t.position.x = _rng.randf_range(-2.0, 2.0)
		_z_obstaculo -= lerpf(PASO_OBSTACULOS.x, PASO_OBSTACULOS.y, d)
		_k_obstaculo += 1
