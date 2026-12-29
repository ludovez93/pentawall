class_name AltoLivelloVista
extends Node

## **Del castello si disegna solo quello che si vede da dove sei** (tappa 23, passo E, 27/12/2026). Prima andavano alla scheda in media 710 mila
## triangoli per vista, e se ne vedevano 62 mila: gli altri stavano dietro a un muro o guardavano dall'altra parte. L'iPhone reggeva venti
## secondi, poi scendeva a 30 fotogrammi.
##
## **Ogni pezzo ha qualche elenco di triangoli sugli stessi vertici**, cotti sul PC (`tappa19/attrezzi-alto-livello/elenchi.py`): il mondo è diviso
## in zone di sei metri, e per ognuna la tabella dice quale elenco vale. Dentro ci sono le pietre che da lì si vedono, ognuna alla finezza che
## serve a quella distanza: l'immagine è la stessa.
##
## **Come si sceglie un elenco.** Il motore ne tiene già più d'uno per forma, le finezze, e prende l'ultimo il cui scarto, visto a quella distanza, sta
## sotto un punto dello schermo. Qui gli scarti sono finti e crescono di 256 volte (`lungo`): con `lod_bias` si sceglie quale, e il margine è così largo
## che vale per tutta la zona e per ogni schermo. La scatola del pezzo diventa quella dell'elenco acceso, e se sta fuori dall'inquadratura lo dice il motore.
##
## **Con la camera dentro alla scatola la distanza è zero**, e lì non si sceglie più niente. I pochi pezzi che si hanno addosso portano allora una
## scatola finta, piccola, sempre cinquanta metri davanti a chi guarda, e se si vedono lo si dice da qui.
##
## Fuori dalle zone (la camera di un attrezzo, un posto dove nessuno arriva) si torna a prima: tutto il pezzo, alla finezza della sua distanza.

const DAVANTI := 50.0       ## metri: dove sta la scatola finta dei pezzi addosso
const ADDOSSO := 1.0        ## metri dalla zona: più vicino di così un pezzo è addosso
## Quanto è largo un punto dello schermo a un metro, sull'iPhone: da questo a quello di ogni altro schermo ci sono meno di quattro volte.
const PUNTO := 0.0012
const TUTTO := 0            ## nella tabella: il pezzo intero
const NIENTE := 255         ## nella tabella: da qui non si vede
## Quanto la camera può uscire dalla sua cella prima che ci se ne accorga (un fotogramma di corsa).
const BORDO := 0.3
## Da quanto lontano bastano la seconda e la terza finezza, per un pezzo intero (metri).
const FINEZZE: Array[float] = [8.36, 41.8]
const MARGINE := 0.12       ## metri attorno all'inquadratura: la camera trema, quando si prende un colpo

## Spenta, si disegna tutto come prima: la usa il banco della scheda (`BancoScheda`, «intero»).
var accesa := true
## Il castello rifatto (tappa 24) non ha elenchi: solo finezze intere, e da quanti metri vale ognuna. Vuoto, è il castello di oggi.
var _soglie := PackedFloat32Array()
var rozzi := false          ## il banco: tutti alla finezza più lontana, per dividere il costo dei pezzi da quello dei triangoli
## Quanti fotogrammi si sono visti da fuori delle zone: lo legge il collaudo.
var fuori_zona := 0
var _pezzi: Array[MeshInstance3D] = []
var _quadri: Array[MultiMeshInstance3D] = []
var _semplici: Array[MultiMeshInstance3D] = [] ## di ogni quadro, chi disegna le cose lontane, o niente
var _da := Vector3i.ZERO
var _quante := Vector3i.ZERO
var _passo := Vector3.ONE
var _celle := PackedInt32Array()
var _tabella := PackedByteArray()
var _riga := -2
var _ultima := Vector3i.ZERO
## Per ogni pezzo: quanti elenchi ha, e dove comincia la sua scatola intera (poi vengono quelle degli elenchi).
var _elenchi := PackedInt32Array()
var _prima := PackedInt32Array()
## Le falde semplici dei tetti: da vicino al loro posto ci sono le tegole.
var _falde: Array = []
var _centri := PackedVector3Array()
var _mezze := PackedVector3Array()
## I pezzi addosso, e la scatola vera dell'elenco che hanno acceso.
var _vicini := PackedInt32Array()
var _loro := PackedInt32Array()


## Lo scarto finto dell'elenco `k`.
static func lungo(k: int) -> float:
	return pow(256.0, k)


## Il `lod_bias` che da `metri` fa prendere al motore l'elenco `k`, o il pezzo intero con −1.
static func scelta(k: int, metri: float) -> float:
	return PUNTO * metri * 16.0 / pow(256.0, k + 1)


func prepara(forme: AltoLivelloForme, pezzi: Array[MeshInstance3D], quadri: Array[MultiMeshInstance3D], semplici: Array[MultiMeshInstance3D]) -> void:
	# Per ultima, come `Vista`: la camera ha già finito di muoversi.
	process_priority = 900000
	_pezzi = pezzi
	_quadri = quadri
	_semplici = semplici
	var z := forme.zone
	_da = Vector3i(z["da"][0], z["da"][1], z["da"][2])
	_quante = Vector3i(z["quante"][0], z["quante"][1], z["quante"][2])
	_passo = Vector3(z["passo"][0], z["passo"][1], z["passo"][2])
	_celle = z["celle"]
	_tabella = z["tabella"]
	_falde = z["falde"]
	_soglie = z.get("soglie", PackedFloat32Array())
	var scatole: PackedFloat32Array = z["scatole"]
	for i in scatole.size() / 6:
		var a := Vector3(scatole[6 * i], scatole[6 * i + 1], scatole[6 * i + 2])
		var b := Vector3(scatole[6 * i + 3], scatole[6 * i + 4], scatole[6 * i + 5])
		_centri.append((a + b) * 0.5)
		_mezze.append((b - a) * 0.5 + Vector3.ONE * MARGINE)
	var primo := 0
	for i in pezzi.size():
		var quanti := int(z["elenchi"][i])
		_elenchi.append(quanti)
		_prima.append(primo)
		primo += quanti + 1


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		aggiorna(camera)


func aggiorna(camera: Camera3D) -> void:
	var occhio := camera.global_position
	if not _soglie.is_empty():
		_di_quello_nuovo(occhio)
		return
	var cella := _cella(occhio)
	var riga := zona(occhio) if accesa else -1
	if riga < 0:
		_intero(occhio)
	elif riga != _riga or cella != _ultima:
		_accendi(riga, cella)
	_riga = riga
	_ultima = cella
	if not _vicini.is_empty():
		_segui(camera, occhio)


## Il castello rifatto: la tabella, se c'è, dice solo quali pezzi non si vedono da nessun punto di questa cella; quanto sono fini lo dice la distanza.
func _di_quello_nuovo(occhio: Vector3) -> void:
	var riga := zona(occhio) if accesa else -1
	if riga != _riga:
		var quanti := _pezzi.size()
		var da := riga * (quanti + _quadri.size())
		for i in quanti:
			_pezzi[i].layers = 0 if riga >= 0 and _tabella[da + i] == NIENTE else 1
		for i in _quadri.size():
			_mostra(i, 0 if riga >= 0 and _tabella[da + quanti + i] == NIENTE else 1)
		_riga = riga
	if riga < 0:
		fuori_zona += 1
	for i in _pezzi.size():
		if _pezzi[i].layers == 1:
			var d := ((occhio - _centri[i]).abs() - _mezze[i]).max(Vector3.ZERO).length()
			_pezzi[i].lod_bias = scelta((_soglie.size() if rozzi else _soglie.bsearch(d, false)) - 1, maxf(d, 0.01))


func _cella(occhio: Vector3) -> Vector3i:
	return Vector3i((occhio / _passo).floor()) - _da


## La riga della tabella per chi guarda da qui, o −1.
func zona(occhio: Vector3) -> int:
	var c := _cella(occhio)
	if c.x < 0 or c.y < 0 or c.z < 0 or c.x >= _quante.x or c.y >= _quante.y or c.z >= _quante.z:
		return -1
	return _celle[c.x + _quante.x * (c.z + _quante.z * c.y)]


func _accendi(riga: int, cella: Vector3i) -> void:
	_vicini.clear()
	_loro.clear()
	var quanti := _pezzi.size()
	var da := riga * (quanti + _quadri.size())
	var mezzo := (Vector3(cella + _da) + Vector3.ONE * 0.5) * _passo
	var largo := _passo * 0.5 + Vector3.ONE * BORDO
	for i in quanti:
		var quale := _tabella[da + i]
		_pezzi[i].layers = 0 if quale == NIENTE else 1
		if quale == NIENTE or _elenchi[i] == 0:
			continue
		var s := _prima[i] + quale
		var fra := (_centri[s] - mezzo).abs()
		var vicino := (fra - _mezze[s] - largo).max(Vector3.ZERO).length()
		if vicino < ADDOSSO:
			_vicini.append(i)
			_loro.append(s)
			_pezzi[i].lod_bias = scelta(quale - 1, DAVANTI)
			continue
		var lontano := (fra - _mezze[s] + largo).max(Vector3.ZERO).length()
		_pezzi[i].custom_aabb = AABB(_centri[s] - _mezze[s], _mezze[s] * 2.0)
		_pezzi[i].lod_bias = scelta(quale - 1, sqrt(vicino * lontano))
	for i in _quadri.size():
		_mostra(i, 0 if _tabella[da + quanti + i] == NIENTE else 1)


func _mostra(i: int, strato: int) -> void:
	_quadri[i].layers = strato
	if _semplici[i] != null:
		_semplici[i].layers = strato


func _intero(occhio: Vector3) -> void:
	fuori_zona += 1
	_vicini.clear()
	for i in _pezzi.size():
		var s := _prima[i]
		if _riga != -1:
			_pezzi[i].layers = 1
			_pezzi[i].custom_aabb = AABB(_centri[s] - _mezze[s], _mezze[s] * 2.0)
		if _elenchi[i] == 0:
			continue
		var d := ((occhio - _centri[s]).abs() - _mezze[s]).max(Vector3.ZERO).length()
		if int(_falde[i]) == 1:
			_pezzi[i].layers = 0 if d < FINEZZE[0] else 1
		_pezzi[i].lod_bias = scelta(-1 if d < FINEZZE[0] else _elenchi[i] + (0 if d < FINEZZE[1] else 1), maxf(d, 0.01))
	if _riga != -1:
		for i in _quadri.size():
			_mostra(i, 1)


## I pezzi addosso: la scatola finta va dove si guarda, e chi non tocca l'inquadratura (i quattro lati e il piano vicino) si spegne.
func _segui(camera: Camera3D, occhio: Vector3) -> void:
	var finta := AABB(occhio - camera.global_basis.z.normalized() * DAVANTI, Vector3.ZERO).grow(0.5)
	var piani := camera.get_frustum()
	piani.remove_at(1)
	for v in _vicini.size():
		var c := _centri[_loro[v]]
		var m := _mezze[_loro[v]]
		var si := 1
		for p in piani:
			if p.normal.dot(c) - p.normal.abs().dot(m) > p.d:
				si = 0
				break
		var pezzo := _pezzi[_vicini[v]]
		if si == 1:
			pezzo.custom_aabb = finta
		if pezzo.layers != si:
			pezzo.layers = si
