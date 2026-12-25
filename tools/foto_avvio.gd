extends SceneTree

## Attrezzo di lavorazione: **l'immagine che si vede mentre il gioco si scarica** (tappa 18, passo 6). È la
## Home vera senza la mappa e senza i comandi — il nome e il personaggio, sul navy chiaro dell'interfaccia — così
## quando il gioco è pronto le cose compaiono attorno a quello che c'è già. Si rilancia se cambia il
## personaggio o il posto del titolo.
##
## Vuole la finestra:
##   godot --path . --resolution 1092x502 -s tools/foto_avvio.gd

const DOVE := "res://assets/home/avvio.png"


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	var home: Ingresso = load("res://scenes/ingresso.tscn").instantiate()
	root.add_child(home)
	await process_frame
	# Una mappa che non c'è: il fondo resta del colore dell'interfaccia.
	Fondale.mostra(home.get("_fondale"), "")
	for figlio in home.get_children():
		if figlio is TextureRect:
			(figlio as TextureRect).visible = false
	var comandi: Control = home.get("_comandi")
	for i in comandi.get_child_count():
		# I primi tre sono il nome, il filo e la riga: quelli restano.
		(comandi.get_child(i) as Control).visible = i < 3
	home.set("_tempo", 0.0)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var immagine := root.get_texture().get_image()
	immagine.convert(Image.FORMAT_RGB8)
	immagine.save_png(DOVE)
	print("%s: %d KB" % [DOVE, FileAccess.get_file_as_bytes(DOVE).size() / 1024])
	quit()
