extends Nivel
## MENÚ PRINCIPAL: reutiliza el escenario del océano como fondo, muestra a la
## tortuga girando y permite elegir el color de su caparazón (personalizable).

var _modelo: Node3D
var _t: float = 0.0
var _panel_controles: PanelContainer
var _panel_infinito: PanelContainer
var _aletas: Dictionary = {}
var _medusas: Array[Node3D] = []


func _construir_mundo() -> void:
	Juego.estilo_tortuga = 0  # siempre el caparazón por defecto
	_crear_pista()
	_decorar()
	for k in 7:
		var m := FabricaModelos.crear("medusa")
		m.position = Vector3(_rng.randf_range(-4.5, 4.5), _rng.randf_range(1.0, 3.5), -_rng.randf_range(2.0, 25.0))
		objetos.add_child(m)
		_medusas.append(m)
	_crear_modelo()
	var cam := Camera3D.new()
	cam.position = Vector3(2.6, 1.5, -1.8)
	cam.fov = 60.0
	add_child(cam)
	cam.look_at(Vector3(-0.6, 0.55, -7.0))
	cam.current = true


func _crear_tortuga() -> void:
	pass  # en el menú no hay tortuga jugable


func _crear_modelo() -> void:
	if _modelo:
		_modelo.queue_free()
	var e := Juego.estilo()
	_modelo = Node3D.new()
	_modelo.position = Vector3(0.0, 0.3, -7.0)
	_modelo.scale = Vector3.ONE * 1.9
	add_child(_modelo)
	var t := FabricaModelos.crear("tortuga_verde", {"caparazon": e["caparazon"], "piel": e["piel"]})
	_modelo.add_child(t)
	for n in ["AletaFrenteIzq", "AletaFrenteDer", "AletaAtrasIzq", "AletaAtrasDer"]:
		_aletas[n] = t.find_child(n, true, false)
	var cabeza := t.find_child("Cabeza", true, false)
	if Juego.nivel_actual >= 1 and cabeza:
		cabeza.add_child(FabricaModelos.crear_corona())


func _process(delta: float) -> void:
	_t += delta
	if _modelo:
		_modelo.rotation.y = sin(_t * 0.5) * 0.9 + 0.5
		_modelo.position.y = 0.45 + sin(_t * 1.5) * 0.12
		var a := sin(_t * 3.0)
		for n in _aletas:
			var f := _aletas[n] as Node3D
			if f:
				f.rotation.z = a * (0.5 if n.begins_with("AletaFrente") else -0.3) * (1.0 if n.ends_with("Der") else -1.0)
	for i in _medusas.size():
		_medusas[i].position.y += sin(_t * 1.2 + i) * 0.004


func _al_empezar() -> void:
	Sonidos.musica("res://musica_menu.ogg")
	var capa := CanvasLayer.new()
	add_child(capa)
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa.add_child(raiz)

	var titulo := _texto("LA ÚLTIMA\nMAREA VERDE", 52, Color(1, 0.97, 0.7))
	titulo.position = Vector2(60, 40)
	raiz.add_child(titulo)
	var sub := _texto("Salva el arrecife de la minería submarina", 22, Color(0.85, 0.95, 1))
	sub.position = Vector2(64, 190)
	raiz.add_child(sub)

	var col := VBoxContainer.new()
	col.position = Vector2(64, 250)
	col.custom_minimum_size = Vector2(340, 0)
	col.add_theme_constant_override("separation", 12)
	raiz.add_child(col)
	var primero := _boton(col, "Jugar (nueva partida)", func(): Juego.nueva_partida())
	if Juego.hay_progreso():
		_boton(col, "Continuar: nivel %d" % (Juego.nivel_actual + 1), func(): Juego.iniciar_nivel(Juego.nivel_actual))
	_boton(col, "Modo infinito", func():
		_panel_infinito.visible = not _panel_infinito.visible
		_panel_controles.visible = false)
	_boton(col, "Controles", func():
		_panel_controles.visible = not _panel_controles.visible
		_panel_infinito.visible = false)
	_boton(col, "Salir", func(): get_tree().quit())

	_panel_controles = PanelContainer.new()
	_panel_controles.position = Vector2(440, 250)
	_panel_controles.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.12, 0.26, 0.85)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	_panel_controles.add_theme_stylebox_override("panel", sb)
	_panel_controles.add_child(_texto("CONTROLES\n\nA / D  o  ← →    moverte\nESPACIO    saltar\nESC    pausa\n\nBatalla final:\nW / S    avanzar / retroceder\nZ    burbuja      X    rayo solar\nC    escudo", 20, Color.WHITE))
	raiz.add_child(_panel_controles)

	# Selector de océano para el modo infinito (la batalla final no entra).
	_panel_infinito = PanelContainer.new()
	_panel_infinito.position = Vector2(440, 250)
	_panel_infinito.visible = false
	_panel_infinito.add_theme_stylebox_override("panel", sb)
	raiz.add_child(_panel_infinito)
	var col_inf := VBoxContainer.new()
	col_inf.add_theme_constant_override("separation", 10)
	col_inf.custom_minimum_size = Vector2(380, 0)
	_panel_infinito.add_child(col_inf)
	col_inf.add_child(_texto("MODO INFINITO
Elige un océano y llega lo más lejos posible", 20, Color.WHITE))
	for i in 4:
		var indice := i
		_boton(col_inf, "%s   (récord %d m)" % [Juego.NIVELES[i]["nombre"], Juego.record_infinito(i)], func(): Juego.iniciar_infinito(indice))

	#var pie := _texto("Modelos 3D hechos por código · puedes cambiarlos por tus .glb de Sketchfab / Poly Pizza en res://modelos/", 15, Color(1, 1, 1, 0.7))
	#pie.position = Vector2(20, 690)
	#raiz.add_child(pie)
	primero.grab_focus()


func _texto(t: String, tam: int, c: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_outline_color", Color(0, 0.05, 0.2, 0.95))
	l.add_theme_constant_override("outline_size", 8)
	return l


func _boton(padre: Control, texto: String, accion: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(0, 48)
	b.add_theme_font_size_override("font_size", 22)
	b.pressed.connect(accion)
	padre.add_child(b)
	return b
