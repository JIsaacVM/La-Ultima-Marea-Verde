extends CharacterBody3D
## TORTUGA VERDE (protagonista)
## - Niveles 1-4: avanza sola hacia adelante (-Z); tú la mueves con A/D (o flechas)
##   y saltas con ESPACIO.
## - Nivel 5 (batalla final): te mueves libre (A/D/W/S), saltas y usas las armas
##   de la gema: Z = burbuja, X = rayo solar (cuando la barra está llena), C = escudo.
## Las vidas, piezas de gema y corona se guardan en el autoload "Juego".

@export var velocidad_avance: float = 12.0
@export var velocidad_lateral: float = 8.0
@export var fuerza_salto: float = 7.0
@export var gravedad: float = 18.0

@export var limite_izq: float = -4.0
@export var limite_der: float = 4.0

# --- Estas propiedades viven en el autoload Juego (así sobreviven entre niveles)
var vidas: int:
	get:
		return Juego.vidas
	set(valor):
		Juego.vidas = valor
var piezas_gema: int:
	get:
		return Juego.piezas_gema
	set(valor):
		Juego.piezas_gema = valor
var tiene_corona: bool:
	get:
		return Juego.tiene_corona
	set(valor):
		Juego.tiene_corona = valor

var contador_medusas: int = 0
var contador_plastico: int = 0
var peces_foca: int = 0

# Posición inicial al arrancar o reaparecer
var posicion_inicial: Vector3 = Vector3(0, 1, 0)

# --- Configuración que pone el nivel antes de iniciar
var nombre_nivel: String = ""
var usa_temperatura: bool = false
var usa_hidratacion: bool = false
var modo_combate: bool = false
var z_min_combate: float = -20.0
var z_max_combate: float = 25.0
var camara_pos: Vector3 = Vector3(0, 2.2, 4.2)
var camara_pitch: float = -13.0
var y_caida: float = -10.0

# --- Estado
var puede_moverse: bool = true
var temperatura: float = 100.0
var hidratacion: float = 100.0
var invulnerable: float = 0.0
var escudo_activo: bool = false
var escudo_recarga: float = 0.0
var carga_gema: float = 0.0
var rayo_activo: float = 0.0
var recarga_burbuja: float = 0.0
var _empuje: Vector3 = Vector3.ZERO
var _t: float = 0.0
var _sacudida: float = 0.0
var _t_estado: float = 0.0
var _aviso_estado: bool = false
var _escudo_nodo: MeshInstance3D
var _rayo_area: Area3D
var _rayo_malla: MeshInstance3D
var _fin: bool = false

@onready var hud: Hud = $Hud
@onready var camara: Camera3D = $Camera3D

var pivote: Node3D
var modelo: Node3D
var _aletas: Dictionary = {}
var _cabeza: Node3D


func _ready() -> void:
	add_to_group("jugador")
	posicion_inicial = global_position
	collision_layer = 2
	collision_mask = 1
	_crear_modelo()
	camara.position = camara_pos
	camara.rotation_degrees = Vector3(camara_pitch, 0, 0)
	camara.fov = 72.0
	camara.far = 400.0
	camara.current = true
	hud.configurar(nombre_nivel, usa_temperatura, usa_hidratacion, modo_combate)
	hud.set_temperatura(temperatura)
	hud.set_hidratacion(hidratacion)
	hud.set_escudo(1.0)
	hud.set_carga(0.0)
	Juego.estado_cambio.connect(actualizar_interfaz)
	actualizar_interfaz()


func _crear_modelo() -> void:
	pivote = Node3D.new()
	pivote.name = "Pivote"
	pivote.position = Vector3(0, -0.42, 0)
	pivote.scale = Vector3.ONE * 1.3
	add_child(pivote)
	var estilo := Juego.estilo()
	modelo = FabricaModelos.crear("tortuga_verde", {"caparazon": estilo["caparazon"], "piel": estilo["piel"]})
	pivote.add_child(modelo)
	_cabeza = modelo.find_child("Cabeza", true, false) as Node3D
	for n in ["AletaFrenteIzq", "AletaFrenteDer", "AletaAtrasIzq", "AletaAtrasDer"]:
		_aletas[n] = modelo.find_child(n, true, false)
	if Juego.tiene_corona and _cabeza:
		_cabeza.add_child(FabricaModelos.crear_corona())
	if Juego.tiene_armadura:
		pivote.add_child(FabricaModelos.crear_armadura())


# ============================================================ Animación
func _process(delta: float) -> void:
	_t += delta
	if invulnerable > 0.0:
		invulnerable -= delta
		pivote.visible = fmod(_t, 0.2) < 0.12 or invulnerable <= 0.0
	else:
		pivote.visible = true

	# Aleteo
	var ritmo := 7.5 if puede_moverse else 2.5
	var a := sin(_t * ritmo)
	_girar_aleta("AletaFrenteIzq", a * 0.6)
	_girar_aleta("AletaFrenteDer", -a * 0.6)
	_girar_aleta("AletaAtrasIzq", -a * 0.35)
	_girar_aleta("AletaAtrasDer", a * 0.35)
	if _cabeza:
		_cabeza.rotation.x = sin(_t * 2.0) * 0.06
		_cabeza.rotation.y = -velocity.x * 0.02

	# Inclinación al girar / saltar
	var roll := -velocity.x * 0.035
	var pitch := clampf(velocity.y * 0.035, -0.35, 0.35)
	pivote.rotation.z = lerpf(pivote.rotation.z, roll, 8.0 * delta)
	pivote.rotation.x = lerpf(pivote.rotation.x, pitch, 8.0 * delta)
	pivote.position.y = -0.42 + sin(_t * 3.0) * 0.015

	# Temblor de cámara
	if _sacudida > 0.0:
		_sacudida = maxf(_sacudida - delta * 2.5, 0.0)
		camara.h_offset = randf_range(-1.0, 1.0) * _sacudida * 0.25
		camara.v_offset = randf_range(-1.0, 1.0) * _sacudida * 0.25
	else:
		camara.h_offset = 0.0
		camara.v_offset = 0.0

	if modo_combate:
		_procesar_armas(delta)


func _girar_aleta(nombre: String, ang: float) -> void:
	var n: Node3D = _aletas.get(nombre)
	if n:
		n.rotation.z = ang


# ============================================================ Movimiento
func _physics_process(delta: float) -> void:
	if _fin:
		return
	# 1. Gravedad y salto
	if not is_on_floor():
		velocity.y -= gravedad * delta
	elif puede_moverse and Input.is_action_just_pressed("ui_accept"):
		velocity.y = fuerza_salto
		Sonidos.reproducir("salto", -8.0)

	if puede_moverse:
		if modo_combate:
			var input_x := Input.get_axis("ui_left", "ui_right")
			var input_z := Input.get_axis("arriba", "abajo")
			velocity.x = input_x * velocidad_lateral * 1.2 + _empuje.x
			velocity.z = input_z * velocidad_lateral + _empuje.z
		else:
			# 2. Movimiento lateral y avance automático
			var input_x2 := Input.get_axis("ui_left", "ui_right")
			velocity.x = input_x2 * velocidad_lateral + _empuje.x
			velocity.z = -velocidad_avance
	else:
		velocity.x = 0.0
		velocity.z = 0.0
	_empuje = _empuje.move_toward(Vector3.ZERO, 30.0 * delta)

	move_and_slide()

	# 3. Limitar movimiento lateral en el camino
	global_position.x = clampf(global_position.x, limite_izq, limite_der)
	if modo_combate:
		global_position.z = clampf(global_position.z, z_min_combate, z_max_combate)

	_actualizar_estados(delta)

	# 4. Comprobar si la tortuga cayó al vacío (por debajo de Y = -10)
	if global_position.y < y_caida:
		perder_vida_por_caida()


func detener() -> void:
	puede_moverse = false
	velocity.x = 0.0
	velocity.z = 0.0


func _actualizar_estados(delta: float) -> void:
	if usa_temperatura and puede_moverse:
		temperatura = maxf(temperatura - 3.2 * delta, 0.0)
		hud.set_temperatura(temperatura)
		if temperatura < 35.0 and not _aviso_estado:
			_aviso_estado = true
			hud.mensaje("¡Te estás congelando! Come gusanos de fuego", Color(0.6, 0.9, 1.0), 2.2)
			Sonidos.reproducir("frio")
		if temperatura <= 0.0:
			_t_estado += delta
			if _t_estado >= 3.0:
				_t_estado = 0.0
				recibir_danio(1, "¡Congelación!", true)
		else:
			_t_estado = 0.0
	if usa_hidratacion and puede_moverse:
		hidratacion = maxf(hidratacion - 3.0 * delta, 0.0)
		hud.set_hidratacion(hidratacion)
		if hidratacion < 35.0 and not _aviso_estado:
			_aviso_estado = true
			hud.mensaje("¡Te deshidratas! Come peces de arrecife", Color(1.0, 0.85, 0.4), 2.2)
			Sonidos.reproducir("frio")
		if hidratacion <= 0.0:
			_t_estado += delta
			if _t_estado >= 3.0:
				_t_estado = 0.0
				recibir_danio(1, "¡Deshidratación!", true)
		else:
			_t_estado = 0.0


# ============================================================ Coleccionables y peligros
func recolectar_medusa() -> void:
	contador_medusas += 1
	Juego.medusas_totales += 1
	Sonidos.reproducir("medusa", -4.0, 1.0 + contador_medusas * 0.03)
	if contador_medusas >= 10:
		Juego.sumar_vida(1)
		contador_medusas = 0
		Sonidos.reproducir("vida")
		hud.mensaje("¡+1 VIDA!", Color(1.0, 0.5, 0.65), 1.6)
		hud.flash(Color(1.0, 0.6, 0.8), 0.45, 0.6)
	actualizar_interfaz()


func recolectar_gusano() -> void:
	temperatura = minf(temperatura + 35.0, 100.0)
	_aviso_estado = false
	_t_estado = 0.0
	hud.set_temperatura(temperatura)
	Sonidos.reproducir("comer")
	hud.mensaje("¡Calorcito! +temperatura", Color(1.0, 0.6, 0.25), 1.0)
	hud.flash(Color(1.0, 0.55, 0.15), 0.35, 0.45)


func recolectar_pez() -> void:
	if modo_combate:
		# En la batalla final: cada 3 peces de las focas = +1 vida
		peces_foca += 1
		if peces_foca >= 3:
			peces_foca = 0
			Juego.sumar_vida(1)
			Sonidos.reproducir("vida")
			hud.mensaje("¡+1 VIDA!", Color(1.0, 0.5, 0.65), 1.4)
		else:
			Sonidos.reproducir("comer")
			hud.mensaje("Pez %d/3" % peces_foca, Color(0.7, 0.95, 1.0), 1.0)
	else:
		hidratacion = minf(hidratacion + 35.0, 100.0)
		_aviso_estado = false
		_t_estado = 0.0
		hud.set_hidratacion(hidratacion)
		Sonidos.reproducir("comer")
		hud.mensaje("¡Hidratada! +agua", Color(0.5, 0.9, 1.0), 1.0)
		hud.flash(Color(0.3, 0.8, 1.0), 0.3, 0.45)


func chocar_con_plastico() -> void:
	contador_plastico += 1
	Sonidos.reproducir("bolsa")
	_sacudida = 0.6
	hud.flash(Color(0.2, 0.3, 1.0), 0.5, 0.4)
	if contador_plastico >= 3:
		contador_plastico = 0
		recibir_danio(1, "¡Demasiado plástico!", true)
	else:
		hud.mensaje("¡Bolsa de plástico! %d/3" % contador_plastico, Color(0.6, 0.7, 1.0), 1.0)
	actualizar_interfaz()


func golpe_tiburon(desde: Vector3) -> void:
	var dir := signf(global_position.x - desde.x)
	if dir == 0.0:
		dir = 1.0
	_empuje = Vector3(dir * 14.0, 0, 0)
	recibir_danio(1, "¡Mordisco de tiburón!")


## Quita vidas. `ignora_escudo` se usa para daños que no se pueden bloquear.
func recibir_danio(cantidad: int = 1, motivo: String = "", ignora_escudo: bool = false) -> void:
	if _fin:
		return
	if escudo_activo and not ignora_escudo:
		Sonidos.reproducir("escudo", -4.0, 1.6)
		hud.mensaje("¡Bloqueado!", Color(0.5, 0.95, 1.0), 0.8)
		return
	if invulnerable > 0.0 and not ignora_escudo:
		return
	Juego.vidas -= cantidad
	invulnerable = 1.6
	_sacudida = 1.0
	Sonidos.reproducir("danio")
	hud.flash(Color(1.0, 0.1, 0.1), 0.95, 0.6)
	if motivo != "":
		hud.mensaje(motivo, Color(1.0, 0.45, 0.4), 1.4)
	actualizar_interfaz()
	if vidas <= 0:
		game_over()


func perder_vida_por_caida() -> void:
	if _fin:
		return
	vidas -= 1
	Sonidos.reproducir("caida")
	actualizar_interfaz()
	if vidas <= 0:
		game_over()
	else:
		# Reaparecer al inicio de la pista
		global_position = posicion_inicial
		velocity = Vector3.ZERO
		_empuje = Vector3.ZERO
		invulnerable = 2.0
		hud.flash(Color(0.0, 0.0, 0.0), 0.9, 0.8)
		hud.mensaje("¡Caíste al vacío! Te quedan %d vidas" % vidas, Color(1.0, 0.8, 0.5), 1.8)
		print("¡Caíste al vacío! Te quedan ", vidas, " vidas.")


func actualizar_interfaz() -> void:
	if hud:
		hud.actualizar(vidas, contador_medusas, contador_plastico, piezas_gema)


func game_over() -> void:
	if _fin:
		return
	_fin = true
	puede_moverse = false
	print("Game Over")
	hud.mostrar_game_over()


func ganar_pieza_gema(numero_pieza: int) -> void:
	piezas_gema += numero_pieza
	print("¡Fragmento de gema obtenido! Piezas de gema: ", piezas_gema, "/4")
	Sonidos.reproducir("gema")
	# Al completar el Nivel 1, obtiene la Corona de Algas y Corales
	if piezas_gema == 1:
		tiene_corona = true
		print("¡Has obtenido la Corona de Algas y Corales!")
		if _cabeza and _cabeza.get_node_or_null("Corona") == null:
			_cabeza.add_child(FabricaModelos.crear_corona())
	if piezas_gema >= 4 and pivote.get_node_or_null("Armadura") == null:
		Juego.tiene_armadura = true
		pivote.add_child(FabricaModelos.crear_armadura())
	actualizar_interfaz()


func victoria(texto: String) -> void:
	_fin = true
	puede_moverse = false
	hud.mostrar_victoria(texto)


# ============================================================ Armas (nivel final)
func _procesar_armas(delta: float) -> void:
	if _fin or not puede_moverse:
		return
	recarga_burbuja = maxf(recarga_burbuja - delta, 0.0)
	if Input.is_action_pressed("disparar") and recarga_burbuja <= 0.0:
		disparar_burbuja()
		recarga_burbuja = 0.26

	# Rayo de Luz Solar Oceánica (necesita la barra de la gema llena)
	if rayo_activo > 0.0:
		rayo_activo -= delta
		carga_gema = maxf(carga_gema - delta * 45.0, 0.0)
		hud.set_carga(carga_gema)
		_dano_rayo(delta)
		if rayo_activo <= 0.0:
			_rayo_malla.visible = false
	else:
		# La barra solo se llena con burbujas que aciertan a la planta (ver sumar_carga_gema)
		if Input.is_action_just_pressed("rayo"):
			if carga_gema >= 100.0:
				activar_rayo()
			else:
				hud.mensaje("Rayo %d%%: acierta burbujas a la planta para cargarlo" % int(carga_gema), Color(1.0, 0.92, 0.4), 1.4)

	# Escudo de Caparazón Ancestral
	if escudo_recarga > 0.0:
		escudo_recarga -= delta
		if not escudo_activo:
			hud.set_escudo(1.0 - clampf(escudo_recarga / 8.0, 0.0, 1.0))
	if escudo_activo:
		hud.set_escudo(clampf(escudo_recarga - 8.0 + 3.0, 0.0, 3.0) / 3.0)
		if escudo_recarga <= 8.0:
			_apagar_escudo()
	elif Input.is_action_just_pressed("escudo") and escudo_recarga <= 0.0:
		_encender_escudo()


func disparar_burbuja() -> void:
	var b := Burbuja.new()
	get_parent().add_child(b)
	b.global_position = global_position + Vector3(0, 0.15, -1.0)
	Sonidos.reproducir("burbuja", -6.0, randf_range(0.9, 1.2))


func activar_rayo() -> void:
	rayo_activo = 2.4
	Sonidos.reproducir("rayo")
	if _rayo_area == null:
		_rayo_area = Area3D.new()
		_rayo_area.collision_layer = 0
		_rayo_area.collision_mask = 8 | 16
		var cs := CollisionShape3D.new()
		var forma := BoxShape3D.new()
		forma.size = Vector3(3.4, 3.0, 80.0)
		cs.shape = forma
		_rayo_area.add_child(cs)
		_rayo_area.position = Vector3(0, 0.3, -42.0)
		add_child(_rayo_area)
		_rayo_malla = MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.55
		cm.bottom_radius = 0.55
		cm.height = 80.0
		cm.radial_segments = 10
		_rayo_malla.mesh = cm
		_rayo_malla.rotation_degrees = Vector3(90, 0, 0)
		_rayo_malla.position = Vector3(0, 0.3, -42.0)
		_rayo_malla.material_override = FabricaModelos.mat_solido(Color(1.0, 0.92, 0.45, 0.55), 2.5)
		_rayo_malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_rayo_malla)
	_rayo_malla.visible = true
	hud.mensaje("¡RAYO DE LUZ SOLAR!", Color(1.0, 0.92, 0.4), 1.2)


func _dano_rayo(delta: float) -> void:
	if _rayo_area == null:
		return
	for a in _rayo_area.get_overlapping_areas():
		if a.is_in_group("punto_debil") and a.has_method("recibir_danio"):
			a.recibir_danio(14.0 * delta)
		elif a.is_in_group("proyectil_enemigo") and a.has_method("destruir"):
			a.destruir()


func _encender_escudo() -> void:
	escudo_activo = true
	escudo_recarga = 11.0  # 3 s activo + 8 s de recarga
	Sonidos.reproducir("escudo")
	if _escudo_nodo == null:
		_escudo_nodo = MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.15
		sm.height = 2.3
		sm.radial_segments = 14
		sm.rings = 8
		_escudo_nodo.mesh = sm
		_escudo_nodo.material_override = FabricaModelos.mat_solido(Color(0.4, 0.9, 1.0, 0.28), 1.0)
		_escudo_nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_escudo_nodo)
	_escudo_nodo.visible = true


func _apagar_escudo() -> void:
	escudo_activo = false
	if _escudo_nodo:
		_escudo_nodo.visible = false


## Lo llama la planta minera cuando una burbuja acierta.
func sumar_carga_gema(v: float) -> void:
	if rayo_activo > 0.0:
		return
	carga_gema = minf(carga_gema + v, 100.0)
	hud.set_carga(carga_gema)
	if carga_gema >= 100.0:
		hud.mensaje("¡Rayo solar listo! (X)", Color(1.0, 0.92, 0.4), 1.4)
