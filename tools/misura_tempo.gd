extends SceneTree

## **Quanto costa un fotogramma, inquadratura per inquadratura** (tappa 18): il tempo della scheda e del
## processore per disegnare la scena, i pezzi e i triangoli, dalla camera di chi gioca, a scena ferma e senza
## interfaccia. Serve a confrontare due versioni **in coppia**: si lancia in tutte e due, a giri alternati, e si
## guarda la mediana. Il numero assoluto è di questo PC e non dice niente del telefono.
##
## Uso (vuole la finestra):  godot --path . --resolution 1311x603 -s tools/misura_tempo.gd
##           -- mappa=piana [viste=<viste.json>] [giri=60]
## Senza `viste` si guarda da ogni ricomparsa in quattro direzioni.


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	Arena.mappa = Mappe.da_riga()
	var viste := {}
	var giri := 60
	for a in Mappe.argomenti():
		if a.begins_with("viste="):
			viste = JSON.parse_string(FileAccess.get_file_as_string(a.trim_prefix("viste=")))
		elif a.begins_with("giri="):
			giri = int(a.trim_prefix("giri="))
	if Arena.mappa == "":
		quit(1)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	for i in 30:
		await process_frame
	(arena.get("_comandi") as CanvasLayer).visible = false
	for bersaglio: Bersaglio in arena._bersagli:
		bersaglio.metti_in_pausa(true)
	var pose := []
	for nome: String in viste:
		if (viste[nome] as Dictionary).has("io"):
			var io: Dictionary = viste[nome]["io"]
			pose.append([nome, Vector3(float(io["dove"][0]), float(io["quota"]) + 0.05, float(io["dove"][1])),
					float(io["giro"]), float(io["pendenza"])])
	if pose.is_empty():
		for r: Dictionary in arena.get("_rinascite"):
			for k in 4:
				pose.append(["", (r["dove"] as Vector3) - Vector3(0, 0.3, 0), 90.0 * k + 20.0, -4.0])
	var tu := arena.giocatore()
	tu.set_physics_process(false)
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var tutti := {"scheda": [], "processore": [], "pezzi": [], "triangoli": []}
	for posa: Array in pose:
		tu.global_position = posa[1]
		tu.punta(posa[2], posa[3])
		tu.reset_physics_interpolation()
		for i in 12:
			await process_frame
		var scheda := []
		var processore := []
		for i in giri:
			await process_frame
			scheda.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
			processore.append(RenderingServer.viewport_get_measured_render_time_cpu(vp))
		var conto := {"scheda": _mediana(scheda), "processore": _mediana(processore),
				"pezzi": _info(vp, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
				"triangoli": _info(vp, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)}
		for voce: String in tutti:
			(tutti[voce] as Array).append(conto[voce])
		if posa[0] != "":
			print("  %-18s scheda %.3f ms, processore %.3f ms, %3d pezzi, %6d triangoli" % [posa[0], conto["scheda"],
					conto["processore"], conto["pezzi"], conto["triangoli"]])
	print("%s, %d inquadrature: scheda %.3f ms (la peggiore %.3f), processore %.3f ms, %d pezzi (al massimo %d), %d triangoli (al massimo %d)" % [
			Arena.mappa, pose.size(), _mediana(tutti["scheda"]), (tutti["scheda"] as Array).max(), _mediana(tutti["processore"]),
			_mediana(tutti["pezzi"]), (tutti["pezzi"] as Array).max(), _mediana(tutti["triangoli"]), (tutti["triangoli"] as Array).max()])
	quit()


func _info(vp: RID, cosa: int) -> int:
	return RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, cosa)


func _mediana(voci: Array) -> float:
	var ordinate := voci.duplicate()
	ordinate.sort()
	return float(ordinate[ordinate.size() / 2])
