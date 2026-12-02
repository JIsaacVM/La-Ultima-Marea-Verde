extends SceneTree
## HORNEADOR DE ESCENARIOS
## Convierte los niveles generados por código en escenas .tscn con TODOS sus
## nodos guardados (para verlos y editarlos en el editor de Godot).
##
## Se ejecuta desde una terminal, en la carpeta del proyecto (necesita ventana,
## no usar --headless):
##   godot --path . --script res://herramientas/hornear.gd
##
## Lee los "generadores" de res://herramientas/generadores/ y escribe los
## escenarios finales en la raíz del proyecto.

const NIVELES := [
	"escenario_oceano_pacifico",
	"escenario_oceano_artico",
	"escenario_oceano_indico",
	"escenario_oceano_atlantico",
	"escenario_batalla_final",
]

var _mallas: Dictionary = {}


func _initialize() -> void:
	await process_frame
	await process_frame
	# borrar mallas viejas
	DirAccess.make_dir_recursive_absolute("res://mallas")
	for f in DirAccess.get_files_at("res://mallas"):
		DirAccess.remove_absolute("res://mallas/" + f)
	for nombre in NIVELES:
		await _hornear(nombre)
	print("LISTO: escenarios horneados")
	quit()


func _hornear(nombre: String) -> void:
	var ps := load("res://herramientas/generadores/%s.tscn" % nombre) as PackedScene
	var inst := ps.instantiate()
	inst.set_meta("hornear", true)
	root.add_child(inst)
	await process_frame
	inst.remove_meta("hornear")
	inst.set("horneado", true)
	_agregar_previa(inst)
	_dueños(inst, inst)
	inst.scene_file_path = ""
	var paquete := PackedScene.new()
	var r := paquete.pack(inst)
	if r != OK:
		push_error("No se pudo empaquetar " + nombre)
	var destino := "res://%s.tscn" % nombre
	var r2 := ResourceSaver.save(paquete, destino)
	print(nombre, " -> ", destino, "  pack=", r, " save=", r2, "  nodos=", _contar(inst))
	root.remove_child(inst)
	inst.free()


## Una tortuga "de adorno" para ver dónde empieza el jugador en el editor.
func _agregar_previa(inst: Node3D) -> void:
	var previa := Node3D.new()
	previa.name = "PreviaTortuga"
	var final: bool = (inst.get("tema") == "final")
	previa.position = Vector3(0, 0.6, 22.0 if final else 0.0)
	var pivote := Node3D.new()
	pivote.name = "Pivote"
	pivote.position = Vector3(0, -0.42, 0)
	previa.add_child(pivote)
	var m := FabricaModelos.crear_tortuga({"caparazon": Color(0.93, 0.84, 0.18), "piel": Color(0.45, 0.72, 0.22)})
	m.name = "Modelo"
	pivote.add_child(m)
	inst.add_child(previa)


func _dueños(n: Node, raiz: Node) -> void:
	for c in n.get_children():
		if c.owner == null:
			c.owner = raiz
		if c is MeshInstance3D and (c as MeshInstance3D).mesh is ArrayMesh:
			(c as MeshInstance3D).mesh = _canonica((c as MeshInstance3D).mesh as ArrayMesh)
		_dueños(c, raiz)


## Guarda cada malla distinta UNA vez como archivo .res y reutiliza la misma.
func _canonica(m: ArrayMesh) -> ArrayMesh:
	if m.resource_path != "":
		return m
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var col = arr[Mesh.ARRAY_COLOR]
	var llave := "%d_%d_%d" % [v.size(), hash(v), hash(col) if col != null else 0]
	if _mallas.has(llave):
		return _mallas[llave]
	var ruta := "res://mallas/m_%s.res" % llave
	ResourceSaver.save(m, ruta)
	m.take_over_path(ruta)
	_mallas[llave] = m
	return m


func _contar(n: Node) -> int:
	var t := 1
	for c in n.get_children():
		t += _contar(c)
	return t
