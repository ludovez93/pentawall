extends SceneTree

## Collaudo della **fine della partita** (tappa 20, passo D): quello che il critico ha visto andare storto quando la
## partita finisce mentre si sta ancora giocando.
## - **Quattro dita che battono** dove stanno fuoco, salto, schivata e levetta, da due secondi prima della fine a tre dopo,
##   venti volte per modalità: mai una partita nuova, mai la Home, e il podio si vede. Poi un dito nuovo, appoggiato e
##   alzato su RIGIOCA, la fa partire.
## - **Un pollice solo che salta adagio** (27/12/2026), una volta ogni sette decimi, ogni secondo, ogni secondo e sette: il
##   salto sta esattamente su RIGIOCA. Fino a tre secondi dopo che la classifica è arrivata non parte niente; fermo quello, un tocco sì.
## - Un dito già appoggiato dove compare RIGIOCA, alzato dopo, non la fa partire.
## - **Lo SCONTRO dove non c'è il podio** (IL PAESE): due secondi di campo con la parola grande e chi ha vinto, poi la
##   classifica; e le dita che battono, anche lì.
## - **In GARA, appena arrivati**, lo stesso.
##
## Uso:  godot --headless --fixed-fps 60 --path . -s tools/prova_fine.gd [-- volte=20]

const DOPO := 3.0

var _errori := 0
var _prove := 0
var _volte := 20
var _arena: Arena
var _comandi: Comandi
var _vista := Vector2.ZERO
var _caso := RandomNumberGenerator.new()
## Le partite nuove e le uscite chieste, contate dai segnali dei bottoni.
var _nuove := 0
var _uscite := 0
## Le dita: `{"dove", "giu", "fra"}`, quanto manca al prossimo gesto.
var _dita: Array[Dictionary] = []


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("volte="):
			_volte = int(a.trim_prefix("volte="))
	_caso.seed = 2026
	Preferenze.usa("user://prova_fine.cfg")
	Preferenze.ricomincia()
	await process_frame
	root.size = Vector2i(874, 402)
	Arena.modo_partita = true
	await _apri(Mappe.DI_SERIE)
	for modo in [Modalita.SCONTRO, Modalita.GARA, Modalita.PALLA]:
		await _quattro_dita(modo)
	await _chi_salta_adagio(Modalita.PALLA)
	await _chi_salta_adagio(Modalita.SCONTRO)
	await _dito_gia_giu()
	await _appena_arrivati()
	_arena.queue_free()
	await _apri("paese")
	await _lo_scontro_senza_podio()
	await _quattro_dita(Modalita.SCONTRO, " nel PAESE")
	_conta("le prove sono arrivate in fondo", true)
	print("\nFINE: %d prove, %s" % [_prove, "tutte passate." if _errori == 0 else "%d ERRORI." % _errori])
	quit(1 if _errori > 0 else 0)


func _apri(mappa: String) -> void:
	Arena.mappa = mappa
	_arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(_arena)
	await _attendi(func() -> bool: return bool(_arena.get("_sfida")), 30.0)
	_comandi = _arena.comandi()
	_comandi.rigioca_richiesta.connect(func() -> void: _nuove += 1)
	_comandi.uscita_richiesta.connect(func() -> void: _uscite += 1)
	_vista = root.get_visible_rect().size


# ------------------------------------------------------------------ le prove

## Nelle mappe senza tribune il podio non c'è: fino al 26/12/2026 si saltava dritti alla classifica, mentre si sparava.
func _lo_scontro_senza_podio() -> void:
	for vince: String in ["TU", "LAMPO"]:
		await _alla_fine_fra(Modalita.SCONTRO, 0.5)
		for r: Dictionary in _arena.get("_concorrenti"):
			r["punti"] = 1000 if r["nome"] == vince else 100
		var giocate := Preferenze.profilo("giocate")
		var vinte := Preferenze.profilo("vinte")
		_comincia_a_battere()
		await _batti(func() -> bool: return bool(_arena.get("_finita")), 3.0)
		_conta("e la partita va nel profilo, %s" % ("vinta" if vince == "TU" else "non vinta"), Preferenze.profilo("giocate") == giocate + 1
				and Preferenze.profilo("vinte") == vinte + (1 if vince == "TU" else 0))
		var quadro: QuadroVisiera = _comandi.get("_quadro")
		var chi := String(quadro.get("_dettaglio"))
		_conta("SCONTRO nel PAESE, vince %s: il campo si vede, con «TEMPO SCADUTO» e sotto chi ha vinto" % vince,
				_comandi.testo_parola() == "TEMPO SCADUTO" and chi == ("Hai vinto tu!" if vince == "TU" else "Vince Lampo.")
				and not _arena.in_festa() and not _comandi.fine_aperta() and not root.disable_3d, chi)
		await _batti(func() -> bool: return _comandi.fine_aperta(), Arena.MOMENTO - 0.1)
		var presto := _comandi.fine_aperta()
		await _batti(func() -> bool: return _comandi.fine_aperta(), 0.3)
		_alza_tutte()
		_conta("e dopo due secondi, anche battendo, arriva la classifica", not presto and _comandi.fine_aperta(), "presto: %s" % presto)
		var fine: VisieraFine = _comandi.get("_fine")
		var prima := Preferenze.livello(int(fine.dati()["profilo"]["prima"]))
		_conta("la barra del livello parte da dov'era", fine.livello() == prima, str(fine.livello()))
		_conta("e il titolo è d'oro solo a chi vince", fine.call("_vinta") == (vince == "TU"))
		await _batti(func() -> bool: return fine.eta > VisieraFine.RIEMPIE_DA + VisieraFine.RIEMPIE, 3.0)
		_conta("e arriva a quello che è salvato", fine.livello() == Preferenze.livello(Preferenze.profilo("esperienza")) and fine.livello() != prima, str(fine.livello()))


func _quattro_dita(modo: int, dove := "") -> void:
	var nome := Modalita.NOMI[modo] + dove
	var ripartite := 0
	var uscite := 0
	var senza_podio := 0
	var non_riparte := 0
	for giro in _volte:
		await _alla_fine_fra(modo, 2.0)
		_nuove = 0
		_uscite = 0
		_comincia_a_battere()
		await _batti(func() -> bool: return bool(_arena.get("_finita")), 6.0)
		var podio := _arena.in_festa()
		await _batti(func() -> bool: return _nuove > 0 or _uscite > 0, DOPO)
		_alza_tutte()
		ripartite += 1 if _nuove > 0 else 0
		uscite += 1 if _uscite > 0 else 0
		senza_podio += 1 if podio and not _arena.in_festa() else 0
		if _nuove > 0 or _uscite > 0:
			continue
		# La controprova: chi vuole rigiocare ci riesce, con un tocco solo.
		if _arena.in_festa():
			await _secondi(0.6)
			await _tocca(_vista * Vector2(0.5, 0.5))
		await _attendi(func() -> bool: return _comandi.fine_aperta() and not _comandi.get("_fine").sorda(), 8.0)
		await _tocca(_centro("RIGIOCA"))
		non_riparte += 1 if _nuove != 1 else 0
	_conta("%s: con quattro dita che battono non parte mai una partita nuova" % nome, ripartite == 0, "%d volte su %d" % [ripartite, _volte])
	_conta("%s: e non si va mai alla Home" % nome, uscite == 0, "%d volte su %d" % [uscite, _volte])
	if modo == Modalita.SCONTRO and dove == "":
		_conta("%s: il podio si vede anche mentre si batte" % nome, senza_podio == 0, "saltato %d volte su %d" % [senza_podio, _volte])
	_conta("%s: dopo, un tocco su RIGIOCA la fa partire" % nome, non_riparte == 0, "%d volte su %d non è partita" % [non_riparte, _volte])


func _chi_salta_adagio(modo: int) -> void:
	var nome: String = Modalita.NOMI[modo]
	var ripartite := PackedStringArray()
	var saltate := PackedStringArray()
	var non_riparte := PackedStringArray()
	var salto := ((_comandi.get("_tasto_salta") as Button).get_global_rect()).get_center()
	for passo: float in [0.7, 1.0, 1.3, 1.7]:
		await _alla_fine_fra(modo, 3.0)
		_nuove = 0
		_uscite = 0
		var dopo := 0.0
		while dopo < 3.0 and _nuove == 0:
			var festa := _arena.in_festa()
			await _tocca(salto)
			if festa and not _arena.in_festa() and float(_arena.get("_eta_festa")) < Arena.FESTA:
				saltate.append("%.1f" % passo)
			var fino_a := passo * _caso.randf_range(0.9, 1.1) - 0.14
			await _secondi(fino_a)
			if _comandi.fine_aperta():
				dopo += passo
		if _nuove > 0 or _uscite > 0:
			ripartite.append("%.1f" % passo)
			continue
		await _attendi(func() -> bool: return not _comandi.get("_fine").sorda(), 8.0)
		await _tocca(_centro("RIGIOCA"))
		if _nuove != 1:
			non_riparte.append("%.1f" % passo)
	_conta("%s: (la premessa: il salto sta dove compare RIGIOCA)" % nome, _rettangolo("RIGIOCA").has_point(salto))
	_conta("%s: chi salta adagio non fa ripartire la partita" % nome, ripartite.is_empty(), "col passo di %s s" % ", ".join(ripartite))
	if modo == Modalita.SCONTRO:
		_conta("%s: e il podio lo vede fino in fondo" % nome, saltate.is_empty(), "saltato col passo di %s s" % ", ".join(saltate))
	_conta("%s: fermo il pollice, un tocco su RIGIOCA la fa partire" % nome, non_riparte.is_empty(), "no col passo di %s s" % ", ".join(non_riparte))


## Il pollice che teneva giù il fuoco sta fermo dove compare RIGIOCA, e si alza quando il bottone è già sveglio.
func _dito_gia_giu() -> void:
	await _alla_fine_fra(Modalita.GARA, 0.3)
	_nuove = 0
	var dove := _centro("RIGIOCA")
	_dito(5, dove, true)
	await _attendi(func() -> bool: return _comandi.fine_aperta() and not _comandi.get("_fine").sorda(), 8.0)
	_dito(5, dove, false)
	await _secondi(0.2)
	_conta("un dito già appoggiato dove compare RIGIOCA, alzandosi, non fa partire niente", _nuove == 0, "")


## In GARA chi arriva guarda gli altri, e un tocco porta alla classifica: non quello del pollice che correva.
func _appena_arrivati() -> void:
	var saltate := 0
	for giro in _volte:
		await _alla_fine_fra(Modalita.GARA, 60.0)
		_arena._righe_di(_arena.giocatore())["bandiere"] = _arena.bandiere().quante() - 1
		_comincia_a_battere()
		await _batti(func() -> bool: return false, 0.6)
		_arena.giocatore().global_position = _arena.bandiere().dove(_arena.bandiere().quante() - 1) + Vector3(0, 0.4, 0)
		await _batti(func() -> bool: return _arena.guarda_gli_arrivi(), 2.0)
		await _batti(func() -> bool: return bool(_arena.get("_finita")), DOPO)
		_alza_tutte()
		saltate += 1 if bool(_arena.get("_finita")) else 0
	_conta("GARA: appena arrivati, le dita che battono non saltano gli arrivi degli altri", saltate == 0,
			"saltati %d volte su %d" % [saltate, _volte])
	if saltate == 0:
		await _secondi(0.6)
		await _tocca(_vista * Vector2(0.5, 0.5))
		_conta("GARA: dopo, un tocco porta alla classifica", _comandi.fine_aperta(), "")


# ------------------------------------------------------------------ gli attrezzi

## Una partita nuova in `modo`, già cominciata, a cui mancano `resta` secondi.
func _alla_fine_fra(modo: int, resta: float) -> void:
	_arena.imposta_modalita(modo)
	_arena.rigioca()
	_arena.set("_conto", 0.05)
	await _attendi(func() -> bool: return (_arena.get("_in_arrivo") as Array).is_empty() and _arena.conto_alla_rovescia() <= 0.0, 10.0)
	_arena.set("_tempo", resta)


func _comincia_a_battere() -> void:
	_dita.clear()
	for quale in ["_tasto_fuoco", "_tasto_salta", "_tasto_schivata"]:
		var tasto: Button = _comandi.get(quale)
		_dita.append({"dove": tasto.get_global_rect().get_center(), "giu": false, "fra": _caso.randf_range(0.0, 0.3)})
	_dita.append({"dove": _vista * Vector2(0.15, 0.74), "giu": false, "fra": _caso.randf_range(0.0, 0.3)})


## Le dita battono da tre a sei volte al secondo, finché `basta` non dice basta o non passano `secondi`.
func _batti(basta: Callable, secondi: float) -> void:
	var passati := 0.0
	while passati < secondi and not basta.call():
		var passo := root.get_process_delta_time()
		passati += passo
		for i in _dita.size():
			_dita[i]["fra"] = float(_dita[i]["fra"]) - passo
			if float(_dita[i]["fra"]) > 0.0:
				continue
			var giu := not bool(_dita[i]["giu"])
			_dita[i]["giu"] = giu
			_dita[i]["fra"] = _caso.randf_range(0.04, 0.11) if giu else _caso.randf_range(0.12, 0.24)
			_dito(i, _dita[i]["dove"], giu)
		await process_frame


func _alza_tutte() -> void:
	for i in _dita.size():
		if bool(_dita[i]["giu"]):
			_dito(i, _dita[i]["dove"], false)
	_dita.clear()


func _dito(quale: int, dove: Vector2, giu: bool) -> void:
	var evento := InputEventScreenTouch.new()
	evento.index = quale
	evento.position = dove * Vector2(root.size) / _vista
	evento.pressed = giu
	Input.parse_input_event(evento)


func _tocca(dove: Vector2) -> void:
	_dito(7, dove, true)
	await _secondi(0.07)
	_dito(7, dove, false)
	await _secondi(0.07)


func _centro(nome: String) -> Vector2:
	return _rettangolo(nome).get_center()


func _rettangolo(nome: String) -> Rect2:
	for figlio in (_comandi.get("_fine") as Node).get_children():
		if figlio is Button and String(figlio.get_meta("nome", "")) == nome:
			return (figlio as Button).get_global_rect()
	return Rect2()


func _secondi(quanti: float) -> void:
	var passati := 0.0
	while passati < quanti:
		passati += root.get_process_delta_time()
		await process_frame


## Aspetta un esito, al massimo tanti secondi di gioco.
func _attendi(che: Callable, secondi: float) -> bool:
	var passati := 0.0
	while passati < secondi and not che.call():
		passati += root.get_process_delta_time()
		await process_frame
	return che.call()


func _conta(cosa: String, esito: bool, dettaglio := "") -> void:
	_prove += 1
	if esito:
		print("  ok   ", cosa)
	else:
		_errori += 1
		print("  NO   ", cosa, ("   (%s)" % dettaglio) if dettaglio != "" else "")
