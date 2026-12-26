extends SceneTree

## Attrezzo di lavorazione: **IL PAESE dal gioco vero**, coi comandi, il punteggio e gli avversari (tappa 19): gli stessi
## punti del bozzetto, più le direzioni che il bozzetto non guardava. Vuole la finestra, alla misura del telefono:
##   godot --path . --resolution 874x402 -s tools/scatti_paese.gd -- cartella=<dove> [solo=partenza,vicolo]
## Con `conta` non fotografa: gira su sé stesso in ogni posto di rinascita, coi cinque avversari davanti, e dice la vista
## che costa di più in triangoli e quella che costa di più in pezzi.

## Nome, dove sta chi gioca, da che parte guarda e quanto in alto; poi gli avversari: chi, dove, da che parte.
const PUNTI := [
	["partenza", Vector3(0.9, 0, 14.0), 3.0, 2.5, [Vector3(6.1, 0, 3.6), 160.0, Vector3(6.9, 1.6, -6.6), 175.0]],
	["terrazza", Vector3(7.0, 3.6, -11.6), 163.0, -8.0, [Vector3(3.2, 0, -1.3), -14.0, Vector3(-5.6, 3.6, -2.6), -40.0]],
	["vicolo", Vector3(-11.3, 0, -9.25), -92.0, 1.5, [Vector3(1.9, 0, -7.2), 92.0]],
	["ballatoio", Vector3(-5.6, 3.6, -9.6), 180.0, 0.0, [Vector3(-5.6, 3.6, 0.4), 0.0, Vector3(4.6, 0, 8.0), 0.0]],
	["portico", Vector3(-1.4, 0, 1.6), 62.0, 2.0, [Vector3(-5.6, 0, -1.2), -90.0, Vector3(-5.6, 3.6, -5.0), -90.0]],
	["ponente", Vector3(-16.3, 0, 3.4), 0.0, 1.0, [Vector3(-16.6, 0, -7.6), 180.0]],
	["orto", Vector3(9.8, 0, 6.4), -100.0, 1.0, [Vector3(20.2, 0, 10.2), 80.0]],
	["cancello", Vector3(1.0, 0, -2.6), 176.0, 2.0, [Vector3(-3.6, 0, 12.4), -20.0]],
	["sagrato", Vector3(5.6, 3.6, -13.0), -58.0, 4.0, [Vector3(12.2, 4.8, -16.2), 120.0]],
	["locanda", Vector3(-6.2, 0, 14.2), 36.0, 2.0, [Vector3(-15.6, 0, 4.6), -90.0]],
	["piede", Vector3(-10.6, 0, 9.0), -118.0, 0.0, [Vector3(3.4, 0, 13.2), 90.0]],
	["bottega", Vector3(3.6, 0, -2.2), -78.0, 3.0, [Vector3(12.4, 0, -4.2), 80.0]],
]


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	var dove := ""
	var solo := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("cartella="):
			dove = a.trim_prefix("cartella=")
		elif a.begins_with("solo="):
			solo = a.trim_prefix("solo=").split(",")
		elif a == "conta":
			solo = ["conta"]
	Arena.mappa = "paese"
	Arena.modo_partita = true
	Modalita._scelta = Modalita.SCONTRO
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	await _riposa(60)
	var scadenza := Time.get_ticks_msec() + 9000
	while Time.get_ticks_msec() < scadenza and float(arena.conto_alla_rovescia()) > 0.0:
		await process_frame
	var tu := arena.giocatore()
	var altri: Array = arena.avversari()
	for bot: Avversario in altri:
		bot.bersaglio = null
		bot.set_physics_process(false)
	await _riposa(260)
	if solo == PackedStringArray(["conta"]):
		await _conta(arena, tu, altri)
		quit()
		return
	for punto: Array in PUNTI:
		if not solo.is_empty() and not solo.has(punto[0]):
			continue
		for i in altri.size():
			var bot: Avversario = altri[(i + 4) % altri.size()]
			var suoi: Array = punto[4]
			bot.velocity = Vector3.ZERO
			bot.global_position = suoi[2 * i] if 2 * i < suoi.size() else Vector3(0, -40.0 - 4 * i, 0)
			bot.rotation.y = deg_to_rad(suoi[2 * i + 1]) if 2 * i < suoi.size() else 0.0
		tu.global_position = (punto[1] as Vector3) + Vector3(0, 0.1, 0)
		tu.velocity = Vector3.ZERO
		tu.punta(punto[2], punto[3])
		await _riposa(50)
		tu.punta(punto[2], punto[3])
		await _riposa(4)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [dove, punto[0]])
		print("%s: %d pezzi, %d triangoli" % [punto[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	quit()


func _conta(arena: Arena, tu: Giocatore, altri: Array) -> void:
	var peggio := {"triangoli": [0, ""], "pezzi": [0, ""]}
	for r: Dictionary in arena.get("_rinascite"):
		for k in 12:
			var verso := Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(k * 30.0))
			tu.global_position = r["dove"]
			tu.velocity = Vector3.ZERO
			tu.punta(k * 30.0, 0.0)
			for i in altri.size():
				(altri[i] as Avversario).global_position = r["dove"] + verso * 6.0 + verso.cross(Vector3.UP) * (i - 2) * 1.4
			await _riposa(5)
			await RenderingServer.frame_post_draw
			var qui := {"triangoli": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
					"pezzi": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)}
			for che: String in peggio:
				if qui[che] > peggio[che][0]:
					peggio[che] = [qui[che], "%d triangoli e %d pezzi in %s, girati di %d" % [qui["triangoli"], qui["pezzi"], (r["dove"] as Vector3).snappedf(0.1), k * 30]]
	for che: String in peggio:
		print("la vista peggiore per %s: %s" % [che, peggio[che][1]])


func _riposa(fotogrammi: int) -> void:
	for i in fotogrammi:
		await process_frame
