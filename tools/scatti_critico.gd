extends SceneTree

## Scatti di quello che ha trovato il secondo critico (tappa 20, passo D), nel gioco vero e a misura di telefono.
##   godot --path . --resolution 874x402 --rendering-method mobile --rendering-driver vulkan --gpu-index 1
##       -s tools/scatti_critico.gd -- <cartella> <scena> [<scena> ...] [mappa=paese]
## Le scene: `partenza`, `fine`, `dorata`, `freccia`.

var _cartella := ""
var _arena: Arena
var _comandi: Comandi


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	var argomenti := Mappe.argomenti()
	_cartella = argomenti[0]
	DirAccess.make_dir_recursive_absolute(_cartella)
	Preferenze.usa("user://scatti_critico.cfg")
	Preferenze.ricomincia()
	Arena.mappa = Mappe.da_riga()
	Arena.modo_partita = true
	_arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(_arena)
	while not bool(_arena.get("_sfida")):
		await process_frame
	_comandi = _arena.comandi()
	for scena in argomenti.slice(1):
		print(scena)
		await call("_scena_" + scena)
	quit()


# ------------------------------------------------------------------ le scene

func _scena_partenza() -> void:
	await _parti(Modalita.SCONTRO)
	await _secondi(0.5)
	await _scatta("partenza-1")
	await _corri(1.0)
	await _scatta("partenza-2-dopo-un-secondo")


func _scena_fine() -> void:
	await _parti(Modalita.GARA)
	_arena.set("_tempo", 0.1)
	await _finche(func() -> bool: return _comandi.fine_aperta())
	await _secondi(0.7)
	await _scatta("fine-1-dorme")
	await _secondi(1.0)
	await _scatta("fine-2-sveglia")


## Uno ha tutti i colori; un altro segna la dorata senza averli; poi quello che li ha chiude.
func _scena_dorata() -> void:
	await _parti(Modalita.PALLA)
	_via_gli_altri()
	await _secondi(1.0)
	var palle := _arena.palle()
	var quarzo := _arena.avversari()[1]
	var lampo := _arena.avversari()[2]
	for i in 5:
		_arena._righe_di(_arena.avversari()[i])["punti"] = 125 + 50 * i
	_arena._righe_di(quarzo)["punti"] = 25
	_arena._righe_di(quarzo)["segnate"] = [0, 1, 2, 3, 4]
	_arena._su_palla_in_porta(palle.palle()[5], quarzo)
	await _secondi(0.8)
	await _scatta("dorata-1-tutti-i-colori")
	await _secondi(3.0)
	_arena._su_palla_in_porta(palle.dorata(), lampo)
	await _secondi(0.8)
	await _scatta("dorata-2-gli-mancano")
	await _secondi(3.0)
	_arena._su_palla_in_porta(palle.dorata(), _arena.giocatore())
	await _secondi(0.6)
	await _scatta("dorata-3-ti-mancano")
	await _secondi(3.0)
	_arena._su_palla_in_porta(palle.dorata(), quarzo)
	await _secondi(0.8)
	await _scatta("dorata-4-la-fine")
	await _finche(func() -> bool: return _comandi.fine_aperta())
	await _secondi(1.6)
	await _scatta("dorata-5-classifica")
	await _parti(Modalita.GARA)
	_arena._righe_di(_arena.avversari()[1])["bandiere"] = 6
	_arena._bandiera_toccata(2, 6)
	await _secondi(0.6)
	_arena.set("_tempo", 0.05)
	await _finche(func() -> bool: return bool(_arena.get("_finita")))
	await _secondi(0.7)
	await _scatta("dorata-6-gara-scaduta")


## La gara dalla griglia, come nella foto del critico, seguendo la freccia; e la porta della PALLA dietro a un muro.
func _scena_freccia() -> void:
	await _parti(Modalita.GARA)
	_via_gli_altri()
	await _secondi(1.2)
	await _scatta("freccia-1-griglia")
	for i in 5:
		await _segui_la_freccia(1.5)
		await _scatta("freccia-%d" % (i + 2))


func _segui_la_freccia(quanto: float) -> void:
	var passati := 0.0
	var mezzo := _comandi._disegno.size * 0.5
	while passati < quanto:
		var passo := root.get_process_delta_time()
		passati += passo
		var freccia := _comandi.dove_la_freccia()
		var storto := atan2(freccia.x - mezzo.x, mezzo.y - freccia.y) if freccia != Vector2.INF else 0.0
		_arena.giocatore().gira(-clampf(storto * 0.2, -3.0 * passo, 3.0 * passo), 0.0)
		_comandi.set("_movimento", Vector2(0, -1.0 if absf(storto) < 0.6 else -0.4))
		await process_frame
	_comandi.set("_movimento", Vector2.ZERO)


# ------------------------------------------------------------------ gli attrezzi

func _parti(modo: int) -> void:
	_arena.imposta_modalita(modo)
	_arena.rigioca()
	_arena.set("_conto", 0.05)
	await _finche(func() -> bool: return (_arena.get("_in_arrivo") as Array).is_empty() and _arena.conto_alla_rovescia() <= 0.0)


## Gli avversari lontani e fermi: chi guarda una scritta non deve prendere colpi.
func _via_gli_altri() -> void:
	for chi in _arena.avversari():
		chi.process_mode = Node.PROCESS_MODE_DISABLED
		chi.global_position = Vector3(0, -80, 0)


func _corri(quanto: float) -> void:
	var passati := 0.0
	while passati < quanto:
		_comandi.set("_movimento", Vector2(0, -1))
		await process_frame
		passati += root.get_process_delta_time()
	_comandi.set("_movimento", Vector2.ZERO)


func _finche(che: Callable, secondi := 20.0) -> void:
	var passati := 0.0
	while passati < secondi and not che.call():
		passati += root.get_process_delta_time()
		await process_frame


func _secondi(quanti: float) -> void:
	await _finche(func() -> bool: return false, quanti)


func _scatta(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var immagine := root.get_texture().get_image()
	immagine.save_jpg("%s/%s.jpg" % [_cartella, nome], 0.92)
	print("  ", nome, "  ", immagine.get_width(), "x", immagine.get_height())
