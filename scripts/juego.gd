extends Node
## AUTOLOAD "Juego"
## Guarda lo que debe sobrevivir entre niveles (vidas, piezas de gema, corona,
## color de la tortuga) y se encarga de cambiar de escena con un fundido.
## Se puede usar desde cualquier script escribiendo:  Juego.vidas

signal estado_cambio

const VIDAS_INICIALES := 3
const MAX_VIDAS := 9
const RUTA_GUARDADO := "user://progreso.cfg"

# Los 5 niveles del documento (Proyecto parcial 1)
const NIVELES := [
	{"id": "pacifico", "nombre": "Océano Pacífico", "escena": "res://escenario_oceano_pacifico.tscn"},
	{"id": "artico", "nombre": "Océano Ártico", "escena": "res://escenario_oceano_artico.tscn"},
	{"id": "indico", "nombre": "Océano Índico", "escena": "res://escenario_oceano_indico.tscn"},
	{"id": "atlantico", "nombre": "Océano Atlántico", "escena": "res://escenario_oceano_atlantico.tscn"},
	{"id": "final", "nombre": "Batalla Final", "escena": "res://escenario_batalla_final.tscn"},
]

# Colores para personalizar a la tortuga verde (menú principal)
const ESTILOS_TORTUGA := [
	{"nombre": "Clásica", "caparazon": Color(0.93, 0.84, 0.18), "piel": Color(0.45, 0.72, 0.22)},
	{"nombre": "Esmeralda", "caparazon": Color(0.20, 0.62, 0.34), "piel": Color(0.50, 0.78, 0.30)},
	{"nombre": "Océano", "caparazon": Color(0.25, 0.55, 0.90), "piel": Color(0.40, 0.75, 0.55)},
	{"nombre": "Coral", "caparazon": Color(0.95, 0.45, 0.50), "piel": Color(0.55, 0.78, 0.35)},
]

var vidas: int = VIDAS_INICIALES
var piezas_gema: int = 0
var tiene_corona: bool = false
var tiene_armadura: bool = false
var estilo_tortuga: int = 0
var nivel_actual: int = 0
var medusas_totales: int = 0
# --- Modo infinito
var modo_infinito: bool = false
var oceano_infinito: int = 0          # índice en NIVELES (0-3)
var distancia_infinito: int = 0       # metros de la partida actual
var records_infinito: Array = [0, 0, 0, 0]

var _fundido: ColorRect
var _cambiando := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_registrar_acciones()
	_crear_capa_fundido()
	cargar()


# ---------------------------------------------------------------- Entradas
func _registrar_acciones() -> void:
	# Las acciones ui_left / ui_right / ui_accept ya existen (Project Settings).
	_accion("disparar", [KEY_Z, KEY_J, KEY_CTRL], [MOUSE_BUTTON_LEFT], [JOY_BUTTON_X])
	_accion("rayo", [KEY_X, KEY_K], [MOUSE_BUTTON_RIGHT], [JOY_BUTTON_Y])
	_accion("escudo", [KEY_C, KEY_L, KEY_SHIFT], [], [JOY_BUTTON_B])
	_accion("arriba", [KEY_W, KEY_UP], [], [JOY_BUTTON_DPAD_UP])
	_accion("abajo", [KEY_S, KEY_DOWN], [], [JOY_BUTTON_DPAD_DOWN])
	_accion("pausa", [KEY_ESCAPE, KEY_P], [], [JOY_BUTTON_START])


func _accion(nombre: String, teclas: Array, botones_mouse: Array, botones_joy: Array) -> void:
	if not InputMap.has_action(nombre):
		InputMap.add_action(nombre)
	for t in teclas:
		var e := InputEventKey.new()
		e.physical_keycode = t
		InputMap.action_add_event(nombre, e)
	for b in botones_mouse:
		var m := InputEventMouseButton.new()
		m.button_index = b
		InputMap.action_add_event(nombre, m)
	for j in botones_joy:
		var jb := InputEventJoypadButton.new()
		jb.button_index = j
		InputMap.action_add_event(nombre, jb)


# ---------------------------------------------------------------- Partida
func nueva_partida() -> void:
	iniciar_nivel(0, true)


func iniciar_nivel(indice: int, reiniciar_vidas: bool = true) -> void:
	modo_infinito = false
	nivel_actual = clampi(indice, 0, NIVELES.size() - 1)
	# El progreso se deduce del nivel: cada nivel superado da 1 pieza de gema.
	piezas_gema = mini(nivel_actual, 4)
	tiene_corona = nivel_actual >= 1
	tiene_armadura = nivel_actual >= 4
	if reiniciar_vidas:
		vidas = VIDAS_INICIALES
	else:
		vidas = maxi(vidas, VIDAS_INICIALES)
	guardar()
	cambiar_escena(NIVELES[nivel_actual]["escena"])


func reintentar_nivel() -> void:
	if modo_infinito:
		terminar_infinito()
		iniciar_infinito(oceano_infinito)
	else:
		iniciar_nivel(nivel_actual, true)


# ---------------------------------------------------------------- Modo infinito
func iniciar_infinito(indice_oceano: int) -> void:
	modo_infinito = true
	oceano_infinito = clampi(indice_oceano, 0, records_infinito.size() - 1)
	distancia_infinito = 0
	vidas = VIDAS_INICIALES
	# Corona/armadura según el progreso de la historia (no lo modifica).
	piezas_gema = mini(nivel_actual, 4)
	tiene_corona = nivel_actual >= 1
	tiene_armadura = nivel_actual >= 4
	cambiar_escena("res://modo_infinito.tscn")


func record_infinito(indice_oceano: int) -> int:
	return int(records_infinito[indice_oceano])


## Guarda la distancia de la partida si es récord. Devuelve true si lo fue.
func terminar_infinito() -> bool:
	if distancia_infinito > record_infinito(oceano_infinito):
		records_infinito[oceano_infinito] = distancia_infinito
		guardar()
		return true
	return false


func siguiente_nivel() -> void:
	if nivel_actual >= NIVELES.size() - 1:
		ir_al_menu()
	else:
		iniciar_nivel(nivel_actual + 1, false)


func ir_al_menu() -> void:
	if modo_infinito:
		terminar_infinito()
		modo_infinito = false
	cambiar_escena("res://menu_principal.tscn")


func estilo() -> Dictionary:
	return ESTILOS_TORTUGA[estilo_tortuga % ESTILOS_TORTUGA.size()]


func sumar_vida(n: int = 1) -> void:
	vidas = mini(vidas + n, MAX_VIDAS)
	estado_cambio.emit()


# ---------------------------------------------------------------- Guardado
func guardar() -> void:
	var c := ConfigFile.new()
	c.set_value("progreso", "nivel", nivel_actual)
	c.set_value("progreso", "estilo", estilo_tortuga)
	c.set_value("infinito", "records", records_infinito)
	c.save(RUTA_GUARDADO)


func cargar() -> void:
	var c := ConfigFile.new()
	if c.load(RUTA_GUARDADO) == OK:
		nivel_actual = int(c.get_value("progreso", "nivel", 0))
		estilo_tortuga = int(c.get_value("progreso", "estilo", 0))
		var r: Array = c.get_value("infinito", "records", [0, 0, 0, 0])
		for i in mini(r.size(), records_infinito.size()):
			records_infinito[i] = int(r[i])


func hay_progreso() -> bool:
	return FileAccess.file_exists(RUTA_GUARDADO) and nivel_actual > 0


# ---------------------------------------------------------------- Fundido
func _crear_capa_fundido() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 100
	add_child(capa)
	_fundido = ColorRect.new()
	_fundido.color = Color(0.0, 0.05, 0.15, 0.0)
	_fundido.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fundido.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa.add_child(_fundido)


func cambiar_escena(ruta: String) -> void:
	if _cambiando:
		return
	_cambiando = true
	get_tree().paused = false
	var t := create_tween()
	t.tween_property(_fundido, "color:a", 1.0, 0.35)
	await t.finished
	get_tree().change_scene_to_file(ruta)
	await get_tree().process_frame
	await get_tree().process_frame
	var t2 := create_tween()
	t2.tween_property(_fundido, "color:a", 0.0, 0.5)
	await t2.finished
	_cambiando = false
