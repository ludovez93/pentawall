extends SceneTree

## Attrezzo di lavorazione: **la camera dietro all'umano**, nei momenti che contano (tappa 19, passo S2, fermata 2): partenza,
## corsa, vicolo, salto, spalle al muro, terrazza, mira in su e in giù. Dice quanto è alto il corpo sullo schermo, dove
## sta il casco e se copre il mirino.
##
##   godot --path . --rendering-method mobile --rendering-driver vulkan --gpu-index 1 --fixed-fps 60 --resolution 874x402 \
##       -s tools/scatti_camera_umano.gd -- <cartella> <etichetta>

## nome, dove, giro, pendenza, leva, secondi di leva, salta
const MOMENTI := [
	["partenza", Vector3(0.9, 0.1, 14.0), 3.0, 2.5, Vector2.ZERO, 0.5, false],
	["corsa", Vector3(0.9, 0.1, 14.0), 3.0, 0.0, Vector2(0, 1), 0.72, false],
	["di_lato", Vector3(-4.0, 0.1, 12.0), 3.0, 0.0, Vector2(1, 0), 0.62, false],
	["vicolo", Vector3(-11.3, 0.1, -9.25), -92.0, 1.5, Vector2.ZERO, 0.5, false],
	["salto", Vector3(0.9, 0.1, 14.0), 3.0, 0.0, Vector2(0, 1), 0.80, true],
	["spalle_al_muro", Vector3(-10.6, 0.1, 9.0), -118.0, 0.0, Vector2(0, -1), 1.2, false],
	["terrazza", Vector3(7.0, 3.7, -11.6), 163.0, -8.0, Vector2.ZERO, 0.5, false],
	["mira_su", Vector3(0.9, 0.1, 14.0), 3.0, 24.0, Vector2.ZERO, 0.5, false],
	["scalone", Vector3(7.2, 0.1, -2.2), 0.0, 6.0, Vector2(0, 1), 0.62, false],
]


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	var a := OS.get_cmdline_user_args()
	Arena.mappa = "paese"
	Arena.modo_partita = true
	Modalita._scelta = Modalita.SCONTRO
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	for i in 420:
		await process_frame
		if i > 60 and float(arena.conto_alla_rovescia()) <= 0.0:
			break
	for i in arena.avversari().size():
		var bot: Avversario = arena.avversari()[i]
		bot.bersaglio = null
		bot.set_physics_process(false)
		bot.global_position = Vector3(0, -40.0 - 4.0 * i, 0)
	(arena.avversari()[0] as Node3D).global_position = Vector3(6.1, 0.02, 3.6)
	var tu := arena.giocatore()
	var finti = load("res://tools/banco_umano.gd").Finti.new()
	root.add_child(finti)
	tu.set("comandi", finti)
	for m: Array in MOMENTI:
		finti.leva = Vector2.ZERO
		tu.global_position = m[1]
		tu.velocity = Vector3.ZERO
		tu.punta(m[2], m[3])
		for i in 45:
			await process_frame
		finti.leva = m[4]
		for i in int(float(m[5]) * 60.0):
			if m[6] and i == 28:
				tu.salta()
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%s-%s.jpg" % [a[0], m[0], a[1]], 0.93)
		var c := tu.camera()
		var s := tu.corpo().get("_scheletro") as Skeleton3D
		var testa := s.global_transform * s.get_bone_global_pose(s.find_bone("head"))
		var cima := c.unproject_position(testa.origin + Vector3(0, 0.24, 0))
		var casco := c.unproject_position(testa * Vector3(0, 0.07, 0.03))
		var piedi := c.unproject_position(tu.corpo().global_position)
		var vista := root.get_visible_rect().size
		print("CAMERA %s %-15s corpo %2.0f%% dello schermo, piedi al %3.0f%%, casco a (%2.0f%%, %2.0f%%), dal mirino %2.0f%% dell'altezza, casco largo %.1f%%, braccio %.2f" % [a[1], m[0],
				absf(piedi.y - cima.y) / vista.y * 100.0, piedi.y / vista.y * 100.0, casco.x / vista.x * 100.0, casco.y / vista.y * 100.0,
				casco.distance_to(vista * 0.5) / vista.y * 100.0,
				0.31 / c.global_position.distance_to(testa.origin) / (2.0 * tan(deg_to_rad(c.fov * 0.5))) * 100.0, (tu.get("_braccio") as SpringArm3D).get_hit_length()])
	quit()
