class_name GuidaPalla
extends RefCounted

## **Dove andare nella PALLA** (tappa 20, C1): la palla da prendere, e con quella in mano la porta. Chi non sapeva le
## regole girava per tre partite senza capire che cosa fare (`critica/CRITICA.md`).
##
## **La freccia segue la strada, non la linea d'aria**: indica il punto più avanti della strada che si vede da dove si
## sta, sulla stessa rete di cammino degli avversari. Dritta verso una palla dietro a un muro manderebbe nel muro.

## Quanto più vicina dev'essere un'altra per cambiare idea: due palle quasi alla stessa distanza farebbero ballare la
## freccia. A sette, nei primi secondi, quando le palle rotolano e gli altri le prendono, cambiava ogni secondo e mezzo.
const FEDELTA := 14.0
## Chi va a prendere una palla che ha già segnato la conta tanti metri più lontana. Quella in mano a un altro si indica solo
## se di libere non ce n'è: chi corre non si raggiunge, e la freccia ci faceva girare in tondo per un minuto (pilota,
## 26/12/2026).
const GIA_SEGNATA := 40.0
const IN_MANO_A_UN_ALTRO := 500.0
const OGNI := 0.2
const PASSO := 1.5
const AVANTI := 12.0
## Quanto posto si lascia fra la spalla e gli spigoli. Chi mette il segnalino in mezzo allo schermo corre 85 centimetri più a
## sinistra della camera (`Giocatore.SPALLA_TERZA`): con dieci centimetri finiva contro lo spigolo.
const AGIO := 0.4
## Una strada lunga meno di così rispetto alla linea d'aria è dritta: si va addosso alla cosa.
const DRITTA := 1.15

## Che cosa si cerca: «palla», «porta», o niente.
var cosa := ""
var palla: Palla = null
var porta := -1
var colore := Color.WHITE
## Dove sta la meta (la palla, o il pavimento davanti alla porta), e il punto da seguire adesso.
var meta := Vector3.INF
var passo := Vector3.INF
## Lo stesso punto come si vede: ci scorre in due decimi di secondo invece di saltare di un metro e mezzo alla volta.
var mostrato := Vector3.INF
## Ci si arriva dritti, e si vede.
var dritto := false

var _fra := 0.0


func spegni() -> void:
	cosa = ""
	palla = null
	porta = -1
	meta = Vector3.INF
	passo = Vector3.INF
	mostrato = Vector3.INF
	dritto = false
	_fra = 0.0


func aggiorna(arena: Arena, delta: float) -> void:
	var tu := arena.giocatore()
	var palle := arena.palle()
	var segnate := arena.segnate_da(tu)
	var prima := [cosa, palla, porta]
	var in_mano := palle.prossima(tu, segnate)
	if in_mano != null:
		cosa = "porta"
		colore = in_mano.colore
		palla = null
		porta = _la_porta(palle, tu.global_position)
		meta = palle.davanti_alla_porta(porta, 0.4)
	else:
		porta = -1
		palla = _la_palla(palle, tu, segnate)
		cosa = "palla" if palla != null else ""
		if palla == null:
			spegni()
			return
		colore = palla.colore
		meta = palla.global_position if palla.portata_da == null else (palla.portata_da as Node3D).global_position
	_fra -= delta
	if _fra <= 0.0 or prima != [cosa, palla, porta]:
		_fra = OGNI
		passo = _lungo_la_strada(arena, tu)
	if dritto:
		passo = meta
	mostrato = passo if mostrato == Vector3.INF or prima != [cosa, palla, porta] else mostrato.lerp(passo, 1.0 - exp(-12.0 * delta))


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


func _lungo_la_strada(arena: Arena, tu: Node3D) -> Vector3:
	var mappa := arena.get_world_3d().navigation_map
	var da := tu.global_position
	dritto = false
	if NavigationServer3D.map_get_iteration_id(mappa) == 0:
		return meta
	var verso := meta if cosa == "palla" else arena.palle().davanti_alla_porta(porta, 3.0)
	var strada := NavigationServer3D.map_get_path(mappa, NavigationServer3D.map_get_closest_point(mappa, da),
			NavigationServer3D.map_get_closest_point(mappa, verso), true)
	if strada.size() < 2:
		return meta
	var lunga := 0.0
	for i in range(1, strada.size()):
		lunga += strada[i - 1].distance_to(strada[i])
	var spazio := arena.get_world_3d().direct_space_state
	var occhi := da + Vector3(0, 1.3, 0)
	if lunga <= maxf(da.distance_to(verso) * DRITTA, 3.0) and _si_vede(spazio, occhi, meta + Vector3(0, 0.8, 0)) \
			and _ci_si_passa(spazio, da, meta):
		dritto = true
		return meta
	# Il punto più lontano della strada che si vede da qui, entro `AVANTI` metri.
	var scelto := strada[1]
	var fatta := 0.0
	var prossimo := PASSO
	for i in range(1, strada.size()):
		var tratto := strada[i - 1].distance_to(strada[i])
		while prossimo <= fatta + tratto and prossimo <= AVANTI:
			var qui := strada[i - 1].lerp(strada[i], (prossimo - fatta) / tratto)
			# Non basta vederlo: da una terrazza si vede il campo oltre il parapetto, ma la strada fa il giro
			# dalla rampa. Il punto dev'essere raggiungibile quasi dritti.
			if prossimo > 3.0 and (prossimo > da.distance_to(qui) * 1.12 + 0.5 \
					or not _ci_si_passa(spazio, da, qui)):
				return scelto
			scelto = qui
			prossimo += PASSO
		fatta += tratto
	return scelto


## Ci passa un corpo, non uno sguardo: tre raggi all'altezza delle ginocchia, uno in mezzo e uno per spalla. Con uno solo la
## freccia rasentava gli spigoli, e chi la seguiva ci restava contro (pilota, 26/12/2026).
static func _ci_si_passa(spazio: PhysicsDirectSpaceState3D, da: Vector3, a: Vector3) -> bool:
	var verso := Vector3(a.x - da.x, 0, a.z - da.z)
	if verso.length_squared() < 0.04:
		return true
	var spalla := verso.normalized().cross(Vector3.UP) * (Giocatore.RAGGIO_CORPO + AGIO)
	for lato in [0.0, 1.0, -1.0]:
		var su: Vector3 = spalla * float(lato) + Vector3(0, 0.6, 0)
		if not _si_vede(spazio, da + su, a + su):
			return false
	return true


static func _si_vede(spazio: PhysicsDirectSpaceState3D, da: Vector3, a: Vector3) -> bool:
	return spazio.intersect_ray(PhysicsRayQueryParameters3D.create(da, a, Strati.SOLIDO)).is_empty()
