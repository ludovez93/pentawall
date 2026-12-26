extends SceneTree

## Attrezzo di lavorazione: **i sei umani fotografati nella piazza** (tappa 19, S3). La partita è ferma: gli avversari veri,
## con contorno e anello, si mettono in posa e una camera li guarda.
##
##   godot --path . --rendering-method mobile --rendering-driver vulkan --gpu-index 1 --resolution 1708x780 \
##       -s tools/scatti_sei.gd -- fuori=<cartella> [solo=fila,tre,ombra,lontano,dietro,visiere] [mappa=paese]

var _arena: Arena
var _camera: Camera3D
var _fuori := "."


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	var solo := PackedStringArray(["fila", "dietro", "tre", "ombra", "lontano", "visiere"])
	Arena.mappa = "paese"
	for q in OS.get_cmdline_user_args():
		if q.begins_with("fuori="):
			_fuori = q.trim_prefix("fuori=")
		if q.begins_with("solo="):
			solo = q.trim_prefix("solo=").split(",")
		if q.begins_with("mappa="):
			Arena.mappa = q.trim_prefix("mappa=")
	print("SCHEDA ", RenderingServer.get_video_adapter_name())
	Arena.modo_partita = true
	Modalita._scelta = Modalita.SCONTRO
	_arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(_arena)
	for i in 420:
		await process_frame
		if i > 60 and float(_arena.conto_alla_rovescia()) <= 0.0:
			break
	for bot: Avversario in _arena.avversari():
		bot.bersaglio = null
		bot.set_physics_process(false)
		bot.set("_immunita", 0.0)
	var tu := _arena.giocatore()
	tu.set_physics_process(false)
	for nodo in _arena.find_children("*", "CanvasLayer", true, false):
		(nodo as CanvasLayer).visible = false
	_camera = Camera3D.new()
	root.add_child(_camera)
	var chi := _arena.avversari()
	for nome in solo:
		match nome:
			"fila":
				_in_fila(Vector3(-1.6, 0.02, 11.2), 1.15, PI)
				await _scatta(nome, Vector3(1.2, 1.35, 17.2), Vector3(1.2, 1.0, 11.2), 40.0)
			"dietro":
				_in_fila(Vector3(-1.6, 0.02, 11.2), 1.15, 0.45)
				await _scatta(nome, Vector3(1.2, 1.45, 17.2), Vector3(1.2, 1.0, 11.2), 40.0)
			"tre":
				for i in chi.size():
					_in_fila(Vector3(0, -30, 0), 2.0, PI)
					_metti(chi[i], Vector3(1.2, 0.02, 11.2), PI + 0.5)
					await _scatta("tre_%s" % chi[i].personaggio, Vector3(1.2, 1.5, 14.2), Vector3(1.2, 1.15, 11.2), 60.0)
			"visiere":
				for i in chi.size():
					_in_fila(Vector3(0, -30, 0), 2.0, PI)
					_metti(chi[i], Vector3(1.2, 0.02, 11.2), PI + 0.6)
					await _scatta("visiera_%s" % chi[i].personaggio, Vector3(1.2, 1.75, 12.5), Vector3(1.2, 1.68, 11.2), 40.0)
			"ombra":
				_in_fila(Vector3(-11.0, 0.02, 3.0), 1.3, PI)
				await _scatta(nome, Vector3(-8.0, 1.7, 18.0), Vector3(-8.0, 1.2, 3.0), 60.0)
			"versioni":        # lo stesso nemico, alla stessa distanza, col corpo intero e con la versione leggera
				for i in [1, 4]:
					_in_fila(Vector3(0, -30, 0), 2.0, PI)
					_metti(chi[i], Vector3(1.2, 0.02, 11.2), PI + 0.5)
					for lontano: float in [5.2, 15.0]:
						for quanto: float in [4.0, Umano.VERSIONE_LEGGERA]:
							for pezzo in chi[i].corpo()._pezzi_di_pelle():
								pezzo.lod_bias = quanto
							await _scatta("versioni_%s_%.0f_%.1f" % [chi[i].personaggio, lontano, quanto], Vector3(1.2, 1.5, 11.2 + lontano),
									Vector3(1.2, 1.15, 11.2), 60.0)
			"folla":        # la vista più pesante del PAESE (`misura_vista`), con tutti e cinque davanti fra i sei e i nove metri
				_metti(_arena.giocatore(), Vector3(-16.6, 0.1, 0.8), 0.0)
				for i in chi.size():
					_metti(chi[i], Vector3(-13.0 + 0.75 * i, 0.02, 0.9 + (i - 2) * 1.5), PI * 0.5)
				await _scatta(nome, Vector3(-19.3, 2.0, 1.6), Vector3(-8.0, 1.3, 0.8), 60.0)
			"podio":        # vuole mappa=palestra, dove ci sono le tribune
				var chi_c_e: Array = _arena.get("_concorrenti")
				for i in chi_c_e.size():
					chi_c_e[i]["punti"] = 100 * (i + 1)
				_arena.set("_tempo", 0.02)
				for i in 150:
					await process_frame
					if i in [40, 60, 80, 100, 120]:
						await RenderingServer.frame_post_draw
						root.get_texture().get_image().save_png("%s/podio_%03d.png" % [_fuori, i])
				print("SCATTATO podio, in festa: %s" % _arena.call("in_festa"))
			"lontano":
				_in_fila(Vector3(-3.0, 0.02, -8.0), 1.5, PI)
				await _scatta(nome, Vector3(0.9, 2.3, 17.0), Vector3(0.9, 1.1, -8.0), 60.0)
	quit()


func _metti(chi: Node3D, dove: Vector3, giro: float) -> void:
	chi.global_position = dove
	chi.rotation.y = giro


func _in_fila(da: Vector3, passo: float, giro: float) -> void:
	var tu := _arena.giocatore()
	_metti(tu, da, 0.0)
	tu.corpo().global_position = da
	tu.corpo().global_rotation.y = giro
	for i in _arena.avversari().size():
		_metti(_arena.avversari()[i], da + Vector3(passo * (i + 1), 0, 0), giro)


func _scatta(nome: String, da: Vector3, verso: Vector3, campo: float) -> void:
	_camera.fov = campo
	_camera.global_position = da
	_camera.look_at(verso)
	_camera.make_current()
	for i in 24:
		for bot: Avversario in _arena.avversari():
			bot.corpo().aggiorna(Vector3.ZERO, true, 0.0, 1.0 / 60.0)
		_arena.giocatore().corpo().aggiorna(Vector3.ZERO, true, 0.0, 1.0 / 60.0)
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_fuori, nome])
	print("SCATTATO %s: %d triangoli, %d disegni" % [nome, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	if nome == "fila":
		for bot: Avversario in _arena.avversari():
			bot.visible = false
		for i in 3:
			await process_frame
		print("SCATTATO %s senza avversari: %d triangoli" % [nome, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		for bot: Avversario in _arena.avversari():
			bot.visible = true
