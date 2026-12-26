extends SceneTree

## Scatti di quello che ha trovato il secondo critico (tappa 20, passo D), nel gioco vero e a misura di telefono.
##   godot --path . --resolution 874x402 --rendering-method mobile --rendering-driver vulkan --gpu-index 1
##       -s tools/scatti_critico.gd -- <cartella> <scena> [<scena> ...] [mappa=paese]
## Le scene: `partenza`, `fine`, `dorata`, `freccia`, `cerchio`, `rallentato`, `scritta`, `pari`, `menu`.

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


## «Mira al cerchio bianco», col cerchio in vista.
func _scena_cerchio() -> void:
	for quale in ["corri", "spara"]:
		Preferenze.segna_visto(Consigli.chiave(Modalita.SCONTRO, quale))
	await _parti(Modalita.SCONTRO)
	_via_gli_altri()
	await _secondi(1.2)
	await _uno_che_attraversa()
	await _secondi(0.5)
	await _scatta("cerchio")


func _uno_che_attraversa() -> void:
	var bot := _arena.avversari()[0]
	var tu := _arena.giocatore()
	bot.set("_immunita", 0.0)
	for r: Dictionary in _arena.get("_rinascite"):
		tu.global_position = r["dove"]
		tu.ferma()
		tu.punta(_arena._verso_alla_ricomparsa(r), 0.0)
		bot.global_position = tu.global_position - tu.global_transform.basis.z * 9.0 + tu.global_transform.basis.x * 0.6 - Vector3(0, 0.4, 0)
		bot.rotation.y = tu.rotation.y - PI * 0.5
		bot.velocity = tu.global_transform.basis.x * 5.0
		await _secondi(0.2)
		if _comandi.dove_il_segno() != Vector2.INF:
			return


## Rallentato da un altro: i secondi sotto l'orologio e l'anello ai piedi.
func _scena_rallentato() -> void:
	for quale in Consigli.di(Modalita.SCONTRO):
		Preferenze.segna_visto(Consigli.chiave(Modalita.SCONTRO, quale))
	await _parti(Modalita.SCONTRO)
	_via_gli_altri()
	var potenziamenti := _arena.get_node("potenziamenti") as Potenziamenti
	potenziamenti._prendi(_arena.avversari()[2], potenziamenti._sfere.filter(func(s: Dictionary) -> bool: return s["tipo"] == "fulmine")[0])
	await _secondi(0.6)
	await _scatta("rallentato")


## La scritta grande che finirebbe sul numero della bandiera, e quella che finirebbe sul cerchio.
func _scena_scritta() -> void:
	await _parti(Modalita.GARA)
	_via_gli_altri()
	var tu := _arena.giocatore()
	var b := _arena.bandiere()
	for k in 24:
		var li := b.dove(0) + Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 24.0) * 9.0
		if Strada.ci_si_passa(_arena.get_world_3d().direct_space_state, li, b.dove(0)):
			tu.global_position = li + Vector3(0, 0.4, 0)
			break
	var numero := b.dove(0) + Vector3(0, Bandiere.ALTA + 1.0, 0)
	tu.punta(Strada.giro_verso(tu.global_position, numero), 6.0)
	await _secondi(0.6)
	var quadro: QuadroVisiera = _comandi.get("_quadro")
	for pendenza in range(-10, 40):
		tu.punta(Strada.giro_verso(tu.global_position, numero), float(pendenza))
		await process_frame
		_comandi.annuncia("TI HA COLPITO TORO")
		if quadro.ingombro().grow(-12.0).has_point(tu.camera().unproject_position(numero)):
			break
	await _secondi(0.5)
	await _scatta("scritta-e-numero")


func _scena_pari() -> void:
	await _parti(Modalita.SCONTRO)
	_via_gli_altri()
	_arena._righe_di(_arena.avversari()[0])["punti"] = 625
	_arena._righe_di(_arena.avversari()[1])["punti"] = 625
	_arena._righe_di(_arena.giocatore())["punti"] = 300
	_arena.set("_tempo", 0.05)
	await _finche(func() -> bool: return _comandi.fine_aperta())
	await _secondi(1.8)
	await _scatta("pari-punti")


## I menù: il benvenuto, la Home della GARA senza «Cambia», e la freccia «indietro» in tre schermate.
func _scena_menu() -> void:
	_arena.queue_free()
	Mappe.file = "user://scatti_critico_mappa.cfg"
	var di_prima := Modalita.scelta()
	Preferenze.segna_visto("benvenuto")
	Modalita.scegli(Modalita.GARA)
	var porta: Ingresso = load("res://scenes/ingresso.tscn").instantiate()
	root.add_child(porta)
	current_scene = porta
	await _secondi(4.0)
	await _scatta("menu-1-home-gara")
	var casa := porta.home()
	for nome: String in ["Sfide", "Personaggi"]:
		casa.menu.emit(nome)
		await _secondi(1.2)
		await _scatta("menu-2-" + nome.to_lower())
		porta.menu(nome).chiusa.emit()
		await _secondi(0.8)
	casa.modo_scelto.emit(Modalita.SCONTRO)
	await _secondi(1.0)
	casa.mappa.emit()
	await _secondi(1.5)
	await _scatta("menu-3-mappa")
	porta.get("_scelta").chiusa.emit()
	await _secondi(0.8)
	var benvenuto := VisieraBenvenuto.new()
	porta.add_child(benvenuto)
	benvenuto.della_mappa("palestra")
	benvenuto.apri()
	casa.visible = false
	await _secondi(0.8)
	await _scatta("menu-4-benvenuto")
	Modalita.scegli(di_prima)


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
