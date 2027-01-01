extends RefCounted

## **Di quanto salta la camera da dietro fra un fotogramma e l'altro** (1/01/2027: un palo sottile la portava avanti di 90 centimetri in due fotogrammi). Si corre accanto alle cose della mappa e si
## misura dove sta la camera rispetto agli occhi: se chi gioca corre diritto quel posto non cambia, e quando cambia è la camera che si sposta da sola.
## Quattro famiglie, ognuna presa dai solidi della mappa: i `pali` (pali, aste, ritti: due misure su tre sotto i 45 centimetri), le `ringhiere`, le `porte` coi loro spigoli, e le `strade`
## da un posto di rientro all'altro, che passano da tutto il resto. Lo usano `prova_camera.gd` e `misura_salti_camera.gd`.

const PALO := 0.45
const RINGHIERE := ["ringhiera", "corda", "balaustra"]
## Fotogrammi prima di contare: la camera si mette a posto.
const ATTESA := 24
const SVOLTA := 3.5              ## rad/s: quanto in fretta gira chi corre per una strada; ci arriva in un decimo di secondo, come un pollice (una supposizione: la sonda non lo dice)

var arena: Arena
var tu: Giocatore
var dita: Node
## Ogni corsa: `famiglia`, `cosa`, `uno` (il salto più grande in un fotogramma), `due` (in due), `dove`, e quante volte la camera stava in un muro o ne vedeva il dietro.
var corse: Array[Dictionary] = []
var _misura: Misura
## I corpi dei pali e delle ringhiere, trovati qui per conto suo: la camera non li deve sentire.
var sottili: Array[RID] = []


## Arriva per ultima, nel disegno: vede la camera come la vede chi gioca.
class Misura extends Node:
	var tu: Giocatore
	var sottili: Array[RID] = []
	var conta := false
	var prima: Array[Vector3] = []
	var uno := 0.0
	var due := 0.0
	var dove := ""
	var dentro := 0
	var dietro := 0
	var fotogrammi := 0
	## Quante volte la camera era più avanti di com'è di solito, e da `SGOMBRO` fotogrammi alle sue spalle non c'era niente di largo: l'ha portata avanti un palo. Meno no: si tiene avanti
	## finché vede arrivare un muro, e poi le ci vogliono due decimi di secondo a tornare indietro.
	const SGOMBRO := 45
	var per_niente := 0
	var _sgombro_da := 0
	var _braccio := SphereShape3D.new()
	var storia: Array[Vector3] = []
	var strada: Array[Vector4] = []
	var _sfera := SphereShape3D.new()

	func _init() -> void:
		process_priority = 1000
		_sfera.radius = 0.05
		_braccio.radius = Giocatore.RAGGIO_CAMERA

	func ricomincia() -> void:
		prima.clear()
		storia.clear()
		strada.clear()
		uno = 0.0
		due = 0.0
		dentro = 0
		dietro = 0
		fotogrammi = 0
		per_niente = 0
		_sgombro_da = 0
		conta = true

	func _process(_delta: float) -> void:
		if not conta:
			return
		var testa: Node3D = tu.get("_testa")
		var occhio := tu.camera().global_position
		var qui := testa.global_transform.affine_inverse() * occhio
		storia.append(qui)
		strada.append(Vector4(tu.global_position.x, tu.global_position.y, tu.global_position.z, rad_to_deg(tu.rotation.y)))
		fotogrammi += 1
		if prima.size() > 0 and qui.distance_to(prima[-1]) > uno:
			uno = qui.distance_to(prima[-1])
			dove = "%s → %s, da %s verso %.0f" % [prima[-1].snappedf(0.01), qui.snappedf(0.01), tu.global_position.snappedf(0.1), rad_to_deg(tu.rotation.y)]
		if prima.size() > 1:
			due = maxf(due, qui.distance_to(prima[-2]))
		prima.append(qui)
		if prima.size() > 2:
			prima.pop_front()
		var spazio := tu.get_world_3d().direct_space_state
		var domanda := PhysicsShapeQueryParameters3D.new()
		domanda.shape = _sfera
		domanda.transform.origin = occhio
		domanda.collision_mask = Strati.SOLIDO
		domanda.exclude = sottili
		var dietro_la_spalla := PhysicsShapeQueryParameters3D.new()
		dietro_la_spalla.shape = _braccio
		dietro_la_spalla.transform.origin = testa.global_transform * Vector3(qui.x, qui.y, 0.0)
		dietro_la_spalla.motion = testa.global_basis.z * Giocatore.BRACCIO_TERZA
		dietro_la_spalla.collision_mask = Strati.SOLIDO | Strati.VISUALE
		dietro_la_spalla.exclude = sottili
		_sgombro_da = _sgombro_da + 1 if spazio.cast_motion(dietro_la_spalla)[0] >= 1.0 else 0
		per_niente += int(_sgombro_da > SGOMBRO and qui.z < 3.4)
		if Arena.camera_dentro <= 0.05:
			dentro += int(not spazio.intersect_shape(domanda, 1).is_empty())
			dietro += int(not spazio.intersect_ray(PhysicsRayQueryParameters3D.create(testa.global_position, occhio, Strati.SOLIDO,
					sottili + Arena.camera_passa)).is_empty())


func _init(quale: Arena, chi: Node) -> void:
	arena = quale
	tu = quale.giocatore()
	dita = chi
	_misura = Misura.new()
	_misura.tu = tu
	arena.add_child(_misura)
	for cosa in _i_pali() + _le_ringhiere():
		sottili.append_array(cosa["rid"])
	_misura.sottili = sottili


func chiudi() -> void:
	_misura.queue_free()


# ------------------------------------------------------------------ che cosa c'è nella mappa

func _corpi() -> Array[StaticBody3D]:
	var fuori: Array[StaticBody3D] = []
	for c in arena.find_children("*", "StaticBody3D", true, false):
		if (c as StaticBody3D).collision_layer & Strati.SOLIDO:
			fuori.append(c)
	return fuori


static func misura_di(forma: Shape3D) -> Vector3:
	if forma is BoxShape3D:
		return (forma as BoxShape3D).size
	if forma is CylinderShape3D:
		return Vector3((forma as CylinderShape3D).radius * 2.0, (forma as CylinderShape3D).height, (forma as CylinderShape3D).radius * 2.0)
	if forma is ConvexPolygonShape3D:
		var punti := (forma as ConvexPolygonShape3D).points
		var scatola := AABB(punti[0], Vector3.ZERO)
		for p in punti:
			scatola = scatola.expand(p)
		return scatola.size
	return Vector3(INF, INF, INF)


## Ogni corpo fatto tutto di pezzi con due misure sotto `PALO`, alto almeno fino alla camera quando sta in basso.
func _i_pali() -> Array[Dictionary]:
	var fuori: Array[Dictionary] = []
	for corpo in _corpi():
		var forme := corpo.find_children("*", "CollisionShape3D", true, false)
		var sottile := not forme.is_empty()
		var alto := 0.0
		for f: CollisionShape3D in forme:
			var m := misura_di(f.shape)
			var lati := [m.x, m.y, m.z]
			lati.sort()
			sottile = sottile and float(lati[1]) < PALO
			alto = maxf(alto, m.y)
		if sottile and alto > 0.9:
			fuori.append({"rid": [corpo.get_rid()], "dove": (forme[0] as Node3D).global_position, "nome": _nome(corpo), "alto": alto})
	return fuori


func _le_ringhiere() -> Array[Dictionary]:
	var fuori: Array[Dictionary] = []
	for corpo in _corpi():
		var nome := _nome(corpo)
		if RINGHIERE.any(func(r: String) -> bool: return nome.contains(r)):
			var f: CollisionShape3D = corpo.find_children("*", "CollisionShape3D", true, false)[0]
			fuori.append({"rid": [corpo.get_rid()], "dove": f.global_position, "nome": nome, "misura": misura_di(f.shape), "base": f.global_basis})
	return fuori


func _nome(corpo: Node) -> String:
	if corpo.has_meta("muro") and arena.pianta().has("muri"):
		return String(arena.pianta()["muri"][int(corpo.get_meta("muro"))].get("nome", "muro"))
	return String(corpo.name)


# ------------------------------------------------------------------ le corse

## Da `dove`, guardando a `giro` gradi, con la leva lì e la visuale che gira di tanto: quello che succede alla camera.
func _corri(famiglia: String, cosa: String, dove: Vector3, giro: float, leva: Vector2, quanti: int, gira := 0.0, pendenza := -4.0) -> void:
	dita.leva = Vector2.ZERO
	tu.global_position = dove
	tu.ferma()
	tu.punta(giro, pendenza)
	for i in ATTESA:
		await arena.get_tree().physics_frame
	await arena.get_tree().process_frame
	_misura.ricomincia()
	dita.leva = leva
	for i in quanti:
		if gira != 0.0:
			# Un pollice ci mette un decimo di secondo a prendere velocità.
			tu.gira(gira * minf((i + 1) / 6.0, 1.0) / Engine.physics_ticks_per_second, 0.0)
		await arena.get_tree().process_frame
	_misura.conta = false
	dita.leva = Vector2.ZERO
	corse.append({"famiglia": famiglia, "cosa": cosa, "uno": _misura.uno, "due": _misura.due, "dove": _misura.dove, "dentro": _misura.dentro, "dietro": _misura.dietro, "per_niente": _misura.per_niente,
			"fotogrammi": _misura.fotogrammi, "storia": _misura.storia.duplicate(), "strada": _misura.strada.duplicate()})


## Il pavimento lì, se ci si cammina; se no `Vector3.INF`.
func _a_terra(dove: Vector3) -> Vector3:
	var punto := NavigationServer3D.map_get_closest_point(arena.get_world_3d().navigation_map, dove)
	return punto + Vector3(0, 0.05, 0) if Vector2(punto.x - dove.x, punto.z - dove.z).length() < 0.25 and absf(punto.y - dove.y) < 1.2 else Vector3.INF


## Accanto a ogni palo, in quattro versi: di corsa col palo sulla linea della spalla e su quella della testa, di lato col palo dietro, e fermi girando la visuale.
func pali(al_massimo := 24) -> int:
	var quanti := 0
	var tutti := _i_pali()
	for i in mini(al_massimo, tutti.size()):
		var palo: Dictionary = tutti[i * tutti.size() / mini(al_massimo, tutti.size())]
		var piede: Vector3 = palo["dove"] - Vector3(0, float(palo["alto"]) * 0.5, 0)
		for k in 4:
			var giro := k * 90.0 + 20.0
			var base := Basis(Vector3.UP, deg_to_rad(giro))
			for scarto: float in [0.85, 0.3 + Giocatore.RAGGIO_CORPO, -0.75]:
				var da := _a_terra(piede + base * Vector3(-scarto, 0, 3.0))
				if da != Vector3.INF and _a_terra(piede + base * Vector3(-scarto, 0, -3.0)) != Vector3.INF:
					await _corri("pali", "%s, di corsa a %.2f" % [palo["nome"], scarto], da, giro, Vector2(0, -1), 60)
					quanti += 1
			for lontano: float in [1.2, 2.4]:
				var da := _a_terra(piede + base * Vector3(-2.6, 0, -lontano))
				if da != Vector3.INF and _a_terra(piede + base * Vector3(1.4, 0, -lontano)) != Vector3.INF:
					await _corri("pali", "%s, di lato a %.1f" % [palo["nome"], lontano], da, giro, Vector2(1, 0), 50)
					quanti += 1
			var fermo := _a_terra(piede + base * Vector3(0, 0, -1.8))
			if fermo != Vector3.INF and k % 2 == 0:
				await _corri("pali", "%s, girandosi" % palo["nome"], fermo, giro + 90.0, Vector2.ZERO, 120, PI)
				quanti += 1
	return quanti


## Fermi con un palo fra la camera e sé, proprio sul mirino: di quanti gradi il dardo va storto. Il giusto è il punto che si vedrebbe senza il palo.
func mira_oltre_i_pali(al_massimo := 12) -> Dictionary:
	var fuori := {"quanti": 0, "peggio": 0.0, "dove": ""}
	var tutti := _i_pali()
	for i in mini(al_massimo, tutti.size()):
		var palo: Dictionary = tutti[i * tutti.size() / mini(al_massimo, tutti.size())]
		var piede: Vector3 = palo["dove"] - Vector3(0, float(palo["alto"]) * 0.5, 0)
		for k in 4:
			var giro := k * 90.0 + 20.0
			var da := _a_terra(piede + Basis(Vector3.UP, deg_to_rad(giro)) * Vector3(-Giocatore.SPALLA_TERZA, 0, -2.2))
			if da == Vector3.INF:
				continue
			tu.global_position = da
			tu.ferma()
			tu.punta(giro, 0.0)
			for j in 30:
				await arena.get_tree().physics_frame
			await arena.get_tree().process_frame
			var occhio := tu.camera().global_position
			var avanti := -tu.camera().global_basis.z
			var spazio := arena.get_world_3d().direct_space_state
			var in_mezzo := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(occhio, occhio + avanti * 2.9, Strati.SOLIDO))
			if in_mezzo.is_empty() or not sottili.has(in_mezzo["rid"]):
				continue
			var la := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(occhio + avanti * 3.0, occhio + avanti * Balistica.PORTATA_MIRA, Strati.TIRO, [tu.get_rid()]))
			var tiro: Array = tu.call("_soluzione_di_tiro")
			var giusto: Vector3 = ((la["position"] if not la.is_empty() else occhio + avanti * Balistica.PORTATA_MIRA) as Vector3) - (tiro[0] as Vector3)
			var storto := rad_to_deg((tiro[1] as Vector3).angle_to(giusto))
			fuori["quanti"] += 1
			if storto > float(fuori["peggio"]):
				fuori["peggio"] = storto
				fuori["dove"] = "%s, da %s verso %.0f" % [palo["nome"], da.snappedf(0.1), giro]
	return fuori


## Lungo le ringhiere, nei due versi, a mezzo metro e a un metro, guardando diritto e un po' in su.
func ringhiere(al_massimo := 16) -> int:
	var quanti := 0
	var tutte := _le_ringhiere()
	for i in mini(al_massimo, tutte.size()):
		var r: Dictionary = tutte[i * tutte.size() / mini(al_massimo, tutte.size())]
		var m: Vector3 = r["misura"]
		var lungo: Vector3 = ((r["base"] as Basis).x if m.x > m.z else (r["base"] as Basis).z).normalized()
		var fianco := lungo.cross(Vector3.UP)
		for verso: float in [1.0, -1.0]:
			for lato: float in [1.0, -1.0]:
				for scarto: float in [0.6, 1.0]:
					var da := _a_terra((r["dove"] as Vector3) - Vector3(0, m.y * 0.5, 0) + fianco * lato * scarto - lungo * verso * maxf(m.x, m.z) * 0.5)
					if da != Vector3.INF:
						var va := lungo * verso
						await _corri("ringhiere", "%s, a %.1f" % [r["nome"], scarto], da, rad_to_deg(atan2(-va.x, -va.z)), Vector2(0, -1), 50, 0.0, 6.0)
						quanti += 1
	return quanti


## Attraverso le porte: diritto, e poi girando appena passati, di qua e di là; e di lato davanti allo stipite.
func porte(al_massimo := 16) -> int:
	var quanti := 0
	var tutte: Array = arena.pianta().get("aperture", [])
	for i in mini(al_massimo, tutte.size()):
		var a: Dictionary = tutte[i * tutte.size() / mini(al_massimo, tutte.size())]
		if typeof(a["da"]) != TYPE_ARRAY:
			continue
		var p := Vector3(a["da"][0], float(a.get("quota", 0.0)), a["da"][1])
		var q := Vector3(a["a"][0], float(a.get("quota", 0.0)), a["a"][1])
		var mezzo := (p + q) * 0.5
		var va := (q - p).cross(Vector3.UP).normalized()
		for verso: float in [1.0, -1.0]:
			var giro := rad_to_deg(atan2(-va.x * verso, -va.z * verso))
			for gira: float in [0.0, 1.2, -1.2]:
				var da := _a_terra(mezzo - va * verso * 3.0)
				if da != Vector3.INF:
					await _corri("porte", "%s, gira %.0f" % [a.get("nome", "porta"), gira], da, giro, Vector2(0, -1), 75, gira)
					quanti += 1
			var davanti := _a_terra(mezzo + va * verso * 1.5)
			if davanti != Vector3.INF:
				await _corri("porte", "%s, di lato" % a.get("nome", "porta"), davanti, giro, Vector2(1, 0), 50)
				quanti += 1
	return quanti


## Le strade della rete da un posto di rientro a un altro, girando la visuale come fa un pollice.
func strade(quante := 20, seme := 5) -> int:
	seed(seme)
	var rete := arena.get_world_3d().navigation_map
	var posti: Array = arena.get("_rinascite")
	var fatte := 0
	for k in quante:
		var da: Vector3 = posti[randi() % posti.size()]["dove"]
		var a: Vector3 = posti[randi() % posti.size()]["dove"]
		var via := NavigationServer3D.map_get_path(rete, da, a, true)
		if via.size() < 3 or via[-1].distance_to(a) > 1.0:
			continue
		var giro := Strada.giro_verso(da, via[1])
		tu.global_position = da
		tu.ferma()
		tu.punta(giro, -4.0)
		for i in ATTESA:
			await arena.get_tree().physics_frame
		await arena.get_tree().process_frame
		_misura.ricomincia()
		dita.leva = Vector2(0, -1)
		var verso := 1
		var svolta := 0.0
		for i in 60 * 25:
			while verso < via.size() and Vector2(via[verso].x - tu.global_position.x, via[verso].z - tu.global_position.z).length() < 0.9:
				verso += 1
			if verso >= via.size():
				break
			var scarto := angle_difference(tu.rotation.y, deg_to_rad(Strada.giro_verso(tu.global_position, via[verso])))
			svolta = move_toward(svolta, clampf(scarto * 12.0, -SVOLTA, SVOLTA), SVOLTA / 6.0)
			tu.gira(svolta / 60.0, 0.0)
			# Chi deve girarsi tanto rallenta: se no in una svolta stretta si va a sbattere.
			dita.leva = Vector2(0, -1.0 if absf(scarto) < 0.9 else -0.25)
			await arena.get_tree().process_frame
		_misura.conta = false
		dita.leva = Vector2.ZERO
		fatte += 1
		corse.append({"famiglia": "strade", "cosa": "strada %d" % k, "uno": _misura.uno, "due": _misura.due, "dove": _misura.dove, "dentro": _misura.dentro, "dietro": _misura.dietro, "per_niente": _misura.per_niente,
				"fotogrammi": _misura.fotogrammi, "storia": _misura.storia.duplicate(), "strada": _misura.strada.duplicate()})
	return fatte


# ------------------------------------------------------------------ i conti

## Di una famiglia: il salto più grande in un fotogramma e in due, quanti fotogrammi ne hanno uno più grande di `oltre`, e quante volte la camera stava in un muro o dietro. E com'è di
## solito: quanto sta indietro (`braccio`), per quanta parte del tempo sta a meno di due metri (`corto`), e quanti metri al secondo fa da sola, di lato e avanti (`di_lato`, `avanti`).
func conti(famiglia: String, oltre := 0.35) -> Dictionary:
	var fuori := {"corse": 0, "uno": 0.0, "due": 0.0, "dove": "", "oltre": 0, "fotogrammi": 0, "dentro": 0, "dietro": 0, "per_niente": 0, "braccio": 0.0, "corto": 0.0, "di_lato": 0.0, "avanti": 0.0}
	for c in corse:
		if c["famiglia"] != famiglia:
			continue
		fuori["corse"] += 1
		fuori["fotogrammi"] += int(c["fotogrammi"])
		fuori["dentro"] += int(c["dentro"])
		fuori["dietro"] += int(c["dietro"])
		fuori["per_niente"] += int(c["per_niente"])
		fuori["due"] = maxf(fuori["due"], c["due"])
		if float(c["uno"]) > float(fuori["uno"]):
			fuori["uno"] = c["uno"]
			fuori["dove"] = "%s: %s" % [c["cosa"], c["dove"]]
		var storia: Array = c["storia"]
		for i in range(1, storia.size()):
			fuori["oltre"] += int((storia[i] as Vector3).distance_to(storia[i - 1]) > oltre)
			fuori["di_lato"] += Vector2(storia[i].x - storia[i - 1].x, storia[i].y - storia[i - 1].y).length()
			fuori["avanti"] += absf(storia[i].z - storia[i - 1].z)
		for dove: Vector3 in storia:
			fuori["braccio"] += dove.z
			fuori["corto"] += float(dove.z < 2.0)
	var tutti := maxf(fuori["fotogrammi"], 1.0)
	for voce in ["braccio", "corto"]:
		fuori[voce] /= tutti
	for voce in ["di_lato", "avanti"]:
		fuori[voce] /= tutti / 60.0
	return fuori
