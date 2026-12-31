extends RefCounted

## **Quante lettere nascono, e di quale scritta** (26/12/2026). Una lettera che si disegna per la prima volta a una certa
## misura costa alla scheda tutta la pagina su cui sta (`LettereVisiera`): in partita non ne deve nascere quasi nessuna. Qui
## si chiede al motore quante ne ha già fatte, carattere per carattere, e a ogni `guarda()` si dice quali sono nuove e che
## cosa si stava scrivendo. Lo usano `prova_lettere` e il pilota.

## `[quante, che cosa si scriveva]`, dall'ultimo `ricomincia()`.
var nate: Array[Array] = []
var _erano := {}
## I caratteri delle scritte che stanno nel mondo: si ricercano una volta ogni trenta, che l'arena ha migliaia di nodi.
var _nel_mondo := {}
var _giri := 0
## Acceso, dice anche quali lettere sono nate e in che quarto di punto: costa, solo per cercare un difetto.
var quali := false
var _lette := {}


func ricomincia() -> void:
	Penna.registra = true
	Penna.registro.clear()
	nate.clear()
	_erano = _adesso()


func quante() -> int:
	return nate.reduce(func(somma: int, n: Array) -> int: return somma + int(n[0]), 0)


## Una volta per fotogramma: quello che è nato da prima, e le scritte disegnate intanto.
func guarda(dove: Node) -> void:
	var ora := _adesso()
	for chiave: String in ora:
		var in_piu := int(ora[chiave][0]) - int(_erano.get(chiave, [0])[0])
		if in_piu <= 0 or not ora[chiave][3]:
			continue
		var corpo := int(ora[chiave][1])
		var scala := float(ora[chiave][2])
		var scritte := {}
		if scala > 0.0:
			var u := Visiera.unita(dove.get_viewport().get_visible_rect().size)
			for s: Dictionary in Penna.registro:
				# Il corpo si legge in punti del disegno; la freccia e il suo disco ragionano in punti dello schermo.
				if int(float(s["corpo"]) * u * scala + 0.01) == corpo or int(float(s["corpo"]) * scala + 0.01) == corpo:
					scritte[s["testo"]] = true
			for e: Label in dove.get_viewport().find_children("*", "Label", true, false):
				if e.text != "" and e.is_visible_in_tree() and int(e.get_theme_font_size("font_size") * scala + 0.01) == corpo:
					scritte[e.text] = true
		else:
			for e: Label3D in dove.get_viewport().find_children("*", "Label3D", true, false):
				if e.font_size == corpo and e.is_visible_in_tree():
					scritte[e.text.replace("\n", "/")] = true
		nate.append([in_piu, "%s: «%s»" % [chiave, "» «".join(PackedStringArray(scritte.keys().slice(0, 6)))]])
	_erano = ora
	Penna.registro.clear()


## Per carattere, corpo e contorno: `[quante lettere, il corpo, la scala dello schermo, se contano]`. Quelle senza scala
## contano solo per le scritte che stanno nel mondo: le altre il motore le fa per misurarle, e alla scheda non vanno.
func _adesso() -> Dictionary:
	var fuori := {}
	var ts := TextServerManager.get_primary_interface()
	if _giri % 30 == 0:
		for e: Label3D in (Engine.get_main_loop() as SceneTree).root.find_children("*", "Label3D", true, false):
			if e.font != null:
				_nel_mondo["%s %d" % [e.font.get_rids()[0], e.font_size]] = true
	_giri += 1
	var caratteri := Visiera._caratteri.duplicate()
	caratteri["insegne"] = Vestizione.carattere_insegne()
	for chi: String in caratteri:
		# Gli stili che stringono le lettere in modo diverso usano le stesse: si contano una volta, per peso e larghezza.
		var stile := " ".join(PackedStringArray(chi.split(" ")).slice(0, 2))
		for rid: RID in (caratteri[chi] as Font).get_rids():
			for c: Dictionary in ts.font_get_size_cache_info(rid):
				var misura: Vector2i = c["size_px"]
				var scala := float(c.get("viewport_oversampling", 0.0))
				var chiave := "%s, corpo %d%s%s" % [stile, misura.x, " col contorno" if misura.y > 0 else "", "" if scala > 0.0 else " nel mondo"]
				if quali:
					_segna(rid, misura, chiave)
				var prima: Array = fuori.get(chiave, [0, 0, 0.0, false])
				fuori[chiave] = [maxi(int(c["glyphs"]), prima[0]), misura.x, scala,
						prima[3] or scala > 0.0 or _nel_mondo.has("%s %d" % [rid, misura.x])]
	return fuori


func _segna(rid: RID, misura: Vector2i, chiave: String) -> void:
	var ts := TextServerManager.get_primary_interface()
	for g in ts.font_get_glyph_list(rid, misura):
		var questa := "%s %s %d" % [rid, misura, g]
		if not _lette.has(questa):
			_lette[questa] = true
			if not _erano.is_empty():
				print("        nata: «%s», quarto %d, %s" % [char(ts.font_get_char_from_glyph_index(rid, misura.x, g & 0xffffff)), (g >> 27) & 3, chiave])
