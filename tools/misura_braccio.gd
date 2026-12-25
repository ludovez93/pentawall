extends SceneTree

## **La camera dove si compare** (tappa 12, blocco E; rifatta nella tappa 18, passo 7). Per ogni partenza e
## ogni rinascita chi gioca ci viene messo come ce lo mette il gioco e sta fermo due secondi: si vede il
## suo personaggio? La domanda sta in `personaggio_in_vista.gd`. Su ARENA si misurano anche i posti della
## GARA (griglia e ripartenze dopo ogni bandiera) e quelli della PALLA.
##
## Con `scatti=<cartella>` (vuole la finestra) salva anche uno scatto per posto.
##   godot --path . --resolution 874x402 --fixed-fps 60 -s tools/misura_braccio.gd [-- mappa=piana]
##   godot --path . --resolution 874x402 --fixed-fps 60 -s tools/misura_braccio.gd -- mappa=piana scatti=res://scatti

const InVista := preload("res://tools/personaggio_in_vista.gd")
const NOMI := {Modalita.SCONTRO: "SCONTRO", Modalita.GARA: "GARA", Modalita.PALLA: "PALLA"}


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	Arena.mappa = Mappe.da_riga()
	if Arena.mappa == "":
		quit(1)
		return
	var cartella := ""
	for a in Mappe.argomenti():
		if a.begins_with("scatti="):
			cartella = a.trim_prefix("scatti=")
	var senza := 0
	var quanti := 0
	for modo: int in Mappe.dati(Arena.mappa)["modi"]:
		var arena := await _apri(modo)
		for posto in InVista.posti(arena, modo):
			var esito: Dictionary = await InVista.fermo_li(arena, posto, 120)
			quanti += 1
			if int(esito["persi"]) > 0:
				senza += 1
			var dove: Vector3 = posto["dove"]
			print("  %-7s %-34s (%6.1f; %5.1f; %6.1f)  verso %4.0f°  braccio %.2f m%s" % [NOMI[modo], posto["nome"],
					dove.x, dove.y, dove.z, fposmod(float(posto["giro"]), 360.0), esito["braccio"],
					"" if int(esito["persi"]) == 0 else "  <- non si vede per %.1f s: %s" % [int(esito["persi"]) / 60.0, esito["motivo"]]])
			if cartella != "":
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("%s/%s-%s-%02d.png" % [cartella, Arena.mappa, NOMI[modo].to_lower(), quanti])
		arena.queue_free()
		await process_frame
	print("%s: il personaggio non si vede in %d posti su %d" % [Mappe.dati(Arena.mappa)["nome"], senza, quanti])
	quit(0)


func _apri(modo: int) -> Arena:
	Arena.modo_partita = true
	Modalita._scelta = modo
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	var scadenza := Time.get_ticks_msec() + 60000
	while Time.get_ticks_msec() < scadenza and (arena.conto_alla_rovescia() > 0.0
			or arena.avversari().size() < Arena.NOMI.size()):
		await process_frame
	for uno in arena.avversari():
		uno.process_mode = Node.PROCESS_MODE_DISABLED
		uno.global_position = Vector3(0, -80, 0)
	return arena
