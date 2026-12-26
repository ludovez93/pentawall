extends SceneTree

## Collaudo dell'app vera (tappa 22): quello che nella pagina web non si vede. Le impostazioni della catena, la sonda che
## scrive in un file invece di spedire, e le trasparenze ricalcolate che nella pagina non devono cambiare niente.
##
##   godot --headless --path . -s tools/prova_app.gd

const DIARIO := "user://prova_sonda.txt"
var _prove := 0
var _rossi := 0


func _initialize() -> void:
	_lavora()


func _dico(che: String, bene: bool) -> void:
	_prove += 1
	if not bene:
		_rossi += 1
	print("  %s   %s" % ["ok" if bene else "NO", che])


func _lavora() -> void:
	_la_catena()
	await _il_disegno()
	await _la_sonda()
	_dico("le prove sono arrivate in fondo", true)
	print("%d controlli, %d errori" % [_prove, _rossi])
	quit(1 if _rossi > 0 else 0)


func _la_catena() -> void:
	var progetto := ConfigFile.new()
	_dico("project.godot si legge", progetto.load("res://project.godot") == OK)
	_dico("l'app usa il disegno Mobile", progetto.get_value("rendering", "renderer/rendering_method.mobile", "") == "mobile")
	_dico("il PC e la pagina restano in Compatibility", progetto.get_value("rendering", "renderer/rendering_method", "") == "gl_compatibility"
			and progetto.get_value("rendering", "renderer/rendering_method.web", "gl_compatibility") == "gl_compatibility")
	_dico("niente 120 Hz", progetto.get_value("display", "window/ios/allow_high_refresh_rate", true) == false)
	_dico("schermo orizzontale nei due versi", progetto.get_value("display", "window/handheld/orientation", 0) == 4)
	var preset := ConfigFile.new()
	_dico("export_presets.cfg si legge", preset.load("res://export_presets.cfg") == OK)
	for quale in 2:
		var nome: String = preset.get_value("preset.%d" % quale, "name", "")
		var filtro: String = preset.get_value("preset.%d" % quale, "include_filter", "")
		if nome == "iOS":
			var scelte := "preset.%d.options" % quale
			_dico("il file della sonda si vede da File", preset.get_value(scelte, "user_data/accessible_from_files_app", false)
					and preset.get_value(scelte, "user_data/accessible_from_itunes_sharing", false))
			_dico("la versione pubblicata entra nell'app", filtro.contains("versione.txt"))
			var icona := Image.load_from_file(ProjectSettings.globalize_path(preset.get_value(scelte, "icons/icon_1024x1024", "")))
			_dico("l'icona è da 1024, senza trasparenze", icona != null and icona.get_size() == Vector2i(1024, 1024)
					and icona.detect_alpha() == Image.ALPHA_NONE)
		else:
			_dico("la pagina non porta il file della versione dell'app", not filtro.contains("versione.txt"))


func _il_disegno() -> void:
	var velo := Color(0.2, 0.6, 1.0, 0.42)
	_dico("fuori dal disegno Mobile una trasparenza resta com'è", Disegno.lineare() or Disegno.velo(velo) == velo)
	Disegno.ascolta(root)
	var dal := Time.get_ticks_usec() - 5000
	var lavoro := Disegno.lavoro(dal, root)
	_dico("fuori dal disegno Mobile il lavoro è il tempo passato, come sempre", Disegno.lineare() or (lavoro >= 5.0 and lavoro < 30.0))
	# La regola della nitidezza (`Resa`) coi numeri misurati nell'app il 26/12/2026: con la scheda in ritardo si scende.
	var resa := Resa.new()
	root.add_child(resa)
	await process_frame
	var piena := root.scaling_3d_scale
	resa._decidi(30.0, 3.9)
	_dico("con la scheda in ritardo la nitidezza scende", root.scaling_3d_scale < piena)
	root.scaling_3d_scale = piena
	resa.free()


func _la_sonda() -> void:
	Sonda.nell_app = true
	Sonda.diario = DIARIO
	if FileAccess.file_exists(DIARIO):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIARIO))
	var sonda := Sonda.new()
	root.add_child(sonda)
	Sonda.a_schermo = true
	sonda.parti()
	var fine := Time.get_ticks_msec() + 4000
	while sonda.get("_cartello") == null and Time.get_ticks_msec() < fine:
		await process_frame
	var cartello: Label = sonda.get("_cartello")
	_dico("coi cinque tocchi i numeri sono sullo schermo", cartello != null and cartello.text.contains("fotogrammi")
			and cartello.text.contains("nitidezza") and cartello.text.contains("chiamate") and cartello.text.contains("processore"))
	if cartello != null:
		print("       ", cartello.text.replace("\n", " / "))
	while float(sonda.get("_finestra")) < Sonda.MINIMO_FINALE and Time.get_ticks_msec() < fine:
		await process_frame
	sonda.fermati("prova")
	var scritto := FileAccess.get_file_as_string(DIARIO)
	_dico("la riga è nel file, con gli stessi campi della pagina", scritto.contains("&fps=") and scritto.contains("&scala=")
			and scritto.contains("&chiamate=") and scritto.contains("&lavoro=") and scritto.contains("&scheda=")
			and scritto.contains("app=2") and scritto.contains("&disegno=") and scritto.contains("fine=prova"))
	sonda.queue_free()
	Sonda.a_schermo = false
	Sonda.nell_app = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DIARIO))
	# La controprova: fuori dall'app non si scrive niente.
	var altra := Sonda.new()
	root.add_child(altra)
	altra.parti()
	fine = Time.get_ticks_msec() + 4000
	while float(altra.get("_finestra")) < Sonda.MINIMO_FINALE and Time.get_ticks_msec() < fine:
		await process_frame
	altra.fermati("prova")
	_dico("fuori dall'app non si scrive nessun file e non si vede niente", not FileAccess.file_exists(DIARIO) and altra.get("_cartello") == null)
	altra.queue_free()
