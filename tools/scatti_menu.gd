extends SceneTree

## Attrezzo di lavorazione: **i menù alle misure del telefono** (tappa 20, passo C2), per metterli accanto ai disegni.
## Apre la Home vera e tocca i bottoni come li tocca chi gioca; ogni scatto si chiama come il suo disegno.
##
## Vuole la finestra, e si ferma se la scheda è la NVIDIA:
##   godot --path . --resolution 874x402 -s tools/scatti_menu.gd -- cartella=<dove> [mappa=paese] [cosa=home,mappa,...]
## `cosa`: home, home-gara, mappa, mappa-gara, impostazioni, audio, informazioni, attrezzi, caricamento, premuti, e i
## passaggi fotogramma per fotogramma: moto-mappa, moto-modo, moto-impostazioni, moto-indietro.

var _o := {}
var _casa: VisieraHome
var _porta: Ingresso


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		_o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	if "NVIDIA" in RenderingServer.get_video_adapter_name().to_upper():
		printerr("scheda NVIDIA: non scatto")
		quit(2)
		return
	print("SCHEDA ", RenderingServer.get_video_adapter_name())
	DirAccess.make_dir_recursive_absolute(_o.get("cartella", "res://scatti"))
	# Le scelte del telefono non si toccano.
	Mappe.file = "user://mappa_scatti.cfg"
	Preferenze.usa("user://preferenze_scatti.cfg")
	Preferenze.ricomincia()
	_lavora()


func _lavora() -> void:
	for cosa: String in String(_o.get("cosa", "home,home-gara,mappa,mappa-gara,impostazioni,audio")).split(","):
		Modalita._scelta = Modalita.SCONTRO
		Mappe.scegli(_o.get("mappa", "paese"))
		await _apri()
		await call("_" + cosa.replace("-", "_"), cosa)
	quit()


func _apri() -> void:
	if is_instance_valid(current_scene):
		current_scene.queue_free()
		await process_frame
	_porta = load("res://scenes/ingresso.tscn").instantiate()
	root.add_child(_porta)
	current_scene = _porta
	await _riposa(0.5)
	_casa = _porta.home()


func _tocca(schermata: Node, nome: String) -> void:
	for b in schermata.get_children():
		if b is Button and String(b.get_meta("nome", "")) == nome:
			(b as Button).pressed.emit()


func _riposa(secondi: float) -> void:
	await create_timer(secondi).timeout


func _scatta(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var dove := "%s/%s%s.png" % [_o.get("cartella", "res://scatti"), nome, _o.get("coda", "")]
	root.get_texture().get_image().save_png(dove)
	print("SCATTO ", dove)


func _moto(nome: String, quanti := 8) -> void:
	for i in quanti:
		await process_frame
		await process_frame
		await _scatta("%s-%02d" % [nome, i])


func _cambia(modo: int) -> void:
	_tocca(_casa, Modalita.parole()[modo])
	await _riposa(0.6)


func _la_mappa() -> VisieraMappa:
	_tocca(_casa, "Mappa")
	await _riposa(1.2)
	return _porta.get("_scelta")


func _le_impostazioni() -> VisieraImpostazioni:
	_tocca(_casa, "Impostazioni")
	await _riposa(0.6)
	return _porta.get("_impostazioni")


func _home(nome: String) -> void:
	await _scatta(nome)


func _home_gara(nome: String) -> void:
	await _cambia(Modalita.GARA)
	await _scatta(nome)


func _mappa(nome: String) -> void:
	await _la_mappa()
	await _scatta(nome)


func _mappa_gara(nome: String) -> void:
	await _cambia(Modalita.GARA)
	await _la_mappa()
	await _scatta(nome)


func _impostazioni(nome: String) -> void:
	var s := await _le_impostazioni()
	(s.get("_mira") as CursoreVisiera).valore = 0.65
	await _scatta(nome)


func _audio(nome: String) -> void:
	var s := await _le_impostazioni()
	_tocca(s, "Audio")
	for i in 3:
		((s.get("_volumi") as Array)[i] as CursoreVisiera).valore = [0.55, 0.80, 0.70][i]
	await _riposa(0.4)
	await _scatta(nome)


func _informazioni(nome: String) -> void:
	var s := await _le_impostazioni()
	_tocca(s, "Informazioni")
	await _riposa(0.4)
	await _scatta(nome)


func _attrezzi(nome: String) -> void:
	var s := await _le_impostazioni()
	_tocca(s, "Informazioni")
	for i in VisieraImpostazioni.TOCCHI_PER_APRIRE:
		_tocca(s, "Versione")
	await _riposa(0.4)
	await _scatta(nome)


func _caricamento(nome: String) -> void:
	_tocca(_casa, "GIOCA")
	await _riposa(0.4)
	(_porta.get("_caricamento") as VisieraCaricamento).avanti(0.64)
	await _scatta(nome)


func _moto_modo(nome: String) -> void:
	_tocca(_casa, "Gara")
	await _moto(nome)


func _moto_mappa(nome: String) -> void:
	var s := await _la_mappa()
	_tocca(s, "L’arena")
	await _moto(nome, 11)


func _moto_impostazioni(nome: String) -> void:
	_tocca(_casa, "Impostazioni")
	await _moto(nome)


func _moto_indietro(nome: String) -> void:
	var s := await _le_impostazioni()
	_tocca(s, "Indietro")
	await _moto(nome)
