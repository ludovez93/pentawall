class_name GuidaPalla
extends RefCounted

## **Dove andare nella PALLA** (tappa 20, C1): la palla da prendere, e con quella in mano la porta. Chi non sapeva le
## regole girava per tre partite senza capire che cosa fare (`critica/CRITICA.md`).
##
## Qui si sceglie che cosa; da che parte si gira per arrivarci lo dice `Strada`, come in GARA.

## Quanto più vicina dev'essere un'altra per cambiare idea: due palle quasi alla stessa distanza farebbero ballare la
## freccia. A sette, nei primi secondi, quando le palle rotolano e gli altri le prendono, cambiava ogni secondo e mezzo.
const FEDELTA := 14.0
## Chi va a prendere una palla che ha già segnato la conta tanti metri più lontana. Quella in mano a un altro si indica solo
## se di libere non ce n'è: chi corre non si raggiunge, e la freccia ci faceva girare in tondo per un minuto (pilota,
## 26/12/2026).
const GIA_SEGNATA := 40.0
const IN_MANO_A_UN_ALTRO := 500.0
## Che cosa si cerca: «palla», «porta», o niente.
var cosa := ""
var palla: Palla = null
var porta := -1
var colore := Color.WHITE
## Dove sta la meta: la palla, o il pavimento davanti alla porta.
var meta := Vector3.INF
var strada := Strada.new()


func spegni() -> void:
	cosa = ""
	palla = null
	porta = -1
	meta = Vector3.INF
	strada.spegni()


func aggiorna(arena: Arena, delta: float) -> void:
	var tu := arena.giocatore()
	var palle := arena.palle()
	var segnate := arena.segnate_da(tu)
	var in_mano := palle.prossima(tu, segnate)
	var arrivo := Vector3.INF
	if in_mano != null:
		cosa = "porta"
		colore = in_mano.colore
		palla = null
		porta = _la_porta(palle, tu.global_position)
		meta = palle.davanti_alla_porta(porta, 0.4)
		arrivo = palle.davanti_alla_porta(porta, 3.0)
	else:
		porta = -1
		palla = _la_palla(palle, tu, segnate)
		cosa = "palla" if palla != null else ""
		if palla == null:
			spegni()
			return
		colore = palla.colore
		meta = palla.global_position if palla.portata_da == null else (palla.portata_da as Node3D).global_position
	strada.segui(arena, tu.global_position, meta, delta, arrivo)


func _la_palla(palle: Palle, tu: Node3D, segnate: Array) -> Palla:
	var migliore: Palla = null
	var voto := INF
	for p in palle.palle():
		if not p.in_campo() or p.portata_da == tu:
			continue
		var quanto := tu.global_position.distance_to(p.global_position)
		if segnate.has(p.indice):
			quanto += GIA_SEGNATA
		if p.portata_da != null:
			quanto += IN_MANO_A_UN_ALTRO
		elif p == palla:
			quanto -= FEDELTA
		if quanto < voto:
			voto = quanto
			migliore = p
	return migliore


func _la_porta(palle: Palle, dove: Vector3) -> int:
	var migliore := 0
	var voto := INF
	for i in palle.porte().size():
		var quanto := dove.distance_to(palle.davanti_alla_porta(i, 0.0)) - (FEDELTA if i == porta else 0.0)
		if quanto < voto:
			voto = quanto
			migliore = i
	return migliore
