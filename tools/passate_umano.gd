extends SceneTree

## Attrezzo di lavorazione: l'umano con addosso tutto quello che il gioco gli mette (tappa 19, passo S2): contorno
## acceso del nemico, radar dietro un muro, FANTASMA, puntini di quando la camera gli è addosso. E le versioni leggere
## che Godot ha fatto importando il file.
##
##   godot --path . --rendering-method mobile --rendering-driver vulkan --gpu-index 1 --resolution 1500x620 -s tools/passate_umano.gd -- uscita.jpg


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	await process_frame
	var banco = load("res://tools/banco_umano.gd").new()
	var palco := Node3D.new()
	root.add_child(palco)
	palco.add_child(banco.call("_luci"))
	palco.add_child(banco.call("_pavimento"))
	var corpi: Array[Corpo] = []
	for i in 5:
		var corpo := Corpo.crea("TU")
		palco.add_child(corpo)
		corpo.position = Vector3(-3.6 + i * 1.8, 0, 0)
		corpo.rotation.y = PI - 0.35
		corpi.append(corpo)
	for voce in corpi[1].contorni(Color(0.03, 0.03, 0.06), Color(0.60, 1.0, 0.24), 0.35):
		(voce["materiale"] as BaseMaterial3D).grow_amount = 0.034 * float(voce["quota"])
	corpi[2].radar(true, Color(0.60, 1.0, 0.24))
	corpi[2].aggiorna_la_sagoma(6.0, true)
	var muro := MeshInstance3D.new()
	var forma := BoxMesh.new()
	forma.size = Vector3(1.3, 1.3, 0.1)
	muro.mesh = forma
	muro.position = Vector3(0, 0.65, 0.9)
	palco.add_child(muro)
	corpi[3].fantasma(true)
	corpi[4].prepara_a_diradarsi()
	var camera := Camera3D.new()
	camera.fov = 26.0
	palco.add_child(camera)
	camera.look_at_from_position(Vector3(0, 1.3, 8.2), Vector3(0, 0.95, 0))
	camera.current = true
	for i in 40:
		for corpo in corpi:
			corpo.aggiorna(Vector3.ZERO, true, 0.0, 1.0 / 60.0)
		await process_frame
	corpi[4].dirada(1.0)
	for rado: BaseMaterial3D in (corpi[4].get("_radi") as Dictionary).values():
		rado.distance_fade_min_distance = 7.6
		rado.distance_fade_max_distance = 9.2
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0], 0.93)
	for nodo in corpi[0].find_children("*", "MeshInstance3D", true, false):
		var mesh := (nodo as MeshInstance3D).mesh
		var dati := RenderingServer.mesh_get_surface(mesh.get_rid(), 0)
		var pieni := int(dati["index_count"]) / 3
		var largo := 2 if int(dati["vertex_count"]) < 65536 else 4
		var leggeri := []
		for voce in dati.get("lods", []):
			leggeri.append("%d (spigolo %.3f)" % [(voce["index_data"] as PackedByteArray).size() / largo / 3, voce["edge_length"]])
		print("LEGGERE %s: %d triangoli, %d vertici; %s" % [nodo.name, pieni, dati["vertex_count"], ", ".join(leggeri)])
	quit()
