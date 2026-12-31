class_name LineaMira
extends Node3D

## La linea che si vede mentre si mira: dove batte il colpo e dove ripartirà.
##
## È la contromossa al rischio numero uno del progetto (PLAN.md): mirare un
## rimbalzo con il pollice è difficile finché non si vede il rimbalzo. Con la
## linea non si mira all'avversario, **si mira alla parete**.
##
## Non calcola niente per conto suo: riceve i tratti di `Balistica.traiettoria`,
## gli stessi che percorrerà il proiettile vero. Se linea e dardo divergessero,
## il gioco mentirebbe.

## Quanti tratti si mostrano: quello diretto più il primo rimbalzo. Gli altri
## quattro muri restano da immaginare — è lì che sta la bravura.
const TRATTI_MOSTRATI := 2

const SPESSORE := 0.035
## Il punto dove batte: tanti metri, ma **mai più grande di una certa parte dello schermo**: contro un muro vicino copriva il
## mirino e quello che ci sta dietro (critico, 27/12/2026).
const PUNTO := 0.24
const PUNTO_SULLO_SCHERMO := 0.03

var _segmenti: Array[MeshInstance3D] = []
var _marcatore: MeshInstance3D
var _colore := Color(1.0, 0.62, 0.24)
var _accesa := 0.0
## Quanto si vede tutta, 0-1 (`mostra`), e per quanti fotogrammi ancora si disegna senza che si veda: il motore prepara il suo programma la prima volta che
## la disegna, e senza questi lo farebbe alla prima raffica.
var _velata := 1.0
var _da_scaldare := 20


func _ready() -> void:
	set_as_top_level(true)
	for i in TRATTI_MOSTRATI:
		var segmento := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(SPESSORE, SPESSORE, 1.0)
		segmento.mesh = mesh
		segmento.material_override = _materiale(0.55 if i == 0 else 0.85)
		segmento.visible = false
		segmento.set_as_top_level(true)
		add_child(segmento)
		_segmenti.append(segmento)

	_marcatore = MeshInstance3D.new()
	# Un tondo girato verso la camera da chi lo mette al suo posto (`_metti_il_punto`): così ha lo stesso shader dei tratti.
	_marcatore.mesh = QuadMesh.new()
	var materiale := _materiale(0.9)
	materiale.albedo_texture = Scintille.bollo()
	_marcatore.material_override = materiale
	_marcatore.visible = false
	_marcatore.set_as_top_level(true)
	add_child(_marcatore)


## Il colore segue quello riservato al proiettile, ma smorzato e trasparente:
## la linea è una promessa, il dardo è la cosa vera.
func imposta_colore(colore: Color) -> void:
	_colore = colore
	_tingi()


## **Si accende mentre si tiene premuto il fuoco** (tappa 20, C1): da zero a uno si fa più spessa, piena e chiara. Dice
## che il dito è arrivato e che il colpo partirà di lì, quando si lascia. Si tocca solo quello che cambia.
func accendi(quanto: float) -> void:
	if is_equal_approx(quanto, _accesa):
		return
	_accesa = quanto
	_tingi()
	for segmento in _segmenti:
		segmento.scale.x = _spessa()
		segmento.scale.y = _spessa()


## **Quanto si vede la linea** (tappa 26). A raffica c'è solo in mira: dall'anca il dardo scarta di qualche grado, e una linea dritta direbbe una bugia.
func mostra(quanto: float) -> void:
	if quanto == _velata:
		return
	_velata = quanto
	_tingi()


func accesa() -> float:
	return _accesa


func _spessa() -> float:
	return lerpf(1.0, 2.4, _accesa)


func _tingi() -> void:
	var viva := _colore.lerp(Color.WHITE, 0.45 * _accesa)
	for i in _segmenti.size():
		(_segmenti[i].material_override as StandardMaterial3D).albedo_color = Disegno.velo(Color(viva,
				lerpf(0.55 if i == 0 else 0.85, 1.0, _accesa) * _velata))
	if _marcatore != null:
		(_marcatore.material_override as StandardMaterial3D).albedo_color = Disegno.velo(Color(viva, lerpf(0.9, 1.0, _accesa) * _velata))


## `dalla_bocca`: dove si vede la bocca del blaster in mano al corpo (tappa 16). Cambia solo
## da dove si disegna il primo tratto: dove batte il colpo lo dice sempre la traiettoria.
## `occhi`: chi guarda dagli occhi (tappa 25). Un rimbalzo che gli torna addosso era una striscia larga un palmo davanti al mirino: si ferma prima.
func aggiorna(tratti: Array, dalla_bocca := Vector3.INF, occhi := Vector3.INF) -> void:
	if tratti.is_empty() or (_velata <= 0.0 and _da_scaldare <= 0):
		nascondi()
		return
	_da_scaldare = maxi(_da_scaldare - 1, 0)

	for i in _segmenti.size():
		var segmento := _segmenti[i]
		if i >= tratti.size():
			segmento.visible = false
			continue
		var tratto = tratti[i]
		var da: Vector3 = dalla_bocca if i == 0 and dalla_bocca != Vector3.INF else tratto.da
		var a: Vector3 = tratto.a if i == 0 or occhi == Vector3.INF else _prima_degli_occhi(da, tratto.a, occhi)
		var lunghezza: float = da.distance_to(a)
		if lunghezza < 0.08:
			segmento.visible = false
			continue
		segmento.visible = true
		segmento.global_position = (da + a) * 0.5
		_orienta(segmento, a)
		segmento.scale = Vector3(_spessa(), _spessa(), lunghezza)

	# Il segno sul punto d'impatto: è quello che il pollice insegue.
	var primo = tratti[0]
	if primo.muro or primo.bersaglio:
		_metti_il_punto(primo.a + primo.normale * 0.03)
	else:
		_marcatore.visible = false


## Dove si ferma un tratto che passerebbe a meno di `LONTANO_DAGLI_OCCHI` da chi guarda: lì, o se parte già più vicino dopo un pezzo che basta a dire il verso.
const LONTANO_DAGLI_OCCHI := 3.0

static func _prima_degli_occhi(da: Vector3, a: Vector3, occhi: Vector3) -> Vector3:
	var lungo := da.distance_to(a)
	if lungo < 0.01:
		return a
	var verso := (a - da) / lungo
	var qui := occhi - da
	var piu_vicino := qui.dot(verso)
	var scarto := qui.length_squared() - piu_vicino * piu_vicino
	if piu_vicino <= 0.0 or scarto > LONTANO_DAGLI_OCCHI * LONTANO_DAGLI_OCCHI:
		return a
	var fin_qui := piu_vicino - sqrt(LONTANO_DAGLI_OCCHI * LONTANO_DAGLI_OCCHI - scarto)
	return da + verso * minf(maxf(fin_qui, qui.length() * 0.3), lungo)


func _metti_il_punto(dove: Vector3) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		_marcatore.visible = false
		return
	var verso := camera.global_position - dove
	var distanza := maxf(verso.length(), 0.1)
	var largo := minf(PUNTO, PUNTO_SULLO_SCHERMO * 2.0 * distanza * tan(deg_to_rad(camera.fov) * 0.5))
	_marcatore.visible = true
	# Mezzo punto verso chi guarda: se no il muro di sbieco se ne mangia metà.
	_marcatore.global_transform = Transform3D(camera.global_basis.orthonormalized().scaled(Vector3.ONE * largo),
			dove + verso / distanza * largo * 0.5)


func nascondi() -> void:
	for segmento in _segmenti:
		segmento.visible = false
	if _marcatore != null:
		_marcatore.visible = false


## `look_at` va in errore se la direzione è parallela al vettore alto: succede
## ogni volta che si mira dritti in su o dritti in giù, cioè spesso.
func _orienta(nodo: Node3D, verso_punto: Vector3) -> void:
	var direzione := verso_punto - nodo.global_position
	if direzione.length_squared() < 0.000001:
		return
	var alto := Vector3.UP
	if absf(direzione.normalized().dot(Vector3.UP)) > 0.999:
		alto = Vector3.FORWARD
	nodo.look_at(verso_punto, alto, true)


func _materiale(opacita: float) -> StandardMaterial3D:
	var materiale := StandardMaterial3D.new()
	materiale.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiale.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiale.albedo_color = Disegno.velo(Color(_colore.r, _colore.g, _colore.b, opacita))
	materiale.disable_receive_shadows = true
	return materiale
