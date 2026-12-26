extends SceneTree

## Attrezzo di lavorazione: **gli avversari veri seguiti da vicino mentre giocano** (tappa 19, S3). La partita va da sola,
## chi gioca sta fuori; una camera segue ognuno di fianco e di tre quarti per qualche secondo: come corrono, si fermano,
## schivano e tirano i corpi di statura diversa.
##
##   godot --path . --rendering-method mobile --rendering-driver vulkan --gpu-index 1 --fixed-fps 60 --write-movie x.avi \
##       -s tools/segui_i_bot.gd [-- mappa=paese secondi=6]


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	var secondi := 6.0
	Arena.mappa = "paese"
	for q in OS.get_cmdline_user_args():
		if q.begins_with("mappa="):
			Arena.mappa = q.trim_prefix("mappa=")
		if q.begins_with("secondi="):
			secondi = float(q.trim_prefix("secondi="))
	Arena.modo_partita = true
	Modalita._scelta = Modalita.SCONTRO
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	for i in 420:
		await process_frame
		if i > 60 and float(arena.conto_alla_rovescia()) <= 0.0:
			break
	for nodo in arena.find_children("*", "CanvasLayer", true, false):
		(nodo as CanvasLayer).visible = false
	var camera := Camera3D.new()
	camera.fov = 50.0
	root.add_child(camera)
	camera.make_current()
	for bot: Avversario in arena.avversari():
		print("SCENA %s da %d" % [bot.personaggio, Engine.get_process_frames()])
		var dove := bot.global_position
		var lato := 1.0
		for i in int(secondi * 60.0):
			if i % 150 == 0:
				lato = -lato
			var testa := bot.global_position + Vector3(0, 1.1, 0)
			dove = dove.lerp(bot.global_position, 0.12)
			var voluta := dove + Vector3(0, 1.5, 0) + Basis(Vector3.UP, 0.7 * lato) * Vector3(0, 0, 3.4)
			# Se in mezzo c'è un muro ci si mette davanti al muro.
			var q := PhysicsRayQueryParameters3D.create(testa, voluta, Strati.SOLIDO)
			var preso := arena.get_world_3d().direct_space_state.intersect_ray(q)
			camera.global_position = voluta if preso.is_empty() else (preso["position"] as Vector3).lerp(testa, 0.12)
			camera.look_at(testa)
			await process_frame
	quit()
