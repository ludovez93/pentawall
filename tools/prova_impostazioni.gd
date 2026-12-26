extends SceneTree

## Collaudo delle impostazioni (tappa 20, passo C2): **ogni voce si tocca col dito, ha effetto subito, e si ritrova
## dopo aver chiuso il gioco**. Dalla Home e dalla pausa di una partita vera.
##
## Uso:  godot --headless --path . -s tools/prova_impostazioni.gd

const SCHERMO := Vector2i(874, 402)

var _errori := 0
var _prove := 0
var _in_fondo := 0
var _porta: Ingresso
var _s: VisieraImpostazioni


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	Mappe.file = "user://mappa_impostazioni_%d.cfg" % OS.get_process_id()
	Mappe._scelta = ""
	Preferenze.usa("user://preferenze_impostazioni_%d.cfg" % OS.get_process_id())
	var modalita_di_prima := Modalita.scelta()
	Modalita._scelta = Modalita.SCONTRO
	# Al primo fotogramma la finestra senza schermo si rimette alla sua misura: la nostra si dà dopo.
	await process_frame
	root.size = SCHERMO
	change_scene_to_file("res://scenes/ingresso.tscn")
	while not (current_scene is Ingresso and (current_scene as Ingresso).home() != null):
		await process_frame
	_porta = current_scene
	await _aspetta(0.5)
	await _tocca(_porta.home(), "Impostazioni")
	_s = _porta.get("_impostazioni")
	_conta("il segno in alto a destra apre le impostazioni, sui Comandi", _s != null and _s.visible and _s.sezione() == 0)
	await _aspetta(0.6)
	_conta("e il casco si è fatto da parte", not _porta.home().visible and absf(_s.casco.spostato - 187.0) < 1.0,
			"%.0f, schermata %s, tela %s" % [_s.casco.spostato, _s.size, root.get_visible_rect().size])
	await _la_mira()
	await _le_scelte()
	await _i_volumi()
	await _le_altre_sezioni()
	await _dalla_pausa()
	for f in [Mappe.file, Preferenze.file]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	Modalita.scegli(modalita_di_prima)
	_conta("le prove sono arrivate in fondo", _in_fondo == 5, "%d su 5" % _in_fondo)
	print("\nIMPOSTAZIONI: %d prove, %s" % [_prove, "tutte passate." if _errori == 0 else "%d ERRORI." % _errori])
	quit(1 if _errori > 0 else 0)


## Come se si chiudesse il gioco e lo si riaprisse: quello che si sa è solo quello che c'è nel file.
func _riletta(voce: String) -> Variant:
	Preferenze.usa(Preferenze.file)
	return Preferenze.leggi(voce)


# ------------------------------------------------------------------ comandi

func _la_mira() -> void:
	var c := _cosa(_s, "Mira") as CursoreVisiera
	_conta("di serie la mira è quella di sempre, a metà del cursore", is_equal_approx(Preferenze.mira(), 1.0)
			and is_equal_approx(c.valore, 0.5), "%.2f, %.2f" % [Preferenze.mira(), c.valore])
	var salvata := [NAN]
	# Mentre si trascina vale già, e si salva solo quando si lascia: su un telefono ogni salvataggio è un file scritto.
	await _trascina(c, c.valore, 0.8, func() -> void:
		var file := ConfigFile.new()
		file.load(Preferenze.file)
		salvata[0] = float(file.get_value("impostazioni", "mira", -1.0)))
	_conta("trascinata, la mira è più veloce già col dito giù", is_equal_approx(c.valore, 0.8)
			and is_equal_approx(Preferenze.mira(), 1.6), "%.2f, %.2f" % [c.valore, Preferenze.mira()])
	_conta("e si salva quando si lascia, non a ogni passo", salvata[0] == -1.0 and is_equal_approx(float(_riletta("mira")), 1.6),
			"%s, %s" % [salvata[0], _riletta("mira")])
	await _tocca_sul_cursore(c, 0.1)
	_conta("toccando la riga la manopola va lì", is_equal_approx(c.valore, 0.1) and is_equal_approx(float(_riletta("mira")), 0.52),
			"%.2f, %.2f" % [c.valore, Preferenze.mira()])
	for i in 3:
		await _segno(c, true)
	_conta("il più va avanti di un decimo", is_equal_approx(c.valore, 0.4), "%.2f" % c.valore)
	for i in 6:
		await _segno(c, false)
	_conta("il meno torna indietro e si ferma in fondo, alla più lenta", c.valore == 0.0
			and is_equal_approx(float(_riletta("mira")), Preferenze.MIRA_MINIMA), "%.2f, %s" % [c.valore, _riletta("mira")])
	await _tocca_sul_cursore(c, 0.51)
	_conta("vicino alla metà la manopola ci si attacca: la velocità di sempre si ritrova", c.valore == 0.5
			and is_equal_approx(Preferenze.mira(), 1.0), "%.2f" % c.valore)
	_in_fondo += 1


func _le_scelte() -> void:
	for prova: Array in [["Sinistra", "mano", "sinistra"], ["Destra", "mano", "destra"], ["Piccoli", "bottoni", "piccoli"],
			["Grandi", "bottoni", "grandi"], ["Normali", "bottoni", "normali"], ["Spenta", "vibrazione", false],
			["Accesa", "vibrazione", true]]:
		var prima := Preferenze.giro
		await _tocca(_s, prova[0])
		_conta("%s: vale subito, e resta" % prova[0], Preferenze.giro > prima and _riletta(prova[1]) == prova[2], str(_riletta(prova[1])))
		if prova[1] == "vibrazione":
			_conta("e il telefono %s" % ("vibra" if prova[2] else "non vibra"), Preferenze.vibra(1) == prova[2])
	# Il browser dell'iPhone non sa vibrare: la voce lo dice e non si accende.
	Preferenze._vibra_qui = 0
	await _tocca(_s, "Spenta")
	_conta("dove non si può vibrare c'è scritto, e la voce non cambia", (await _testi(_s)).has("Il browser di questo telefono non la fa.")
			and Preferenze.leggi("vibrazione") == true)
	Preferenze._vibra_qui = -1
	_in_fondo += 1


# ------------------------------------------------------------------ audio

func _i_volumi() -> void:
	await _tocca(_s, "Audio")
	await _aspetta(0.3)
	_conta("toccata Audio, i cursori dei Comandi non ci sono più", _s.sezione() == 1 and _cosa(_s, "Mira") == null
			and _cosa(_s, "Musica") != null)
	for voce: Array in [["Musica", "musica", 0.3], ["Effetti", "effetti", 0.6], ["Voce", "voce", 0.0]]:
		var c := _cosa(_s, voce[0]) as CursoreVisiera
		var canale := AudioServer.get_bus_index(Preferenze.CANALI[voce[1]])
		var pieno := AudioServer.get_bus_volume_db(canale)
		_conta("%s: di serie è al massimo" % voce[0], c.valore == 1.0 and absf(pieno) < 0.01 and not AudioServer.is_bus_mute(canale))
		await _tocca_sul_cursore(c, voce[2])
		var adesso := AudioServer.get_bus_volume_db(canale)
		_conta("%s: abbassata, si sente più piano%s" % [voce[0], ", e a zero tace" if voce[2] == 0.0 else ""], adesso < pieno - 3.0
				and AudioServer.is_bus_mute(canale) == (voce[2] == 0.0), "%.1f dB" % adesso)
		_conta("%s: resta" % voce[0], is_equal_approx(float(_riletta(voce[1])), voce[2]), str(_riletta(voce[1])))
	var gia := AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Musica"))
	_conta("ognuna tocca solo il suo volume", absf(gia - linear_to_db(0.3)) < 0.1, "%.1f dB" % gia)
	_in_fondo += 1


# ------------------------------------------------------------------ le altre

func _le_altre_sezioni() -> void:
	for nome: String in ["Grafica", "Lingua"]:
		await _tocca(_s, nome)
		await _aspetta(0.3)
		var testi := await _testi(_s)
		_conta("%s non c'è ancora, e lo dice" % nome, testi.has("In arrivo") and not testi.has("Musica"), str(testi))
	await _tocca(_s, "Informazioni")
	await _aspetta(0.3)
	_conta("nelle Informazioni c'è la versione", (await _testi(_s)).has(String(ProjectSettings.get_setting("application/config/version"))))
	# **Il gesto nascosto**: cinque tocchi sulla versione. I banchi di prova servono a noi, non a chi gioca.
	for i in VisieraImpostazioni.TOCCHI_PER_APRIRE - 1:
		await _tocca(_s, "Versione")
	_conta("quattro tocchi sulla versione non aprono niente", not _s.attrezzi_aperti())
	await _tocca(_s, "Versione")
	_conta("al quinto ci sono i banchi di prova", _s.attrezzi_aperti() and _cosa(_s, "Arena libera") != null
			and _cosa(_s, "Poligono") != null and _cosa(_s, "Angolo") != null)
	await _tocca(_s, "Indietro")
	await _aspetta(0.6)
	_conta("indietro torna alla Home, col casco al suo posto", _porta.home().visible and not _s.visible
			and absf(_porta.home().casco.spostato) < 1.0)
	await _tocca(_porta.home(), "Impostazioni")
	await _aspetta(0.5)
	_conta("riaperte, sono di nuovo sui Comandi, e i banchi di prova sono chiusi", _s.sezione() == 0 and not _s.attrezzi_aperti())
	await _tocca(_s, "Audio")
	await _aspetta(0.3)
	_conta("e i cursori hanno i valori scelti", is_equal_approx((_cosa(_s, "Musica") as CursoreVisiera).valore, 0.3)
			and (_cosa(_s, "Voce") as CursoreVisiera).valore == 0.0)
	await _tocca(_s, "Indietro")
	await _aspetta(0.6)
	_in_fondo += 1


# ------------------------------------------------------------------ dalla pausa

func _dalla_pausa() -> void:
	while _porta.get("_arena_pronta") == null:
		await process_frame
	await _tocca(_porta.home(), "GIOCA")
	var arena := current_scene as Arena
	_conta("(la premessa: si è in partita)", arena != null)
	if arena == null:
		return
	while arena.conto_alla_rovescia() > 0.0:
		await process_frame
	var comandi := arena.giocatore().comandi
	comandi.metti_in_pausa()
	var pausa: VisieraPausa = comandi.get("_pausa")
	var fuoco: Control = comandi.get("_tasto_fuoco")
	var di_qua := fuoco.get_global_rect().get_center().x
	var tempo := arena.tempo_rimasto()
	await _tocca(pausa, "Impostazioni")
	_s = comandi.get("_impostazioni")
	await _aspetta(0.6)
	_conta("dalla pausa si aprono le stesse impostazioni", _s != null and _s.visible and not pausa.visible and comandi.in_pausa()
			and paused)
	await _tocca(_s, "Sinistra")
	await _tocca(_s, "Grandi")
	await _tocca_sul_cursore(_cosa(_s, "Mira"), 1.0)
	await _tocca(_s, "Informazioni")
	for i in VisieraImpostazioni.TOCCHI_PER_APRIRE + 1:
		await _tocca(_s, "Versione")
	_conta("da qui i cinque tocchi non aprono niente: butterebbero via la partita", not _s.attrezzi_aperti())
	comandi.metti_in_pausa()
	_conta("se il telefono passa a un'altra app, le impostazioni restano aperte", _s.visible and not pausa.visible)
	await _tocca(_s, "Indietro")
	await _aspetta(0.6)
	_conta("indietro torna alla pausa, col gioco ancora fermo", pausa.visible and not _s.visible and paused
			and is_equal_approx(arena.tempo_rimasto(), tempo))
	await _tocca(pausa, "RIPRENDI")
	await process_frame
	await process_frame
	var meta := root.get_visible_rect().size.x * 0.5
	_conta("e in partita è già così: i bottoni sono dall'altra parte", not paused
			and fuoco.get_global_rect().get_center().x < meta and di_qua > meta,
			"da %.0f a %.0f" % [di_qua, fuoco.get_global_rect().get_center().x])
	_conta("e la mira è la più veloce", is_equal_approx(float(comandi.get("_sensibilita")), Comandi.SENSIBILITA * Preferenze.MIRA_MASSIMA),
			str(comandi.get("_sensibilita")))
	current_scene.queue_free()
	await process_frame
	_in_fondo += 1


# ------------------------------------------------------------------ gli attrezzi del collaudo

func _aspetta(secondi: float) -> void:
	await create_timer(secondi, true).timeout


func _cosa(schermata: Node, nome: String) -> Control:
	for figlio in schermata.get_children():
		if (figlio is BottoneVisiera or figlio is CursoreVisiera) and String(figlio.get_meta("nome", "")) == nome \
				and (figlio as Control).visible:
			return figlio
	return null


## Il dito in mezzo a un bottone, quando la schermata ha finito di essere sorda.
func _tocca(schermata: SchermataVisiera, nome: String) -> void:
	while schermata.eta < SchermataVisiera.SORDA + 0.02:
		await process_frame
	var b := _cosa(schermata, nome)
	if b == null:
		_conta("(la premessa: c'è un bottone %s)" % nome, false)
		return
	await _dito([b.get_global_rect().get_center()])


## Dove sta un valore sulla riga del cursore, sullo schermo.
func _punto_del(c: CursoreVisiera, quale: float) -> Vector2:
	var u := Visiera.unita(root.get_visible_rect().size)
	return c.global_position + Vector2(lerpf(CursoreVisiera.MARGINE + 36.0, c.size.x / u - CursoreVisiera.MARGINE - 35.0, quale),
			CursoreVisiera.ALTO * 0.5) * u


func _tocca_sul_cursore(c: CursoreVisiera, quale: float) -> void:
	await _dito([_punto_del(c, quale)])


func _segno(c: CursoreVisiera, piu: bool) -> void:
	var r := c.get_global_rect()
	await _dito([Vector2(r.end.x - r.size.y * 0.45 if piu else r.position.x + r.size.y * 0.45, r.get_center().y)])


func _trascina(c: CursoreVisiera, da: float, a: float, prima_di_lasciare: Callable) -> void:
	var punti := []
	for i in 9:
		punti.append(_punto_del(c, lerpf(da, a, i / 8.0)))
	await _dito(punti, prima_di_lasciare)


## Un dito vero: giù nel primo punto, si sposta negli altri, su nell'ultimo.
func _dito(punti: Array, prima_di_lasciare := Callable()) -> void:
	var schermo := root.get_final_transform()
	for i in punti.size():
		var evento: InputEvent
		if i == 0:
			evento = InputEventScreenTouch.new()
			evento.pressed = true
		else:
			evento = InputEventScreenDrag.new()
			evento.relative = schermo.basis_xform(punti[i] - punti[i - 1])
		evento.position = schermo * (punti[i] as Vector2)
		Input.parse_input_event(evento)
		Input.flush_buffered_events()
		await process_frame
	if prima_di_lasciare.is_valid():
		prima_di_lasciare.call()
	var su := InputEventScreenTouch.new()
	su.position = schermo * (punti[-1] as Vector2)
	su.pressed = false
	Input.parse_input_event(su)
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


func _conta(cosa: String, esito: bool, dettaglio := "") -> void:
	_prove += 1
	if esito:
		print("  ok   ", cosa)
	else:
		_errori += 1
		print("  NO   ", cosa, ("   (%s)" % dettaglio) if dettaglio != "" else "")
