class_name Strada
extends RefCounted

## **Dove si passa davvero** (tappa 20, passo D): le domande alla rete di cammino cotta e ai solidi, le stesse per la freccia
## e per il verso di chi compare. Valgono su qualunque mappa che ha la sua rete: qui non c'è nessun nome.
##
## Un oggetto `Strada` è una freccia: `segui(arena, da, meta, delta)` a ogni fotogramma, e in `giro` c'è **il verso della
## prossima svolta**, non della meta. Fino al passo D in GARA la freccia era in linea d'aria e portava contro i muri: il
## critico ci è finito in tutte e tre le gare. `dritto` vuol dire che alla meta ci si arriva senza girare, e si vede.

## Quanto posto si lascia fra la spalla e gli spigoli. Chi mette il segnalino in mezzo allo schermo corre 85 centimetri più a
## sinistra della camera (`Giocatore.SPALLA_TERZA`): con dieci centimetri finiva contro lo spigolo.
const AGIO := 0.4
const STRETTO := -0.12
## Quanto vicino vuol dire «ci sto già contro»: il corpo, e una spanna.
const CONTRO := 0.65
## A che altezza si guarda se ci si passa: appena sopra il gradino che si sale da soli. A sessanta centimetri un muretto da
## cinquantacinque, nel PAESE, pareva niente, e fermava.
const GINOCCHIA := Gradino.ALTEZZA + 0.04
## Ogni quanto si ricalcola la strada, e ogni quanti metri si prova un punto, fino a che distanza.
const OGNI := 0.2
const PASSO := 1.5
const AVANTI := 12.0
## **La svolta cambia solo quando ci si è vicini**, o non ci si arriva più: se no la freccia balla.
const VICINO := 2.5
const FUORI_STRADA := 2.0
const ARRIVATO := 0.8
## Una strada lunga meno di così rispetto alla linea d'aria è dritta: si va addosso alla cosa.
const DRITTA := 1.15
## Quanto in fretta gira la freccia (1/s): un quarto di giro in tre decimi di secondo.
const GIRA := 9.0
## Una meta che salta di tanto in un fotogramma è un'altra meta.
const SALTO := 3.0

var svolta := Vector3.INF
## Si sta girando intorno a una cosa che la rete non conosce (`_intorno`): fin lì ci si arriva davvero, e non si cambia idea.
var intorno := false
var dritto := false
## In gradi come `Giocatore.punta`; `NAN` finché non si segue niente.
var giro := NAN
var _meta := Vector3.INF
var _fra := 0.0
var _storto := 0


func spegni() -> void:
	svolta = Vector3.INF
	intorno = false
	dritto = false
	giro = NAN
	_meta = Vector3.INF
	_fra = 0.0


## `arrivo` è il punto della rete a cui si va, se non è la meta stessa (il pavimento davanti a una porta).
func segui(arena: Node3D, da: Vector3, meta: Vector3, delta: float, arrivo := Vector3.INF) -> void:
	var nuova := _meta == Vector3.INF or _meta.distance_to(meta) > SALTO
	_meta = meta
	_fra -= delta
	var vicino := svolta != Vector3.INF and not dritto \
			and Vector2(da.x - svolta.x, da.z - svolta.z).length() < (ARRIVATO if intorno else VICINO)
	# Fra due svolte strette ci si è sempre vicini: anche lì al massimo dieci volte al secondo.
	if nuova or _fra <= 0.0 or (vicino and _fra <= OGNI * 0.5):
		_fra = OGNI
		_ricalcola(arena, da, meta, arrivo if arrivo != Vector3.INF else meta, nuova or vicino)
	if not dritto and svolta == Vector3.INF:
		# Senza la strada non si inventa niente: resta la freccia che dice dov'è la meta.
		giro = NAN
		return
	var verso := giro_verso(da, meta if dritto else svolta)
	giro = verso if is_nan(giro) else rad_to_deg(lerp_angle(deg_to_rad(giro), deg_to_rad(verso), 1.0 - exp(-GIRA * delta)))


func _ricalcola(arena: Node3D, da: Vector3, meta: Vector3, arrivo: Vector3, cambia: bool) -> void:
	var strada := da_a(arena, da, arrivo)
	if strada.size() < 2:
		svolta = Vector3.INF
		dritto = false
		return
	var lunga := 0.0
	for i in range(1, strada.size()):
		lunga += strada[i - 1].distance_to(strada[i])
	var spazio := arena.get_world_3d().direct_space_state
	if lunga <= maxf(da.distance_to(arrivo) * DRITTA, 3.0) and ci_si_passa(spazio, da, meta) \
			and si_vede(spazio, da + Vector3(0, 1.3, 0), meta + Vector3(0, 0.8, 0)):
		dritto = true
		intorno = false
		_storto = 0
		return
	# Uno spigolo che passa in mezzo per un attimo non basta a dire che non è più dritta.
	if dritto and not cambia and _storto < 2:
		_storto += 1
		return
	if not dritto and not cambia and (intorno or _da_quella_strada(strada, svolta)) \
			and ci_si_passa(spazio, da, svolta, STRETTO if intorno else AGIO):
		return
	dritto = false
	intorno = false
	svolta = _la_piu_avanti(spazio, da, strada)
	if not ci_si_passa(spazio, da, svolta) and (_sbarrata(arena, strada) or _contro(spazio, da, svolta)):
		var giro_largo := _intorno(arena, da, strada, arrivo)
		if giro_largo != Vector3.INF:
			svolta = giro_largo
			intorno = true


## Sulla strada della rete, nei primi metri, c'è una cosa che la rete non conosce: la sua linea di mezzo ci passa attraverso.
## Uno spigolo stretto non basta: lì la rete ha ragione, e girarci intorno farebbe andare avanti e indietro.
static func _sbarrata(arena: Node3D, strada: PackedVector3Array) -> bool:
	var spazio := arena.get_world_3d().direct_space_state
	var mappa := arena.get_world_3d().navigation_map
	var prima := strada[0]
	for i in range(1, 8):
		var qui := NavigationServer3D.map_get_closest_point(mappa, a_metri(strada, 0.7 * i))
		if not si_vede(spazio, prima + Vector3(0, 0.6, 0), qui + Vector3(0, 0.6, 0)):
			return true
		prima = qui
	return false


## Si sta già contro una cosa, di faccia: il palo della porta, largo venti centimetri, stava accanto alla linea di mezzo della
## rete e non in mezzo, e la freccia mandava dritto lì. Di faccia un corpo non striscia, e chi la seguiva restava fermo tre secondi
## (tappa 24, 29/12/2026; `tools/prova_freccia.gd`, la porta dopo un gol).
static func _contro(spazio: PhysicsDirectSpaceState3D, da: Vector3, a: Vector3) -> bool:
	var verso := Vector3(a.x - da.x, 0, a.z - da.z).normalized()
	var spalla := verso.cross(Vector3.UP)
	for lato: float in [0.0, 0.1, -0.1, 0.2, -0.2]:
		var qui := da + spalla * lato + Vector3(0, GINOCCHIA, 0)
		var urto := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(qui, qui + verso * CONTRO, Strati.SOLIDO))
		if not urto.is_empty() and (urto["normal"] as Vector3).dot(verso) < -0.9:
			return true
	return false


## **La rete non conosce tutto**: le porte ci sono solo nella PALLA, e lei passa attraverso ai loro fianchi. Quando subito
## davanti non si passa, si cerca un punto qui intorno da cui la strada riprende: raggiungibile dritti, e da cui si raggiunge
## dritti un pezzo di strada più avanti, o dove la strada che ne parte comincia libera. Vince il giro più corto.
static func _intorno(arena: Node3D, da: Vector3, strada: PackedVector3Array, arrivo: Vector3) -> Vector3:
	var spazio := arena.get_world_3d().direct_space_state
	var mappa := arena.get_world_3d().navigation_map
	var piu_avanti: Array[Vector3] = []
	for metri: float in [3.0, 4.5, 6.0, 8.0]:
		piu_avanti.append(a_metri(strada, metri))
	var migliore := Vector3.INF
	var corto := INF
	# Prima i punti a cui si arriva col corpo intero: di traverso accanto al palo della porta una linea stretta passava, e le spalle no.
	for agio: float in [0.02, STRETTO]:
		for raggio: float in [2.2, 3.6]:
			for k in 16:
				var qui := da + Vector3.FORWARD.rotated(Vector3.UP, TAU * float(k) / 16.0) * raggio
				var sulla_rete := NavigationServer3D.map_get_closest_point(mappa, qui)
				if Vector2(sulla_rete.x - qui.x, sulla_rete.z - qui.z).length() > 0.4 or absf(sulla_rete.y - da.y) > 1.2 \
						or not ci_si_passa(spazio, da, sulla_rete, agio):
					continue
				for i in piu_avanti.size():
					var tutto := raggio + sulla_rete.distance_to(piu_avanti[i]) - 1.5 * float(i)
					if tutto < corto and ci_si_passa(spazio, sulla_rete, piu_avanti[i]):
						corto = tutto
						migliore = sulla_rete
			if migliore != Vector3.INF:
				return migliore
	# Nessuno vede la strada di prima: allora il punto da cui ne parte una libera, il più vicino alla meta.
	for k in 16:
		var qui := NavigationServer3D.map_get_closest_point(mappa, da + Vector3.FORWARD.rotated(Vector3.UP, TAU * float(k) / 16.0) * 3.0)
		if not ci_si_passa(spazio, da, qui, STRETTO) or qui.distance_to(da) < 2.0:
			continue
		var sua := da_a(arena, qui, arrivo)
		if sua.size() > 1 and ci_si_passa(spazio, qui, a_metri(sua, 2.5)) and qui.distance_to(arrivo) < corto:
			corto = qui.distance_to(arrivo)
			migliore = qui
	return migliore


static func _da_quella_strada(strada: PackedVector3Array, punto: Vector3) -> bool:
	for i in range(1, strada.size()):
		if Geometry3D.get_closest_point_to_segment(punto, strada[i - 1], strada[i]).distance_to(punto) < FUORI_STRADA:
			return true
	return false


## Il punto più lontano della strada a cui si arriva andando dritti, entro `AVANTI` metri.
static func _la_piu_avanti(spazio: PhysicsDirectSpaceState3D, da: Vector3, strada: PackedVector3Array) -> Vector3:
	var scelto := a_metri(strada, PASSO)
	if not ci_si_passa(spazio, da, scelto):
		# La strada gira subito: si va al suo primo angolo, senza tagliarlo.
		for punto in strada:
			if punto.distance_to(da) > 0.8:
				return punto if punto.distance_to(da) < PASSO else scelto
	var fatta := 0.0
	var prossimo := PASSO * 2.0
	for i in range(1, strada.size()):
		var tratto := strada[i - 1].distance_to(strada[i])
		while prossimo <= fatta + tratto and prossimo <= AVANTI:
			var qui := strada[i - 1].lerp(strada[i], (prossimo - fatta) / tratto)
			# Non basta vederlo: da una terrazza si vede il campo oltre il parapetto, ma la strada fa il giro
			# dalla rampa. Il punto dev'essere raggiungibile quasi dritti.
			if (prossimo > 3.0 and prossimo > da.distance_to(qui) * 1.12 + 0.5) or not ci_si_passa(spazio, da, qui):
				return scelto
			scelto = qui
			prossimo += PASSO
		fatta += tratto
	return scelto


## Il punto di una strada a tanti metri dal suo inizio, o la fine se è più corta.
static func a_metri(strada: PackedVector3Array, metri: float) -> Vector3:
	for i in range(1, strada.size()):
		var tratto := strada[i - 1].distance_to(strada[i])
		if tratto >= metri and tratto > 0.0:
			return strada[i - 1].lerp(strada[i], metri / tratto)
		metri -= tratto
	return strada[strada.size() - 1]


## Il verso della prima svolta andando da qui a là: chi riparte in gara guarda già da quella parte.
static func primo_giro(arena: Node3D, da: Vector3, a: Vector3) -> float:
	var una := Strada.new()
	una.segui(arena, da, a, 0.0)
	return giro_verso(da, a) if is_nan(una.giro) else una.giro


## Il verso, in gradi come `Giocatore.punta`, da un punto a un altro.
static func giro_verso(da: Vector3, a: Vector3) -> float:
	return rad_to_deg(atan2(da.x - a.x, da.z - a.z))


## La rete è pronta: appena l'arena arriva sullo schermo per un passo o due non lo è. Non basta che la mappa ci sia: nasce
## vuota, e la regione le arriva dopo.
static func c_e(arena: Node3D) -> bool:
	var mappa := arena.get_world_3d().navigation_map
	return NavigationServer3D.map_get_iteration_id(mappa) != 0 \
			and NavigationServer3D.map_get_closest_point_owner(mappa, Vector3.ZERO).is_valid()


## I punti della strada da qui a là, o niente.
static func da_a(arena: Node3D, da: Vector3, a: Vector3) -> PackedVector3Array:
	if not c_e(arena):
		return PackedVector3Array()
	var mappa := arena.get_world_3d().navigation_map
	return NavigationServer3D.map_get_path(mappa, NavigationServer3D.map_get_closest_point(mappa, da),
			NavigationServer3D.map_get_closest_point(mappa, a), true)


## Ci passa un corpo, non uno sguardo: raggi all'altezza delle ginocchia, in mezzo e fino a oltre le spalle. Con uno solo la
## freccia rasentava gli spigoli, e chi la seguiva ci restava contro; con tre il palo della porta, largo venti centimetri,
## ci stava in mezzo (pilota, 26/12/2026). E tre all'altezza della testa: sotto una rampa che scende, coi piedi si passa e
## col casco no.
##
## `agio` è lo spazio che si vuole oltre alle spalle. Chi è già contro un muro non ne ha: per venirne via si chiede di meno.
static func ci_si_passa(spazio: PhysicsDirectSpaceState3D, da: Vector3, a: Vector3, agio := AGIO) -> bool:
	var verso := Vector3(a.x - da.x, 0, a.z - da.z)
	if verso.length_squared() < 0.04:
		return true
	var spalla := verso.normalized().cross(Vector3.UP) * (Giocatore.RAGGIO_CORPO + agio)
	for lato: float in [0.0, 1.0, -1.0, 0.5, -0.5]:
		for alto: float in [GINOCCHIA, Giocatore.ALTEZZA_CORPO]:
			if alto > 1.0 and absf(lato) == 0.5:
				continue
			var su: Vector3 = spalla * float(lato) + Vector3(0, alto, 0)
			if not si_vede(spazio, da + su, a + su):
				return false
	return true


## Quanti metri **paiono** liberi dritto davanti, detto alla svelta: fin dove non c'è niente all'altezza delle ginocchia, o fin
## dove c'è la rete di cammino sotto ai piedi (così valgono anche le rampe). Per saperlo davvero c'è `quanto_si_corre`, che
## costa trenta volte tanto: questa serve a scegliere da dove cominciare.
static func pare_libero(arena: Node3D, da: Vector3, verso: Vector3, metri: float) -> float:
	var spazio := arena.get_world_3d().direct_space_state
	var alle_ginocchia := metri
	for lato in [0.0, 1.0, -1.0]:
		var su := verso.cross(Vector3.UP) * Giocatore.RAGGIO_CORPO * float(lato) + Vector3(0, GINOCCHIA, 0)
		var urto := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(da + su, da + su + verso * metri, Strati.SOLIDO))
		if not urto.is_empty():
			alle_ginocchia = minf(alle_ginocchia, (da + su).distance_to(urto["position"]))
	if alle_ginocchia >= metri or not c_e(arena):
		return alle_ginocchia
	var mappa := arena.get_world_3d().navigation_map
	var quota := da.y
	for passo in range(1, int(metri) + 1):
		var qui := Vector3(da.x, quota, da.z) + verso * float(passo)
		var sulla_rete := NavigationServer3D.map_get_closest_point(mappa, qui)
		if absf(sulla_rete.y - quota) > 0.9 or Vector2(sulla_rete.x - qui.x, sulla_rete.z - qui.z).length() > 0.3:
			return maxf(alle_ginocchia, float(passo - 1))
		quota = sulla_rete.y
	return metri


static func si_vede(spazio: PhysicsDirectSpaceState3D, da: Vector3, a: Vector3) -> bool:
	return spazio.intersect_ray(PhysicsRayQueryParameters3D.create(da, a, Strati.SOLIDO)).is_empty()


## **Quanti metri si fanno correndo dritto da qui**, fino a `metri`: la corsa provata a vuoto col corpo vero, a passi di
## trenta centimetri. I gradini si salgono (`Gradino`), le rampe pure, contro i muri si striscia, oltre un orlo si cade.
static func quanto_si_corre(corpo: CharacterBody3D, da: Vector3, verso: Vector3, metri: float) -> float:
	const PASSO := 0.3
	var qui := Transform3D(Basis.IDENTITY, da)
	var urto := KinematicCollision3D.new()
	var pavimento := cos(corpo.floor_max_angle)
	for passo in int(ceilf(metri / PASSO)) + 10:
		if corpo.test_move(qui, Vector3.DOWN * 0.6, urto):
			qui.origin += urto.get_travel()
		else:
			qui.origin += Vector3.DOWN * 0.6
		var prima := qui.origin
		var spinta := verso * PASSO
		qui.origin.y += Gradino.quanto_sale(corpo, qui, spinta)
		# Contro qualcosa si striscia, come fa il corpo: due volte bastano per un angolo.
		for volta in 2:
			if not corpo.test_move(qui, spinta, urto):
				qui.origin += spinta
				break
			qui.origin += urto.get_travel()
			spinta = urto.get_remainder().slide(urto.get_normal())
			if urto.get_normal().y < pavimento:
				spinta.y = 0.0
		var fatti := Vector2(qui.origin.x - da.x, qui.origin.z - da.z).length()
		# Chi striscia contro un muro va piano: sotto la metà dei passi fatti è già contro qualcosa, e non serve finire.
		if fatti >= metri or Vector2(qui.origin.x - prima.x, qui.origin.z - prima.z).length() < PASSO * 0.2 \
				or (passo > 4 and fatti < float(passo) * PASSO * 0.6):
			return fatti
	return Vector2(qui.origin.x - da.x, qui.origin.z - da.z).length()
