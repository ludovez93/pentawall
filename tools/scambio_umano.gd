extends SceneTree

## Attrezzo di lavorazione: **lo scambio delle versioni leggere dell'umano** (tappa 19, passo S2, fermata 2). La camera si
## allontana e si riavvicina di due centimetri per volta; a ogni cambio di triangoli salva il fotogramma prima e quello dopo,
## nella stessa posa.
##
##   godot --path . --rendering-method mobile --rendering-driver vulkan --gpu-index 1 --resolution 1748x804 -s tools/scambio_umano.gd -- <cartella> [CHI]


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	await process_frame
	var dove := OS.get_cmdline_user_args()[0]
	var banco = load("res://tools/banco_umano.gd").new()
	var palco := Node3D.new()
	root.add_child(palco)
	palco.add_child(banco.call("_luci"))
	var chi := OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else "TU"
	var corpo := Corpo.crea(chi)
	palco.add_child(corpo)
	corpo.rotation.y = 0.5
	var camera := Camera3D.new()
	camera.fov = 60.0
	camera.current = true
	palco.add_child(camera)
	for i in 34:
		corpo.aggiorna(corpo.global_transform.basis * Vector3(0, 0, -7.0), true, 0.0, 1.0 / 60.0)
		await process_frame
	corpo.set_process(false)
	for verso in ["via", "ritorno"]:
		var prima := -1
		var foto: Image = null
		var d := 2.5 if verso == "via" else 45.0
		while (d <= 45.0 and verso == "via") or (d >= 2.5 and verso == "ritorno"):
			camera.look_at_from_position(Vector3(0, 1.4, d), Vector3(0, 0.95, 0))
			await process_frame
			await RenderingServer.frame_post_draw
			var quanti := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
			if prima >= 0 and quanti != prima:
				var dopo := root.get_texture().get_image()
				print("SCAMBIO %s %s a %.2f m: da %d a %d triangoli (ombra compresa)" % [chi, verso, d, prima, quanti])
				foto.save_png("%s/%s-%s-%05.2f-a.png" % [dove, chi, verso, d])
				dopo.save_png("%s/%s-%s-%05.2f-b.png" % [dove, chi, verso, d])
			prima = quanti
			foto = root.get_texture().get_image()
			d += (0.03 if d < 12.0 else 0.10) * (1.0 if verso == "via" else -1.0)
	quit()
