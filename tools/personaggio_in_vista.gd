extends RefCounted

## **Chi gioca vede il suo personaggio?** (tappa 18, passo 7). La domanda è una sola per il pilota, per la
## misura delle partenze, per gli scatti e per il collaudo. Il personaggio si vede se il corpo è acceso e
## non diradato, e se del casco sta nell'inquadratura almeno un quinto, **grande sullo schermo almeno quanto
## tutto il casco nella vista di sempre**: con le spalle al muro se ne vede la cima, da vicino. E non deve
## coprire più di un sesto dello schermo (accostata alla nuca, la camera lo faceva grande mezzo schermo), né
## il mirino, né avere davanti un solido o un avversario (quello che a ridosso della camera è diradato non conta).
## **Senza schermo l'inquadratura è quadrata** (1280 × 1280), non quella del telefono: ai lati si vede meno e
## il casco pesa il doppio. Per un collaudo va bene, è più severo; i numeri da riferire si prendono con la
## finestra, a 874 × 402.

## Il casco misurato sul modello di TU: il centro dai piedi, e il raggio.
const ALTEZZA_CASCO := Giocatore.ALTEZZA_CASCO
const RAGGIO_CASCO := Giocatore.RAGGIO_CASCO
const TROPPO := 1.0 / 6.0
const ALMENO := 0.2
## I motivi in cui il personaggio c'è, ma dà fastidio.
const INGOMBRA := ["troppo grande", "sul mirino"]


## Vuoto se si vede, o il motivo per cui no.
static func perche_no(tu: Giocatore) -> String:
	if not (tu.get("_corpo_visibile") as Node3D).visible:
		return "spento"
	if "_rado" in tu and float(tu.get("_rado")) > 0.5:
		return "diradato"
	var camera := tu.camera()
	var casco := tu.global_position + Vector3(0.0, ALTEZZA_CASCO, 0.0)
	var qui := camera.global_transform.affine_inverse() * casco
	var vista := tu.get_viewport().get_visible_rect().size
	var mezzo := tan(deg_to_rad(camera.fov * 0.5))
	var largo := mezzo * vista.x / vista.y
	if qui.z > -0.1:
		return "fuori"
	var dove := Vector2(qui.x, qui.y) / -qui.z
	var grande := RAGGIO_CASCO / -qui.z
	var alto_in_vista := clampf(minf(dove.y + grande, mezzo) + mezzo, 0.0, 2.0 * grande)
	var largo_in_vista := clampf(largo + grande - absf(dove.x), 0.0, 2.0 * grande)
	var di_sempre := 2.0 * RAGGIO_CASCO / Giocatore.BRACCIO_TERZA
	if alto_in_vista < 2.0 * grande * ALMENO or largo_in_vista < 2.0 * grande * ALMENO \
			or alto_in_vista * largo_in_vista < minf(di_sempre * di_sempre, 4.0 * grande * grande * 0.9):
		return "fuori"
	if alto_in_vista * largo_in_vista > TROPPO * 4.0 * mezzo * largo:
		return "troppo grande"
	if dove.length() < grande:
		return "sul mirino"
	var raggio := PhysicsRayQueryParameters3D.create(camera.global_position, casco, Strati.SOLIDO, [tu.get_rid()])
	var urto := tu.get_world_3d().direct_space_state.intersect_ray(raggio)
	if not urto.is_empty() and camera.global_position.distance_to(urto["position"]) > maxf(Arena.sfumato_fino(), 0.3) and not _dietro_a_un_palo(tu, raggio, urto):
		return "coperto"
	# E gli avversari (passo 8): in GARA uno accanto alla camera copriva mezzo schermo, e la misura diceva zero.
	raggio.collision_mask = Strati.COMBATTENTI
	urto = tu.get_world_3d().direct_space_state.intersect_ray(raggio)
	if not urto.is_empty() and not (urto["collider"].has_method("diradato") and urto["collider"].call("diradato")):
		return "dietro a un avversario"
	return ""


## Un palo non sposta la camera (`Arena.sottili`) e può passare davanti al casco: lo copre solo se non ne avanza niente, né di qua né di là.
static func _dietro_a_un_palo(tu: Giocatore, raggio: PhysicsRayQueryParameters3D, urto: Dictionary) -> bool:
	if not Arena.sottili.has(urto["rid"]):
		return false
	var casco := raggio.to
	for lato: float in [-RAGGIO_CASCO, RAGGIO_CASCO]:
		raggio.to = casco + tu.camera().global_basis.x * lato
		if tu.get_world_3d().direct_space_state.intersect_ray(raggio).is_empty():
			raggio.to = casco
			return true
	raggio.to = casco
	return false


## Tutti i posti in cui chi gioca può comparire in questa modalità: `{"nome", "dove", "giro"}`. Il verso è
## quello che gli dà il gioco.
static func posti(arena: Arena, modo: int) -> Array[Dictionary]:
	var fuori: Array[Dictionary] = []
	if modo == Modalita.GARA:
		var bandiere := arena.bandiere()
		arena.call("_mettiti_in_griglia", Arena.POSTO_TUO)
		fuori.append(_da_dove_sta(arena, "griglia"))
		for i in bandiere.quante() - 1:
			arena._righe_di(arena.giocatore())["bandiere"] = i + 1
			var r := arena._posto_in_gara(arena.giocatore())
			fuori.append({"nome": "dopo la bandiera %d" % (i + 1), "dove": r["dove"], "giro": r["giro"]})
		return fuori
	for i in (arena.pianta()["partenze"] as Array).size():
		arena.call("_mettiti_alla_partenza", i)
		fuori.append(_da_dove_sta(arena, "partenza %d (%s)" % [i, arena.pianta()["partenze"][i]["nome"]]))
	for i in (arena.get("_rinascite") as Array).size():
		var r: Dictionary = arena.get("_rinascite")[i]
		fuori.append({"nome": "rinascita %d" % i, "dove": r["dove"], "giro": arena.call("_verso_alla_ricomparsa", r)})
	return fuori


static func _da_dove_sta(arena: Arena, nome: String) -> Dictionary:
	var tu := arena.giocatore()
	return {"nome": nome, "dove": tu.global_position, "giro": rad_to_deg(tu.rotation.y)}


## Chi gioca messo lì come ce lo mette il gioco, fermo per tanti passi di fisica: quanti ne passa senza
## vedersi, e perché. Da fuori si tengono fermi gli avversari.
static func fermo_li(arena: Arena, posto: Dictionary, passi: int) -> Dictionary:
	var tu := arena.giocatore()
	var albero := arena.get_tree()
	tu.global_position = posto["dove"]
	tu.ferma()
	tu.punta(float(posto["giro"]), Arena.PENDENZA_RICOMPARSA)
	var perso := 0
	var motivo := ""
	for i in passi:
		await albero.physics_frame
		await albero.process_frame
		var no := perche_no(tu)
		# Nei primi tre passi, un ventesimo di secondo, si sta comparendo: si nasce quaranta centimetri sopra
		# il pavimento, e sotto una terrazza lassù la camera tocca il soffitto.
		if i > 2 and no != "":
			perso += 1
			motivo = no
	return {"persi": perso, "motivo": motivo, "braccio": (tu.get("_braccio") as SpringArm3D).get_hit_length()}
