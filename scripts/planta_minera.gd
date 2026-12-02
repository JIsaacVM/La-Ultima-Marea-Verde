class_name PlantaMinera
extends Node3D
## PLANTA MINERA (jefe final). Tiene 3 puntos débiles brillantes. Lánzales
## burbujas (Z) o el rayo solar (X). Ella lanza barriles tóxicos cada vez más
## rápido. Al llegar a 0 de vida se hunde y el arrecife se recupera.

signal destruida
signal vida_cambio(vida: float, maximo: float)

const NOMBRE_VILLANO := "Barron"  # Cambia aquí el nombre si quieres

@export var vida_max: float = 100.0
var vida: float = 100.0
var activa: bool = false
var _muerta: bool = false
var _t: float = 0.0
var _cooldown: float = 3.0
var _puntos: Array[PuntoDebil] = []
var _ceo: Node3D
var _brazo_i: Node3D
var _brazo_d: Node3D


func _ready() -> void:
	vida = vida_max
	if get_node_or_null("Estructura") != null:
		_enlazar()   # la escena ya trae la planta armada
	else:
		_construir()


## Busca las partes que ya están dentro de la escena.
func _enlazar() -> void:
	_ceo = get_node("Ceo") as Node3D
	_brazo_i = _ceo.get_node_or_null("BrazoIzq") as Node3D
	_brazo_d = _ceo.get_node_or_null("BrazoDer") as Node3D
	for h in get_children():
		if h is PuntoDebil:
			var pd := h as PuntoDebil
			pd.pivote = pd.get_node("Pivote") as Node3D
			pd.golpeado.connect(_on_golpeado)
			_puntos.append(pd)


func _construir() -> void:
	var F := FabricaModelos
	var metal := Color(0.42, 0.45, 0.5)
	var oxido := Color(0.58, 0.34, 0.2)
	var amarillo := Color(0.96, 0.76, 0.1)
	var ac := F.Acumulador.new()
	ac.agregar(F._cil(11.0, 12.0, 2.0, 12), F.xf(Vector3(0, 1, 0)), metal.darkened(0.25), 0.06, 1.0, 0.3)
	ac.agregar(F._cil(3.2, 4.2, 17.0, 10), F.xf(Vector3(0, 10.5, 0)), metal, 0.1, 2.0, 0.3)
	ac.agregar(F._caja(Vector3(10.0, 2.6, 6.5)), F.xf(Vector3(0, 19.8, 0)), metal.lightened(0.1), 0.05, 3.0, 0.3)
	ac.agregar(F._cil(4.4, 4.4, 0.7, 10), F.xf(Vector3(0, 6.0, 0)), amarillo)
	ac.agregar(F._cil(3.7, 3.7, 0.7, 10), F.xf(Vector3(0, 14.0, 0)), amarillo)
	ac.agregar(F._caja(Vector3(7.0, 0.4, 4.5)), F.xf(Vector3(0, 21.3, 0.5)), amarillo)
	for s: float in [-1.0, 1.0]:
		ac.agregar(F._esfera(3.2, 9, 6), F.xf(Vector3(8.6 * s, 4.6, -0.5)), oxido, 0.16, 4.0, 0.4)
		ac.agregar(F._cil(1.0, 1.3, 13.0, 8), F.xf(Vector3(6.0 * s, 8.5, -5.0)), metal.darkened(0.1), 0.05, 5.0)
		ac.agregar(F._cil(1.5, 1.3, 1.0, 8), F.xf(Vector3(6.0 * s, 15.2, -5.0)), Color(0.12, 0.12, 0.12))
		ac.agregar(F._cil(0.55, 0.55, 8.0, 6), F.xf(Vector3(4.6 * s, 5.2, 0.5), Vector3(0, 0, 90)), metal.darkened(0.15))
		ac.agregar(F._cil(0.4, 0.4, 7.0, 6), F.xf(Vector3(3.2 * s, 12.0, 0.5), Vector3(0, 0, 90 + 25 * s)), metal.darkened(0.1))
		ac.agregar(F._caja(Vector3(0.25, 1.4, 4.5)), F.xf(Vector3(3.4 * s, 22.2, 0.5)), amarillo)
	add_child(F._inst(ac.construir(), F.mat_vertex(0.75), "Estructura"))
	# luces de alarma
	var alarma := F._inst(F._esfera(0.6, 6, 4), F.mat_solido(Color(1.0, 0.1, 0.05), 2.0), "Alarma")
	alarma.position = Vector3(0, 21.5, 2.0)
	add_child(alarma)

	# puntos débiles (miran hacia +Z, hacia la tortuga)
	var posiciones := [Vector3(-7.0, 2.4, 5.0), Vector3(0.0, 3.0, 6.0), Vector3(7.0, 2.4, 5.0)]
	var num := 1
	for p in posiciones:
		var pd := PuntoDebil.new()
		pd.name = "PuntoDebil%d" % num
		num += 1
		pd.position = p
		var cs := CollisionShape3D.new()
		var f := SphereShape3D.new()
		f.radius = 2.5
		cs.shape = f
		pd.add_child(cs)
		var piv := Node3D.new()
		piv.name = "Pivote"
		pd.add_child(piv)
		pd.pivote = piv
		piv.add_child(F._inst(F._esfera(1.15, 8, 5), F.mat_solido(Color(1.0, 0.25, 0.1), 2.2), "Nucleo"))
		var luz := OmniLight3D.new()
		luz.name = "Luz"
		luz.light_color = Color(1.0, 0.3, 0.15)
		luz.omni_range = 9.0
		piv.add_child(luz)
		pd.golpeado.connect(_on_golpeado)
		add_child(pd)
		_puntos.append(pd)

	# El villano en la plataforma (personaje de fantasía)
	_ceo = Node3D.new()
	_ceo.name = "Ceo"
	_ceo.position = Vector3(0, 21.5, 1.0)
	_ceo.scale = Vector3.ONE * 1.8
	add_child(_ceo)
	var c := F.Acumulador.new()
	c.agregar(F._caja(Vector3(0.9, 1.3, 0.55)), F.xf(Vector3(0, 0.95, 0)), Color(0.12, 0.14, 0.28), 0.01, 1.0)
	c.agregar(F._caja(Vector3(0.3, 0.9, 0.05)), F.xf(Vector3(0, 1.0, 0.29)), Color(0.95, 0.95, 0.95))
	c.agregar(F._caja(Vector3(0.12, 0.8, 0.06)), F.xf(Vector3(0, 0.95, 0.3)), Color(0.8, 0.1, 0.15))
	c.agregar(F._caja(Vector3(0.3, 0.7, 0.3)), F.xf(Vector3(-0.2, 0.15, 0)), Color(0.1, 0.1, 0.2))
	c.agregar(F._caja(Vector3(0.3, 0.7, 0.3)), F.xf(Vector3(0.2, 0.15, 0)), Color(0.1, 0.1, 0.2))
	c.agregar(F._esfera(0.34, 8, 5), F.xf(Vector3(0, 1.95, 0)), Color(0.9, 0.72, 0.58), 0.01, 2.0)
	c.agregar(F._esfera(0.38, 8, 4, true), F.xf(Vector3(0, 2.0, 0)), Color(1.0, 0.8, 0.1))
	c.agregar(F._cil(0.4, 0.4, 0.06, 8), F.xf(Vector3(0, 2.0, 0.05)), Color(1.0, 0.8, 0.1))
	for s: float in [-1.0, 1.0]:
		c.agregar(F._esfera(0.05, 4, 3), F.xf(Vector3(0.12 * s, 1.97, 0.3)), Color(0.05, 0.05, 0.05))
		c.agregar(F._caja(Vector3(0.18, 0.04, 0.04)), F.xf(Vector3(0.12 * s, 2.06, 0.31), Vector3(0, 0, -20 * s)), Color(0.15, 0.1, 0.05))
	_ceo.add_child(F._inst(c.construir(), F.mat_vertex(0.6), "Cuerpo"))
	for s: float in [-1.0, 1.0]:
		var brazo := Node3D.new()
		brazo.name = "BrazoIzq" if s < 0 else "BrazoDer"
		brazo.position = Vector3(0.55 * s, 1.5, 0)
		var ba := F.Acumulador.new()
		ba.agregar(F._caja(Vector3(0.2, 0.8, 0.22)), F.xf(Vector3(0, -0.35, 0)), Color(0.12, 0.14, 0.28))
		ba.agregar(F._esfera(0.13, 5, 3), F.xf(Vector3(0, -0.8, 0)), Color(0.9, 0.72, 0.58))
		brazo.add_child(F._inst(ba.construir(), F.mat_vertex(0.6)))
		_ceo.add_child(brazo)
		if s < 0:
			_brazo_i = brazo
		else:
			_brazo_d = brazo


func _process(delta: float) -> void:
	_t += delta
	if _ceo and not _muerta:
		_ceo.position.y = 21.5 + sin(_t * 2.0) * 0.05
		if _brazo_i:
			_brazo_i.rotation.z = -2.4 + sin(_t * 6.0) * 0.5 if activa else 0.0
		if _brazo_d:
			_brazo_d.rotation.z = 2.4 - sin(_t * 6.0 + 1.0) * 0.5 if activa else 0.0
	for p in _puntos:
		if is_instance_valid(p):
			p.pivote.rotation.y = _t * 1.5


func _physics_process(delta: float) -> void:
	if not activa or _muerta:
		return
	_cooldown -= delta
	if _cooldown <= 0.0:
		_atacar()
		var f := vida / vida_max
		_cooldown = lerpf(1.4, 3.2, f)


func _atacar() -> void:
	var jug := get_tree().get_first_node_in_group("jugador") as Node3D
	if jug == null:
		return
	var f := vida / vida_max
	var cantidad := 1
	if f < 0.65:
		cantidad = 2
	if f < 0.3:
		cantidad = 3
	var origen := global_position + Vector3(0, 25.0, 4.0)
	Sonidos.reproducir("impacto", -4.0, 0.6)
	for k in cantidad:
		var destino := jug.global_position
		if k > 0:
			destino += Vector3(randf_range(-6.0, 6.0), 0, randf_range(-3.0, 5.0))
		destino.x = clampf(destino.x, -14.0, 14.0)
		var b := BarrilToxico.new()
		b.configurar(origen, destino, 1.9 + k * 0.25)
		get_parent().add_child(b)


func _on_golpeado(c: float) -> void:
	if _muerta or not activa:
		return
	vida = maxf(vida - c, 0.0)
	vida_cambio.emit(vida, vida_max)
	if vida <= 0.0:
		_destruir()


func _destruir() -> void:
	_muerta = true
	activa = false
	Sonidos.reproducir("explosion")
	destruida.emit()
	var tw := create_tween()
	tw.tween_property(self, "position:y", -34.0, 6.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	var tw2 := create_tween()
	tw2.set_loops(12)
	tw2.tween_property(self, "rotation:z", 0.04, 0.25)
	tw2.tween_property(self, "rotation:z", -0.04, 0.25)
