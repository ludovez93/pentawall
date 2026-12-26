extends SceneTree

## Collaudo del **giro intero dei menù** (tappa 20, passo C2), coi tocchi del telefono e registrato: prima apertura,
## benvenuto, Home, ogni sotto-menù e ritorno, cambio di modalità e di mappa, tutte le impostazioni, GIOCA, qualche secondo di
## partita, pausa, impostazioni dalla pausa, uscita, Home; poi il gioco chiuso e riaperto, con tutto com'era rimasto.
## Le partite le gioca `prova_pilotato.gd`: qui si guarda che la strada attorno a loro non si interrompa mai.
##
## Vuole la finestra, e si ferma se la scheda è la NVIDIA:
##   godot --path . --resolution 874x402 --fixed-fps 30 -s tools/prova_giro.gd [-- video=<cartella>]

var _passi := 0
var _errori := 0
var _finito := false
var _n := 0
var _porta: Ingresso
var _qui := ""


func _initialize() -> void:
	if "NVIDIA" in RenderingServer.get_video_adapter_name().to_upper():
		printerr("scheda NVIDIA: non parto")
		quit(2)
		return
	Mappe.file = "user://mappa_giro.cfg"
	Mappe.scegli(Mappe.DI_SERIE)
	Preferenze.usa("user://preferenze_giro.cfg")
	Preferenze.ricomincia()
	Modalita._scelta = Modalita.SCONTRO
	for a in OS.get_cmdline_user_args():
		if a.begins_with("video="):
			_registra(a.trim_prefix("video="))
	_lavora()


func _lavora() -> void:
	await _apri()
	_passo("la prima volta c'è il benvenuto", _porta.benvenuto() != null and _porta.benvenuto().visible)
	await _riposa(0.8)
	await _tocca(_porta.benvenuto(), "Vai al menù")
	var casa := _porta.home()
	_passo("di lì al menù", casa.visible)
	for quale in VisieraHome.MENU:
		await _tocca(casa, quale)
		var m := _porta.menu(quale)
		_passo("%s si apre" % quale, m.visible and not casa.visible)
		if quale == "Personaggi":
			await _tocca(m, "Lampo", 0.5)
		await _tocca(m, "Indietro")
		_passo("e si torna", casa.visible)
	await _tocca(casa, "Gara")
	_passo("la Gara", Modalita.scelta() == Modalita.GARA and casa.mappa_mostrata() == "palestra")
	await _tocca(casa, "Scontro")
	# La mappa si apre anche toccando la visiera.
	await _tocca(casa, "Visiera")
	var mappa: VisieraMappa = _porta.get("_scelta")
	_passo("toccata la visiera, si sceglie la mappa", mappa != null and mappa.visible)
	for nome in ["La fiera", "Le terrazze", "Il paese"]:
		await _tocca(mappa, nome, 0.6)
	_passo("e ognuna si vede nella visiera", mappa.mappa_scelta() == "paese")
	await _tocca(mappa, "Indietro")
	_passo("indietro, la Home ha il paese", casa.visible and casa.mappa_mostrata() == "paese")

	await _tocca(casa, "Impostazioni")
	var s: VisieraImpostazioni = _porta.get("_impostazioni")
	await _tocca(s, "Sinistra")
	await _tocca(s, "Destra")
	await _tocca(s, "Grandi")
	await _tocca(s, "Audio")
	await _trascina(s.bottone("Musica"), 1.0, 0.4)
	await _tocca(s, "Grafica")
	await _tocca(s, "Alta")
	await _tocca(s, "30")
	await _tocca(s, "60")
	await _tocca(s, "Lingua")
	await _tocca(s, "Informazioni")
	await _tocca(s, "Leggi")
	_passo("le licenze", s.licenze().visible)
	await _striscia(Vector2(0.6, 0.85), Vector2(0.6, 0.3))
	await _riposa(0.6)
	await _tocca(s.licenze(), "Indietro")
	await _tocca(s, "Cancella")
	_passo("la conferma", s.conferma().visible)
	await _tocca(s.conferma(), "TIENI TUTTO")
	await _tocca(s, "Indietro")
	_passo("dalle impostazioni alla Home", casa.visible)

	await _tocca(casa, "GIOCA", 0.0)
	var scadenza := Time.get_ticks_msec() + 120000
	while Time.get_ticks_msec() < scadenza and not (current_scene is Arena):
		await process_frame
	var arena := current_scene as Arena
	_passo("si entra nel paese", arena != null and arena.mappa_aperta() == "paese")
	while arena.conto_alla_rovescia() > 0.0:
		await process_frame
	# Qualche secondo di campo: si corre e ci si gira.
	await _gioca(4.0)
	var comandi := arena.comandi()
	await _tocca_il(comandi.get("_bottone_pausa"))
	await _riposa(0.6)
	var pausa: VisieraPausa = comandi.get("_pausa")
	_passo("la pausa", pausa.visible and paused)
	await _tocca(pausa, "Impostazioni")
	s = comandi.get("_impostazioni")
	_passo("le impostazioni dalla pausa hanno i valori scelti", s.visible and String(Preferenze.leggi("bottoni")) == "grandi")
	await _tocca(s, "Sinistra")
	await _tocca(s, "Normali")
	await _tocca(s, "Indietro")
	_passo("e si torna alla pausa", pausa.visible and paused)
	await _tocca(pausa, "RIPRENDI")
	_passo("si riprende, coi bottoni a sinistra", not paused
			and (comandi.get("_tasto_fuoco") as Control).get_global_rect().get_center().x < _schermo().x * 0.5)
	await _riposa(1.5)
	await _tocca_il(comandi.get("_bottone_pausa"))
	await _riposa(0.6)
	await _tocca(pausa, "Esci")
	_passo("Esci chiede conferma", pausa.chiede_conferma())
	await _tocca(pausa, "RESTA")
	await _tocca(pausa, "Esci")
	await _tocca(pausa, "Esci dalla partita", 0.0)
	scadenza = Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < scadenza and not (current_scene is Ingresso):
		await process_frame
	await _riposa(0.8)
	_porta = current_scene
	_passo("si è alla Home, col paese", _porta.home().visible and _porta.home().mappa_mostrata() == "paese" and not paused)

	# Chiuso e riaperto: quello che si sa è solo quello che c'è sul telefono.
	Preferenze.usa(Preferenze.file)
	Mappe._scelta = ""
	await _apri()
	_passo("riaperto: niente benvenuto, il paese, e le scelte fatte", _porta.benvenuto() == null
			and _porta.home().mappa_mostrata() == "paese" and Preferenze.mancino() and String(Preferenze.leggi("qualita")) == "alta"
			and is_equal_approx(float(Preferenze.leggi("musica")), 0.4), "musica %s" % Preferenze.leggi("musica"))
	await _riposa(1.0)
	_finito = true
	for f in [Mappe.file, Preferenze.file]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	print("\nGIRO: %d passi, %s (%d fotogrammi)" % [_passi, "tutti riusciti." if _errori == 0 else "%d ERRORI." % _errori, _n])
	quit(1 if _errori > 0 else 0)


func _apri() -> void:
	change_scene_to_file("res://scenes/ingresso.tscn")
	await process_frame
	while not (current_scene is Ingresso and (current_scene as Ingresso).home() != null):
		await process_frame
	_porta = current_scene
	await _riposa(0.5)


# ------------------------------------------------------------------ le dita

func _schermo() -> Vector2:
	return root.get_visible_rect().size


## Un bottone di una schermata, quando ha finito di essere sorda; poi si aspetta che il passaggio finisca.
func _tocca(schermata: SchermataVisiera, nome: String, dopo := 0.7) -> void:
	while schermata.eta < SchermataVisiera.SORDA + 0.05:
		await process_frame
	var b := schermata.bottone(nome)
	if b == null:
		_passo("(c'è un bottone %s)" % nome, false)
		return
	_qui = nome
	await _tocca_il(b)
	await _riposa(dopo)


func _tocca_il(cosa: Control) -> void:
	var dove := cosa.get_global_rect().get_center()
	_dito(0, dove, true)
	for i in 3:
		await process_frame
	_dito(0, dove, false)
	for i in 2:
		await process_frame


func _dito(quale: int, dove: Vector2, giu: bool) -> void:
	var evento := InputEventScreenTouch.new()
	evento.index = quale
	evento.position = root.get_final_transform() * dove
	evento.pressed = giu
	Input.parse_input_event(evento)


func _sposta(quale: int, da: Vector2, a: Vector2) -> void:
	var evento := InputEventScreenDrag.new()
	evento.index = quale
	evento.position = root.get_final_transform() * a
	evento.relative = root.get_final_transform().basis_xform(a - da)
	Input.parse_input_event(evento)


func _striscia(da: Vector2, a: Vector2, passi := 14) -> void:
	var p := da * _schermo()
	_dito(0, p, true)
	for i in range(1, passi + 1):
		await process_frame
		var q := da.lerp(a, float(i) / passi) * _schermo()
		_sposta(0, p, q)
		p = q
	await process_frame
	_dito(0, p, false)


func _trascina(cursore: CursoreVisiera, da: float, a: float) -> void:
	var u := Visiera.unita(_schermo())
	var x0 := CursoreVisiera.MARGINE + 36.0
	var x1 := cursore.size.x / u - CursoreVisiera.MARGINE - 35.0
	var y := CursoreVisiera.ALTO * 0.5
	await _striscia((cursore.global_position + Vector2(lerpf(x0, x1, da), y) * u) / _schermo(),
			(cursore.global_position + Vector2(lerpf(x0, x1, a), y) * u) / _schermo())
	await _riposa(0.4)


## Il pollice sinistro spinge avanti, il destro gira: il campo si muove sotto alla pausa.
func _gioca(secondi: float) -> void:
	var leva := Vector2(0.16, 0.74) * _schermo()
	var mira := Vector2(0.62, 0.45) * _schermo()
	_dito(1, leva, true)
	_dito(2, mira, true)
	await process_frame
	var su := leva + Vector2(0, -0.12 * _schermo().y)
	_sposta(1, leva, su)
	var t := 0.0
	while t < secondi:
		await process_frame
		t += 1.0 / 30.0
		var nuova := mira + Vector2(2.0, 0.0)
		_sposta(2, mira, nuova)
		mira = nuova
	_dito(1, su, false)
	_dito(2, mira, false)
	await process_frame


func _riposa(secondi: float) -> void:
	await create_timer(secondi, true).timeout


func _passo(cosa: String, esito: bool, dettaglio := "") -> void:
	_passi += 1
	_errori += 0 if esito else 1
	print("  %s  %05d  %s%s" % ["ok  " if esito else "NO  ", _n, cosa, "" if esito or dettaglio == "" else "   (%s)" % dettaglio])


func _registra(dove: String) -> void:
	DirAccess.make_dir_recursive_absolute(dove)
	while not _finito:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%05d.jpg" % [dove, _n], 0.88)
		_n += 1
