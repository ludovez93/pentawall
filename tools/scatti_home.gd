extends SceneTree

## Attrezzo di lavorazione: **la Home alle misure del telefono** (tappa 13; rifatto alla tappa 18, passo 6):
## su ognuna delle mappe, con la scelta aperta, in GARA e nella PALLA, mentre si prepara e coi cinque tocchi;
## poi GIOCA e uno scatto della partita, perché le due cose devono sembrare lo stesso gioco.
##
## Vuole la finestra:
##   godot --path . --resolution 874x402 -s tools/scatti_home.gd -- [cartella=<dove>] [fascia] [solo=piana]
## Con `fascia` disegna sopra la fascia sicura dell'iPhone (62 punti ai lati, 20 sotto) e l'isola.

var _cartella := "res://scatti"
var _solo := ""
var _fascia := false
var _home: Ingresso


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	for a in Mappe.argomenti():
		if a.begins_with("cartella="):
			_cartella = a.trim_prefix("cartella=")
		elif a.begins_with("solo="):
			_solo = a.trim_prefix("solo=")
		elif a == "fascia":
			_fascia = true
	DirAccess.make_dir_recursive_absolute(_cartella)
	# La scelta del telefono non si tocca.
	Mappe.file = "user://mappa_scatti.cfg"
	Modalita._scelta = Modalita.SCONTRO
	for mappa in Mappe.pronte():
		if _solo != "" and mappa != _solo:
			continue
		Mappe.scegli(mappa)
		await _apri()
		if mappa == Mappe.DI_SERIE:
			await _riposa(30)
			await _scatta("si-prepara")
		await _pronta()
		await _scatta(mappa)
		if mappa == "piana":
			# I due estremi del giro della camera.
			for quando in [3.5, 10.5]:
				_home.set("_tempo", quando)
				await _riposa(2)
				await _scatta("%s-giro-%02d" % [mappa, int(quando)])
			_home.call("_scegli_la_mappa")
			await _riposa(40)
			await _scatta("scelta")
			(_home.get("_scelta") as SceltaMappa)._tocca("")
			await _riposa(30)
			for modo in [Modalita.GARA, Modalita.PALLA]:
				((_home.get("_modalita") as Array)[modo] as Button).pressed.emit()
				await _pronta()
				await _scatta(Modalita.NOMI[modo].to_lower())
			((_home.get("_modalita") as Array)[Modalita.SCONTRO] as Button).pressed.emit()
			for i in Ingresso.TOCCHI_PER_APRIRE:
				_home.call("_tocco")
			await _pronta()
			await _scatta("cinque-tocchi")
			_home.call("_comincia")
			await _riposa(20)
			while (current_scene as Arena).conto_alla_rovescia() > 0.0:
				await process_frame
			# Dopo il lampeggio dell'ingresso in campo.
			while (current_scene as Arena).giocatore().immune():
				await process_frame
			await _riposa(10)
			await _scatta("partita")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Mappe.file))
	quit()


func _apri() -> void:
	if is_instance_valid(current_scene):
		current_scene.queue_free()
		await process_frame
	_home = load("res://scenes/ingresso.tscn").instantiate()
	root.add_child(_home)
	current_scene = _home


func _pronta() -> void:
	while _home.get("_arena_pronta") == null:
		await process_frame
	await _riposa(4)


func _riposa(fotogrammi: int) -> void:
	for i in fotogrammi:
		await process_frame


func _scatta(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var immagine := root.get_texture().get_image()
	if _fascia:
		immagine.convert(Image.FORMAT_RGBA8)
		var punto := immagine.get_height() / 402.0
		var alto := immagine.get_height()
		var largo := immagine.get_width()
		for r: Rect2i in [Rect2i(0, 0, int(62 * punto), alto), Rect2i(largo - int(62 * punto), 0, int(62 * punto), alto),
				Rect2i(0, alto - int(20 * punto), largo, int(20 * punto))]:
			var velo := Image.create_empty(r.size.x, r.size.y, false, Image.FORMAT_RGBA8)
			velo.fill(Color(1, 0, 0, 0.22))
			immagine.blend_rect(velo, Rect2i(Vector2i.ZERO, r.size), r.position)
		var isola := Image.create_empty(int(37 * punto), int(126 * punto), false, Image.FORMAT_RGBA8)
		isola.fill(Color(0, 0, 0, 1))
		immagine.blend_rect(isola, Rect2i(Vector2i.ZERO, isola.get_size()), Vector2i(int(11 * punto), int(138 * punto)))
	immagine.save_png("%s/home-%s.png" % [_cartella, nome])
	print("scatto: ", nome)
