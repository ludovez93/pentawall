extends SceneTree

## **La camera con le spalle al muro** (tappa 18, passo 7): chi gioca messo nei punti dove la camera
## non ha spazio dietro, e uno scatto per punto. In ognuno si sta fermi due terzi di secondo, che
## è il tempo in cui la camera si assesta. Stampa se il personaggio si vede (`personaggio_in_vista.gd`).
##
## Uso (vuole la finestra):
##   godot --path . --resolution 874x402 --fixed-fps 60 -s tools/scatti_camera.gd
##       -- mappa=piana cartella=<dove> punti=<file.json>
## `punti`: `{"nome": [x, y, z, giro, pendenza]}`. Il primo scatto, `via`, è la partita com'è al VIA.

const InVista := preload("res://tools/personaggio_in_vista.gd")


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	Arena.mappa = Mappe.da_riga()
	var cartella := "res://scatti"
	var punti := {"via": []}
	for a in Mappe.argomenti():
		if a.begins_with("cartella="):
			cartella = a.trim_prefix("cartella=")
		elif a.begins_with("punti="):
			punti.merge(JSON.parse_string(FileAccess.get_file_as_string(a.trim_prefix("punti="))))
	Arena.modo_partita = true
	Modalita._scelta = Modalita.SCONTRO
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	while arena.conto_alla_rovescia() > 0.0 or arena.avversari().size() < Arena.NOMI.size():
		await process_frame
	var tu := arena.giocatore()
	for bot in arena.avversari():
		bot.process_mode = Node.PROCESS_MODE_DISABLED
		bot.global_position = Vector3(0, -80, 0)
	# Il cartello del VIA ha il tempo di spegnersi.
	for i in 120:
		await process_frame
	for nome: String in punti:
		var p: Array = punti[nome]
		if not p.is_empty():
			tu.global_position = Vector3(float(p[0]), float(p[1]) + 0.02, float(p[2]))
			tu.ferma()
			tu.punta(float(p[3]), float(p[4]))
			tu.reset_physics_interpolation()
		for i in 40:
			await physics_frame
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s-%s.png" % [cartella, Arena.mappa, nome])
		var b := tu.get("_braccio") as SpringArm3D
		var no := InVista.perche_no(tu)
		print("%s-%s: braccio %.2f m, spalla %s, giro %.0f, in %s: %s" % [Arena.mappa, nome, b.get_hit_length(),
				b.position.snappedf(0.01), fposmod(rad_to_deg(tu.rotation.y), 360.0), tu.global_position.snappedf(0.01),
				"si vede" if no == "" else "non si vede, " + no])
	quit()
