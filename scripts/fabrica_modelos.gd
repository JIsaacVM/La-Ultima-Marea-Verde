class_name FabricaModelos
extends RefCounted
## FÁBRICA DE MODELOS 3D (low-poly, creados por código)
##
## Aquí se "dibujan" todos los personajes y decoraciones con figuras simples
## (esferas, cilindros, conos...) y se les da un aspecto de caras planas
## ("low-poly") como en la imagen de referencia.
##
## ¿QUIERES USAR TUS MODELOS DE SKETCHFAB / POLY PIZZA?
## Descarga el archivo .glb y guárdalo en la carpeta  res://modelos/  con
## alguno de estos nombres. Si el archivo existe, el juego lo usa en lugar del
## modelo hecho por código:
##   tortuga_verde.glb   tortuga_carey.glb   tortuga_laud.glb
##   tortuga_boba.glb    tortuga_kemp.glb    medusa.glb     bolsa.glb
##   pez.glb             gusano_fuego.glb    tiburon.glb    foca.glb
## Si el modelo sale muy grande/pequeño o mirando hacia atrás, ajusta "tam"
## (tamaño en metros) y "rot_y" (giro en grados) en AJUSTES_GLB.

const AJUSTES_GLB := {
	"tortuga_verde": {"tam": 1.5, "rot_y": 180},
	"tortuga_carey": {"tam": 2.2, "rot_y": 0.0},
	"tortuga_laud": {"tam": 2.8, "rot_y": 0.0},
	"tortuga_boba": {"tam": 2.4, "rot_y": 0.0},
	"tortuga_kemp": {"tam": 2.0, "rot_y": 0.0},
	"medusa": {"tam": 1.5, "rot_y": 0.0},
	"bolsa": {"tam": 1.0, "rot_y": 0.0},
	"pez": {"tam": 1.0, "rot_y": 0.0},
	"gusano_fuego": {"tam": 1.0, "rot_y": 0.0},
	"tiburon": {"tam": 3.2, "rot_y": 180},
	"foca": {"tam": 3.2, "rot_y": 180},
}

static var _cache_mat: Dictionary = {}


# ====================================================================
#  Utilidades
# ====================================================================
static func ruido3(p: Vector3, s: float) -> Vector3:
	var q := p.snapped(Vector3(0.001, 0.001, 0.001))
	var a := sin(q.dot(Vector3(12.9898, 78.233, 37.719)) + s) * 43758.5453
	var b := sin(q.dot(Vector3(26.651, 12.345, 91.123)) + s * 1.7) * 24634.6345
	var c := sin(q.dot(Vector3(63.727, 45.164, 15.371)) + s * 2.3) * 51423.1234
	return Vector3(a - floorf(a), b - floorf(b), c - floorf(c)) * 2.0 - Vector3.ONE


static func xf(pos: Vector3 = Vector3.ZERO, rot_grados: Vector3 = Vector3.ZERO, esc: Vector3 = Vector3.ONE) -> Transform3D:
	var b := Basis.from_euler(rot_grados * (PI / 180.0)) * Basis.from_scale(esc)
	return Transform3D(b, pos)


static func _esfera(r: float, seg: int = 8, anillos: int = 4, hemi: bool = false) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r if hemi else r * 2.0
	m.is_hemisphere = hemi
	m.radial_segments = seg
	m.rings = anillos
	return m


static func _cil(r_sup: float, r_inf: float, alto: float, seg: int = 6) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = r_sup
	m.bottom_radius = r_inf
	m.height = alto
	m.radial_segments = seg
	m.rings = 1
	return m


static func _caja(tam: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = tam
	return m


static func _toro(interior: float, exterior: float, seg: int = 10, tubo: int = 4) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = interior
	m.outer_radius = exterior
	m.rings = seg
	m.ring_segments = tubo
	return m


static func mat_vertex(rugosidad: float = 0.85, emision: Color = Color.BLACK, energia: float = 0.0, alfa: bool = false) -> StandardMaterial3D:
	var clave := "v|%s|%s|%s|%s" % [rugosidad, emision, energia, alfa]
	if _cache_mat.has(clave):
		return _cache_mat[clave]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = rugosidad
	m.metallic_specular = 0.12
	if alfa:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if energia > 0.0:
		m.emission_enabled = true
		m.emission = emision
		m.emission_energy_multiplier = energia
	_cache_mat[clave] = m
	return m


static func mat_solido(color: Color, energia: float = 0.0, rugosidad: float = 0.6) -> StandardMaterial3D:
	var clave := "s|%s|%s|%s" % [color, energia, rugosidad]
	if _cache_mat.has(clave):
		return _cache_mat[clave]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rugosidad
	if color.a < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if energia > 0.0:
		m.emission_enabled = true
		m.emission = Color(color.r, color.g, color.b)
		m.emission_energy_multiplier = energia
	_cache_mat[clave] = m
	return m


## Junta muchas figuras en UNA sola malla con colores por vértice y caras planas.
class Acumulador:
	var st := SurfaceTool.new()

	func _init() -> void:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)

	func agregar(malla: Mesh, t: Transform3D, color: Color, ruido: float = 0.0, semilla: float = 0.0, luz_arriba: float = 0.0) -> void:
		var a := malla.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx := PackedInt32Array()
		if a[Mesh.ARRAY_INDEX] != null:
			idx = a[Mesh.ARRAY_INDEX]
		else:
			for j in v.size():
				idx.append(j)
		var invertir := t.basis.determinant() < 0.0
		var pts := PackedVector3Array()
		pts.resize(v.size())
		for j in v.size():
			var p := t * v[j]
			if ruido > 0.0:
				p += FabricaModelos.ruido3(p, semilla) * ruido
			pts[j] = p
		var k := 0
		while k + 2 < idx.size():
			var p0 := pts[idx[k]]
			var p1 := pts[idx[k + 1]]
			var p2 := pts[idx[k + 2]]
			if invertir:
				var tmp := p1
				p1 = p2
				p2 = tmp
			var col := color
			if luz_arriba != 0.0:
				var n := (p2 - p0).cross(p1 - p0).normalized()
				col = color.lerp(color.lightened(0.35), clampf(n.y, 0.0, 1.0) * absf(luz_arriba))
				if luz_arriba < 0.0:
					col = color.lerp(color.darkened(0.35), clampf(n.y, 0.0, 1.0) * absf(luz_arriba))
			for p in [p0, p1, p2]:
				st.set_smooth_group(-1)
				st.set_color(col)
				st.add_vertex(p)
			k += 3

	func triangulo(p0: Vector3, p1: Vector3, p2: Vector3, color: Color, normal_deseada: Vector3) -> void:
		# Ordena los vértices para que la cara mire hacia `normal_deseada`.
		var n := (p1 - p0).cross(p2 - p0)
		var orden: Array = [p0, p1, p2]
		if n.dot(normal_deseada) > 0.0:
			orden = [p0, p2, p1]
		for p in orden:
			st.set_smooth_group(-1)
			st.set_color(color)
			st.add_vertex(p)

	func construir() -> ArrayMesh:
		st.generate_normals()
		return st.commit()


static func _inst(malla: Mesh, material: Material, nombre: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	mi.material_override = material
	if nombre != "":
		mi.name = nombre
	return mi


# ====================================================================
#  Modelos externos (.glb de Sketchfab / Poly Pizza)
# ====================================================================
static func cargar_glb(nombre: String) -> Node3D:
	var ruta := "res://modelos/%s.glb" % nombre
	if not ResourceLoader.exists(ruta):
		return null
	var recurso = load(ruta)
	if not (recurso is PackedScene):
		return null
	var inst: Node3D = (recurso as PackedScene).instantiate() as Node3D
	if inst == null:
		return null
	var aj: Dictionary = AJUSTES_GLB.get(nombre, {"tam": 1.0, "rot_y": 0.0})
	inst.rotation_degrees.y = aj["rot_y"]
	var caja := _caja_total(inst, Transform3D.IDENTITY)
	var raiz := Node3D.new()
	raiz.name = "ModeloExterno_" + nombre
	raiz.add_child(inst)
	if caja.size.length() > 0.0001:
		var mayor := maxf(caja.size.x, maxf(caja.size.y, caja.size.z))
		var f: float = float(aj["tam"]) / mayor
		inst.scale = Vector3.ONE * f
		# centrar en X/Z y apoyar en el piso
		var c := caja.get_center()
		inst.position = Vector3(-c.x * f, -caja.position.y * f, -c.z * f)
	return raiz


static func _caja_total(nodo: Node, acum: Transform3D) -> AABB:
	var caja := AABB()
	var primero := true
	var t := acum
	if nodo is Node3D:
		t = acum * (nodo as Node3D).transform
	if nodo is MeshInstance3D and (nodo as MeshInstance3D).mesh != null:
		caja = t * (nodo as MeshInstance3D).mesh.get_aabb()
		primero = false
	for h in nodo.get_children():
		var cb := _caja_total(h, t)
		if cb.size == Vector3.ZERO and cb.position == Vector3.ZERO:
			continue
		if primero:
			caja = cb
			primero = false
		else:
			caja = caja.merge(cb)
	return caja


## Para los objetos de los niveles: usa el nodo "Modelo" que ya viene dentro de la
## escena (los niveles vienen "horneados" con todos sus nodos). Si no existe, lo crea.
## Si hay un .glb tuyo en res://modelos/, lo cambia por el modelo guardado.
static func modelo_para(padre: Node3D, nombre: String, op: Dictionary = {}) -> Node3D:
	var actual := padre.get_node_or_null("Modelo") as Node3D
	if actual != null:
		var ext := cargar_glb(nombre)
		if ext == null:
			return actual
		ext.transform = actual.transform
		actual.free()
		ext.name = "Modelo"
		padre.add_child(ext)
		return ext
	var m := crear(nombre, op)
	m.name = "Modelo"
	padre.add_child(m)
	return m


## Punto de entrada: devuelve el modelo (GLB si existe, o el hecho por código).
static func crear(nombre: String, op: Dictionary = {}) -> Node3D:
	var externo := cargar_glb(nombre)
	if externo != null:
		return externo
	match nombre:
		"tortuga_verde":
			return crear_tortuga(op)
		"tortuga_carey":
			return crear_tortuga({"tipo": "carey", "rey": true, "escala": 1.7})
		"tortuga_laud":
			return crear_tortuga({"tipo": "laud", "rey": true, "escala": 2.0})
		"tortuga_boba":
			return crear_tortuga({"tipo": "boba", "rey": true, "escala": 1.8})
		"tortuga_kemp":
			return crear_tortuga({"tipo": "kemp", "rey": true, "escala": 1.6})
		"medusa":
			return crear_medusa(op)
		"bolsa":
			return crear_bolsa(op)
		"pez":
			return crear_pez(op)
		"gusano_fuego":
			return crear_gusano_fuego(op)
		"tiburon":
			return crear_tiburon(op)
		"foca":
			return crear_foca(op)
	return Node3D.new()


# ====================================================================
#  TORTUGA  (mira hacia -Z, igual que el juego)
# ====================================================================
static func _punto_domo(x: float, z: float, forma: Vector3) -> Array:
	var rx := 0.5 * forma.x
	var rz := 0.5 * forma.z
	var ry := 0.5 * forma.y
	var q := maxf(1.0 - (x * x) / (rx * rx) - (z * z) / (rz * rz), 0.0)
	var y := ry * sqrt(q)
	var n := Vector3(x / (rx * rx), y / (ry * ry), z / (rz * rz)).normalized()
	return [Vector3(x, y, z), n]


static func crear_tortuga(op: Dictionary = {}) -> Node3D:
	var tipo: String = op.get("tipo", "verde")
	var c_cap: Color = op.get("caparazon", Color(0.93, 0.84, 0.18))
	var c_piel: Color = op.get("piel", Color(0.45, 0.72, 0.22))
	var esc: float = op.get("escala", 1.0)
	var es_rey: bool = op.get("rey", false)
	var forma := Vector3(0.95, 0.62, 1.12)
	var cabeza_esc := 1.0
	var plaquitas := true
	match tipo:
		"carey":
			c_cap = Color(0.78, 0.46, 0.13)
			c_piel = Color(0.82, 0.62, 0.25)
		"laud":
			c_cap = Color(0.16, 0.2, 0.32)
			c_piel = Color(0.28, 0.32, 0.42)
			forma = Vector3(0.9, 0.5, 1.4)
			plaquitas = false
		"boba":
			c_cap = Color(0.62, 0.28, 0.14)
			c_piel = Color(0.78, 0.5, 0.25)
			cabeza_esc = 1.45
		"kemp":
			c_cap = Color(0.52, 0.58, 0.40)
			c_piel = Color(0.62, 0.68, 0.5)
			forma = Vector3(1.08, 0.58, 1.0)

	var raiz := Node3D.new()
	raiz.name = "ModeloTortuga"
	var centro_domo := Vector3(0, 0.10, 0.05)

	# --- Caparazón ---
	var ac := Acumulador.new()
	ac.agregar(_esfera(0.5, 9, 5, true), xf(centro_domo, Vector3.ZERO, forma), c_cap, 0.012, 1.0)
	if plaquitas:
		var c_placa := c_cap.lightened(0.22)
		var lista: Array = [[0.0, 0.0, 0.115]]
		for a in 6:
			var ang := deg_to_rad(a * 60.0)
			lista.append([0.50 * sin(ang), 0.50 * cos(ang), 0.115])
		for a in 12:
			var ang2 := deg_to_rad(a * 30.0 + 15.0)
			lista.append([0.86 * sin(ang2), 0.86 * cos(ang2), 0.085])
		for it in lista:
			var punto := _punto_domo(it[0] * 0.5 * forma.x, it[1] * 0.5 * forma.z, forma)
			var pos: Vector3 = punto[0] + centro_domo + punto[1] * 0.012
			var q := Quaternion(Vector3.UP, punto[1])
			ac.agregar(_cil(it[2], it[2], 0.045, 6), Transform3D(Basis(q), pos), c_placa)
	else:
		# Tortuga laúd: crestas a lo largo del caparazón
		for k in range(-2, 3):
			var x := k * 0.17
			var p := _punto_domo(x * 0.5 * forma.x * 2.0, 0.0, forma)
			ac.agregar(_caja(Vector3(0.05, 0.05, 1.05)), xf(centro_domo + Vector3(x * 0.8, p[0].y + 0.01, 0.0), Vector3.ZERO, Vector3.ONE), c_cap.lightened(0.15), 0.01, 3.0)
	var caparazon := _inst(ac.construir(), mat_vertex(0.55), "Caparazon")
	raiz.add_child(caparazon)

	# --- Cuerpo (panza + cuello + cola) ---
	var cu := Acumulador.new()
	cu.agregar(_esfera(0.5, 8, 4), xf(Vector3(0, 0.07, 0.04), Vector3.ZERO, Vector3(0.88, 0.17, 1.05)), Color(0.96, 0.9, 0.7))
	cu.agregar(_esfera(0.5, 8, 4), xf(Vector3(0, 0.09, 0.0), Vector3.ZERO, Vector3(0.6, 0.24, 0.8)), c_piel, 0.01, 2.0)
	cu.agregar(_esfera(0.15, 7, 4), xf(Vector3(0, 0.12, -0.46), Vector3.ZERO, Vector3(1.0, 0.8, 1.3)), c_piel)
	cu.agregar(_cil(0.0, 0.07, 0.26, 5), xf(Vector3(0, 0.08, 0.66), Vector3(90, 0, 0)), c_piel)
	raiz.add_child(_inst(cu.construir(), mat_vertex(0.7), "Cuerpo"))

	# --- Cabeza (pivote para poder moverla) ---
	var cabeza := Node3D.new()
	cabeza.name = "Cabeza"
	cabeza.position = Vector3(0, 0.13, -0.60)
	cabeza.scale = Vector3.ONE * cabeza_esc
	var ch := Acumulador.new()
	ch.agregar(_esfera(0.16, 8, 5), xf(Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.85, 1.15)), c_piel, 0.006, 4.0)
	var pico := 0.17 if tipo == "carey" else 0.1
	ch.agregar(_cil(0.0, 0.085, pico * 1.4, 5), xf(Vector3(0, -0.03, -0.17 - pico * 0.35), Vector3(-90, 0, 0)), c_piel.darkened(0.12))
	for s: float in [-1.0, 1.0]:
		ch.agregar(_esfera(0.036, 6, 4), xf(Vector3(0.095 * s, 0.045, -0.105)), Color(0.04, 0.04, 0.07))
		ch.agregar(_esfera(0.012, 4, 3), xf(Vector3(0.105 * s, 0.062, -0.135)), Color(1, 1, 1))
	cabeza.add_child(_inst(ch.construir(), mat_vertex(0.5), "MallaCabeza"))
	raiz.add_child(cabeza)

	# --- Aletas (cada una con su pivote para animarlas) ---
	var c_aleta := c_piel.darkened(0.08)
	var nombres := {"-1": "Izq", "1": "Der"}
	for s: float in [-1.0, 1.0]:
		var lado: String = nombres[str(int(s))]
		# delanteras (grandes)
		var pf := Node3D.new()
		pf.name = "AletaFrente" + lado
		pf.position = Vector3(0.30 * s, 0.07, -0.26)
		var af := Acumulador.new()
		af.agregar(_esfera(0.5, 8, 4), xf(Vector3(0.30 * s, 0, 0.0), Vector3(0, -s * 32.0, 0), Vector3(0.64, 0.075, 0.21)), c_aleta, 0.01, 5.0)
		af.agregar(_esfera(0.5, 6, 3), xf(Vector3(0.58 * s, 0, 0.12), Vector3(0, -s * 32.0, 0), Vector3(0.18, 0.05, 0.1)), c_aleta.lightened(0.12))
		pf.add_child(_inst(af.construir(), mat_vertex(0.7), "MallaAleta"))
		raiz.add_child(pf)
		# traseras (pequeñas)
		var pt := Node3D.new()
		pt.name = "AletaAtras" + lado
		pt.position = Vector3(0.28 * s, 0.05, 0.42)
		var at := Acumulador.new()
		at.agregar(_esfera(0.5, 7, 3), xf(Vector3(0.15 * s, 0, 0.06), Vector3(0, s * 25.0, 0), Vector3(0.36, 0.06, 0.15)), c_aleta, 0.008, 6.0)
		pt.add_child(_inst(at.construir(), mat_vertex(0.7), "MallaAleta"))
		raiz.add_child(pt)

	if es_rey:
		cabeza.add_child(crear_corona_real())
	raiz.scale = Vector3.ONE * esc
	return raiz


## Corona de algas y corales (se obtiene al terminar el nivel 1)
static func crear_corona() -> Node3D:
	var n := Node3D.new()
	n.name = "Corona"
	n.position = Vector3(0, 0.115, 0.0)
	var ac := Acumulador.new()
	ac.agregar(_toro(0.095, 0.14, 10, 4), xf(Vector3.ZERO, Vector3.ZERO, Vector3(1, 1.0, 1)), Color(0.18, 0.62, 0.30))
	for k in 8:
		var ang := deg_to_rad(k * 45.0)
		var rad := 0.118
		var coral := k % 2 == 0
		var alto := 0.13 if coral else 0.09
		var col := Color(1.0, 0.42, 0.52) if coral else Color(0.3, 0.8, 0.35)
		var pos := Vector3(sin(ang) * rad, alto * 0.5, cos(ang) * rad)
		ac.agregar(_cil(0.0, 0.03, alto, 4), xf(pos, Vector3(cos(ang) * 14.0, 0, -sin(ang) * 14.0)), col)
	n.add_child(_inst(ac.construir(), mat_vertex(0.6), "MallaCorona"))
	return n


static func crear_corona_real() -> Node3D:
	var n := Node3D.new()
	n.name = "CoronaReal"
	n.position = Vector3(0, 0.125, 0.0)
	var ac := Acumulador.new()
	var oro := Color(1.0, 0.8, 0.18)
	ac.agregar(_toro(0.095, 0.14, 10, 4), xf(), oro)
	for k in 6:
		var ang := deg_to_rad(k * 60.0)
		var pos := Vector3(sin(ang) * 0.118, 0.06, cos(ang) * 0.118)
		ac.agregar(_cil(0.0, 0.032, 0.14, 4), xf(pos), oro)
		ac.agregar(_esfera(0.025, 5, 3), xf(pos + Vector3(0, 0.085, 0)), Color(0.9, 0.15, 0.25))
	n.add_child(_inst(ac.construir(), mat_vertex(0.3, Color(1, 0.7, 0.1), 0.25), "MallaCoronaReal"))
	return n


## Armadura de Cristal Marino: cristales brillantes + aura (Nivel final)
static func crear_armadura() -> Node3D:
	var n := Node3D.new()
	n.name = "Armadura"
	var cr := Acumulador.new()
	var cian := Color(0.45, 0.95, 1.0)
	for k in 8:
		var ang := deg_to_rad(k * 45.0 + 10.0)
		var pos := Vector3(sin(ang) * 0.43, 0.30, cos(ang) * 0.5 + 0.05)
		var dir := Vector3(sin(ang), 0.9, cos(ang))
		var q := Quaternion(Vector3.UP, dir.normalized())
		cr.agregar(_cil(0.0, 0.075, 0.34, 4), Transform3D(Basis(q), pos), cian, 0.0, 0.0, 0.3)
	cr.agregar(_cil(0.0, 0.09, 0.42, 4), xf(Vector3(0, 0.55, 0.0)), Color(0.8, 1.0, 1.0))
	n.add_child(_inst(cr.construir(), mat_vertex(0.15, Color(0.2, 0.9, 1.0), 1.6), "Cristales"))
	var aura := Acumulador.new()
	aura.agregar(_esfera(0.9, 12, 7), xf(Vector3(0, 0.2, 0.0), Vector3.ZERO, Vector3(1.0, 0.72, 1.25)), Color(0.5, 0.95, 1.0, 0.16))
	var mi := _inst(aura.construir(), mat_vertex(0.2, Color(0.3, 0.9, 1.0), 1.2, true), "Aura")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	return n


# ====================================================================
#  MEDUSA
# ====================================================================
static func crear_medusa(op: Dictionary = {}) -> Node3D:
	var color: Color = op.get("color", Color(0.62, 0.20, 0.86))
	var raiz := Node3D.new()
	raiz.name = "ModeloMedusa"
	var ac := Acumulador.new()
	ac.agregar(_esfera(0.45, 10, 5, true), xf(Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.0, 1.0)), Color(color, 0.86), 0.012, 2.0)
	ac.agregar(_toro(0.37, 0.46, 10, 4), xf(Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(1, 0.9, 1)), Color(color.lightened(0.18), 0.95))
	var campana := _inst(ac.construir(), mat_vertex(0.35, color.darkened(0.5), 0.45, true), "Campana")
	campana.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(campana)
	var tent := Acumulador.new()
	tent.agregar(_cil(0.045, 0.012, 0.95, 4), xf(Vector3(0, -0.475, 0)), Color(color.lightened(0.22), 0.8))
	var malla_t := tent.construir()
	var mat_t := mat_vertex(0.5, color.darkened(0.4), 0.4, true)
	for k in 6:
		var ang := k * TAU / 6.0
		var piv := Node3D.new()
		piv.name = "Tentaculo%d" % k
		piv.position = Vector3(cos(ang) * 0.22, -0.02, sin(ang) * 0.22)
		var m := _inst(malla_t, mat_t)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piv.add_child(m)
		raiz.add_child(piv)
	return raiz


# ====================================================================
#  BOLSA DE PLÁSTICO
# ====================================================================
static func crear_bolsa(op: Dictionary = {}) -> Node3D:
	var azul: Color = op.get("color", Color(0.06, 0.10, 0.46))
	var raiz := Node3D.new()
	raiz.name = "ModeloBolsa"
	var ac := Acumulador.new()
	ac.agregar(_esfera(0.5, 8, 5), xf(Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(1.0, 0.82, 0.92)), azul, 0.05, 3.0, 0.5)
	ac.agregar(_cil(0.09, 0.22, 0.28, 6), xf(Vector3(0, 0.40, 0)), azul.darkened(0.1), 0.012, 4.0)
	ac.agregar(_cil(0.0, 0.1, 0.22, 4), xf(Vector3(0.09, 0.62, 0), Vector3(0, 0, -25)), azul.lightened(0.1), 0.01, 5.0)
	ac.agregar(_cil(0.0, 0.1, 0.2, 4), xf(Vector3(-0.08, 0.60, 0.02), Vector3(0, 0, 30)), azul.lightened(0.1), 0.01, 6.0)
	raiz.add_child(_inst(ac.construir(), mat_vertex(0.3), "MallaBolsa"))
	return raiz


# ====================================================================
#  PEZ de arrecife / GUSANO DE FUEGO
# ====================================================================
static func crear_pez(op: Dictionary = {}) -> Node3D:
	var c: Color = op.get("color", Color(1.0, 0.55, 0.14))
	var raiz := Node3D.new()
	raiz.name = "ModeloPez"
	var cuerpo := Acumulador.new()
	cuerpo.agregar(_esfera(0.5, 8, 5), xf(Vector3.ZERO, Vector3.ZERO, Vector3(0.45, 0.62, 1.15)), c, 0.01, 1.0, 0.4)
	cuerpo.agregar(_esfera(0.5, 6, 3), xf(Vector3(0, -0.07, -0.05), Vector3.ZERO, Vector3(0.42, 0.3, 0.8)), Color(1.0, 0.92, 0.75))
	cuerpo.agregar(_cil(0.2, 0.2, 0.05, 6), xf(Vector3(0, 0.0, -0.12), Vector3(0, 0, 90), Vector3(1, 1, 1)), Color(1, 1, 1)) # franja
	cuerpo.agregar(_prisma_aleta(), xf(Vector3(0, 0.3, 0.0), Vector3(0, 0, 0), Vector3(1, 1, 1)), c.darkened(0.15))
	cuerpo.agregar(_esfera(0.035, 5, 3), xf(Vector3(0.1, 0.06, -0.38)), Color(0.02, 0.02, 0.05))
	cuerpo.agregar(_esfera(0.035, 5, 3), xf(Vector3(-0.1, 0.06, -0.38)), Color(0.02, 0.02, 0.05))
	raiz.add_child(_inst(cuerpo.construir(), mat_vertex(0.35), "MallaPez"))
	var cola := Node3D.new()
	cola.name = "Cola"
	cola.position = Vector3(0, 0, 0.5)
	var ct := Acumulador.new()
	ct.agregar(_prisma_aleta(), xf(Vector3(0, 0, 0.12), Vector3(90, 0, 0), Vector3(1.6, 0.9, 1.6)), c.darkened(0.1))
	cola.add_child(_inst(ct.construir(), mat_vertex(0.4), "MallaCola"))
	raiz.add_child(cola)
	return raiz


static func _prisma_aleta() -> PrismMesh:
	var m := PrismMesh.new()
	m.size = Vector3(0.1, 0.25, 0.3)
	return m


static func crear_gusano_fuego(_op: Dictionary = {}) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "ModeloGusano"
	var ac := Acumulador.new()
	for k in 7:
		var u := k / 6.0
		var r := 0.17 - u * 0.07
		var col := Color(1.0, 0.32, 0.08).lerp(Color(1.0, 0.8, 0.2), u)
		var pos := Vector3(sin(k * 0.95) * 0.16, 0.0, (k - 3.0) * 0.2)
		ac.agregar(_esfera(r, 7, 4), xf(pos), col, 0.01, 1.0 + k)
		ac.agregar(_cil(0.0, 0.05, 0.16, 4), xf(pos + Vector3(0, r + 0.04, 0)), Color(1.0, 0.9, 0.3))
	ac.agregar(_esfera(0.02, 4, 3), xf(Vector3(0.07, 0.05, -0.68)), Color(0.05, 0.02, 0.02))
	ac.agregar(_esfera(0.02, 4, 3), xf(Vector3(-0.07, 0.05, -0.68)), Color(0.05, 0.02, 0.02))
	var mi := _inst(ac.construir(), mat_vertex(0.4, Color(1.0, 0.35, 0.05), 0.9), "MallaGusano")
	raiz.add_child(mi)
	return raiz


# ====================================================================
#  TIBURÓN y FOCA
# ====================================================================
static func crear_tiburon(_op: Dictionary = {}) -> Node3D:
	var gris := Color(0.38, 0.5, 0.62)
	var raiz := Node3D.new()
	raiz.name = "ModeloTiburon"
	var ac := Acumulador.new()
	ac.agregar(_esfera(0.5, 9, 5), xf(Vector3.ZERO, Vector3.ZERO, Vector3(0.95, 0.9, 3.3)), gris, 0.012, 1.0, 0.5)
	ac.agregar(_esfera(0.5, 8, 4), xf(Vector3(0, -0.12, -0.15), Vector3.ZERO, Vector3(0.8, 0.6, 2.6)), Color(0.92, 0.95, 0.97))
	# aleta dorsal y pectorales
	ac.agregar(_prisma_aleta(), xf(Vector3(0, 0.55, 0.15), Vector3(0, 0, 0), Vector3(1.4, 3.0, 2.2)), gris.darkened(0.12))
	for s: float in [-1.0, 1.0]:
		ac.agregar(_prisma_aleta(), xf(Vector3(0.5 * s, -0.2, -0.35), Vector3(0, 0, 70.0 * s), Vector3(1, 2.4, 2.6)), gris.darkened(0.1))
		ac.agregar(_esfera(0.04, 5, 3), xf(Vector3(0.26 * s, 0.12, -1.25)), Color(0.02, 0.02, 0.04))
	# boca con dientes
	ac.agregar(_caja(Vector3(0.5, 0.04, 0.3)), xf(Vector3(0, -0.2, -1.38)), Color(0.15, 0.05, 0.08))
	for k in 5:
		ac.agregar(_cil(0.0, 0.035, 0.1, 3), xf(Vector3(-0.18 + k * 0.09, -0.16, -1.5), Vector3(180, 0, 0)), Color(1, 1, 1))
	raiz.add_child(_inst(ac.construir(), mat_vertex(0.45), "MallaTiburon"))
	var cola := Node3D.new()
	cola.name = "Cola"
	cola.position = Vector3(0, 0, 1.5)
	var ct := Acumulador.new()
	ct.agregar(_prisma_aleta(), xf(Vector3(0, 0.38, 0.35), Vector3(40, 0, 0), Vector3(1.0, 4.2, 3.2)), gris.darkened(0.15))
	ct.agregar(_prisma_aleta(), xf(Vector3(0, -0.28, 0.3), Vector3(140, 0, 0), Vector3(1.0, 3.0, 2.6)), gris.darkened(0.15))
	cola.add_child(_inst(ct.construir(), mat_vertex(0.45), "MallaCola"))
	raiz.add_child(cola)
	return raiz


static func crear_foca(_op: Dictionary = {}) -> Node3D:
	var gris := Color(0.62, 0.66, 0.72)
	var raiz := Node3D.new()
	raiz.name = "ModeloFoca"
	var ac := Acumulador.new()
	ac.agregar(_esfera(0.5, 9, 5), xf(Vector3(0, 0.5, 0.0), Vector3.ZERO, Vector3(1.1, 0.95, 2.2)), gris, 0.012, 1.0, 0.4)
	ac.agregar(_esfera(0.5, 8, 4), xf(Vector3(0, 0.34, -0.1), Vector3.ZERO, Vector3(0.95, 0.6, 1.8)), Color(0.9, 0.9, 0.9))
	ac.agregar(_esfera(0.3, 8, 5), xf(Vector3(0, 0.95, -0.85)), gris.lightened(0.05), 0.008, 2.0)
	ac.agregar(_esfera(0.14, 6, 4), xf(Vector3(0, 0.85, -1.12), Vector3.ZERO, Vector3(1.2, 0.9, 1.0)), Color(0.15, 0.15, 0.18))
	for s: float in [-1.0, 1.0]:
		ac.agregar(_esfera(0.045, 5, 3), xf(Vector3(0.13 * s, 1.03, -1.08)), Color(0.02, 0.02, 0.04))
		ac.agregar(_esfera(0.5, 6, 3), xf(Vector3(0.52 * s, 0.35, -0.4), Vector3(0, 0, 20.0 * s), Vector3(0.5, 0.1, 0.3)), gris.darkened(0.1))
		for w in 3:
			ac.agregar(_cil(0.006, 0.006, 0.3, 3), xf(Vector3(0.13 * s, 0.84 - w * 0.03, -1.17), Vector3(0, 0, 90 + (w - 1) * 12.0)), Color(1, 1, 1))
	ac.agregar(_cil(0.0, 0.1, 0.4, 4), xf(Vector3(0, 0.4, 1.05), Vector3(90, 0, 0), Vector3(2.0, 1.0, 0.5)), gris.darkened(0.1))
	raiz.add_child(_inst(ac.construir(), mat_vertex(0.5), "MallaFoca"))
	return raiz


# ====================================================================
#  GEMA MÁGICA (fragmento)
# ====================================================================
static func crear_gema(color: Color = Color(0.4, 0.95, 1.0)) -> Node3D:
	var n := Node3D.new()
	n.name = "Gema"
	var ac := Acumulador.new()
	ac.agregar(_cil(0.0, 0.22, 0.3, 6), xf(Vector3(0, 0.15, 0)), color)
	ac.agregar(_cil(0.22, 0.0, 0.3, 6), xf(Vector3(0, -0.15, 0)), color.darkened(0.2))
	n.add_child(_inst(ac.construir(), mat_vertex(0.1, color, 1.8), "MallaGema"))
	return n


# ====================================================================
#  DECORACIÓN (mallas para usar con MultiMesh)
# ====================================================================
static func _rama(ac: Acumulador, t: Transform3D, largo: float, radio: float, col: Color, prof: int, rng: RandomNumberGenerator) -> void:
	ac.agregar(_cil(radio * 0.78, radio, largo, 5), t * xf(Vector3(0, largo * 0.5, 0)), col, 0.01, rng.randf() * 10.0)
	ac.agregar(_esfera(radio * 0.82, 5, 3), t * xf(Vector3(0, largo, 0)), col.lightened(0.12))
	if prof <= 0:
		return
	var n_hijos := 2 + (1 if rng.randf() < 0.35 else 0)
	for h in n_hijos:
		var giro := rng.randf() * 360.0
		var incl := rng.randf_range(24.0, 42.0)
		var rot := Basis.from_euler(Vector3(0, deg_to_rad(giro), 0)) * Basis.from_euler(Vector3(deg_to_rad(incl), 0, 0))
		var tn := t * Transform3D(rot, Vector3(0, largo, 0))
		_rama(ac, tn, largo * 0.72, radio * 0.78, col.lightened(0.05), prof - 1, rng)


static func malla_coral(variante: int, colores: Array, semilla: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla * 7919 + variante * 31
	var col: Color = colores[variante % colores.size()]
	var ac := Acumulador.new()
	match variante % 4:
		0:  # ramificado (el coral morado de la referencia)
			_rama(ac, Transform3D.IDENTITY, 0.75, 0.21, col, 2, rng)
		1:  # tubos de órgano
			for k in 6:
				var ang := k * TAU / 6.0 + rng.randf() * 0.5
				var rad := 0.0 if k == 0 else 0.22
				var alto := rng.randf_range(0.7, 1.5) if k > 0 else 1.7
				var pos := Vector3(cos(ang) * rad, alto * 0.5, sin(ang) * rad)
				ac.agregar(_cil(0.1, 0.13, alto, 6), xf(pos), col.lightened(rng.randf() * 0.12), 0.01, k)
				ac.agregar(_cil(0.06, 0.06, 0.03, 6), xf(pos + Vector3(0, alto * 0.5 + 0.0, 0)), col.darkened(0.35))
		2:  # hongo / mesa
			ac.agregar(_cil(0.14, 0.2, 0.7, 6), xf(Vector3(0, 0.35, 0)), col.darkened(0.1), 0.01, 1.0)
			ac.agregar(_esfera(0.5, 8, 4, true), xf(Vector3(0, 0.7, 0), Vector3.ZERO, Vector3(1.0, 0.8, 1.0)), col, 0.03, 2.0, 0.4)
		_:  # cristales / púas
			for k in 7:
				var ang2 := k * TAU / 7.0
				var inc := rng.randf_range(8.0, 38.0)
				var alto2 := rng.randf_range(0.7, 1.7)
				var pos2 := Vector3(cos(ang2) * 0.12, 0, sin(ang2) * 0.12)
				var rot2 := Vector3(-sin(ang2) * inc, 0, -cos(ang2) * inc)
				ac.agregar(_cil(0.0, 0.11, alto2, 5), xf(pos2 + Vector3(0, alto2 * 0.45, 0), rot2), col.lightened(rng.randf() * 0.15), 0.0, 0.0, 0.3)
	return ac.construir()


static func malla_alga(variante: int, colores: Array, semilla: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla * 104729 + variante * 17
	var col: Color = colores[variante % colores.size()]
	var ac := Acumulador.new()
	var hojas := 3 if variante % 3 != 2 else 6
	for h in hojas:
		var alto_total := rng.randf_range(1.6, 2.8)
		var seg := 6
		var ancho := rng.randf_range(0.3, 0.45)
		if variante % 3 == 1:  # kelp alto y fino
			alto_total = rng.randf_range(3.5, 5.5)
			seg = 9
			ancho = 0.22
		elif variante % 3 == 2:  # pasto corto
			alto_total = rng.randf_range(0.6, 1.1)
			seg = 3
			ancho = 0.16
		var largo_seg := alto_total / seg
		var t := xf(Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3)), Vector3(0, rng.randf() * 360.0, 0))
		var inc_x := rng.randf_range(-7.0, 7.0)
		var inc_z := rng.randf_range(-9.0, 9.0)
		for k in seg:
			var u := float(k) / seg
			var w := ancho * (1.0 - u * 0.75)
			var c := col.lerp(col.lightened(0.28), u)
			ac.agregar(_caja(Vector3(w, largo_seg * 1.05, 0.07)), t * xf(Vector3(0, largo_seg * 0.5, 0)), c, 0.01, h + k * 0.3)
			t = t * Transform3D(Basis.from_euler(Vector3(deg_to_rad(inc_x), 0, deg_to_rad(inc_z))), Vector3(0, largo_seg, 0))
		if variante % 3 == 1:
			ac.agregar(_esfera(0.09, 5, 3), t * xf(Vector3(0, 0.05, 0)), col.lightened(0.35))
	return ac.construir()


static func malla_roca(semilla: int, color: Color, aplastada: float = 0.75) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla * 6007 + 3
	var ac := Acumulador.new()
	var esc := Vector3(rng.randf_range(0.9, 1.3), aplastada * rng.randf_range(0.85, 1.2), rng.randf_range(0.8, 1.2))
	ac.agregar(_esfera(0.5, 6, 3), xf(Vector3(0, 0.1, 0), Vector3(0, rng.randf() * 360.0, 0), esc), color, 0.16, float(semilla), 0.6)
	return ac.construir()


# ====================================================================
#  PISTA DE ARENA  (cinta con bordes inclinados y ondulaciones)
#  z_ini > z_fin porque el juego avanza hacia -Z
# ====================================================================
static func malla_pista(z_ini: float, z_fin: float, ancho: float, c_arriba: Color, c_lados: Color, profundidad: float = 4.0) -> ArrayMesh:
	var ac := Acumulador.new()
	var paso := 1.6
	var n := int(absf(z_ini - z_fin) / paso)
	var mitad := ancho * 0.5
	var celdas := 8
	var talud := mitad + profundidad * 0.55
	for i in n:
		var z0 := z_ini - i * paso
		var z1 := z_ini - (i + 1) * paso
		for j in celdas:
			var x0 := -mitad + ancho * j / celdas
			var x1 := -mitad + ancho * (j + 1) / celdas
			var p00 := Vector3(x0, _onda(x0, z0), z0)
			var p10 := Vector3(x1, _onda(x1, z0), z0)
			var p01 := Vector3(x0, _onda(x0, z1), z1)
			var p11 := Vector3(x1, _onda(x1, z1), z1)
			var tono := 0.5 + 0.5 * sin(z0 * 0.6 + x0 * 0.4)
			var c := c_arriba.lerp(c_arriba.darkened(0.07), tono)
			ac.triangulo(p00, p10, p01, c, Vector3.UP)
			ac.triangulo(p10, p11, p01, c.darkened(0.03), Vector3.UP)
		# taludes laterales
		for lado: float in [-1.0, 1.0]:
			var a0 := Vector3(mitad * lado, _onda(mitad * lado, z0), z0)
			var a1 := Vector3(mitad * lado, _onda(mitad * lado, z1), z1)
			var b0 := Vector3(talud * lado, -profundidad, z0)
			var b1 := Vector3(talud * lado, -profundidad, z1)
			var nrm := Vector3(lado, 0.8, 0).normalized()
			ac.triangulo(a0, b0, a1, c_lados, nrm)
			ac.triangulo(b0, b1, a1, c_lados.darkened(0.12), nrm)
	return ac.construir()


static func _onda(x: float, z: float) -> float:
	return 0.07 * sin(z * 0.9 + x * 0.5) + 0.04 * sin(z * 2.1 - x * 1.3) - 0.07
