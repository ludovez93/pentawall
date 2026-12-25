extends SceneTree

## **Uno scatto per posto, dagli stessi punti dei disegni** (tappa 17): la camera di chi gioca, gli
## avversari dove li ha messi chi ha disegnato, l'interfaccia della partita. Serve a mettere il gioco
## accanto alla proposta (`ricerca-grezza/stato-2026-12-25/proposte/<mappa>/viste.json`).
##
## Uso (vuole la finestra):  godot --path . --resolution 1708x780 --fixed-fps 60 -s tools/scatti_posti.gd
##           -- mappa=piana viste=<viste.json> [cartella=res://scatti] [solo=grotta]
## Scrive `<cartella>/posto-<mappa>-<posto>.png`.

var _arena: Arena


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	Arena.mappa = Mappe.da_riga()
	var viste := {}
	var cartella := "res://scatti"
	var solo := ""
	for a in Mappe.argomenti():
		if a.begins_with("viste="):
			viste = JSON.parse_string(FileAccess.get_file_as_string(a.trim_prefix("viste=")))
		elif a.begins_with("cartella="):
			cartella = a.trim_prefix("cartella=")
		elif a.begins_with("solo="):
			solo = a.trim_prefix("solo=")
	if Arena.mappa == "" or viste.is_empty():
		printerr("servono mappa= e viste=")
		quit(1)
		return
	Arena.modo_partita = true
	Modalita._scelta = Modalita.SCONTRO
	_arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(_arena)
	while _arena.conto_alla_rovescia() > 0.0 or _arena.avversari().size() < Arena.NOMI.size():
		await process_frame
	var tu := _arena.giocatore()
	# Il cartello del VIA ha il tempo di spegnersi, e nessuno si muove.
	for bot in _arena.avversari():
		bot.process_mode = Node.PROCESS_MODE_DISABLED
	for i in 120:
		await process_frame
	# I dischi al via sono spenti, grigi: nel disegno sono accesi.
	for disco in _arena.bersagli_bonus():
		disco.riparti()
	for nome: String in viste:
		var v: Dictionary = viste[nome]
		if not v.has("io") or (solo != "" and nome != solo):
			continue
		for bot in _arena.avversari():
			bot.global_position = Vector3(0, -80, 0)
		for a: Array in v["altri"]:
			for bot in _arena.avversari():
				if bot.personaggio == a[0]:
					bot.global_position = Vector3(float(a[1][0]), float(a[2]) + 0.03, float(a[1][1]))
					bot.rotation.y = deg_to_rad(float(a[3]))
					bot.process_mode = Node.PROCESS_MODE_INHERIT
					bot.set_physics_process(false)
		var io: Dictionary = v["io"]
		tu.global_position = Vector3(float(io["dove"][0]), float(io["quota"]) + 0.05, float(io["dove"][1]))
		tu.ferma()
		tu.punta(float(io["giro"]), float(io["pendenza"]))
		tu.reset_physics_interpolation()
		for i in 40:
			await process_frame
		await RenderingServer.frame_post_draw
		var file := "%s/posto-%s-%s.png" % [cartella, Arena.mappa, nome]
		root.get_texture().get_image().save_png(file)
		print("%s: camera in %s, %d pezzi" % [file, tu.camera().global_position.snappedf(0.1),
				RenderingServer.viewport_get_render_info(root.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,
				RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)])
	quit()
