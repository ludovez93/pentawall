extends SceneTree

## **La partenza ferma e la protezione** (Ludovico, 29/12/2026: «al via il personaggio si muove prima che parte il tempo», «quando ricompaio dovrei avere due o
## tre secondi di invulnerabilità»). Chi gioca ha il pollice già sulla leva e tocca tutto durante il conto alla rovescia: non si muove, non salta, non schiva e
## non tira, ma si gira; al VIA parte senza rialzare il dito. Poi un dardo vero addosso, appena rientrato e quando la protezione è finita.
## Ognuna ha la controprova sul comportamento di prima. Dove si rientra lo misura `prova_rientri.gd`.
##   godot --headless --fixed-fps 60 --path . -s tools/prova_rientro.gd -- mappa=palestra [modo=scontro|gara|palla]

class Dita extends Node:
	var preme := true
	func movimento() -> Vector2: return Vector2(0.0, -1.0) if preme else Vector2.ZERO
	func mira_consumata() -> Vector2: return Vector2(0.004, 0.0) if preme else Vector2.ZERO
	func fuoco_richiesto() -> bool: return preme
	func salto_richiesto() -> bool: return preme
	func schivata_richiesta() -> bool: return preme

var arena: Arena
var tu: Giocatore
var dita := Dita.new()
var rossi := 0
var tirati := 0


func _initialize() -> void:
	_lavora()


func _conta(che: String, bene: bool, quanto := "") -> void:
	rossi += int(not bene)
	print("  %s  %s%s" % ["ok" if bene else "NO", che, "" if quanto == "" else ": " + quanto])


func _dardo_addosso() -> Proiettile:
	var petto := tu.global_position + Vector3(0, 1.1, 0)
	var verso := Vector3.FORWARD
	for k in 16:
		verso = Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 16.0)
		if arena.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(petto, petto + verso * 3.0, 0xFFFFFFFF, [tu.get_rid()])).is_empty():
			break
	var chi: Avversario = arena.avversari()[0]
	var dardo := Proiettile.lancia(arena, petto + verso * 2.0, -verso, [], chi)
	dardo.colpito.connect(chi._su_colpo) # come fa lui quando tira: è questo che toglie la tacca
	return dardo


## Dal conto alla rovescia al VIA, con le dita su tutto: quanto si è spostato, quanti dardi, quanto si è girato, quanto si sono mossi gli altri.
func _il_conto(come_prima: bool) -> Dictionary:
	arena.avvia_sfida()
	while not (arena.get("_in_arrivo") as Array).is_empty() or arena.avversari().is_empty():
		await physics_frame
	for i in 20:
		await physics_frame
	tu.comandi = dita
	dita.preme = true
	if come_prima:
		tu.alla_partenza = false
	tirati = 0
	var qui := tu.global_position
	var giro := tu.rotation.y
	var loro := arena.avversari().map(func(b: Node3D) -> Vector3: return b.global_position)
	var piu := 0.0
	while float(arena.conto_alla_rovescia()) > 0.05:
		await physics_frame
		piu = maxf(piu, tu.global_position.distance_to(qui))
	var bot := arena.avversari()
	return {"mosso": piu, "tirati": tirati, "girato": absf(angle_difference(giro, tu.rotation.y)),
			"loro": range(bot.size()).reduce(func(m: float, i: int) -> float: return maxf(m, Vector2(bot[i].global_position.x - loro[i].x, bot[i].global_position.z - loro[i].z).length()), 0.0)}


func _lavora() -> void:
	var o := {"mappa": "palestra", "modo": "scontro"}
	for q in OS.get_cmdline_user_args():
		o[q.get_slice("=", 0)] = q.get_slice("=", 1)
	Arena.mappa = o["mappa"]
	Arena.modo_partita = true
	Modalita._scelta = {"scontro": Modalita.SCONTRO, "gara": Modalita.GARA, "palla": Modalita.PALLA}[o["modo"]]
	arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	for i in 100000:
		await process_frame
		if i > 60 and float(arena.conto_alla_rovescia()) <= 0.0:
			break
	tu = arena.giocatore()
	root.add_child(dita)
	node_added.connect(func(n: Node) -> void: tirati += int(n is Proiettile))
	print("LA PARTENZA FERMA E LA PROTEZIONE, %s, %s" % [o["mappa"], o["modo"]])

	var prima := await _il_conto(true)
	_conta("controprova: col codice di prima nel conto si correva", prima["mosso"] > 1.0, "%.1f metri, %d dardi" % [prima["mosso"], prima["tirati"]])
	var ora := await _il_conto(false)
	_conta("nel conto alla rovescia non ci si muove, non si salta, non si schiva", ora["mosso"] < 0.15, "%.2f metri" % ora["mosso"])
	_conta("e non si tira", ora["tirati"] == 0, "%d dardi" % ora["tirati"])
	_conta("ma ci si gira", ora["girato"] > 0.1, "%.2f radianti" % ora["girato"])
	_conta("nemmeno gli avversari si muovono", ora["loro"] < 0.15, "%.2f metri" % ora["loro"])
	while float(arena.conto_alla_rovescia()) > 0.0:
		await physics_frame
	var via := tu.global_position
	for i in 40:
		await physics_frame
	_conta("al VIA si parte col dito che era già sulla leva", tu.global_position.distance_to(via) > 1.0, "%.1f metri in due terzi di secondo" % tu.global_position.distance_to(via))
	dita.preme = false
	var quanto := Arena.PARTENZA_PROTETTA if o["modo"] == "gara" else Arena.PROTEZIONE_TUA
	_conta("al VIA si è protetti", tu.immune() and absf(float(tu.get("_immunita")) - (quanto - 40.0 / 60.0)) < 0.15, "restano %.1f secondi di %.1f" % [tu.get("_immunita"), quanto])

	# Tutti fermi: si guarda solo il dardo.
	for b in arena.avversari():
		b.process_mode = Node.PROCESS_MODE_DISABLED
	arena.call("_ricompari", tu, arena.avversari()[0])
	var attesa := 0
	while float(arena.get("_fuori")) > 0.0 or attesa < 2:
		await physics_frame
		attesa += 1
	_conta("chi rientra è protetto per %.1f secondi" % Arena.PROTEZIONE_TUA, absf(float(tu.get("_immunita")) - Arena.PROTEZIONE_TUA) < 0.1, "%.2f" % tu.get("_immunita"))
	for i in 20:
		await physics_frame
	var riga: Dictionary = (arena.get("_concorrenti") as Array)[0]
	var tacche := int(riga["tacche"])
	var dardo := _dardo_addosso()
	var verso := dardo.verso()
	var rimbalzato := false
	var chiaro := 0.0
	var largo := 0.0
	for i in 30:
		await physics_frame
		await process_frame
		if is_instance_valid(dardo) and float(dardo.get("_rimandato")) > 0.0:
			rimbalzato = dardo.verso().dot(verso) < 0.0
		var pelle: ShaderMaterial = Umano._pelli["TU"]
		chiaro = maxf(chiaro, float(pelle.get_shader_parameter(&"chiaro")))
		largo = maxf(largo, float(tu.get("_largo_anello")))
	_conta("un dardo gli rimbalza addosso e torna indietro", rimbalzato)
	_conta("senza togliere tacche", int(riga["tacche"]) == tacche and not float(arena.get("_fuori")) > 0.0, "%d tacche" % riga["tacche"])
	_conta("e la protezione si vede: il corpo si schiarisce, l'anello è largo", chiaro > 0.5 and largo > 1.2, "%.2f, %.2f" % [chiaro, largo])
	while tu.immune():
		await process_frame
	await process_frame
	await process_frame
	_conta("finita, il corpo e l'anello tornano com'erano", float((Umano._pelli["TU"] as ShaderMaterial).get_shader_parameter(&"chiaro")) == 0.0 and is_equal_approx(float(tu.get("_largo_anello")), 1.0))
	_dardo_addosso()
	for i in 30:
		await physics_frame
	_conta("controprova: finita la protezione lo stesso dardo lo prende", int(riga["tacche"]) != tacche or float(arena.get("_fuori")) > 0.0, "%d tacche" % riga["tacche"])
	print("ESITO: %s" % ("tutto verde" if rossi == 0 else "%d ROSSI" % rossi))
	quit(int(rossi > 0))
