extends SceneTree

## Collaudo delle **due metà della pagina** (tappa 23): il pacchetto principale appena esportato e i file di una mappa a parte (il castello, e dalla tappa 24 il castello grande). Gira sui
## pacchetti, non sulla cartella del progetto: quello che manca là dentro mancherà sul telefono.
##
## Uso:  godot --headless --main-pack build/web/index.pck -s <percorso intero di>/tools/prova_meta.gd -- mappa=castellone pacchetto=<percorsi interi dei .pck, divisi da virgole>

var _errori := 0
var _prove := 0


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	await process_frame
	var pacchetto := ""
	var mappa := "castello"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("pacchetto="):
			pacchetto = a.trim_prefix("pacchetto=")
		if a.begins_with("mappa="):
			mappa = a.trim_prefix("mappa=")
	var a_parte := Mappe.elenco.filter(func(m: Dictionary) -> bool: return m.has("pacchetto")).size()
	var suoi: Array = []
	for gruppo: Array in (Mappe.dati(mappa)["pacchetto"] as Dictionary).values():
		suoi.append_array(gruppo)
	_conta("nel pacchetto principale la mappa pesante non c'è", not Mappe.pronta(mappa) and _i_file(suoi).is_empty(), str(_i_file(suoi)))
	_conta("e quindi, senza la pagina che la va a prendere, non si sceglie", not Mappe.pronte().has(mappa), str(Mappe.pronte()))
	_conta("le altre ci sono tutte", Mappe.pronte().size() == Mappe.elenco.size() - a_parte, str(Mappe.pronte()))
	_conta("i pacchetti a parte si aggiungono", pacchetto != "" and Array(pacchetto.split(",")).all(func(f: String) -> bool:
		return ProjectSettings.load_resource_pack(f, false)), pacchetto)
	_conta("e la mappa c'è", Mappe.pronta(mappa) and Mappe.pronte().has(mappa))
	_conta("le altre sono rimaste", Mappe.pronte().size() == Mappe.elenco.size() - a_parte + 1, str(Mappe.pronte()))
	# Quello che c'è dentro si apre, uno per uno.
	var rotti := PackedStringArray()
	var arrivati := _i_file(suoi)
	for f in arrivati:
		if not f.ends_with(".json") and load(f) == null:
			rotti.append(f)
	_conta("tutti i suoi file si aprono", rotti.is_empty() and arrivati.size() >= 11, "%d file, rotti: %s" % [arrivati.size(), rotti])
	# E ci si gioca: l'arena si apre, vestita, col suo cielo.
	Arena.mappa = mappa
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	for i in 30:
		await process_frame
	_conta("l'arena si apre lì, vestita", arena.mappa_aperta() == mappa and AltoLivello.acceso() == 1, "%s, livello %d" % [arena.mappa_aperta(), AltoLivello.acceso()])
	arena.queue_free()
	await process_frame
	print("\nLE DUE METÀ, %s: %d prove, %s" % [mappa, _prove, "tutte passate." if _errori == 0 else "%d ERRORI." % _errori])
	quit(1 if _errori > 0 or _prove != 8 else 0)


func _i_file(voci: Array) -> PackedStringArray:
	var fuori := PackedStringArray()
	for voce: String in voci:
		var cartella := voce.get_base_dir()
		for nome in ResourceLoader.list_directory(cartella):
			if cartella.path_join(nome).match(voce):
				fuori.append(cartella.path_join(nome))
	return fuori


func _conta(cosa: String, bene: bool, dettaglio := "") -> void:
	_prove += 1
	if not bene:
		_errori += 1
	print("  %s  %s%s" % ["ok" if bene else "NO", cosa, "" if bene or dettaglio == "" else "  (%s)" % dettaglio])
