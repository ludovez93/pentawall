extends SceneTree

## **Primo dei tre passi del vestito cotto della mappa di oggi** (tappa 18, passo 3): dalla scena costruita all'elenco
## di quello che si deve vedere, per chi lo modella e lo illumina in Blender (`tappa18/attrezzi-oggi/cuoci_arena.py`,
## fuori dal gioco). È il fratello di `tools/esporta_vestito.gd`, che fa le mappe a posti: qui la pianta è quella della
## palestra, passata da `Apertura.apri`, e gli oggetti in campo li ha messi `Gonfiabile`.
##
##   godot --headless --path . -s tools/esporta_arena.gd -- fuori=<cartella>
##
## Scrive `arena.json`. Le decisioni della pianta — quale pavimento copre quale, dove un bordo dà sul vuoto, quali muri
## reggono un piano — si prendono qui, con le stesse funzioni del gioco: Blender riceve numeri già decisi.

const SCRITTE := ["OCRA", "TURBO", "TRIBUNA", "PORTICO", "GORGOLI", "TRULLALLA", "GNAMBOLLA"]
const PASSO_BORDO := 0.25

var _arena: Arena
var _pianta: Dictionary


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	Arena.mappa = Mappe.DI_SERIE
	var fuori := ""
	for a in Mappe.argomenti():
		if a.begins_with("fuori="):
			fuori = a.trim_prefix("fuori=")
	if fuori == "":
		printerr("serve fuori=<cartella>")
		quit(1)
		return
	_arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(_arena)
	for i in 4:
		await process_frame
		await physics_frame
	_pianta = _arena.pianta()
	var colori := {}
	for ala: String in VestitoArena.COLORI:
		colori[ala] = (VestitoArena.COLORI[ala] as Array).map(func(c: Color) -> String: return c.to_html(false))
	var tutto := {"impronta": VestitoArena.impronta(_arena), "colori": colori, "parti": VestitoArena.ZONE, "tinte": VestitoArena.TINTE,
			"nomi": VestitoArena.NOMI, "zone": _zone(), "rampe": _pianta["rampe"], "muri": _muri(),
			"sponde": _sponde(), "oggetti": _oggetti(), "pali": _pali(), "scritte": _scritte(), "palla": _palla(),
			"gara": _gara(), "tribune": Tribune.misure(), "verso_il_sole": _uno(Gonfiabile.VERSO_IL_SOLE)}
	DirAccess.make_dir_recursive_absolute(fuori)
	FileAccess.open("%s/arena.json" % fuori, FileAccess.WRITE).store_string(JSON.stringify(tutto))
	for k: String in tutto:
		if tutto[k] is Array:
			print("  %-8s %d" % [k, (tutto[k] as Array).size()])
	print("scritto %s/arena.json" % fuori)
	quit()


func _zone() -> Array:
	var fuori := []
	var zone: Array = _pianta["zone"]
	for i in zone.size():
		var z: Dictionary = zone[i]
		var quota := float(z["quota"])
		fuori.append({"nome": z["nome"], "quota": quota, "base": quota - Arena.SPESSORE_PIANO, "tinta": z["tinta"],
				"parti": _poligoni(_arena._parti_scoperte(i)), "pezzi": _poligoni(_arena.pezzi_della_zona(i)),
				"bordi": _bordi(i) if quota > -1.0 else []})
	return fuori


## I bordi di un piano, a tratti: `[da, a, fuori, che cosa c'è]` — `vuoto` (di lì ci si butta; a terra, il taglio che una
## rampa fa nel pavimento), `parapetto`, `rampa` (è l'ingresso), `muro` (c'è il perimetro, o un muro che sale oltre).
func _bordi(quale: int) -> Array:
	var quota := float(_pianta["zone"][quale]["quota"])
	var fuori := []
	for giro: PackedVector2Array in _arena.pezzi_della_zona(quale):
		for i in giro.size():
			var p := giro[i]
			var q := giro[(i + 1) % giro.size()]
			if p.distance_to(q) < 0.05:
				continue
			var verso := (q - p).normalized().orthogonal()
			if Geometry2D.is_point_in_polygon((p + q) * 0.5 + verso * 0.05, giro):
				verso = -verso
			var passi := maxi(1, roundi(p.distance_to(q) / PASSO_BORDO))
			var inizio := 0
			var ora := ""
			for k in passi + 1:
				var qui := _che_bordo(p.lerp(q, (k + 0.5) / passi), verso, quota) if k < passi else "fine"
				if qui == ora:
					continue
				if ora != "" and ora != "continua":
					fuori.append([_due(p.lerp(q, float(inizio) / passi)), _due(p.lerp(q, float(k) / passi)), _due(verso), ora])
				ora = qui
				inizio = k
	return fuori


func _che_bordo(dove: Vector2, verso: Vector2, quota: float) -> String:
	if _arena._piano_alla_quota(dove + verso * 0.3, quota):
		return "continua"
	for r: Dictionary in _pianta["rampe"] if quota > 0.0 else []:
		# La rampa c'è davvero, lì davanti: di sbieco i suoi angoli lasciano due triangoli di vuoto.
		var impronta := Posti.cuneo(r)
		var sopra := PackedVector2Array([Vector2(impronta[0].x, impronta[0].z), Vector2(impronta[1].x, impronta[1].z),
				Vector2(impronta[2].x, impronta[2].z), Vector2(impronta[3].x, impronta[3].z)])
		if Geometry2D.is_point_in_polygon(dove + verso * 0.15, sopra) \
				and minf(absf(float(r["quota_da"]) - quota), absf(float(r["quota_a"]) - quota)) < 0.2:
			return "rampa"
	# A terra un muro non chiude niente: il taglio di una rampa va giù fino alla vasca, muro o non muro.
	for m: Dictionary in _pianta["muri"] if quota > 0.0 else []:
		var piede := float(m["quota"])
		if piede + float(m["alto"]) < quota + 0.3 or piede > quota + 0.3:
			continue
		var locale := (dove + verso * 0.3 - _arena._punto(m["centro"])).rotated(deg_to_rad(float(m.get("giro", 0.0))))
		if (locale.abs() - _arena._punto(m["misura"]) * 0.5).max(Vector2.ZERO).length() < 0.35:
			return "parapetto" if piede > quota - 0.2 else "muro"
	return "vuoto"


func _muri() -> Array:
	var fuori := []
	for m: Dictionary in _pianta["muri"]:
		var n: Dictionary = m.duplicate()
		var posto := Transform3D(Basis(Vector3.UP, deg_to_rad(float(m.get("giro", 0.0)))), Vector3(float(m["centro"][0]),
				float(m["quota"]) + float(m["alto"]) * 0.5, float(m["centro"][1])))
		n["giro"] = float(m.get("giro", 0.0))
		n["tondo"] = Arena._e_tondo(String(m["nome"])) and absf(float(m["misura"][0]) - float(m["misura"][1])) < 0.01
		n["regge"] = Apertura._regge_un_piano(m, _pianta)
		n["coperto"] = VestitoArena.sotto_un_piano(_arena, _pianta, m, posto)
		fuori.append(n)
	return fuori


func _sponde() -> Array:
	var fuori := []
	for s: Dictionary in _pianta["sponde"]:
		var base := Basis.from_euler(_arena._giro_sponda(s) * (PI / 180.0))
		var faccia := _arena._punto(s["faccia"])
		var scatole := [{"misura": _uno(Vector3(faccia.x, faccia.y, Muratura.SPESSORE_SPONDA)), "dove": [0, 0, 0], "filo": false}]
		for lato: Dictionary in Muratura.lati_della_cornice(faccia):
			scatole.append({"misura": _uno(lato["mis"]), "dove": _uno(lato["pos"]), "filo": true})
		fuori.append({"nome": s["nome"], "dove": [float(s["centro"][0]), float(s["quota"]), float(s["centro"][1])],
				"x": _uno(base.x), "y": _uno(base.y), "z": _uno(base.z), "scatole": scatole,
				"sdraiata": String(s.get("sdraiata", "")), "filo": Arena.NEON_SPONDA.to_html(false)})
	return fuori


func _oggetti() -> Array:
	return Gonfiabile.in_campo.map(func(o: Dictionary) -> Dictionary:
		var posto: Transform3D = o["posto"]
		return {"nome": o["nome"], "tipo": o["tipo"], "dove": _uno(posto.origin), "giro": rad_to_deg(posto.basis.get_euler().y),
				"tinta": (o["tinta"] as Color).to_html(false), "altra": (o["altra"] as Color).to_html(false)})


## I pali dei dischi che stanno sopra la cima del loro muro: dietro il disco, dalla parte del muro.
func _pali() -> Array:
	var fuori := []
	for b: Dictionary in _pianta.get("bonus", []):
		if b.has("palo_da"):
			var dietro := Vector3(0, 0, -0.25).rotated(Vector3.UP, deg_to_rad(float(b["giro"])))
			fuori.append({"nome": b["nome"], "dove": [float(b["dove"][0]) + dietro.x, float(b["dove"][1]) + dietro.z],
					"da": float(b["palo_da"]) - 0.1, "a": float(b["quota"])})
	return fuori


## I triangoli delle lettere, alte un metro, distese: `punti` in piano, `indici`.
func _scritte() -> Dictionary:
	var fuori := {}
	for parola: String in SCRITTE:
		var testo := TextMesh.new()
		testo.text = parola
		testo.font = load(Vestizione.CARATTERE_INSEGNE)
		testo.font_size = 64
		testo.pixel_size = 1.0 / 46.0
		testo.depth = 0.0
		testo.curve_step = 6.0
		var dati := testo.surface_get_arrays(0)
		var punti: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
		var indici: PackedInt32Array = dati[Mesh.ARRAY_INDEX] if dati[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(punti.size()))
		fuori[parola] = {"punti": Array(punti).map(func(p: Vector3) -> Array: return [p.x, -p.y]), "indici": Array(indici)}
	return fuori


func _palla() -> Dictionary:
	var porte := []
	for p: Dictionary in _arena.palle().porte():
		porte.append({"dove": _uno(p["bocca"]), "verso": _uno(p["verso"])})
	return {"porte": porte, "cannoni": _arena.palle().cannoni().map(_uno), "larga": Palle.LARGA, "alta": Palle.ALTA,
			"fonda": Palle.FONDA, "spessore": Palle.SPESSORE}


func _gara() -> Dictionary:
	var aste := []
	for i in _arena.bandiere().quante():
		var drappo: MeshInstance3D = _arena.bandiere()._aste[i]["drappo"]
		aste.append({"dove": _uno(_arena.bandiere().dove(i)), "giro": rad_to_deg(drappo.get_parent_node_3d().rotation.y),
				"telo": _uno((drappo.mesh as BoxMesh).size), "dove_telo": _uno(drappo.position),
				"colore": _arena.bandiere().colore_di(i).to_html(false)})
	return {"aste": aste, "alta": Bandiere.ALTA}


# ------------------------------------------------------------------ numeri per il JSON

static func _uno(p: Vector3) -> Array:
	return [p.x, p.y, p.z]


static func _due(p: Vector2) -> Array:
	return [p.x, p.y]


static func _poligoni(pezzi: Array) -> Array:
	return pezzi.map(func(p: PackedVector2Array) -> Array: return Array(p).map(_due))
