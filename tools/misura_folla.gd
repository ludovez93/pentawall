extends SceneTree

## Attrezzo di lavorazione: **in tanti ci si sta?** (tappa 26, pezzo 1). Una partita vera con gli avversari che giocano e chi gioca che gira per la mappa,
## e a ogni passo si guarda chi è fermo da quanto, chi sta dentro a un altro, chi è finito sotto la mappa. Senza finestra; dieci e dodici si confrontano.
##   godot --headless --fixed-fps 60 --path . -s tools/misura_folla.gd -- mappa=castellone [dodici=1] [secondi=170] [seme=1]

const FERMO := 0.35           ## metri: chi in un secondo non esce da qui è fermo
const ADDOSSO := 0.55         ## due capsule a meno di così sono una dentro l'altra


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	var o := {"mappa": "castellone", "secondi": "170", "seme": "1"}
	for q in OS.get_cmdline_user_args():
		o[q.get_slice("=", 0)] = q.get_slice("=", 1)
	seed(int(o["seme"]))
	Arena.mappa = o["mappa"]
	Arena.modo_partita = true
	Modalita._scelta = Modalita.SCONTRO
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	for i in 100000:
		await process_frame
		if i > 60 and float(arena.conto_alla_rovescia()) <= 0.0:
			break
	var tu := arena.giocatore()
	var mappa: RID = arena.get_world_3d().navigation_map
	var mete: Array = (arena.get("_rinascite") as Array).map(func(r: Dictionary) -> Vector3: return r["dove"])
	var strada := PackedVector3Array()
	var passo := 0
	var ultimo := {}      # chi: dov'era quando si è mosso, e da quanto non si muove
	var fermi := []       # [secondi, chi, dove]
	var vicini := {}      # coppia: da quanto sono uno dentro l'altro
	var addosso := []
	var sotto := 0
	var passi := int(float(o["secondi"]) * 60.0)
	for f in passi:
		await physics_frame
		if passo >= strada.size():
			strada = NavigationServer3D.map_get_path(mappa, tu.global_position, mete[randi() % mete.size()], true)
			passo = 1
		if passo < strada.size() and not arena.fuori():
			var v := strada[passo] - tu.global_position
			v.y = 0.0
			if v.length() < 0.5:
				passo += 1
			else:
				tu.global_position += v.normalized() * 5.5 / 60.0
			if passo < strada.size() and strada[passo].distance_to(tu.global_position) > 14.0:
				passo = strada.size()
		var tutti: Array[Node3D] = []
		for riga: Dictionary in arena.get("_concorrenti"):
			var corpo: Node3D = riga["corpo"]
			tutti.append(corpo)
			if corpo == tu:
				continue
			sotto += int(corpo.global_position.y < -8.0)
			var u: Dictionary = ultimo.get_or_add(riga["nome"], {"dove": corpo.global_position, "da": 0.0})
			if corpo.global_position.distance_to(u["dove"]) > FERMO:
				if u["da"] > 2.0:
					fermi.append([u["da"], riga["nome"], u["dove"]])
				u["dove"] = corpo.global_position
				u["da"] = 0.0
			else:
				u["da"] += 1.0 / 60.0
		for a in tutti.size():
			for b in range(a + 1, tutti.size()):
				var d := tutti[a].global_position - tutti[b].global_position
				var k := a * 100 + b
				if Vector2(d.x, d.z).length() < ADDOSSO and absf(d.y) < 1.2:
					vicini[k] = float(vicini.get(k, 0.0)) + 1.0 / 60.0
				elif vicini.has(k):
					addosso.append([vicini[k], k])
					vicini.erase(k)
	for n: String in ultimo:
		if ultimo[n]["da"] > 2.0:
			fermi.append([ultimo[n]["da"], n, ultimo[n]["dove"]])
	for k: int in vicini:
		addosso.append([vicini[k], k])
	fermi.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	addosso.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var quanti := arena.avversari().size()
	print("FOLLA %s, seme %s: %d avversari per %s secondi" % [o["mappa"], o["seme"], quanti, o["secondi"]])
	print("  fermi più di due secondi: %d volte, %.1f s a testa; i più lunghi %s" % [fermi.size(), fermi.reduce(func(s: float, x: Array) -> float: return s + x[0], 0.0) / quanti,
			"; ".join(fermi.slice(0, 5).map(func(x: Array) -> String: return "%s %.1f s in %s" % [x[1], x[0], (x[2] as Vector3).snapped(Vector3.ONE * 0.1)]))])
	print("  uno dentro l'altro: %d volte, %.1f s in tutto, la più lunga %.1f s" % [addosso.size(), addosso.reduce(func(s: float, x: Array) -> float: return s + x[0], 0.0),
			addosso[0][0] if not addosso.is_empty() else 0.0])
	print("  sotto la mappa: %d passi" % sotto)
	print("  classifica: ", " · ".join(arena.classifica().map(func(r: Dictionary) -> String: return "%s %d" % [r["nome"], r["punti"]])))
	quit()
