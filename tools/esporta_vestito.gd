extends SceneTree

## **Primo dei tre passi del vestito cotto** (tappa 18): dalla pianta all'elenco di quello che un posto
## deve far vedere, per chi lo modella e lo illumina in Blender (`tappa18/attrezzi/cuoci_posto.py`, fuori
## dal gioco). Il terzo passo è `tools/monta_vestito.gd`.
##
##   godot --headless --path . -s tools/esporta_vestito.gd -- mappa=piana posto=PIAZZA fuori=<cartella>
##
## Scrive due file:
## - `<posto>.json`, gli **elementi**: per ogni voce della pianta il nome, i gruppi in cui si disegna, se
##   vicino alla camera resta pieno, e la sua forma. Le decisioni della pianta — quale pavimento copre
##   quale, di chi è la metà di un muro, che cosa sta sul confine — le prende `Posti`, qui come nel gioco:
##   Blender riceve numeri già decisi e non rilegge la pianta.
## - `<posto>_intorno.bin`, i triangoli di tutto il resto della mappa come si disegna oggi, che nella
##   cottura fanno ombra e rimbalzano colore ma non si salvano.

var _pianta: Dictionary
var _arena: Arena
var _c: Posti.Cantiere
var _posto := ""
var _elementi: Array[Dictionary] = []
## In questa mappa qualcuno sta sotto il pavimento degli altri (`_soffitto_a_terra`).
var _sotto_terra := false


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	Arena.mappa = Mappe.da_riga()
	var fuori := ""
	for a in Mappe.argomenti():
		if a.begins_with("posto="):
			_posto = a.trim_prefix("posto=").to_upper()
		elif a.begins_with("fuori="):
			fuori = a.trim_prefix("fuori=")
	if Arena.mappa == "" or _posto == "" or fuori == "":
		printerr("servono mappa=, posto= e fuori=")
		quit(1)
		return
	Posti.registra = true
	Posti.grezzo = true
	_arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(_arena)
	for i in 4:
		await process_frame
		await physics_frame
	_pianta = _arena.pianta()
	_c = Posti.Cantiere.new(_pianta)
	if _posto == Vestito.FUORI:
		_terreno()
	elif not _c.confini.has(_posto):
		printerr("il posto «%s» non c'è" % _posto)
		quit(1)
		return
	else:
		_soffitto_a_terra()
		_pavimenti()
		_rampe()
		_muri()
		_archi()
		_orli()
		_in_campo()
		_sponde()
		_scritta()
	var confini := {}
	for nome: String in _c.confini:
		confini[nome.to_lower()] = _due(_c.confini[nome])
	DirAccess.make_dir_recursive_absolute(fuori)
	var tinte := {}
	for nome: String in _c.confini:
		tinte[nome.to_lower()] = _c.tinta(nome).to_html(false)
	var testo := JSON.stringify({"mappa": Arena.mappa, "posto": _posto, "tinte": tinte, "confini": confini,
			"impronta": FileAccess.get_sha256(Mappe.pianta(Arena.mappa)), "elementi": _elementi})
	FileAccess.open("%s/%s.json" % [fuori, _posto.to_lower()], FileAccess.WRITE).store_string(testo)
	var triangoli := _intorno("%s/%s_intorno.bin" % [fuori, _posto.to_lower()])
	print("%s, %s: %d elementi, %d triangoli intorno" % [Arena.mappa, _posto, _elementi.size(), triangoli])
	quit()


func _metti(nome: String, gruppi: Array, forma: String, dati: Dictionary, pieno := false) -> void:
	var e := {"nome": nome, "gruppi": gruppi, "forma": forma, "pieno": pieno}
	e.merge(dati)
	_elementi.append(e)


# ------------------------------------------------------------------ le voci della pianta

## Fuori dai posti: la sabbia fino all'orizzonte. Le rocce lontane le mette chi modella.
func _terreno() -> void:
	_metti("terreno", [Vestito.FUORI], "terreno", {"parti": _poligoni(Posti.terreno(_c))}, true)


func _pavimenti() -> void:
	var zone: Array = _pianta["zone"]
	for i in zone.size():
		var z: Dictionary = zone[i]
		if z["posto"] != _posto:
			continue
		var sospesa := bool(z.get("sospesa", false))
		_metti(z["nome"], [_posto], "piano", {"quota": z["quota"], "base": z["base"], "sospesa": sospesa,
				"parti": _poligoni(_arena._parti_scoperte(i)), "pezzi": _poligoni(_arena.pezzi_della_zona(i)),
				"lati": [] if sospesa else _lati_scoperti(i)}, not sospesa)


## Chi sta sotto terra ha per soffitto il pavimento degli altri (la GROTTA dell'ALTA, sotto la PIAZZA e, in fondo a
## un tunnel, sotto lo STADIO): il di sotto è suo, col suo colore e la sua luce, e chi sta sopra non lo fa.
func _soffitto_a_terra() -> void:
	for mia: Dictionary in _pianta["zone"]:
		if float(mia["quota"]) > -1.0:
			continue
		for z: Dictionary in _pianta["zone"]:
			if z["posto"] == mia["posto"] or absf(float(z["quota"])) > 0.5:
				continue
			var parti := Geometry2D.intersect_polygons(Posti.contorno(z["poligono"]), Posti.contorno(mia["poligono"]))
			if parti.is_empty():
				continue
			_sotto_terra = true
			if mia["posto"] == _posto:
				_metti("soffitto, %s sopra %s" % [z["nome"], mia["nome"]], [_posto], "soffitto a terra",
						{"quota": z["base"], "parti": _poligoni(parti)}, true)


## I fianchi di un piano pieno che si vedono: quelli con davanti un pavimento più basso, `[da, a, quota di
## sotto]`, a passi di mezzo metro e poi riuniti. Davanti a una salita che viene da sotto terra il fianco è tutto il
## piano: i muri della salita si fermano un palmo più in basso.
func _lati_scoperti(quale: int) -> Array:
	var quota := float(_pianta["zone"][quale]["quota"])
	var fuori := []
	for giro: PackedVector2Array in _arena.pezzi_della_zona(quale):
		for i in giro.size():
			var p := giro[i]
			var q := giro[(i + 1) % giro.size()]
			if p.distance_to(q) < 0.02:
				continue
			var verso := (q - p).normalized().orthogonal()
			if Geometry2D.is_point_in_polygon((p + q) * 0.5 + verso * 0.05, giro):
				verso = -verso
			var passi := maxi(1, roundi(p.distance_to(q) / 0.5))
			var inizio := -1
			var sotto := NAN
			for k in passi + 1:
				var davanti := p.lerp(q, (k + 0.5) / passi) + verso * 0.15
				var qui := _pavimento_sotto(davanti, quota - 0.1) if k < passi else NAN
				if _sotto_terra and k < passi and absf(quota) < 0.5 and (qui < -1.0 or (is_nan(qui) and _salita_da_sotto(davanti))):
					qui = float(_pianta["zone"][quale]["base"])
				if inizio >= 0 and (is_nan(qui) or absf(qui - sotto) > 0.01):
					fuori.append([_uno(Vector3(p.lerp(q, float(inizio) / passi).x, 0, p.lerp(q, float(inizio) / passi).y)),
							_uno(Vector3(p.lerp(q, float(k) / passi).x, 0, p.lerp(q, float(k) / passi).y)), sotto, [verso.x, verso.y]])
					inizio = -1
				if inizio < 0 and not is_nan(qui):
					inizio = k
					sotto = qui
	return fuori


## C'è una rampa che viene da sotto terra?
func _salita_da_sotto(dove: Vector2) -> bool:
	for r: Dictionary in _pianta["rampe"]:
		var da := Posti._punto2(r["da"])
		var a := Posti._punto2(r["a"])
		var verso := (a - da).normalized()
		var qui := dove - da
		if minf(float(r["quota_da"]), float(r["quota_a"])) < -3.0 and qui.dot(verso) > 0.0 \
				and qui.dot(verso) < da.distance_to(a) - 0.1 and absf(qui.cross(verso)) < float(r["larghezza"]) * 0.5 + 0.1:
			return true
	return false


## Il pavimento più alto sotto `tetto` in un punto; NAN se non ce n'è, o se lì il pavimento continua. Un
## ponte che ci arriva alla stessa quota non copre il fianco: sotto è vuoto, e ci si vedeva attraverso.
func _pavimento_sotto(dove: Vector2, tetto: float, anche_sospesi := true) -> float:
	var quota := NAN
	for z: Dictionary in _pianta["zone"]:
		if not anche_sospesi and bool(z.get("sospesa", false)):
			continue
		if Geometry2D.is_point_in_polygon(dove, Posti.contorno(z["poligono"])):
			var sua := float(z["quota"])
			if absf(sua - tetto - 0.1) < 0.05:
				if bool(z.get("sospesa", false)) and not (_sotto_terra and absf(sua) < 0.5):
					continue
				return NAN
			if sua <= tetto and (is_nan(quota) or sua > quota):
				quota = sua
	return quota


func _rampe() -> void:
	for voce in ["rampe", "scivoli"]:
		for r: Dictionary in _pianta.get(voce, []):
			if r["posto"] == _posto:
				_metti(r["nome"], [_posto], "rampa" if voce == "rampe" else "scivolo", {"rampa": r, "terre": _terre_della_rampa(r),
						"dietro": _dietro_la_rampa(r)}, true)


## Da dove parte ognuno dei due fianchi di una rampa: il pavimento vero più basso che ha accanto (un piano sospeso
## no: sotto ci si passa). NAN, che nel file è un `null`, dove accanto non c'è niente.
func _terre_della_rampa(r: Dictionary) -> Array:
	var da := Posti._punto2(r["da"])
	var a := Posti._punto2(r["a"])
	var v := (a - da).normalized()
	v = Vector2(-v.y, v.x) * (float(r["larghezza"]) * 0.5 + 0.2)
	var fuori := []
	for lato: float in [1.0, -1.0]:
		var bassa := INF
		for k in 9:
			var s := (k + 0.5) / 9.0
			var qui := _pavimento_sotto(da.lerp(a, s) + v * lato, lerpf(float(r["quota_da"]), float(r["quota_a"]), s) - 0.1, false)
			if not is_nan(qui):
				bassa = minf(bassa, qui)
		fuori.append(bassa if bassa < INF else null)
	return fuori


## La testata alta di una rampa che finisce su un piano sospeso: chi passa sotto il piano la vede. `[quota di sotto,
## quota di sopra]`, o niente se la rampa finisce contro un piano pieno.
func _dietro_la_rampa(r: Dictionary) -> Variant:
	var alta := float(r["quota_a"]) > float(r["quota_da"])
	var capo := Posti._punto2(r["a"] if alta else r["da"])
	var verso := (Posti._punto2(r["a"]) - Posti._punto2(r["da"])).normalized() * (1.0 if alta else -1.0)
	var cima := maxf(float(r["quota_a"]), float(r["quota_da"]))
	for z: Dictionary in _pianta["zone"]:
		if Geometry2D.is_point_in_polygon(capo + verso * 0.3, Posti.contorno(z["poligono"])) and absf(float(z["quota"]) - cima) < 0.1:
			if not bool(z.get("sospesa", false)):
				return null
			var sotto := _pavimento_sotto(capo + verso * 0.3, cima - 0.7, false)
			return [maxf(sotto, float(r.get("base", sotto))), float(z["base"])]
	return null


func _muri() -> void:
	for m: Dictionary in _pianta["muri"]:
		# I sostegni di un ponte e i muri della GROTTA partono da sotto: si modella dal pavimento in su.
		var misura := Posti.misura_del_muro(m)
		var posto := Posti.posto_del_muro(m)
		var dove := Vector2(posto.origin.x, posto.origin.z)
		if m["tipo"] in Posti.TONDI:
			var gruppi := _c.intorno(m["posto"], dove, misura.x * 0.5)
			if gruppi.has(_posto):
				_metti(m["nome"], gruppi, m["tipo"], {"muro": m, "sotto_un_arco": _sotto_un_arco(dove)
						or _sotto_un_piano(dove, float(m["quota"]) + float(m["alto"]))})
			continue
		if not m.has("tinta_dietro"):
			if m["posto"] == _posto:
				_metti(m["nome"], [_posto], m["tipo"], {"muro": m, "facce": [[1.0, m["tinta"], _terra(m, 1.0)],
						[-1.0, m["tinta"], _terra(m, -1.0)]]}, Posti.resta_pieno(m))
			continue
		for parte: Array in Posti.meta_del_muro(_c, m):
			if parte[0] == _posto:
				_metti(m["nome"], [_posto], m["tipo"], {"muro": m, "facce": [[parte[1], String(parte[0]).to_lower(),
						_terra(m, parte[1])]]})


## La quota del pavimento davanti a una faccia di un muro, la più bassa lungo tutto il muro (un piano sospeso non conta:
## il muro si vede anche da sotto); se davanti non c'è niente, il piede del muro.
func _terra(m: Dictionary, lato: float) -> float:
	var misura := Posti.misura_del_muro(m)
	var posto := Posti.posto_del_muro(m)
	var cima := float(m["quota"]) + float(m["alto"])
	var bassa := INF
	for k in 9:
		var p := posto * Vector3(misura.x * (k / 8.0 - 0.5) * 0.96, 0, lato * (misura.z * 0.5 + 0.2))
		var qui := _pavimento_sotto(Vector2(p.x, p.z), cima - 0.6, false)
		if not is_nan(qui):
			bassa = minf(bassa, qui)
	return maxf(bassa, float(m["quota"])) if bassa < INF else float(m["quota"]) + 0.11


## Un pilone che regge un pavimento: la palla ne uscirebbe di sopra.
func _sotto_un_piano(dove: Vector2, cima: float) -> bool:
	return (_pianta["zone"] as Array).any(func(z: Dictionary) -> bool: return float(z["base"]) < cima + 0.8 \
			and float(z["quota"]) > cima - 0.1 and Geometry2D.is_point_in_polygon(dove, Posti.contorno(z["poligono"])))


## Un pilone su cui nasce l'arco di un'apertura: la palla in cima ci finirebbe dentro.
func _sotto_un_arco(dove: Vector2) -> bool:
	for a: Dictionary in _pianta.get("aperture", []):
		if a.has("arco"):
			for capo in ["da", "a"]:
				if dove.distance_to(Posti._punto2(a[capo])) < Posti.RAGGIO_PILONE + 0.15:
					return true
	return false


func _archi() -> void:
	for a: Dictionary in _pianta.get("aperture", []):
		if not (a["fra"] as Array).has(_posto):
			continue
		for tubo: Dictionary in Posti._archi(_pianta, a, 40):
			_metti("arco %s" % a["nome"], a["fra"], "arco", {"punti": _tre(tubo["punti"]), "raggio": tubo["raggio"],
					"tinta": String(tubo["colore"]).to_lower()})


## I bordi da cui ci si butta, e il bordo dei piani sospesi: di questi il giro intero, unito, senza i
## tratti in cui un altro pavimento continua alla stessa quota.
func _orli() -> void:
	for s: Dictionary in _pianta.get("cadute", []):
		var dentro := Posti._dentro_dal_bordo(_arena, s)
		var mezzo := (Posti._punto2(s["da"]) + Posti._punto2(s["a"])) * 0.5 + dentro * 0.2
		if Posti.posto_di(_pianta, Vector3(mezzo.x, float(s["quota"]), mezzo.y)) == _posto:
			_metti(s["nome"], [_posto], "caduta", {"da": s["da"], "a": s["a"], "quota": s["quota"],
					"dentro": [dentro.x, dentro.y]}, true)
	var per_quota := {}
	for z: Dictionary in _pianta["zone"]:
		if z["posto"] == _posto and bool(z.get("sospesa", false)):
			var tutti: Array = per_quota.get(z["quota"], [])
			var nuovo := _antiorario(Posti.contorno(z["poligono"]))
			var restano := []
			for altro: PackedVector2Array in tutti:
				var uniti := Geometry2D.merge_polygons(nuovo, altro)
				if uniti.size() == 1:
					nuovo = uniti[0]
				else:
					restano.append(altro)
			per_quota[z["quota"]] = restano + [nuovo]
	for quota: float in per_quota:
		for giro: PackedVector2Array in per_quota[quota]:
			for tratto: PackedVector2Array in _senza_seguito(giro, quota):
				_metti("orlo a %.0f metri" % quota, [_posto], "orlo", {"quota": quota, "punti": _due(tratto)})


static func _antiorario(p: PackedVector2Array) -> PackedVector2Array:
	if Geometry2D.is_polygon_clockwise(p):
		p.reverse()
	return p


## I tratti di un contorno oltre i quali non c'è un pavimento alla stessa quota, a passi di dieci centimetri.
func _senza_seguito(giro: PackedVector2Array, quota: float) -> Array:
	var tratti := []
	var ora := PackedVector2Array()
	for i in giro.size() + 1:
		var p := giro[i % giro.size()]
		var q := giro[(i + 1) % giro.size()]
		if i == giro.size():
			break
		var verso := (q - p).normalized()
		var fuori := verso.orthogonal()
		if Geometry2D.is_point_in_polygon((p + q) * 0.5 + fuori * 0.05, giro):
			fuori = -fuori
		var passi := maxi(1, ceili(p.distance_to(q) / 0.1))
		for k in passi + 1:
			var qui := p.lerp(q, float(k) / passi)
			if _arena._piano_alla_quota(qui + fuori * 0.3, quota) and not Geometry2D.is_point_in_polygon(qui + fuori * 0.3, giro):
				if ora.size() > 1:
					tratti.append(ora)
				ora = PackedVector2Array()
				continue
			# Dritto per dritto bastano i capi.
			if ora.size() >= 2 and absf((ora[-1] - ora[-2]).cross(qui - ora[-1])) < 0.0001:
				ora[-1] = qui
			elif ora.is_empty() or ora[-1].distance_to(qui) > 0.001:
				ora.append(qui)
	if ora.size() > 1:
		tratti.append(ora)
	# Il giro comincia dove capita: se il primo e l'ultimo tratto si toccano sono uno solo.
	if tratti.size() > 1 and (tratti[0] as PackedVector2Array)[0].distance_to((tratti[-1] as PackedVector2Array)[-1]) < 0.01:
		var coda: PackedVector2Array = tratti.pop_back()
		coda.append_array((tratti[0] as PackedVector2Array).slice(1))
		tratti[0] = coda
	return tratti


func _in_campo() -> void:
	for voce in ["ripari", "segni"]:
		for o: Dictionary in _pianta.get(voce, []):
			if o["posto"] == _posto:
				_metti(o["nome"], [_posto if voce == "ripari" else "segno %s" % o["nome"]], o["tipo"], {"cosa": o})
	for s: Dictionary in _pianta.get("soffitti", []):
		if s["posto"] == _posto:
			_metti(s["nome"], ["tetto %s" % s["nome"]], "soffitto", {"soffitto": s}, true)
	for r: Dictionary in _pianta.get("rocce", []):
		if r["posto"] == _posto:
			_metti(r["nome"], [_posto], "roccia piena", {"roccia": r}, true)


func _sponde() -> void:
	for s: Dictionary in _pianta["sponde"]:
		var dove := Vector3(float(s["centro"][0]), float(s["quota"]), float(s["centro"][1]))
		if Posti.posto_di(_pianta, dove) != _posto:
			continue
		var base := Basis.from_euler(_arena._giro_sponda(s) * (PI / 180.0))
		var faccia := Posti._punto2(s["faccia"])
		var scatole := [{"misura": _uno(Vector3(faccia.x, faccia.y, Muratura.SPESSORE_SPONDA)), "dove": [0, 0, 0], "filo": false}]
		for lato: Dictionary in Muratura.lati_della_cornice(faccia):
			scatole.append({"misura": _uno(lato["mis"]), "dove": _uno(lato["pos"]), "filo": true})
		_metti(s["nome"], [_posto], "sponda", {"dove": _uno(dove), "x": _uno(base.x), "y": _uno(base.y), "z": _uno(base.z),
				"scatole": scatole, "lastra": Arena.SPONDA.to_html(false), "filo": Arena.NEON_SPONDA.to_html(false)})


## Il nome del posto, da scrivere a terra: i triangoli delle lettere, alte un metro, distese.
func _scritta() -> void:
	var testo := TextMesh.new()
	testo.text = _posto
	testo.font = load("res://assets/font/RussoOne-Regular.ttf")
	testo.font_size = 64
	testo.pixel_size = 1.0 / 46.0
	testo.depth = 0.0
	testo.curve_step = 6.0
	var dati := testo.surface_get_arrays(0)
	var punti: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
	var indici: PackedInt32Array = dati[Mesh.ARRAY_INDEX] if dati[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(punti.size()))
	_metti("scritta", [_posto], "scritta", {"punti": _due_da_tre(punti), "indici": Array(indici)}, true)


# ------------------------------------------------------------------ il resto della mappa

## Per ogni triangolo nove numeri per i vertici e tre per il colore, in fila: quello che nella cottura
## fa ombra. Chi sta anche nel posto (un pilone sul confine) è già negli elementi.
func _intorno(percorso: String) -> int:
	var numeri := PackedFloat32Array()
	for e in Posti.elementi:
		if (e["gruppi"] as Array).has(_posto) or String(e["gruppi"][0]).begins_with("segno %s," % _posto) \
				or String(e["gruppi"][0]).begins_with("tetto %s," % _posto):
			continue
		var g: Giocattolo.Getto = e["getto"]
		var tinta := Color.TRANSPARENT
		# I pavimenti nascono bianchi: il colore lo mette il loro materiale.
		if g.colori[g.indici[int(e["da"])]].is_equal_approx(Color.WHITE):
			tinta = Posti.pavimento_di(_c.tinta(e["gruppi"][0]), 1)
		_triangoli(numeri, g.vertici, g.colori, g.indici, int(e["da"]), int(e["a"]), tinta, Transform3D())
	# Chi veste il fuori lo rifà: la sabbia e le rocce di prima non gli fanno ombra.
	for nodo in _arena.get_children() if _posto != Vestito.FUORI else []:
		if nodo is MeshInstance3D and nodo.is_in_group(Giocattolo.GRUPPO) and not nodo.has_meta(Posti.GRUPPO):
			var dati := (nodo as MeshInstance3D).mesh.surface_get_arrays(0)
			var indici: PackedInt32Array = dati[Mesh.ARRAY_INDEX]
			_triangoli(numeri, dati[Mesh.ARRAY_VERTEX], dati[Mesh.ARRAY_COLOR], indici, 0, indici.size(), Color.TRANSPARENT,
					(nodo as Node3D).global_transform)
	FileAccess.open(percorso, FileAccess.WRITE).store_buffer(numeri.to_byte_array())
	return numeri.size() / 12


static func _triangoli(numeri: PackedFloat32Array, vertici: PackedVector3Array, colori: PackedColorArray,
		indici: PackedInt32Array, da: int, a: int, tinta: Color, posto: Transform3D) -> void:
	for i in range(da, a, 3):
		for k in 3:
			var p := posto * vertici[indici[i + k]]
			numeri.append_array(PackedFloat32Array([p.x, p.y, p.z]))
		var c := colori[indici[i]] if tinta.a == 0.0 else tinta
		c = c.srgb_to_linear()
		numeri.append_array(PackedFloat32Array([c.r, c.g, c.b]))


# ------------------------------------------------------------------ numeri per il JSON

static func _uno(p: Vector3) -> Array:
	return [p.x, p.y, p.z]


static func _tre(punti: PackedVector3Array) -> Array:
	return Array(punti).map(func(p: Vector3) -> Array: return [p.x, p.y, p.z])


static func _due(punti: PackedVector2Array) -> Array:
	return Array(punti).map(func(p: Vector2) -> Array: return [p.x, p.y])


static func _due_da_tre(punti: PackedVector3Array) -> Array:
	return Array(punti).map(func(p: Vector3) -> Array: return [p.x, -p.y])


static func _poligoni(pezzi: Array) -> Array:
	return pezzi.map(func(p: PackedVector2Array) -> Array: return _due(p))
