class_name GuidaPalla
extends RefCounted

## **Dove andare nella PALLA** (tappa 20, C1): la palla da prendere, e con quella in mano la porta. Chi non sapeva le
## regole girava per tre partite senza capire che cosa fare (`critica/CRITICA.md`).
##
## Qui si sceglie che cosa; da che parte si gira per arrivarci lo dice `Strada`, come in GARA.

## La porta: quanto più vicina dev'essere l'altra per cambiare idea.
const FEDELTA := 14.0
## **La palla scelta si tiene finché qualcuno non la prende**, o finché un'altra non è **molto** più comoda: tanti metri di
## strada in meno, quattro secondi di corsa. Girarsi, ritrovare la strada e ripartire ne costa due: a quattordici metri, com'era,
## si cambiava per niente, e in partita la freccia girava ogni due secondi (critico, 27/12/2026: fermi alla partenza, da tre a
## otto palle in dieci secondi).
const MOLTO_PIU_COMODA := 30.0
## Chi va a prendere una palla che ha già segnato la conta tanti metri più lontana.
const GIA_SEGNATA := 40.0
## E così quella a cui un altro arriva prima: indicarla vuol dire cambiare fra due secondi. Quella in mano a un altro non si
## indica mai: chi corre non si raggiunge, e la freccia ci faceva girare in tondo per un minuto (pilota, 26/12/2026).
const CI_ARRIVA_UN_ALTRO := 40.0
## Chi ha le mani vuote prende anche quelle che gli stanno a meno di tanto.
const ACCANTO := 12.0
## Dove non si arriva camminando (su un tetto, dietro a una rete) ci si va solo se non c'è altro.
const NON_CI_SI_ARRIVA := 80.0
## Presa quella che si indicava, la freccia ci pensa un attimo: le palle segnate tornano dai cannoni dopo un secondo e mezzo
## (`Palle.RITORNO`), e scegliendo subito si prendeva la più lontana. Se ce n'è una entro `BUONA` metri di strada, subito.
const CI_PENSA := 1.2
const BUONA := 30.0
## Una palla che va più forte di così corre ancora: lanciata, va in porta e non si indica.
const CORRE := 2.0
## Quanto è lunga la strada fino a ogni palla si misura una palla alla volta, ogni tanto: costa come `Strada.segui`.
const OGNI := 0.1
## Chi rientra dopo «FUORI!» è altrove: si sceglie da capo.
const ALTROVE := 6.0
## Che cosa si cerca: «palla», «porta», o niente.
var cosa := ""
var palla: Palla = null
var porta := -1
var colore := Color.WHITE
## Dove sta la meta: la palla, o il pavimento davanti alla porta.
var meta := Vector3.INF
var strada := Strada.new()
## Per ogni palla `[metri di strada, dov'era quando li si è misurati]`.
var _strade := {}
var _quale := 0
var _fra := 0.0
var _ci_pensa := 0.0
var _dov_ero := Vector3.ZERO


func spegni() -> void:
	cosa = ""
	palla = null
	porta = -1
	meta = Vector3.INF
	strada.spegni()


## Una partita nuova: le palle sono altrove.
func riparti() -> void:
	spegni()
	_strade.clear()
	_ci_pensa = 0.0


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
		if tu.global_position.distance_to(_dov_ero) > ALTROVE:
			riparti()
		_dov_ero = tu.global_position
		_fra -= delta
		var adesso := _fra <= 0.0
		if adesso:
			_fra = OGNI
			_misura_una_strada(arena, tu)
		# Si sceglie al VIA: prima le palle volano ancora dai cannoni, e gli altri stanno entrando.
		if arena.conto_alla_rovescia() > 0.0:
			spegni()
			return
		if adesso or palla == null or not _si_prende(palla):
			palla = _la_palla(arena, tu, segnate, delta)
		cosa = "palla" if palla != null else ""
		if palla == null:
			spegni()
			return
		colore = palla.colore
		meta = palla.global_position
	strada.segui(arena, tu.global_position, meta, delta, arrivo)


func _la_palla(arena: Arena, tu: Node3D, segnate: Array, delta: float) -> Palla:
	var tiene := palla != null and _si_prende(palla)
	if palla != null and not tiene:
		_ci_pensa = CI_PENSA
	_ci_pensa -= delta
	var altri := _dove_vanno_gli_altri(arena)
	var migliore: Palla = null
	var voto := INF
	for p in arena.palle().palle():
		# Per lasciare quella che si tiene la strada dell'altra si vuole misurata: a occhio, una sui tetti pare a due passi.
		if not _si_prende(p) or p == palla or (tiene and not _misurata(p)):
			continue
		var quanto := _strada_fino_a(p, tu, segnate)
		if quanto > float(altri.get(p, INF)):
			quanto += CI_ARRIVA_UN_ALTRO
		if quanto < voto:
			voto = quanto
			migliore = p
	if tiene:
		return migliore if voto < _strada_fino_a(palla, tu, segnate) - MOLTO_PIU_COMODA else palla
	return migliore if _ci_pensa <= 0.0 or voto < BUONA else null


## Libera, e non in volo verso una porta.
static func _si_prende(p: Palla) -> bool:
	return p.libera() and (p.lanciata_da == null or p.linear_velocity.length() < CORRE)


## A quanti metri sta il più vicino di quelli che prenderanno ogni palla: chi ha le mani vuote e ci sta andando, o le passa accanto.
static func _dove_vanno_gli_altri(arena: Arena) -> Dictionary:
	var fuori := {}
	for bot in arena.avversari():
		if not arena.palle().portate_da(bot).is_empty():
			continue
		var sua := arena.palla_da_prendere(bot)
		for p in arena.palle().palle():
			var metri := bot.global_position.distance_to(p.global_position)
			if p == sua or metri < ACCANTO:
				fuori[p] = minf(float(fuori.get(p, INF)), metri)
	return fuori


## Quanti metri costa andarla a prendere.
func _strada_fino_a(p: Palla, tu: Node3D, segnate: Array) -> float:
	var in_piu := GIA_SEGNATA if segnate.has(p.indice) else 0.0
	return in_piu + (float(_strade[p][0]) if _misurata(p) else tu.global_position.distance_to(p.global_position) * 1.3)


## Una palla che intanto è andata altrove si rimisura.
func _misurata(p: Palla) -> bool:
	return _strade.has(p) and (_strade[p][1] as Vector3).distance_to(p.global_position) < 4.0


func _misura_una_strada(arena: Arena, tu: Node3D) -> void:
	var tutte := arena.palle().palle()
	for giro in tutte.size():
		_quale = (_quale + 1) % tutte.size()
		var p := tutte[_quale]
		# Ferma: a mezz'aria, appena uscita dal cannone, pare che non ci si arrivi.
		if not _si_prende(p) or p.linear_velocity.length() > CORRE:
			continue
		var punti := Strada.da_a(arena, tu.global_position, p.global_position)
		if punti.size() < 2:
			return
		var metri := 0.0
		for i in range(1, punti.size()):
			metri += punti[i - 1].distance_to(punti[i])
		# Come si prende: passandoci sotto o sopra, non toccandola in mezzo (`Palle.RAGGIO_PRESA`).
		var li := p.global_position - punti[punti.size() - 1]
		if Vector2(li.x, li.z).length() > Palle.RAGGIO_PRESA or li.y > Palle.ALTEZZA_PRESA:
			metri += NON_CI_SI_ARRIVA
		_strade[p] = [metri, p.global_position]
		return


func _la_porta(palle: Palle, dove: Vector3) -> int:
	var migliore := 0
	var voto := INF
	for i in palle.porte().size():
		var quanto := dove.distance_to(palle.davanti_alla_porta(i, 0.0)) - (FEDELTA if i == porta else 0.0)
		if quanto < voto:
			voto = quanto
			migliore = i
	return migliore
