extends Node
## AUTOLOAD "Sonidos"
## No hay archivos de audio: todos los efectos y la música ambiental se
## GENERAN POR CÓDIGO (ondas senoidales). Así el juego ya tiene sonido sin
## descargar nada. Si luego quieres usar tus propios .wav/.ogg, cambia el
## contenido de `_efectos` por load("res://tu_sonido.ogg").
##
## Uso:  Sonidos.reproducir("medusa")      Sonidos.musica("pacifico")

const TASA := 22050

var _efectos: Dictionary = {}
var _reproductores: Array[AudioStreamPlayer] = []
var _siguiente := 0
var _musica_player: AudioStreamPlayer
var _musica_actual := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_reproductores.append(p)
	_musica_player = AudioStreamPlayer.new()
	_musica_player.volume_db = -14.0
	add_child(_musica_player)
	_generar_efectos()


func reproducir(nombre: String, volumen_db: float = 0.0, tono: float = 1.0) -> void:
	if not _efectos.has(nombre):
		return
	var p := _reproductores[_siguiente]
	_siguiente = (_siguiente + 1) % _reproductores.size()
	p.stream = _efectos[nombre]
	p.volume_db = -6.0 + volumen_db
	p.pitch_scale = tono
	p.play()


func musica(id: String) -> void:
	if id == _musica_actual:
		return
	_musica_actual = id
	if id == "":
		_musica_player.stop()
		return
	_musica_player.stop()  # detiene la pista anterior para que no se encimen
	if id.begins_with("res://"):
		var ogg := load(id) as AudioStreamOggVorbis
		ogg.loop = true
		_musica_player.stream = ogg
	else:
		_musica_player.stream = _generar_musica(id)
	_musica_player.play()


# ------------------------------------------------------------------ Efectos
func _generar_efectos() -> void:
	_efectos["medusa"] = _sonido([[520.0, 900.0]], 0.16, 0.5, "seno")
	_efectos["vida"] = _arpegio([523.25, 659.25, 783.99, 1046.5], 0.09, 0.45)
	_efectos["bolsa"] = _sonido([[150.0, 70.0]], 0.28, 0.7, "cuadrada")
	_efectos["danio"] = _sonido([[300.0, 90.0]], 0.35, 0.7, "cuadrada")
	_efectos["caida"] = _sonido([[600.0, 80.0]], 0.7, 0.5, "seno")
	_efectos["salto"] = _sonido([[260.0, 520.0]], 0.15, 0.35, "seno")
	_efectos["comer"] = _sonido([[400.0, 700.0], [800.0, 500.0]], 0.2, 0.4, "triangulo")
	_efectos["gema"] = _arpegio([659.25, 830.6, 987.77, 1318.5, 1661.2], 0.11, 0.4)
	_efectos["burbuja"] = _sonido([[700.0, 1400.0]], 0.09, 0.4, "seno")
	_efectos["rayo"] = _ruido_barrido(1.2, 0.45)
	_efectos["escudo"] = _sonido([[220.0, 330.0], [330.0, 440.0]], 0.4, 0.4, "triangulo")
	_efectos["impacto"] = _ruido_barrido(0.25, 0.6)
	_efectos["explosion"] = _ruido_barrido(0.9, 0.9)
	_efectos["victoria"] = _arpegio([523.25, 659.25, 783.99, 1046.5, 783.99, 1046.5, 1318.5], 0.16, 0.5)
	_efectos["derrota"] = _arpegio([440.0, 392.0, 329.63, 261.63], 0.22, 0.5)
	_efectos["dialogo"] = _sonido([[880.0, 880.0]], 0.03, 0.18, "cuadrada")
	_efectos["frio"] = _sonido([[900.0, 700.0]], 0.4, 0.25, "triangulo")


func _sonido(tramos: Array, dur: float, vol: float, onda: String) -> AudioStreamWAV:
	# tramos: [[frecuencia_inicial, frecuencia_final], ...] repartidos en la duración
	var n := int(TASA * dur)
	var datos := PackedByteArray()
	datos.resize(n * 2)
	var fase := 0.0
	for i in n:
		var u := float(i) / n
		var t_idx := mini(int(u * tramos.size()), tramos.size() - 1)
		var u_tramo := u * tramos.size() - t_idx
		var f: float = lerpf(tramos[t_idx][0], tramos[t_idx][1], u_tramo)
		fase += TAU * f / TASA
		var env := minf(u * 40.0, 1.0) * pow(1.0 - u, 1.5)
		datos.encode_s16(i * 2, int(clampf(_onda(onda, fase) * env * vol, -1.0, 1.0) * 32000.0))
	return _wav(datos, false)


func _arpegio(notas: Array, dur_nota: float, vol: float) -> AudioStreamWAV:
	var n_nota := int(TASA * dur_nota)
	var n := n_nota * notas.size() + int(TASA * 0.25)
	var datos := PackedByteArray()
	datos.resize(n * 2)
	for k in notas.size():
		for i in int(TASA * (dur_nota + 0.25)):
			var idx := k * n_nota + i
			if idx >= n:
				break
			var t := float(i) / TASA
			var env := minf(t * 80.0, 1.0) * exp(-t * 7.0)
			var s := (sin(TAU * notas[k] * t) + 0.3 * sin(TAU * notas[k] * 2.0 * t)) * env * vol
			var previo := datos.decode_s16(idx * 2)
			datos.encode_s16(idx * 2, clampi(previo + int(s * 20000.0), -32000, 32000))
	return _wav(datos, false)


func _ruido_barrido(dur: float, vol: float) -> AudioStreamWAV:
	var n := int(TASA * dur)
	var datos := PackedByteArray()
	datos.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var filtro := 0.0
	for i in n:
		var u := float(i) / n
		var k := lerpf(0.5, 0.04, u)  # filtro pasa-bajos que se cierra
		filtro += (rng.randf_range(-1.0, 1.0) - filtro) * k
		var env := minf(u * 30.0, 1.0) * pow(1.0 - u, 1.2)
		datos.encode_s16(i * 2, int(clampf(filtro * env * vol * 2.0, -1.0, 1.0) * 30000.0))
	return _wav(datos, false)


func _onda(tipo: String, fase: float) -> float:
	match tipo:
		"cuadrada":
			return 0.6 if sin(fase) >= 0.0 else -0.6
		"triangulo":
			return asin(sin(fase)) * 0.64
		_:
			return sin(fase)


func _wav(datos: PackedByteArray, bucle: bool) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = TASA
	w.stereo = false
	w.data = datos
	if bucle:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = datos.size() / 2
	return w


# ------------------------------------------------------------------ Música
# Una pieza corta que se repite: un "colchón" suave de acordes + notas sueltas.
func _generar_musica(id: String) -> AudioStreamWAV:
	var dur := 16.0
	var raiz := 130.81  # Do
	var escala := [0, 2, 4, 7, 9]
	var tempo := 1.0
	var acorde := [0, 7, 14]
	var vol_nota := 0.22
	match id:
		"artico":
			raiz = 110.0
			escala = [0, 3, 5, 7, 10]
			tempo = 1.3
			acorde = [0, 7, 15]
		"indico":
			raiz = 146.83
			escala = [0, 1, 4, 5, 7, 8]
			tempo = 0.9
			acorde = [0, 7, 12]
		"atlantico":
			raiz = 123.47
			escala = [0, 2, 3, 7, 9]
			tempo = 1.0
			acorde = [0, 7, 15]
		"final":
			raiz = 98.0
			escala = [0, 3, 5, 6, 7, 10]
			tempo = 0.5
			acorde = [0, 7, 12]
			vol_nota = 0.3
		"menu":
			tempo = 1.5
	var n := int(TASA * dur)
	var datos := PackedByteArray()
	datos.resize(n * 2)
	var buf := PackedFloat32Array()
	buf.resize(n)
	# frecuencias ajustadas para que el bucle no "salte" al repetirse
	for semitonos in acorde:
		var f := raiz * pow(2.0, semitonos / 12.0)
		f = round(f * dur) / dur
		for i in n:
			var t := float(i) / TASA
			var lfo := 0.65 + 0.35 * sin(TAU * t / dur * 2.0 + semitonos)
			buf[i] += sin(TAU * f * t) * 0.11 * lfo
	var rng := RandomNumberGenerator.new()
	rng.seed = id.hash()
	var paso := tempo
	var t_nota := 0.0
	while t_nota < dur - 1.0:
		var grado: int = escala[rng.randi() % escala.size()]
		var oct := 2.0 if rng.randf() < 0.6 else 4.0
		var f2 := raiz * oct * pow(2.0, grado / 12.0)
		var inicio := int(t_nota * TASA)
		for i in int(TASA * 1.2):
			var idx := inicio + i
			if idx >= n:
				break
			var t := float(i) / TASA
			buf[idx] += sin(TAU * f2 * t) * exp(-t * 3.2) * minf(t * 60.0, 1.0) * vol_nota
		t_nota += paso * (1.0 if rng.randf() < 0.7 else 2.0)
	for i in n:
		datos.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 28000.0))
	return _wav(datos, true)
