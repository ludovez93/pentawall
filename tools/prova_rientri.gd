extends SceneTree

## **Dove rientra chi gioca** (Ludovico, 29/12/2026: «quando muoio non devo ricomparire vicino ad altri»). In una partita vera, con gli avversari che
## girano e chi gioca che corre da un posto all'altro, ogni secondo e mezzo si chiede a tutte e due le regole dove rientrerebbe: quella di prima (la
## più lontana in linea d'aria) e quella di oggi (`Arena._dove_rientro_io`). Di ogni risposta si conta se qualcuno la vede e quanti secondi di
## corsa ci sono dal più vicino, e si guarda se un posto migliore c'era. Senza finestra.
##   godot --headless --fixed-fps 60 --path . -s tools/prova_rientri.gd -- mappa=castellone [prove=200] [seme=1] [modo=scontro|palla] [prova=1]
## Con `prova=1` è un collaudo: rosso se la regola di oggi sbaglia quando poteva non farlo, o se quella di prima non sbaglia mai.

var arena: Arena


func _initialize() -> void:
	_lavora()


func _come_prima() -> Dictionary:
	var tu := arena.giocatore()
	var altri: Array[Node3D] = arena.call("_gli_altri")
	var posti := []
	for r: Dictionary in arena.get("_rinascite"):
		var dove: Vector3 = r["dove"]
		if dove.distance_to(tu.global_position) < Arena.SCARTO_MINIMO:
			continue
		var vicino := Arena.LONTANO_ABBASTANZA
		for altro in altri:
			vicino = minf(vicino, dove.distance_to(altro.global_position))
		posti.append([vicino + randf() * 2.0, r])
	posti.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var migliore: Dictionary = posti[0][1]
	var punteggio := -INF
	for posto: Array in posti:
		var visti := _visti(posto[1]["dove"], altri)
		var quanto := float(posto[0]) - Arena.PENALITA_IN_VISTA * float(visti)
		if quanto > punteggio:
			punteggio = quanto
			migliore = posto[1]
		if visti == 0:
			break
	return migliore


func _visti(dove: Vector3, altri: Array[Node3D]) -> int:
	return altri.reduce(func(n: int, a: Node3D) -> int: return n + int(arena.call("_in_vista", dove, a)), 0)


func _secondi(dove: Vector3, altri: Array[Node3D]) -> float:
	var meno := 99.0
	for a in altri:
		if a.global_position.distance_to(dove) / Giocatore.VELOCITA < meno:
			meno = minf(meno, float(arena.call("_secondi_a_piedi", a.global_position, dove)))
	return meno


func _lavora() -> void:
	var o := {"mappa": "castellone", "prove": "200", "seme": "1", "modo": "scontro", "prova": "0"}
	for q in OS.get_cmdline_user_args():
		o[q.get_slice("=", 0)] = q.get_slice("=", 1)
	seed(int(o["seme"]))
	Arena.mappa = o["mappa"]
	Arena.modo_partita = true
	Modalita._scelta = Modalita.PALLA if o["modo"] == "palla" else Modalita.SCONTRO
	arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	for i in 100000:
		await process_frame
		if i > 60 and float(arena.conto_alla_rovescia()) <= 0.0:
			break
	arena.imposta_durata(99999.0)
	arena.set("_tempo", 99999.0)
	var tu := arena.giocatore()
	var mappa: RID = arena.get_world_3d().navigation_map
	var mete: Array = (arena.get("_rinascite") as Array).map(func(r: Dictionary) -> Vector3: return r["dove"])
	var strada := PackedVector3Array()
	var passo := 0
	var prove := int(o["prove"])
	var conti := {"prima": [], "dopo": []}
	var peccati := {"prima": 0, "dopo": 0}        # c'era un posto non visto e a più di cinque secondi, e non l'ha scelto
	var c_era := 0
	for prova in prove:
		for f in 90:
			await physics_frame
			tu.proteggi(1.0)
			if passo >= strada.size():
				strada = NavigationServer3D.map_get_path(mappa, tu.global_position, mete[randi() % mete.size()], true)
				passo = 1
			if passo < strada.size():
				var v := strada[passo] - tu.global_position
				v.y = 0.0
				if v.length() < 0.5:
					passo += 1
				else:
					tu.global_position += v.normalized() * 5.5 / Engine.physics_ticks_per_second
				if passo < strada.size() and strada[passo].distance_to(tu.global_position) > 14.0:
					passo = strada.size()
		var altri: Array[Node3D] = arena.call("_gli_altri")
		var buono := false
		for m: Vector3 in mete:
			if m.distance_to(tu.global_position) >= Arena.SCARTO_MINIMO and _visti(m, altri) == 0 and _secondi(m, altri) >= Arena.LONTANO_A_PIEDI:
				buono = true
				break
		c_era += int(buono)
		arena.set("_a_piedi", PackedFloat32Array())
		var scelti := {"prima": _come_prima(), "dopo": arena.call("_dove_ricomparire", tu)}
		for quale: String in scelti:
			var dove: Vector3 = scelti[quale]["dove"]
			var visti := _visti(dove, altri)
			var s := _secondi(dove, altri)
			conti[quale].append([s, visti])
			peccati[quale] += int(buono and (visti > 0 or s < Arena.LONTANO_A_PIEDI))
	print("RIENTRI %s %s: %d prove, %d avversari, %d posti; un posto non visto e a più di %.0f secondi c'era %d volte" % [o["mappa"], o["modo"], prove,
			arena.avversari().size(), mete.size(), Arena.LONTANO_A_PIEDI, c_era])
	for quale: String in conti:
		var s: Array = conti[quale].map(func(c: Array) -> float: return c[0])
		s.sort()
		print("  %s: in vista %d, sotto i cinque secondi %d, il peggiore %.1f s, a metà %.1f s; poteva fare meglio %d volte" % [quale,
				conti[quale].filter(func(c: Array) -> bool: return c[1] > 0).size(), s.filter(func(x: float) -> bool: return x < 5.0).size(), s[0],
				s[s.size() / 2], peccati[quale]])
	if o["prova"] == "1":
		print("  %s chi gioca rientra lontano a piedi e non visto, se un posto così c'è" % ("ok  " if peccati["dopo"] == 0 else "NO  "))
		print("  %s controprova: la regola di prima sbagliava" % ("ok  " if peccati["prima"] > 0 or c_era < prove / 10 else "NO  "))
		print("ESITO: %s" % ("tutto verde" if peccati["dopo"] == 0 else "ROSSO"))
	quit()
