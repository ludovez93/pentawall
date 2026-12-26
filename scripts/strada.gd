class_name Strada
extends RefCounted

## **Dove si passa davvero** (tappa 20, passo D): le domande alla rete di cammino cotta e ai solidi, le stesse per la freccia
## e per il verso di chi compare. Valgono su qualunque mappa che ha la sua rete: qui non c'è nessun nome.

## Quanto posto si lascia fra la spalla e gli spigoli. Chi mette il segnalino in mezzo allo schermo corre 85 centimetri più a
## sinistra della camera (`Giocatore.SPALLA_TERZA`): con dieci centimetri finiva contro lo spigolo.
const AGIO := 0.4


## Il verso, in gradi come `Giocatore.punta`, da un punto a un altro.
static func giro_verso(da: Vector3, a: Vector3) -> float:
	return rad_to_deg(atan2(da.x - a.x, da.z - a.z))


## La rete è pronta: appena l'arena arriva sullo schermo per un passo o due non lo è.
static func c_e(arena: Node3D) -> bool:
	return NavigationServer3D.map_get_iteration_id(arena.get_world_3d().navigation_map) != 0


## I punti della strada da qui a là, o niente.
static func da_a(arena: Node3D, da: Vector3, a: Vector3) -> PackedVector3Array:
	if not c_e(arena):
		return PackedVector3Array()
	var mappa := arena.get_world_3d().navigation_map
	return NavigationServer3D.map_get_path(mappa, NavigationServer3D.map_get_closest_point(mappa, da),
			NavigationServer3D.map_get_closest_point(mappa, a), true)


## Ci passa un corpo, non uno sguardo: tre raggi all'altezza delle ginocchia, uno in mezzo e uno per spalla. Con uno solo la
## freccia rasentava gli spigoli, e chi la seguiva ci restava contro (pilota, 26/12/2026).
static func ci_si_passa(spazio: PhysicsDirectSpaceState3D, da: Vector3, a: Vector3) -> bool:
	var verso := Vector3(a.x - da.x, 0, a.z - da.z)
	if verso.length_squared() < 0.04:
		return true
	var spalla := verso.normalized().cross(Vector3.UP) * (Giocatore.RAGGIO_CORPO + AGIO)
	for lato in [0.0, 1.0, -1.0]:
		var su: Vector3 = spalla * float(lato) + Vector3(0, 0.6, 0)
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
		var su := verso.cross(Vector3.UP) * Giocatore.RAGGIO_CORPO * float(lato) + Vector3(0, 0.6, 0)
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
