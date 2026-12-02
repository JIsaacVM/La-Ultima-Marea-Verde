extends Nivel
## NIVEL 5: BATALLA FINAL
## Regresas a tu arrecife natal, ahora contaminado. Con las 4 piezas de la
## gema (Armadura de Cristal Marino) peleas contra la planta minera:
##   Z = burbuja · X = rayo solar (barra llena) · C = escudo.
## Las focas aliadas (puntos Marker3D de la escena) te lanzan peces: +1 vida.

const T_PEZ_L := preload("res://pez.tscn")
const POS_PLANTA := Vector3(0, 0, -42)

var planta: PlantaMinera
var _focas: Array[Node3D] = []
var _terminado: bool = false


func _construir_mundo() -> void:
	var F := FabricaModelos
	# --- Suelo de la arena (disco de 80 m de radio) ---
	var ac := F.Acumulador.new()
	ac.agregar(F._cil(80.0, 84.0, 1.0, 30), F.xf(Vector3(0, -0.5, 0)), cfg["arena"], 0.0)
	var suelo := F._inst(ac.construir(), F.mat_vertex(0.95), "Arena")
	add_child(suelo)
	var cuerpo := StaticBody3D.new()
	cuerpo.collision_layer = 1
	var cs := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = 80.0
	cil.height = 1.0
	cs.shape = cil
	cuerpo.add_child(cs)
	cuerpo.position = Vector3(0, -0.5, 0)
	add_child(cuerpo)

	_decorar_arena()

	# --- Planta minera ---
	planta = PlantaMinera.new()
	planta.name = "PlantaMinera"
	planta.position = POS_PLANTA
	planta.scale = Vector3.ONE * 1.2
	add_child(planta)
	_conectar_planta()

	# --- Focas aliadas en los Marker3D de la escena ---
	for nombre in ["PuntoFoca1", "PuntoFoca2"]:
		var m := get_node_or_null(nombre) as Marker3D
		if m == null:
			continue
		var foca := Node3D.new()
		foca.name = "Foca" + nombre.right(1)
		var foca_modelo := FabricaModelos.crear("foca")
		foca_modelo.name = "Modelo"
		foca.add_child(foca_modelo)
		foca.scale = Vector3.ONE * 1.3
		add_child(foca)
		foca.position = m.position
		# el modelo mira hacia -Z; lo giramos para que mire hacia el centro de la arena
		var d := Vector3(0, 0, 8) - m.position
		foca.rotation.y = atan2(-d.x, -d.z)
		_focas.append(foca)


func _decorar_arena() -> void:
	var mallas := {}
	for v in 4:
		mallas["c%d" % v] = FabricaModelos.malla_coral(v, cfg["corales"], 9)
	for v in 3:
		mallas["a%d" % v] = FabricaModelos.malla_alga(v, cfg["algas"], 9)
	for v in 3:
		mallas["r%d" % v] = FabricaModelos.malla_roca(v + 20, cfg["roca"])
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
	for i in 150:
		var ang := _rng.randf() * TAU
		var rad := _rng.randf_range(24.0, 75.0)
		var r := _rng.randf()
		var clave := ""
		var esc := 1.0
		if r < 0.35:
			clave = "c%d" % _rng.randi_range(0, 3)
			esc = _rng.randf_range(1.5, 3.0)
		elif r < 0.65:
			clave = "a%d" % _rng.randi_range(0, 2)
			esc = _rng.randf_range(1.2, 2.2)
		else:
			clave = "r%d" % _rng.randi_range(0, 2)
			esc = _rng.randf_range(2.0, 6.0)
		_colocar_deco(carpetas, mallas, mat_normal, mat_alga, clave, cos(ang) * rad, 0.0, sin(ang) * rad, esc)
	# basura que contamina el arrecife
	for i in 30:
		var bolsa := FabricaModelos.crear_bolsa()
		bolsa.name = "Bolsa_%02d" % (i + 1)
		var ang2 := _rng.randf() * TAU
		var rad2 := _rng.randf_range(10.0, 60.0)
		bolsa.position = Vector3(cos(ang2) * rad2, 0.45, sin(ang2) * rad2)
		bolsa.rotation.y = _rng.randf() * TAU
		bolsa.scale = Vector3.ONE * _rng.randf_range(0.8, 1.4)
		carpetas["Piedritas"].add_child(bolsa)


func _conectar_planta() -> void:
	planta.vida_cambio.connect(func(v: float, m: float): tortuga.hud.set_jefe(v, m))
	planta.destruida.connect(_on_planta_destruida)


func _enlazar_escenario() -> void:
	super()
	planta = get_node("PlantaMinera") as PlantaMinera
	_conectar_planta()
	for nombre in ["Foca1", "Foca2"]:
		var f := get_node_or_null(nombre) as Node3D
		if f:
			FabricaModelos.modelo_para(f, "foca")
			_focas.append(f)


func _configurar_tortuga(t: CharacterBody3D) -> void:
	t.position = Vector3(0, 0.6, 22)
	t.set("modo_combate", true)
	t.set("limite_izq", -14.0)
	t.set("limite_der", 14.0)
	t.set("z_min_combate", -18.0)
	t.set("z_max_combate", 30.0)
	t.set("y_caida", -10.0)
	t.set("camara_pos", Vector3(0, 4.4, 8.5))
	t.set("camara_pitch", -17.0)
	t.set("nombre_nivel", nombre_oceano)


func _al_empezar() -> void:
	Sonidos.musica("res://cancion_nivel_5.ogg")
	tortuga.hud.titulo_nivel("Batalla Final", "Defiende tu hogar")
	tortuga.hud.set_jefe(planta.vida_max, planta.vida_max)
	tortuga.puede_moverse = false
	await get_tree().create_timer(2.0).timeout
	await tortuga.hud.dialogo(PlantaMinera.NOMBRE_VILLANO, "¿Una simple tortuga pretende detener la operación minera más grande del mundo? ¡Activen los extractores!", Color(1.0, 0.5, 0.4))
	await tortuga.hud.dialogo("Tortuga Verde", "¡Este arrecife no te pertenece!", Color(0.5, 1.0, 0.6))
	tortuga.puede_moverse = true
	planta.activa = true
	_ciclo_focas()


func _ciclo_focas() -> void:
	var turno := 0
	await get_tree().create_timer(7.0).timeout
	while not _terminado and is_inside_tree():
		if _focas.size() > 0:
			var foca := _focas[turno % _focas.size()]
			turno += 1
			tortuga.hud.mensaje("¡Una foca te lanza un pez!", Color(0.7, 0.95, 1.0), 1.6)
			Sonidos.reproducir("comer", 0.0, 0.6)
			var tw := create_tween()
			tw.tween_property(foca, "scale", Vector3.ONE * 1.5, 0.15)
			tw.tween_property(foca, "scale", Vector3.ONE * 1.3, 0.2)
			var pez := T_PEZ_L.instantiate()
			add_child(pez)
			var dest: Vector3 = tortuga.global_position + Vector3(randf_range(-3.0, 3.0), 0.7, randf_range(-5.0, -1.0))
			dest.x = clampf(dest.x, -13.0, 13.0)
			dest.z = clampf(dest.z, -15.0, 28.0)
			pez.call("lanzar", foca.global_position + Vector3(0, 1.4, 0), dest, 1.7)
		await get_tree().create_timer(12.0).timeout


func _on_planta_destruida() -> void:
	_terminado = true
	tortuga.hud.mensaje("¡LA PLANTA MINERA COLAPSA!", Color(1.0, 0.9, 0.4), 3.0)
	tortuga.hud.flash(Color(1.0, 0.9, 0.5), 0.8, 1.2)
	tortuga.detener()
	await get_tree().create_timer(4.5).timeout
	_restaurar_arrecife()
	await get_tree().create_timer(4.0).timeout
	tortuga.victoria("La planta minera se hunde y el océano recupera sus minerales. El arrecife vuelve a llenarse de color. ¡Salvaste tu hogar!")


## El arrecife recupera sus colores.
func _restaurar_arrecife() -> void:
	Sonidos.reproducir("gema")
	var bonito: Dictionary = TEMAS["pacifico"]
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(env, "fog_light_color", bonito["niebla"], 3.0)
	tw.tween_property(env, "ambient_light_color", bonito["ambiente"], 3.0)
	var cielo := env.sky.sky_material as ProceduralSkyMaterial
	tw.tween_property(cielo, "sky_top_color", bonito["cielo_arriba"], 3.0)
	tw.tween_property(cielo, "sky_horizon_color", bonito["cielo_horizonte"], 3.0)
	tw.tween_property(env, "fog_density", 0.008, 3.0)
	# corales de colores que "florecen" desde el centro
	var flor := Node3D.new()
	flor.scale = Vector3.ONE * 0.02
	add_child(flor)
	var pal: Array = bonito["corales"]
	for i in 60:
		var ang := randf() * TAU
		var rad := randf_range(8.0, 60.0)
		var mi := MeshInstance3D.new()
		mi.mesh = FabricaModelos.malla_coral(i % 4, pal, i)
		mi.material_override = FabricaModelos.mat_vertex(0.9)
		mi.position = Vector3(cos(ang) * rad, 0, sin(ang) * rad)
		mi.rotation.y = randf() * TAU
		mi.scale = Vector3.ONE * randf_range(1.5, 3.0)
		flor.add_child(mi)
	var tf := create_tween()
	tf.tween_property(flor, "scale", Vector3.ONE, 3.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
