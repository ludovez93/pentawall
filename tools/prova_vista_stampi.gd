extends SceneTree

## **La tabella di vista di una mappa a stampi, controllata a immagini** (tappa 19): da camere a caso, messe come le mette il
## gioco, la stessa scena con la tabella e senza. Se sono uguali, la tabella non spegne niente di quello che si vede. Vuole la
## finestra:  godot --path . --rendering-method mobile -s tools/prova_vista_stampi.gd -- mappa=paese [camere=300] [cartella=<dove>]

const Cuoco := preload("res://tools/cuoci_vista.gd")
## Quanti punti diversi si perdonano, su trecentocinquantamila: una finestra in fondo a una via.
const PERDONATI := 300


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	Arena.mappa = Mappe.da_riga()
	# L'acqua del fiume scorre col tempo del motore: qui sta ferma, o due foto della stessa cosa sarebbero diverse.
	ProjectSettings.set_setting("rendering/limits/time/time_rollover_secs", 0.0001)
	var camere := 300
	var cartella := ""
	for a in Mappe.argomenti():
		if a.begins_with("camere="):
			camere = int(a.trim_prefix("camere="))
		elif a.begins_with("cartella="):
			cartella = a.trim_prefix("cartella=")
	var vetrina := SubViewport.new()
	vetrina.size = Vector2i(874, 402)
	vetrina.own_world_3d = true
	vetrina.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vetrina)
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	vetrina.add_child(arena)
	for i in 20:
		await process_frame
		await physics_frame
	var caso := RandomNumberGenerator.new()
	caso.seed = 77
	# Dentro a una casa vuota il gioco guarda da dove il muro finisce (`Arena.camera_dentro`): qui quelle camere non contano.
	var occhi := PackedVector3Array(Array(Cuoco.camere_a_caso(arena, camere * 2, caso)).filter(func(p: Vector3) -> bool:
			return not Arena.case_vuote.any(func(casa: AABB) -> bool: return casa.grow(0.1).has_point(p))).slice(0, camere))
	arena.process_mode = Node.PROCESS_MODE_DISABLED
	var viste := Vista.di(arena)
	for v in viste:
		v.set_process(false)
	for c in arena.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	# Chi si muove da solo (acqua, bandiere, sfere) farebbe differenza: restano le case e le foglie.
	for m in arena.find_children("*", "VisualInstance3D", true, false):
		if not (m is MeshInstance3D and (m as MeshInstance3D).mesh != null and (m as MeshInstance3D).mesh.has_meta(Vestito.COTTO)):
			(m as VisualInstance3D).visible = false
	var camera := Camera3D.new()
	camera.fov = 60.0
	camera.far = 600.0
	vetrina.add_child(camera)
	camera.current = true
	var male := 0
	var peggio := 0
	var triangoli := [0, 0]
	for k in occhi.size():
		camera.global_position = occhi[k]
		camera.rotation = Vector3(caso.randf_range(-0.5, 0.35), caso.randf_range(0.0, TAU), 0.0)
		var foto: Array[Image] = []
		for con in [true, false]:
			for v in viste:
				v.mostra(v.da_qui(occhi[k]) if con else v.tutti())
			await process_frame
			await RenderingServer.frame_post_draw
			foto.append(vetrina.get_texture().get_image())
			triangoli[0 if con else 1] += RenderingServer.viewport_get_render_info(vetrina.get_viewport_rid(),
					RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
		var diversi := _diversi(foto[0], foto[1])
		peggio = maxi(peggio, diversi)
		if diversi > PERDONATI:
			male += 1
			print("  NO   da %s, girata di %.0f: %d punti diversi" % [occhi[k].snappedf(0.1), rad_to_deg(camera.rotation.y), diversi])
			if cartella != "" and male <= 8:
				foto[0].save_png("%s/vista-%d-con.png" % [cartella, k])
				foto[1].save_png("%s/vista-%d-senza.png" % [cartella, k])
	print("%d camere: %d con più di %d punti diversi, al peggio %d; triangoli in media %d con la tabella, %d senza" % [occhi.size(), male,
			PERDONATI, peggio, triangoli[0] / occhi.size(), triangoli[1] / occhi.size()])
	print("%d errori" % male)
	quit(1 if male > 0 else 0)


## I punti in cui le due immagini si vedono diverse. La differenza la fa l'immagine, e si conta quello che resta.
func _diversi(a: Image, b: Image) -> int:
	a.convert(Image.FORMAT_RGB8)
	b.convert(Image.FORMAT_RGB8)
	var una := a.get_data()
	var altra := b.get_data()
	if una == altra:
		return 0
	var n := 0
	for i in range(0, una.size(), 3):
		if absi(una[i] - altra[i]) + absi(una[i + 1] - altra[i + 1]) + absi(una[i + 2] - altra[i + 2]) > 24:
			n += 1
	return n
