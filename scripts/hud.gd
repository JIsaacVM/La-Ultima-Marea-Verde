class_name Hud
extends CanvasLayer
## INTERFAZ (marcador, barras, diálogos, pausa, game over, victoria).
## Se crea por código, así no necesitas armar nodos a mano. La tortuga la
## usa así:   $Hud.actualizar(vidas, medusas, plasticos, piezas)

const COLOR_PANEL := Color(0.02, 0.12, 0.26, 0.62)

var _fila_temp: HBoxContainer
var _fila_hid: HBoxContainer
var _barra_temp: ProgressBar
var _barra_hid: ProgressBar
var _fila_carga: HBoxContainer
var _barra_carga: ProgressBar
var _barra_escudo: ProgressBar
var _caja_jefe: VBoxContainer
var _barra_jefe: ProgressBar
var _etq_vidas: Label
var _etq_medusas: Label
var _etq_plastico: Label
var _barra_medusas: ProgressBar
var _gemas: Array[Icono] = []
var _etq_nivel: Label
var _etq_distancia: Label
var _record_infinito := 0
var _etq_mensaje: Label
var _etq_titulo: Label
var _etq_ayuda: Label
var _vineta_dano: ColorRect
var _vineta_estado: ColorRect
var _panel_dialogo: PanelContainer
var _etq_dialogo_nombre: Label
var _etq_dialogo_texto: Label
var _etq_dialogo_ayuda: Label
var _pantalla: PanelContainer
var _pantalla_titulo: Label
var _pantalla_texto: Label
var _pantalla_botones: VBoxContainer
var _en_dialogo := false
var _puede_cerrar := false
var _tween_msg: Tween
var _tween_dano: Tween

signal _accion_dialogo


# ===================================================================== Iconos
class Icono:
	extends Control
	var tipo := "corazon"
	var color := Color.WHITE
	var apagado := false

	func _init(t: String = "corazon", tam: float = 28.0, c: Color = Color.WHITE) -> void:
		tipo = t
		color = c
		custom_minimum_size = Vector2(tam, tam)

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5
		var col := color
		if apagado:
			col = Color(color.r, color.g, color.b, 0.22)
		match tipo:
			"corazon":
				draw_circle(c + Vector2(-0.30, -0.18) * r, 0.46 * r, col)
				draw_circle(c + Vector2(0.30, -0.18) * r, 0.46 * r, col)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-0.72, -0.02) * r, c + Vector2(0.72, -0.02) * r, c + Vector2(0, 0.85) * r]), col)
			"medusa":
				var pts := PackedVector2Array()
				for k in 13:
					var a := PI + PI * k / 12.0
					pts.append(c + Vector2(cos(a) * 0.8, sin(a) * 0.8 + 0.1) * r)
				draw_colored_polygon(pts, col)
				for k in 3:
					draw_line(c + Vector2(-0.4 + k * 0.4, 0.15) * r, c + Vector2(-0.4 + k * 0.4, 0.85) * r, col, 2.0)
			"bolsa":
				draw_circle(c + Vector2(0, 0.18) * r, 0.62 * r, col)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-0.22, -0.3) * r, c + Vector2(0.22, -0.3) * r, c + Vector2(0.0, -0.8) * r]), col)
			"gema":
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -0.9) * r, c + Vector2(0.6, 0) * r, c + Vector2(0, 0.9) * r, c + Vector2(-0.6, 0) * r]), col)
				if not apagado:
					draw_colored_polygon(PackedVector2Array([c + Vector2(0, -0.9) * r, c + Vector2(0.6, 0) * r, c + Vector2(0, 0) * r]), col.lightened(0.45))
			"termometro":
				draw_rect(Rect2(c + Vector2(-0.16, -0.85) * r, Vector2(0.32, 1.35) * r), col)
				draw_circle(c + Vector2(0, 0.6) * r, 0.38 * r, col)
			"gota":
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -0.9) * r, c + Vector2(0.5, 0.1) * r, c + Vector2(-0.5, 0.1) * r]), col)
				draw_circle(c + Vector2(0, 0.25) * r, 0.5 * r, col)
			"rayo":
				draw_colored_polygon(PackedVector2Array([c + Vector2(0.2, -0.9) * r, c + Vector2(-0.5, 0.15) * r, c + Vector2(0, 0.15) * r, c + Vector2(-0.2, 0.9) * r, c + Vector2(0.5, -0.2) * r, c + Vector2(0, -0.2) * r]), col)
			"escudo":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-0.7, -0.7) * r, c + Vector2(0.7, -0.7) * r, c + Vector2(0.7, 0.1) * r, c + Vector2(0, 0.9) * r, c + Vector2(-0.7, 0.1) * r]), col)


# ===================================================================== Construcción
func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_construir()


func _etiqueta(texto: String, tam: int = 22, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0.05, 0.15, 0.9))
	l.add_theme_constant_override("outline_size", 5)
	return l


func _estilo_panel(color: Color = COLOR_PANEL, radio: int = 14, borde: Color = Color(1, 1, 1, 0.18)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radio)
	sb.set_border_width_all(2)
	sb.border_color = borde
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


func _barra(color: Color, ancho: float = 190.0) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(ancho, 16)
	b.show_percentage = false
	b.max_value = 100.0
	b.value = 100.0
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0, 0, 0, 0.45)
	fondo.set_corner_radius_all(8)
	var relleno := StyleBoxFlat.new()
	relleno.bg_color = color
	relleno.set_corner_radius_all(8)
	b.add_theme_stylebox_override("background", fondo)
	b.add_theme_stylebox_override("fill", relleno)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


func _fila(icono: Icono, contenido: Control) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.add_child(icono)
	h.add_child(contenido)
	return h


func _construir() -> void:
	# ---- viñetas de pantalla
	var mat_v := ShaderMaterial.new()
	mat_v.shader = load("res://shaders/vineta.gdshader")
	_vineta_estado = ColorRect.new()
	_vineta_estado.material = mat_v.duplicate()
	_vineta_estado.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vineta_estado.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(_vineta_estado.material as ShaderMaterial).set_shader_parameter("color", Color(0.4, 0.8, 1.0))
	add_child(_vineta_estado)
	_vineta_dano = ColorRect.new()
	_vineta_dano.material = mat_v.duplicate()
	_vineta_dano.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vineta_dano.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vineta_dano)

	# ---- panel principal (arriba a la izquierda)
	var margen := MarginContainer.new()
	margen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	margen.add_theme_constant_override("margin_left", 16)
	margen.add_theme_constant_override("margin_top", 16)
	margen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margen)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _estilo_panel())
	margen.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)

	_etq_vidas = _etiqueta("x3", 26, Color(1, 0.85, 0.9))
	col.add_child(_fila(Icono.new("corazon", 30, Color(1.0, 0.28, 0.4)), _etq_vidas))

	var caja_med := HBoxContainer.new()
	caja_med.add_theme_constant_override("separation", 8)
	_etq_medusas = _etiqueta("0/10", 20, Color(0.9, 0.8, 1.0))
	caja_med.add_child(_etq_medusas)
	_barra_medusas = _barra(Color(0.75, 0.4, 1.0), 90)
	_barra_medusas.max_value = 10.0
	_barra_medusas.value = 0.0
	caja_med.add_child(_barra_medusas)
	col.add_child(_fila(Icono.new("medusa", 28, Color(0.78, 0.45, 1.0)), caja_med))

	_etq_plastico = _etiqueta("0/3", 20, Color(0.7, 0.8, 1.0))
	col.add_child(_fila(Icono.new("bolsa", 28, Color(0.25, 0.4, 0.95)), _etq_plastico))

	var caja_gemas := HBoxContainer.new()
	caja_gemas.add_theme_constant_override("separation", 4)
	for k in 4:
		var g := Icono.new("gema", 26, Color(0.45, 0.95, 1.0))
		g.apagado = true
		_gemas.append(g)
		caja_gemas.add_child(g)
	col.add_child(caja_gemas)

	# ---- barras de estado (arriba a la derecha)
	var margen_d := MarginContainer.new()
	margen_d.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	margen_d.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	margen_d.add_theme_constant_override("margin_right", 16)
	margen_d.add_theme_constant_override("margin_top", 16)
	margen_d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margen_d)
	var col_d := VBoxContainer.new()
	col_d.add_theme_constant_override("separation", 8)
	margen_d.add_child(col_d)

	_barra_temp = _barra(Color(1.0, 0.55, 0.15), 200)
	_fila_temp = _fila(Icono.new("termometro", 30, Color(1.0, 0.6, 0.2)), _barra_temp)
	_fila_temp.visible = false
	col_d.add_child(_envolver(_fila_temp))

	_barra_hid = _barra(Color(0.3, 0.8, 1.0), 200)
	_fila_hid = _fila(Icono.new("gota", 30, Color(0.4, 0.85, 1.0)), _barra_hid)
	_fila_hid.visible = false
	col_d.add_child(_envolver(_fila_hid))

	_barra_carga = _barra(Color(1.0, 0.9, 0.3), 200)
	_fila_carga = _fila(Icono.new("rayo", 30, Color(1.0, 0.9, 0.3)), _barra_carga)
	_barra_escudo = _barra(Color(0.4, 0.9, 1.0), 200)
	var fila_escudo := _fila(Icono.new("escudo", 30, Color(0.4, 0.9, 1.0)), _barra_escudo)
	var caja_combate := VBoxContainer.new()
	caja_combate.name = "CajaCombate"
	caja_combate.add_theme_constant_override("separation", 6)
	caja_combate.add_child(_fila_carga)
	caja_combate.add_child(fila_escudo)
	caja_combate.visible = false
	col_d.add_child(_envolver(caja_combate))

	# ---- barra del jefe (arriba al centro)
	_caja_jefe = VBoxContainer.new()
	_caja_jefe.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_caja_jefe.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_caja_jefe.position = Vector2(0, 18)
	_caja_jefe.visible = false
	_caja_jefe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_caja_jefe)
	var nombre_jefe := _etiqueta("PLANTA MINERA", 20, Color(1.0, 0.6, 0.5))
	nombre_jefe.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caja_jefe.add_child(nombre_jefe)
	_barra_jefe = _barra(Color(0.95, 0.25, 0.2), 420)
	_caja_jefe.add_child(_barra_jefe)

	# ---- textos centrales
	_etq_titulo = _etiqueta("", 54, Color(1, 1, 1))
	_etq_titulo.set_anchors_preset(Control.PRESET_CENTER)
	_etq_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_etq_titulo.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_etq_titulo.grow_vertical = Control.GROW_DIRECTION_BOTH
	_etq_titulo.position = Vector2(0, -120)
	_etq_titulo.modulate.a = 0.0
	_etq_titulo.add_theme_constant_override("outline_size", 10)
	add_child(_etq_titulo)

	_etq_mensaje = _etiqueta("", 34, Color(1, 1, 1))
	_etq_mensaje.set_anchors_preset(Control.PRESET_CENTER)
	_etq_mensaje.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_etq_mensaje.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_etq_mensaje.grow_vertical = Control.GROW_DIRECTION_BOTH
	_etq_mensaje.position = Vector2(0, -40)
	_etq_mensaje.modulate.a = 0.0
	add_child(_etq_mensaje)

	_etq_nivel = _etiqueta("", 18, Color(1, 1, 1, 0.8))
	_etq_nivel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_etq_nivel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_etq_nivel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_etq_nivel.position = Vector2(-16, -14)
	add_child(_etq_nivel)

	_etq_ayuda = _etiqueta("A / D  mover   ·   ESPACIO  saltar   ·   ESC  pausa", 16, Color(1, 1, 1, 0.75))
	_etq_ayuda.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_etq_ayuda.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_etq_ayuda.position = Vector2(16, -14)
	add_child(_etq_ayuda)

	# ---- cuadro de diálogo
	_panel_dialogo = PanelContainer.new()
	_panel_dialogo.add_theme_stylebox_override("panel", _estilo_panel(Color(0.02, 0.1, 0.22, 0.88), 18, Color(1.0, 0.85, 0.35, 0.8)))
	_panel_dialogo.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_panel_dialogo.offset_left = 90
	_panel_dialogo.offset_right = -90
	_panel_dialogo.offset_top = -190
	_panel_dialogo.offset_bottom = -30
	_panel_dialogo.visible = false
	add_child(_panel_dialogo)
	var vb := VBoxContainer.new()
	_panel_dialogo.add_child(vb)
	_etq_dialogo_nombre = _etiqueta("", 24, Color(1.0, 0.85, 0.35))
	vb.add_child(_etq_dialogo_nombre)
	_etq_dialogo_texto = _etiqueta("", 22, Color.WHITE)
	_etq_dialogo_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_etq_dialogo_texto.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_etq_dialogo_texto)
	_etq_dialogo_ayuda = _etiqueta("ESPACIO ▸", 16, Color(1, 1, 1, 0.7))
	_etq_dialogo_ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vb.add_child(_etq_dialogo_ayuda)

	# ---- pantalla emergente (pausa / game over / victoria)
	_pantalla = PanelContainer.new()
	_pantalla.add_theme_stylebox_override("panel", _estilo_panel(Color(0.01, 0.08, 0.2, 0.93), 22, Color(0.6, 0.9, 1.0, 0.5)))
	_pantalla.set_anchors_preset(Control.PRESET_CENTER)
	_pantalla.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_pantalla.grow_vertical = Control.GROW_DIRECTION_BOTH
	_pantalla.visible = false
	add_child(_pantalla)
	var vp := VBoxContainer.new()
	vp.add_theme_constant_override("separation", 14)
	vp.custom_minimum_size = Vector2(460, 0)
	_pantalla.add_child(vp)
	_pantalla_titulo = _etiqueta("", 40, Color(1, 0.95, 0.6))
	_pantalla_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vp.add_child(_pantalla_titulo)
	_pantalla_texto = _etiqueta("", 20, Color(0.9, 0.97, 1))
	_pantalla_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pantalla_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vp.add_child(_pantalla_texto)
	_pantalla_botones = VBoxContainer.new()
	_pantalla_botones.add_theme_constant_override("separation", 10)
	vp.add_child(_pantalla_botones)


func _envolver(c: Control) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _estilo_panel())
	p.add_child(c)
	p.visible = true
	c.visibility_changed.connect(func(): p.visible = c.visible)
	p.visible = c.visible
	return p


# ===================================================================== API pública
func configurar(nombre_nivel: String, usa_temp: bool, usa_hid: bool, combate: bool) -> void:
	_etq_nivel.text = nombre_nivel
	_fila_temp.visible = usa_temp
	_fila_hid.visible = usa_hid
	_caja_jefe.visible = combate
	var cc := _fila_carga.get_parent()
	cc.visible = combate
	if combate:
		_etq_ayuda.text = "A/D/W/S mover  ·  ESPACIO saltar  ·  Z burbuja  ·  X rayo solar  ·  C escudo  ·  ESC pausa"
	get_tree().create_timer(9.0).timeout.connect(func(): if is_instance_valid(_etq_ayuda): create_tween().tween_property(_etq_ayuda, "modulate:a", 0.0, 1.5))


func actualizar(vidas: int, medusas: int, plasticos: int, piezas: int) -> void:
	_etq_vidas.text = "x%d" % vidas
	_etq_medusas.text = "%d/10" % medusas
	_barra_medusas.value = medusas
	_etq_plastico.text = "%d/3" % plasticos
	for k in _gemas.size():
		_gemas[k].apagado = k >= piezas
		_gemas[k].queue_redraw()


## Muestra el marcador de distancia (solo en el modo infinito).
func activar_modo_infinito(record: int) -> void:
	_record_infinito = record
	_etq_distancia = _etiqueta("", 30, Color(1, 0.95, 0.6))
	_etq_distancia.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_etq_distancia.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_etq_distancia.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_etq_distancia.position.y = 18
	add_child(_etq_distancia)
	if not _gemas.is_empty():
		_gemas[0].get_parent().visible = false  # las gemas no cuentan en este modo
	set_distancia(0)


func set_distancia(metros: int) -> void:
	if _etq_distancia:
		_etq_distancia.text = "%d m   ·   Récord: %d m" % [metros, maxi(metros, _record_infinito)]


func set_temperatura(v: float) -> void:
	_barra_temp.value = v
	var f := clampf((35.0 - v) / 35.0, 0.0, 1.0)
	_poner_estado(Color(0.45, 0.85, 1.0), f * 0.8)


func set_hidratacion(v: float) -> void:
	_barra_hid.value = v
	var f := clampf((35.0 - v) / 35.0, 0.0, 1.0)
	_poner_estado(Color(1.0, 0.7, 0.2), f * 0.7)


func _poner_estado(c: Color, fuerza: float) -> void:
	var m := _vineta_estado.material as ShaderMaterial
	m.set_shader_parameter("color", c)
	m.set_shader_parameter("fuerza", fuerza)


func set_jefe(hp: float, maximo: float) -> void:
	_barra_jefe.max_value = maximo
	_barra_jefe.value = hp


func set_carga(v: float) -> void:
	_barra_carga.value = v


func set_escudo(ratio: float) -> void:
	_barra_escudo.value = ratio * 100.0


func mensaje(texto: String, color: Color = Color.WHITE, duracion: float = 1.4) -> void:
	_etq_mensaje.text = texto
	_etq_mensaje.add_theme_color_override("font_color", color)
	if _tween_msg:
		_tween_msg.kill()
	_etq_mensaje.modulate.a = 1.0
	_etq_mensaje.position.y = -40
	_tween_msg = create_tween()
	_tween_msg.set_parallel(true)
	_tween_msg.tween_property(_etq_mensaje, "position:y", -80.0, duracion)
	_tween_msg.tween_property(_etq_mensaje, "modulate:a", 0.0, duracion).set_delay(duracion * 0.45)


func titulo_nivel(titulo: String, subtitulo: String = "") -> void:
	_etq_titulo.text = titulo + ("\n" + subtitulo if subtitulo != "" else "")
	var t := create_tween()
	t.tween_property(_etq_titulo, "modulate:a", 1.0, 0.6)
	t.tween_interval(2.4)
	t.tween_property(_etq_titulo, "modulate:a", 0.0, 1.0)


func flash(color: Color = Color(1, 0.1, 0.1), fuerza: float = 0.9, duracion: float = 0.55) -> void:
	var m := _vineta_dano.material as ShaderMaterial
	m.set_shader_parameter("color", color)
	if _tween_dano:
		_tween_dano.kill()
	m.set_shader_parameter("fuerza", fuerza)
	_tween_dano = create_tween()
	_tween_dano.tween_method(func(v: float): m.set_shader_parameter("fuerza", v), fuerza, 0.0, duracion)


## Muestra un diálogo y espera a que el jugador pulse ESPACIO. Úsalo con await.
func dialogo(nombre: String, texto: String, color_nombre: Color = Color(1.0, 0.85, 0.35)) -> void:
	_en_dialogo = true
	_puede_cerrar = false
	_etq_dialogo_nombre.text = nombre
	_etq_dialogo_nombre.add_theme_color_override("font_color", color_nombre)
	_etq_dialogo_texto.text = texto
	_etq_dialogo_texto.visible_ratio = 0.0
	_etq_dialogo_ayuda.modulate.a = 0.0
	_panel_dialogo.visible = true
	var t := create_tween()
	t.tween_property(_etq_dialogo_texto, "visible_ratio", 1.0, maxf(0.6, texto.length() * 0.028))
	t.tween_callback(func():
		_puede_cerrar = true
		_etq_dialogo_ayuda.modulate.a = 1.0)
	# parpadeo suave del sonido de "voz"
	var k := 0
	while _en_dialogo and _etq_dialogo_texto.visible_ratio < 1.0 and k < 60:
		Sonidos.reproducir("dialogo", -14.0, 1.0 + (k % 3) * 0.12)
		await get_tree().create_timer(0.09).timeout
		k += 1
	await _accion_dialogo
	if t.is_valid():
		t.kill()
	_panel_dialogo.visible = false
	_en_dialogo = false


func _input(e: InputEvent) -> void:
	if _en_dialogo and e.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		if _etq_dialogo_texto.visible_ratio < 1.0:
			_etq_dialogo_texto.visible_ratio = 1.0
			_puede_cerrar = true
			_etq_dialogo_ayuda.modulate.a = 1.0
		elif _puede_cerrar:
			_accion_dialogo.emit()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pausa") and not _en_dialogo and not _hay_pantalla_final:
		if get_tree().paused:
			reanudar()
		else:
			pausar()


# ===================================================================== Pantallas
var _hay_pantalla_final := false


func _boton(texto: String, accion: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(0, 48)
	b.add_theme_font_size_override("font_size", 22)
	b.pressed.connect(accion)
	_pantalla_botones.add_child(b)
	return b


func _limpiar_botones() -> void:
	for h in _pantalla_botones.get_children():
		h.queue_free()


func pausar() -> void:
	get_tree().paused = true
	_pantalla_titulo.text = "Pausa"
	_pantalla_texto.text = "Respira... el océano puede esperar."
	_limpiar_botones()
	var b := _boton("Continuar", reanudar)
	_boton("Reiniciar nivel", func(): Juego.reintentar_nivel())
	_boton("Menú principal", func(): Juego.ir_al_menu())
	_pantalla.visible = true
	b.grab_focus()


func reanudar() -> void:
	get_tree().paused = false
	_pantalla.visible = false


func mostrar_game_over(motivo: String = "") -> void:
	_hay_pantalla_final = true
	Sonidos.reproducir("derrota")
	_pantalla_titulo.text = "GAME OVER"
	_pantalla_texto.text = motivo if motivo != "" else "Te quedaste sin vidas, pero el océano aún te necesita."
	_limpiar_botones()
	if Juego.modo_infinito:
		var nuevo := Juego.terminar_infinito()
		_pantalla_texto.text = "Recorriste %d m
Récord: %d m%s" % [Juego.distancia_infinito, Juego.record_infinito(Juego.oceano_infinito), "
¡NUEVO RÉCORD!" if nuevo else ""]
		var r := _boton("Jugar de nuevo", func(): Juego.reintentar_nivel())
		_boton("Menú principal", func(): Juego.ir_al_menu())
		_pantalla.visible = true
		r.grab_focus()
		return
	var b := 	_boton("Menú principal", func(): Juego.ir_al_menu())
	_pantalla.visible = true
	b.grab_focus()


func mostrar_victoria(texto: String) -> void:
	_hay_pantalla_final = true
	Sonidos.reproducir("victoria")
	_pantalla_titulo.text = "¡VICTORIA!"
	_pantalla_texto.text = texto
	_limpiar_botones()
	var b := _boton("Volver al menú", func(): Juego.ir_al_menu())
	_pantalla.visible = true
	b.grab_focus()
