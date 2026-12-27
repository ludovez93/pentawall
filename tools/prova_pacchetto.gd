extends SceneTree

## Collaudo di una mappa che sta in un file a parte (tappa 23, `Pacchetto`): dall'elenco alla partita, con una pagina finta al posto
## del browser e un pacchetto vero, fatto qui. Si scarica solo se qualcuno la vuole, la barra avanza, se la rete cade si legge che
## cos'è successo e si riprova, si può tornare indietro, e chi cambia mappa non se la tira dietro.
##
## I pacchetti veri li prova `prova_meta`, sulla pagina esportata.
##
## Uso:  godot --headless --path . -s tools/prova_pacchetto.gd

## La mappa finta dei collaudi, sotto un altro nome e in una cartella che non c'è: arriva col suo pacchetto.
const LONTANA := {"chiave": "lontana", "nome": "La lontana", "riga": "Arriva quando la scegli.", "cartella": "res://lontana",
		"apertura": false, "modi": [Modalita.PALLA, Modalita.SCONTRO], "pacchetto": {"tutto": ["res://lontana/*"]}}


## Risponde come `pwPacchetti` nella pagina; qui lo scaricamento va avanti quando lo si dice.
class PaginaFinta:
	var come := Pacchetto.MANCA
	var fatti := 0.0
	var perche := ""
	var chieste := 0
	var lasciata := 0
	var file := ""

	func percorso(nome: String) -> String:
		return file if nome == "lontana" else ""

	func stato(_nome: String) -> String:
		return "%s|%.2f|52.40|%s" % [come, fatti, perche]

	func prendi(_nome: String) -> void:
		chieste += 1
		perche = ""
		come = Pacchetto.PRONTO if come == Pacchetto.QUI else Pacchetto.ARRIVA

	func lascia(_nome: String) -> void:
		if come == Pacchetto.ARRIVA or come == Pacchetto.FERMO:
			lasciata += 1
			fatti = 0.0
			come = Pacchetto.MANCA


var _errori := 0
var _prove := 0
var _pagina := PaginaFinta.new()
var _porta: Ingresso


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	Mappe.file = "user://mappa_pacchetto_%d.cfg" % OS.get_process_id()
	Mappe._scelta = ""
	Preferenze.usa("user://preferenze_pacchetto_%d.cfg" % OS.get_process_id())
	Preferenze.segna_visto("benvenuto")
	var modalita_di_prima := Modalita.scelta()
	Modalita._scelta = Modalita.PALLA
	await process_frame
	root.size = Vector2i(874, 402)
	_pagina.file = _fai_il_pacchetto()

	Mappe.elenco.append(LONTANA)
	_conta("senza la pagina, una mappa senza i suoi file non c'è", not Mappe.pronte().has("lontana"))
	Pacchetto.finta = _pagina
	_conta("con la pagina che la conosce si può scegliere", Mappe.pronte().has("lontana") and not Mappe.pronta("lontana"))

	await _da_sola_non_parte()
	await _la_si_sceglie()
	await _la_rete_cade()
	await _si_torna_indietro_e_si_cambia()
	await _arriva_e_si_gioca()

	for f in [Mappe.file, Preferenze.file, _pagina.file]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	Modalita.scegli(modalita_di_prima)
	print("\nPACCHETTO: %d prove, %s" % [_prove, "tutte passate." if _errori == 0 else "%d ERRORI." % _errori])
	quit(1 if _errori > 0 or _prove != 24 else 0)


## Chi l'aveva scelta prima e adesso non l'ha più sul telefono (versione nuova): si dice quanto pesa, e si aspetta lui.
func _da_sola_non_parte() -> void:
	Mappe.scegli("lontana")
	await _apri()
	await _aspetta(0.5)
	_conta("all'apertura la Home la mostra, col suo peso accanto", _porta.home().mappa_mostrata() == "lontana"
			and (await _testi(_porta.home())).has("53 MB da scaricare"), str(await _testi(_porta.home())))
	_conta("e non parte da sola", _pagina.chieste == 0)
	await _tocca(_porta.home(), "GIOCA")
	await _aspetta(0.5)
	_conta("GIOCA la va a prendere, una volta sola", _pagina.chieste == 1 and _caricamento().visible, str(_pagina.chieste))
	_pagina.lascia("lontana")
	_pagina.lasciata = 0
	_pagina.chieste = 0
	Mappe.scegli("palestra")


func _la_si_sceglie() -> void:
	await _apri()
	await _tocca(_porta.home(), "Mappa")
	await _aspetta(0.6)
	var scelta: VisieraMappa = _porta.get("_scelta")
	_conta("nell'elenco c'è, col suo peso accanto", (await _testi(scelta)).has("53 MB da scaricare"), str(await _testi(scelta)))
	await _tocca(scelta, "La lontana")
	_conta("toccarla non basta: si aspetta che si torni indietro", _pagina.chieste == 0)
	await _tocca(scelta, "Indietro")
	await _aspetta(0.9)
	_conta("tornando alla Home comincia ad arrivare", _pagina.chieste == 1 and _pagina.come == Pacchetto.ARRIVA)
	_pagina.fatti = 10.3
	await _aspetta(0.2)
	_conta("e la Home dice a che punto è", (await _testi(_porta.home())).has("scaricati 10 MB su 53"), str(await _testi(_porta.home())))
	await _tocca(_porta.home(), "GIOCA")
	await _aspetta(0.6)
	var testi := await _testi(_caricamento())
	_conta("con GIOCA si vede arrivare", testi.has("Scarico la lontana: 10 MB su 53"), str(testi))
	var prima := _caricamento().percento()
	var avanti := true
	for mb in [20.0, 30.0, 40.0]:
		_pagina.fatti = mb
		await _aspetta(0.3)
		avanti = avanti and _caricamento().percento() >= prima
		prima = _caricamento().percento()
	_conta("la barra va solo avanti, e non arriva in fondo prima del tempo", avanti and prima > 3 and prima < 95, "%d%%" % prima)
	_conta("non c'è «Riprova» finché va", _caricamento().bottone("Riprova") == null and _caricamento().bottone("Indietro") != null)


func _la_rete_cade() -> void:
	_pagina.come = Pacchetto.FERMO
	_pagina.perche = "rete"
	await _aspetta(0.2)
	var testi := await _testi(_caricamento())
	_conta("se la rete cade si legge", testi.has("La connessione si è fermata.") and testi.has("Fermo: 40 MB su 53"), str(testi))
	_pagina.chieste = 0
	await _tocca(_caricamento(), "Riprova")
	await _aspetta(0.2)
	_conta("«Riprova» riprende da dov'era", _pagina.chieste == 1 and _pagina.fatti == 40.0
			and (await _testi(_caricamento())).has("Scarico la lontana: 40 MB su 53"))


func _si_torna_indietro_e_si_cambia() -> void:
	await _tocca(_caricamento(), "Indietro")
	await _aspetta(0.6)
	_conta("si può tornare alla Home, e intanto continua", _porta.home().visible and not _caricamento().visible
			and _pagina.come == Pacchetto.ARRIVA and _pagina.lasciata == 0)
	_pagina.come = Pacchetto.FERMO
	_pagina.perche = "rete"
	await _aspetta(0.2)
	_conta("se cade mentre si è sulla Home, lo dice lei", (await _testi(_porta.home())).has("scaricamento interrotto"))
	_pagina.chieste = 0
	await _tocca(_porta.home(), "GIOCA")
	await _aspetta(0.5)
	_conta("e GIOCA riprende", _pagina.chieste == 1 and _pagina.come == Pacchetto.ARRIVA)
	await _tocca(_caricamento(), "Indietro")
	await _aspetta(0.6)
	await _tocca(_porta.home(), "Gara")
	await _aspetta(0.6)
	_conta("chi va altrove non se la tira dietro", _pagina.lasciata == 1 and _pagina.fatti == 0.0 and Arena.mappa == "palestra")
	await _pronta()
	_conta("e la mappa nuova si prepara", _porta.get("_arena_pronta") != null)
	_pagina.chieste = 0
	await _tocca(_porta.home(), "Palla")
	await _aspetta(0.6)
	_conta("tornando alla PALLA c'è ancora lei, e riprende perché l'aveva scelta", Arena.mappa == "lontana" and _pagina.chieste == 1, Arena.mappa)


func _arriva_e_si_gioca() -> void:
	_pagina.fatti = 52.4
	_pagina.come = Pacchetto.PRONTO
	await _pronta()
	var arena: Arena = _porta.get("_arena_pronta")
	_conta("arrivata, la mappa c'è e l'arena si prepara su di lei", Mappe.pronta("lontana") and arena != null and arena.mappa_aperta() == "lontana")
	_conta("accanto al nome non c'è più niente", not (await _testi(_porta.home())).any(func(t: String) -> bool: return t.contains(" MB")))
	await _tocca(_porta.home(), "GIOCA")
	await _aspetta(0.3)
	_conta("e si gioca lì", current_scene is Arena and (current_scene as Arena).mappa_aperta() == "lontana", str(current_scene))
	if current_scene is Arena:
		(current_scene as Arena).torna_all_ingresso()
	_pagina.chieste = 0
	await _la_porta()
	await _pronta()
	_conta("tornati alla Home non si riscarica", _porta.home().mappa_mostrata() == "lontana" and _pagina.chieste == 0
			and _porta.get("_arena_pronta") != null)
	current_scene.queue_free()
	await process_frame


# ------------------------------------------------------------------ gli attrezzi del collaudo

func _fai_il_pacchetto() -> String:
	var dove := "user://lontana_%d.pck" % OS.get_process_id()
	var pacco := PCKPacker.new()
	pacco.pck_start(ProjectSettings.globalize_path(dove))
	for coda in [".json", "_cammino.res", "_cammino.json", "_vista.json"]:
		pacco.add_file("res://lontana/lontana" + coda, "res://tools/finta/finta" + coda)
	pacco.flush()
	return dove


func _caricamento() -> VisieraCaricamento:
	return _porta.get("_caricamento")


func _apri() -> void:
	if is_instance_valid(current_scene):
		current_scene.queue_free()
	change_scene_to_file("res://scenes/ingresso.tscn")
	await _la_porta()


func _la_porta() -> void:
	var scadenza := Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < scadenza and not (current_scene is Ingresso and (current_scene as Ingresso).home() != null):
		await process_frame
	_porta = current_scene
	await _aspetta(SchermataVisiera.SORDA + 0.05)


func _pronta() -> void:
	var scadenza := Time.get_ticks_msec() + 60000
	while Time.get_ticks_msec() < scadenza and _porta.get("_arena_pronta") == null:
		await process_frame


func _aspetta(secondi: float) -> void:
	await create_timer(secondi).timeout


func _tocca(schermata: SchermataVisiera, nome: String) -> void:
	while schermata.eta < SchermataVisiera.SORDA + 0.02:
		await process_frame
	var b := schermata.bottone(nome)
	if b == null:
		_conta("(la premessa: c'è un bottone %s)" % nome, false)
		return
	for giu in [true, false]:
		var evento := InputEventScreenTouch.new()
		evento.position = root.get_final_transform() * b.get_global_rect().get_center()
		evento.pressed = giu
		Input.parse_input_event(evento)
		Input.flush_buffered_events()
		await process_frame
	await process_frame


func _testi(schermata: SchermataVisiera) -> Array:
	Penna.registro.clear()
	Penna.registra = true
	schermata.ridisegna()
	await process_frame
	await process_frame
	Penna.registra = false
	return Penna.registro.map(func(s: Dictionary) -> String: return s["testo"])


func _conta(cosa: String, bene: bool, dettaglio := "") -> void:
	_prove += 1
	if not bene:
		_errori += 1
	print("  %s  %s%s" % ["ok" if bene else "NO", cosa, "" if bene or dettaglio == "" else "  (%s)" % dettaglio])
