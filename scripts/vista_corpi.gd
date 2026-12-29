class_name VistaCorpi
extends Node

## **Chi sta dietro un muro non si disegna** (tappa 24, 29/12/2026). Il motore disegna un corpo ogni volta che sta
## nell'inquadratura, anche dietro tre stanze: in una mappa di stanze, in dieci, è quasi sempre fatica buttata. Qui lo dice una
## tabella cotta sul PC (`<mappa>_corpi.json`, la scrive `corpi_vista.py`): lo spazio è a celle, e per ognuna in cui può stare la camera c'è da
## quali celle un corpo si vede. Un'occhiata a un bit per avversario, a ogni fotogramma, e niente raggi.
##
## **La larghezza di sicurezza sta nella tabella**: un corpo conta com'è largo e alto quando salta, col nome sopra la testa e
## l'ombra per terra, e la sua cella si vede se si vede lei **o una accanto**: chi gira uno spigolo è acceso un paio di metri
## prima di sbucare. Mai uno che compare in ritardo.
##
## **Nel dubbio si disegna**: camera o corpo fuori dalle celle, tabella di un'altra pianta, mappa senza tabella. E chi il RADAR deve
## mostrare attraverso i muri si disegna sempre. Si tocca solo `visible` dell'avversario, che non è di nessun altro: la
## fisica, la mira e i punti non se ne accorgono.

const FUORI := 65535

## La prova: spento, si disegnano tutti come nelle altre mappe (`corpi=tutti` sulla riga di comando di un attrezzo).
static var acceso := true

var _arena: Arena
var _da := Vector3.ZERO
var _passo := Vector3.ONE
var _quante := Vector3i.ZERO
var _occhi := PackedByteArray()
var _corpi := PackedByteArray()
var _bit := PackedByteArray()
var _riga := 0


static func accendi(arena: Arena, percorso: String, pianta: String) -> void:
	if not acceso or "corpi=tutti" in OS.get_cmdline_user_args() or not FileAccess.file_exists(percorso):
		return
	var letta: Variant = JSON.parse_string(FileAccess.get_file_as_string(percorso))
	if not (letta is Dictionary) or String(letta.get("impronta", "")) != FileAccess.get_sha256(pianta):
		push_warning("la tabella dei corpi non è di questa pianta: si disegnano tutti. Rilancia corpi_vista.py")
		return
	var vista := VistaCorpi.new()
	vista.name = "vista_corpi"
	vista._arena = arena
	vista._da = Vista._tre(letta["da"])
	vista._passo = Vista._tre(letta["passo"])
	vista._quante = Vector3i(Vista._tre(letta["quante"]))
	vista._occhi = _apri(letta["occhi"], int(letta["celle"]) * 2)
	vista._corpi = _apri(letta["corpi"], int(letta["celle"]) * 2)
	vista._riga = int(letta["riga"])
	vista._bit = _apri(letta["bit"], int(letta["righe"]) * vista._riga)
	arena.add_child(vista)


static func _apri(testo: String, larghe: int) -> PackedByteArray:
	return Marshalls.base64_to_raw(testo).decompress(larghe, FileAccess.COMPRESSION_DEFLATE)


func _ready() -> void:
	# Dopo la camera e dopo i corpi, come `Vista`: si guarda dove sono in questo fotogramma.
	process_priority = 900001


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var occhio := _numero(_occhi, camera.global_position)
	for bot: Avversario in _arena.avversari():
		bot.visible = occhio == FUORI or bot.corpo().radar_acceso() or da_vedere(occhio, bot.global_position)


## Un corpo coi piedi lì si può vedere da quell'occhio.
func da_vedere(occhio: int, piedi: Vector3) -> bool:
	var corpo := _numero(_corpi, piedi)
	return corpo == FUORI or _bit[occhio * _riga + (corpo >> 3)] & (1 << (corpo & 7)) != 0


func occhio_di(dove: Vector3) -> int:
	return _numero(_occhi, dove)


func _numero(quali: PackedByteArray, dove: Vector3) -> int:
	var c := Vector3i(((dove - _da) / _passo).floor())
	if c.x < 0 or c.y < 0 or c.z < 0 or c.x >= _quante.x or c.y >= _quante.y or c.z >= _quante.z:
		return FUORI
	return quali.decode_u16(2 * (c.x + _quante.x * (c.z + _quante.z * c.y)))
