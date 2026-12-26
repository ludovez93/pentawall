class_name Vista
extends Node

## **Si disegna solo quello che si vede da dove sei** (tappa 17, blocco B, 25/12/2026).
##
## Il motore scarta da solo quello che sta fuori dall'inquadratura, non quello che sta dietro un
## muro: il pezzo che lo farebbe è spento nei modelli per il web. Qui lo dice una tabella cotta
## sul PC (`tools/cuoci_vista.gd`): lo spazio è diviso in celle, e per ognuna c'è l'elenco dei
## **gruppi** che da lì si vedono (`Posti`: un gruppo per posto, uno per ogni cosa da prendere).
## A ogni fotogramma si guarda in che cella sta la **camera** — non il corpo: in terza persona
## sta dietro e sopra, e da lì si scavalca con lo sguardo un muro che da terra copre tutto.
##
## **Nel dubbio si disegna**: una cella non cotta, una camera fuori dalle celle, un gruppo che
## la tabella non conosce, una tabella cotta su un'altra pianta, una mappa senza tabella.
##
## **È solo la vista.** Si toccano gli strati di disegno (`layers`) dei pezzi, mai `visible`, che
## è di chi li possiede (una sfera presa, un disco spento, il riscaldamento dell'ingresso), e mai
## i solidi. Corpi, nomi, sagome del radar, dardi e segnalini non hanno un gruppo: ci sono
## sempre, anche quando devono vedersi attraverso i muri.

## Una cella che nessuno ha cotto.
const VUOTA := 65535

var _pezzi: Array[Array] = []
var _insiemi: Array[int] = []
## Una mappa a isolati ha un insieme diverso quasi per ogni cella, e scritti uno per uno pesavano settecento KB: allora la tabella
## è a piani, un bit per cella per ogni gruppo (il primo piano dice quali celle sono cotte). Si legge solo cambiando cella.
var _piani := PackedByteArray()
var _piano := 0
var _ultima := -1
var _qui := 0
var _celle := PackedByteArray()
var _da := Vector3.ZERO
var _passo := Vector3.ONE
var _quante := Vector3i.ZERO
var _tutti := 0
var _accesi := 0


## Mette la vista nell'arena, se la mappa ha una tabella e la tabella è la sua.
static func accendi(arena: Node, percorso: String, pianta: String) -> void:
	if not FileAccess.file_exists(percorso):
		return
	var letta: Variant = JSON.parse_string(FileAccess.get_file_as_string(percorso))
	if not (letta is Dictionary) or String(letta.get("impronta", "")) != FileAccess.get_sha256(pianta):
		push_warning("la tabella di vista non è di questa pianta: si disegna tutto. Rilancia tools/cuoci_vista.gd")
		return
	# Una maschera regge sessantadue gruppi: una mappa a isolati ne ha duecento, e la sua tabella è a parti, una `Vista` l'una.
	for parte: Dictionary in letta.get("parti", [letta]):
		var vista := Vista.new()
		vista.name = "vista"
		vista._leggi(arena, parte)
		arena.add_child(vista, true)


## Tutte le parti della vista di un'arena: quasi sempre una.
static func di(arena: Node) -> Array[Vista]:
	var fuori: Array[Vista] = []
	fuori.assign(arena.get_children().filter(func(n: Node) -> bool: return n is Vista))
	return fuori


func _ready() -> void:
	# Per ultima: la camera ha già finito di muoversi, anche nel fotogramma in cui si ricompare
	# dall'altra parte della mappa.
	process_priority = 900000


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		# Una camera entrata in una casa guarda da dove il muro finisce.
		aggiorna(camera.global_position - camera.global_basis.z * Arena.camera_dentro)


## Accende quello che si vede da qui e spegne il resto: si tocca solo quello che cambia.
func aggiorna(occhio: Vector3) -> void:
	mostra(da_qui(occhio))


func mostra(voluti: int) -> void:
	var cambiano := voluti ^ _accesi
	if cambiano == 0:
		return
	_accesi = voluti
	for g in _pezzi.size():
		if cambiano & (1 << g) == 0:
			continue
		var strati := 1 if voluti & (1 << g) != 0 else 0
		for pezzo: VisualInstance3D in _pezzi[g]:
			if is_instance_valid(pezzo):
				pezzo.layers = strati


## I gruppi che si vedono da un punto, un bit ciascuno.
func da_qui(occhio: Vector3) -> int:
	var c := Vector3i(((occhio - _da) / _passo).floor())
	if c.x < 0 or c.y < 0 or c.z < 0 or c.x >= _quante.x or c.y >= _quante.y or c.z >= _quante.z:
		return _tutti
	var cella := c.x + _quante.x * (c.z + _quante.z * c.y)
	if not _piani.is_empty():
		if cella != _ultima:
			_ultima = cella
			_qui = _dai_piani(cella)
		return _qui
	var quale := _celle.decode_u16(2 * cella)
	return _tutti if quale == VUOTA else _insiemi[quale]


func _dai_piani(cella: int) -> int:
	var byte := cella >> 3
	var bit := 1 << (cella & 7)
	if _piani[byte] & bit == 0:
		return _tutti
	var fuori := 0
	for g in _pezzi.size():
		if _piani[_piano * (g + 1) + byte] & bit != 0:
			fuori |= 1 << g
	return fuori


func tutti() -> int:
	return _tutti


func _leggi(arena: Node, tabella: Dictionary) -> void:
	_da = _tre(tabella["da"])
	_passo = _tre(tabella["passo"])
	_quante = Vector3i(_tre(tabella["quante"]))
	if tabella.has("piani"):
		_piani = Marshalls.base64_to_raw(tabella["piani"]).decompress(int(tabella["larghe"]), FileAccess.COMPRESSION_ZSTD)
		_piano = _piani.size() / ((tabella["gruppi"] as Array).size() + 1)
	# Strette (26/12/2026): le celle di una mappa grande erano 130 mila lettere nel pacchetto, e ne restano quindicimila.
	_celle = Marshalls.base64_to_raw(tabella.get("celle", ""))
	if tabella.has("celle") and tabella.has("larghe"):
		_celle = _celle.decompress(int(tabella["larghe"]), FileAccess.COMPRESSION_DEFLATE)
	var gruppi: Array = tabella["gruppi"]
	_tutti = (1 << gruppi.size()) - 1
	_accesi = _tutti
	for insieme: String in tabella.get("insiemi", []):
		_insiemi.append(insieme.hex_to_int())
	for g in gruppi.size():
		_pezzi.append([])
	for nodo in arena.find_children("*", "", true, false):
		var g := gruppi.find(String(nodo.get_meta(Posti.GRUPPO, "")))
		if g < 0:
			continue
		if nodo is VisualInstance3D:
			_pezzi[g].append(nodo)
		_pezzi[g].append_array(nodo.find_children("*", "VisualInstance3D", true, false))


static func _tre(v: Array) -> Vector3:
	return Vector3(float(v[0]), float(v[1]), float(v[2]))
