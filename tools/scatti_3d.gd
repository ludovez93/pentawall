extends SceneTree
## Scatti fissi per il confronto prima/dopo: stesse inquadrature, avversari fermi.
##   godot_console --path . --resolution 1280x585 -s tools/scatti_3d.gd -- <etichetta> [quali]

const FILA := Vector3(14.0, 0.0, -25.5)
const CARTELLA := "res://scatti"
## posto, giro, pendenza, avversari [avanti, destra, giro]
const POSTI := {
	"a": [Vector3(14.55, 0.05, -32.75), 190.0, -4.0, [[7.0, 2.6, 30.0], [15.0, 1.2, 200.0]]],
	"b": [Vector3(-29.1, 0.05, -9.7), 80.0, -4.0, [[6.0, 1.8, 160.0], [14.0, 3.5, 20.0]]],
	"c": [Vector3(3.0, 0.05, -21.5), 180.0, -6.0, [[9.0, 2.5, 10.0], [30.0, 3.0, 0.0]]],
	"d": [Vector3(-35.15, 0.05, -35.15), 225.0, -4.0, [[15.0, 1.5, 0.0], [30.0, 2.0, 0.0]]],
	"e": [Vector3(20.6, 0.05, 4.85), 290.0, -3.0, [[8.0, 2.2, 180.0]]],
	"f": [Vector3(-3.0, -1.95, 9.5), 20.0, -4.0, [[5.0, 2.2, 10.0]]],
}


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	var argomenti := OS.get_cmdline_user_args()
	var etichetta := argomenti[0] if argomenti.size() > 0 else "prova"
	var quali := argomenti[1] if argomenti.size() > 1 else "abcdef"
	seed(7)
	Aspetto._scelta = Aspetto.GONFIABILE
	DirAccess.make_dir_recursive_absolute(CARTELLA)
	Arena.modo_partita = true
	if not OS.get_environment("SCALA").is_empty():
		root.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		root.scaling_3d_scale = float(OS.get_environment("SCALA"))
	var nasce := Time.get_ticks_msec()
	var arena: Node = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	print("nata in ", Time.get_ticks_msec() - nasce, " ms")
	var scadenza := Time.get_ticks_msec() + 12000
	while Time.get_ticks_msec() < scadenza and float(arena.call("conto_alla_rovescia")) > 0.0:
		await process_frame
	await _riposa(20)
	arena.set("_finita", true)
	(arena.get("_comandi") as CanvasLayer).visible = false
	var giocatore: Giocatore = arena.call("giocatore")
	var avversari: Array = arena.call("avversari")
	for bot: Avversario in avversari:
		bot.bersaglio = null
		bot.caccia = false
		bot.set_physics_process(false)
	var togli := OS.get_environment("TOGLI")
	for n in arena.get_children():
		if n is WorldEnvironment and togli.contains("bagliore"):
			(n as WorldEnvironment).environment.glow_enabled = false
	if togli.contains("msaa"):
		root.msaa_3d = Viewport.MSAA_DISABLED
	if togli.contains("fuori"):
		for n in arena.find_children("fuori*", "MeshInstance3D", true, false):
			(n as Node3D).visible = false
	for q in quali:
		if q == "g" or q == "h":
			await _in_fila(q, etichetta, giocatore, avversari)
			continue
		var p: Array = POSTI[q]
		giocatore.global_position = p[0]
		giocatore.velocity = Vector3.ZERO
		giocatore.punta(p[1], p[2])
		var avanti := Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(p[1]))
		var destra := avanti.cross(Vector3.UP)
		for i in avversari.size():
			var bot: Avversario = avversari[i]
			bot.velocity = Vector3.ZERO
			if i < p[3].size():
				var d: Array = p[3][i]
				var dove: Vector3 = p[0] + avanti * d[0] + destra * d[1]
				var giu := PhysicsRayQueryParameters3D.create(dove + Vector3.UP * 3.0, dove + Vector3.DOWN * 4.0,
						Strati.SOLIDO)
				var tocco := bot.get_world_3d().direct_space_state.intersect_ray(giu)
				bot.global_position = tocco["position"] if not tocco.is_empty() else dove
				bot.rotation.y = deg_to_rad(p[1] + 180.0 + d[2])
			else:
				bot.global_position = Vector3(0, -40, 0)
		await _riposa(40)
		if not OS.get_environment("MISURA").is_empty():
			var rid := root.get_viewport_rid()
			RenderingServer.viewport_set_measure_render_time(rid, true)
			await _riposa(20)
			var gpu: Array[float] = []
			var cpu: Array[float] = []
			for i in 90:
				await process_frame
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
				cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid))
			gpu.sort()
			cpu.sort()
			print("  ", etichetta, "-", q, " gpu mediana %.2f ms  cpu disegno %.2f ms" % [gpu[45], cpu[45]])
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s-%s.png" % [CARTELLA, etichetta, q])
		if OS.get_environment("SPARA") == q:
			# Lo sparo: la canna scende sulla mira e si accende il lampo.
			giocatore.spara()
			for k in 3:
				await _riposa(2)
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("%s/%s-%s-sparo%d.png" % [CARTELLA, etichetta, q, k])
		print("  ", etichetta, "-", q, " disegni=", RenderingServer.get_rendering_info(
				RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " triangoli=",
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	quit()


## I sei in fila, di schiena (g) o di faccia (h), da una camera ferma a cinque metri e mezzo.
func _in_fila(q: String, etichetta: String, giocatore: Giocatore, avversari: Array) -> void:
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.fov = 34.0
	camera.position = FILA + Vector3(0.0, 1.7, -7.5)
	camera.look_at(FILA + Vector3(0.0, 0.95, 0.0))
	camera.current = true
	var giro := 180.0 if q == "g" else 0.0
	giocatore.global_position = FILA + Vector3(3.3, 0.05, 0.0)
	giocatore.velocity = Vector3.ZERO
	giocatore.punta(giro, 0.0)
	for i in avversari.size():
		var bot: Avversario = avversari[i]
		bot.global_position = FILA + Vector3(2.0 - 1.32 * i, 0.05, 0.0)
		bot.rotation.y = deg_to_rad(giro)
	await _riposa(50)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s-%s.png" % [CARTELLA, etichetta, q])
	print("  ", etichetta, "-", q)
	camera.current = false
	camera.queue_free()
	giocatore.camera().current = true


func _riposa(fotogrammi: int) -> void:
	for i in fotogrammi:
		await process_frame
