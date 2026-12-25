extends SceneTree

## Attrezzo di diagnosi: **dove si cade nel vuoto**. Non fa parte del gioco.
##
## Nato il 21/11/2026, dal telefono: *«l'ultima partita mi ha fatto cadere nel vuoto
## ancora una volta»*. L'arena non ha una rete sotto: chi esce dal pavimento cade per
## sempre. Qui si cercano i posti da cui succede.
##
## Una griglia di colonne ogni dieci centimetri raccoglie i piani su cui si sta in piedi
## (come `scansione_gradini.gd`). Per ogni piano si guardano le quattro colonne vicine:
## se alla stessa altezza c'è aria e, scendendo dritti da lì, non si incontra niente,
## quella colonna è un **bordo sul vuoto**. I bordi vicini si raccolgono in buchi.
##
## Nelle mappe a posti contano solo i piani **a cui si arriva** da una ricomparsa, camminando,
## saltando o lasciandosi cadere: la cima del recinto cade dentro la griglia, e se nessuno ci sale
## non è un buco. Se ci si sale, lo è, e si dice da quale pavimento.
##
## Uso:  godot --headless --path . -s tools/scansione_buchi.gd [-- mappa=piana]

const PASSO := 0.1
## Quanto oltre il bordo dei pavimenti si guarda. Spostata di qualche centimetro dai numeri
## tondi: una colonna esattamente sul filo fra il pavimento e la faccia di un muro (nella
## palestra x = 40,00) passa di taglio fra i due e non tocca niente, ma lì il corpo non passa.
const OLTRE := 0.363
const TESTA := 1.75
## Quanto sotto il piano di partenza deve esserci ancora qualcosa: oltre, è vuoto.
const FONDO := -30.0
## Quanto si sale da una colonna alla vicina: il salto (1,06 m) e un filo.
const SALTO := 1.1

var _spazio: PhysicsDirectSpaceState3D
## Mezza misura della griglia, e fra che quote si sta in piedi: dai pavimenti della pianta.
var _mezza := Vector2.ZERO
var _alto := 0.0
var _basso := 0.0
var _pancia := SphereShape3D.new()


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	Arena.mappa = Mappe.da_riga()
	if Arena.mappa == "":
		quit(1)
		return
	var arena: Node3D = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	for i in 6:
		await process_frame
		await physics_frame
	_spazio = arena.get_world_3d().direct_space_state
	var inizio := Time.get_ticks_msec()
	_pancia.radius = Giocatore.RAGGIO_CORPO - 0.04
	var pianta: Dictionary = arena.call("pianta")
	for zona: Dictionary in pianta["zone"]:
		for p: Array in zona["poligono"]:
			_mezza = _mezza.max(Vector2(absf(float(p[0])), absf(float(p[1]))))
	_mezza += Vector2(OLTRE, OLTRE)
	_alto = float(pianta["misura"]["quote"][-1]) + 5.0
	_basso = float(pianta["misura"]["quote"][0]) - 0.6

	var m := int(round(_mezza.x * 2.0 / PASSO)) + 1
	var n := int(round(_mezza.y * 2.0 / PASSO)) + 1
	var colonne := []
	colonne.resize(m * n)
	for i in m:
		for j in n:
			colonne[i * n + j] = _piani(-_mezza.x + i * PASSO, -_mezza.y + j * PASSO)

	var raggiunti := {}
	if Posti.e_a_posti(pianta):
		raggiunti = _dove_si_arriva(colonne, m, n, arena.get("_rinascite"))
		print("%d colonne raggiunte da chi gioca" % raggiunti.size())

	# I bordi sul vuoto: chiave "i,j" -> {quota del piano da cui ci si arriva, chi}.
	var bordi := {}
	for i in m:
		for j in n:
			for piano in colonne[i * n + j]:
				var h: float = piano[0]
				if not raggiunti.is_empty() and not raggiunti.has(_chiave(i * n + j, h)):
					continue
				for v in [[i + 1, j], [i - 1, j], [i, j + 1], [i, j - 1]]:
					if v[0] < 0 or v[1] < 0 or v[0] >= m or v[1] >= n:
						continue
					var chiave := "%d,%d" % [v[0], v[1]]
					if bordi.has(chiave):
						continue
					var x: float = -_mezza.x + int(v[0]) * PASSO
					var z: float = -_mezza.y + int(v[1]) * PASSO
					if _cade(x, h, z):
						bordi[chiave] = {"i": v[0], "j": v[1], "quota": h, "chi": piano[1], "da": i * n + j}

	# I buchi: bordi che si toccano (anche in diagonale).
	var visti := {}
	var buchi := []
	for chiave in bordi:
		if visti.has(chiave):
			continue
		var coda: Array = [chiave]
		visti[chiave] = true
		var b := {"n": 0, "da": Vector2(INF, INF), "a": Vector2(-INF, -INF),
				"quota_min": INF, "quota_max": -INF, "chi": {}, "come": ""}
		if not raggiunti.is_empty():
			b["come"] = _da_che_pavimento(raggiunti, colonne, bordi[chiave]["da"], n, bordi[chiave]["quota"])
		while not coda.is_empty():
			var k: String = coda.pop_back()
			var c: Dictionary = bordi[k]
			var p := Vector2(-_mezza.x + int(c["i"]) * PASSO, -_mezza.y + int(c["j"]) * PASSO)
			b["n"] = int(b["n"]) + 1
			b["da"] = (b["da"] as Vector2).min(p)
			b["a"] = (b["a"] as Vector2).max(p)
			b["quota_min"] = minf(b["quota_min"], c["quota"])
			b["quota_max"] = maxf(b["quota_max"], c["quota"])
			var chi: Object = c["chi"]
			if chi is Node:
				b["chi"][String((chi as Node).name)] = true
			for di in [-1, 0, 1]:
				for dj in [-1, 0, 1]:
					var k2 := "%d,%d" % [int(c["i"]) + di, int(c["j"]) + dj]
					if bordi.has(k2) and not visti.has(k2):
						visti[k2] = true
						coda.append(k2)
		buchi.append(b)
	buchi.sort_custom(func(p, q): return int(p["n"]) > int(q["n"]))

	print("%s: %d colonne di bordo sul vuoto, %d buchi (%d ms)" % [
			Mappe.dati(Arena.mappa)["nome"], bordi.size(), buchi.size(), Time.get_ticks_msec() - inizio])
	for b in buchi:
		var da: Vector2 = b["da"]
		var a: Vector2 = b["a"]
		print("  %5d colonne   x %6.2f..%6.2f   z %6.2f..%6.2f   (%.1f × %.1f m)   da quota %.2f..%.2f   accanto a %s   %s" % [
				b["n"], da.x, a.x, da.y, a.y, a.x - da.x + PASSO, a.y - da.y + PASSO,
				b["quota_min"], b["quota_max"], ", ".join((b["chi"] as Dictionary).keys()), b["come"]])
	quit()


## I piani a cui si arriva da una ricomparsa, da una colonna alla vicina: in su fin dove si
## salta, in giù sempre. Il corpo è largo e la colonna no: qui si passa dappertutto dove passerebbe
## lui, e in qualche fessura in più — dalla parte di chi cerca un buco.
func _dove_si_arriva(colonne: Array, m: int, n: int, rinascite: Array) -> Dictionary:
	var visti := {}
	var coda: Array[Vector3] = []
	for r in rinascite:
		var p: Vector3 = r["dove"]
		var i := roundi((p.x + _mezza.x) / PASSO)
		var j := roundi((p.z + _mezza.y) / PASSO)
		for piano in colonne[i * n + j]:
			if absf(float(piano[0]) - (p.y - 0.4)) < 0.3:
				visti[_chiave(i * n + j, piano[0])] = Vector3.INF
				coda.append(Vector3(i, piano[0], j))
	while not coda.is_empty():
		var c: Vector3 = coda.pop_back()
		for v in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
			var i := int(c.x) + int(v[0])
			var j := int(c.z) + int(v[1])
			if i < 0 or j < 0 or i >= m or j >= n:
				continue
			for piano in colonne[i * n + j]:
				var h: float = piano[0]
				var chiave := _chiave(i * n + j, h)
				if h > c.y + SALTO or visti.has(chiave):
					continue
				# Su un gradino alto ci si sale solo se il corpo ci sta: la cima di una sponda è larga
				# quattordici centimetri, e ha un muro dietro.
				if h > c.y + 0.3 and not _ci_sta(-_mezza.x + i * PASSO, h, -_mezza.y + j * PASSO):
					continue
				visti[chiave] = c
				coda.append(Vector3(i, h, j))
	return visti


## Da dove si è lasciato l'ultimo pavimento (o rampa), e per passare su che cosa.
func _da_che_pavimento(raggiunti: Dictionary, colonne: Array, colonna: int, n: int, quota: float) -> String:
	var qui := Vector3(colonna / n, quota, colonna % n)
	var dopo := qui
	while qui != Vector3.INF:
		for piano in colonne[int(qui.x) * n + int(qui.z)]:
			var chi := piano[1] as Node
			if absf(float(piano[0]) - qui.y) < 0.05 and (chi.is_in_group(Muratura.GRUPPO_PAVIMENTI)
					or chi.is_in_group(Arena.GRUPPO_RAMPE) or chi.has_meta(&"scivoli")):
				return "dal pavimento in (%.1f; %.1f) a quota %.1f si passa su %.1f" % [-_mezza.x + qui.x * PASSO,
						-_mezza.y + qui.z * PASSO, qui.y, dopo.y]
		dopo = qui
		qui = raggiunti[_chiave(int(qui.x) * n + int(qui.z), qui.y)]
	return ""


func _ci_sta(x: float, h: float, z: float) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _pancia
	q.transform.origin = Vector3(x, h + 1.0, z)
	q.collision_mask = Strati.SOLIDO
	return _spazio.intersect_shape(q, 1).is_empty()


func _chiave(colonna: int, quota: float) -> int:
	return colonna * 1000 + roundi((quota + 20.0) * 10.0)


## I piani di una colonna su cui si sta in piedi: [quota, chi].
func _piani(x: float, z: float) -> Array:
	var fuori := []
	var da := 30.0
	for k in 16:
		var giu := PhysicsRayQueryParameters3D.create(Vector3(x, da, z), Vector3(x, _basso - 3.4, z),
				Strati.SOLIDO)
		giu.hit_back_faces = false
		var colpo := _spazio.intersect_ray(giu)
		if colpo.is_empty():
			break
		var y: float = (colpo["position"] as Vector3).y
		var normale: Vector3 = colpo["normal"]
		if normale.y > 0.7 and y < _alto and y > _basso:
			var su := PhysicsRayQueryParameters3D.create(Vector3(x, y + 0.05, z),
					Vector3(x, y + TESTA, z), Strati.SOLIDO)
			if _spazio.intersect_ray(su).is_empty() and _aria(Vector3(x, y + 0.05, z)):
				fuori.append([y, colpo["collider"]])
		da = y - 0.02
	return fuori


## Da (x, h + 0.3, z), che deve essere aria, si cade dritti senza trovare niente?
func _cade(x: float, h: float, z: float) -> bool:
	var su := Vector3(x, h + 0.3, z)
	if not _aria(su):
		return false
	# Cinque raggi a due centimetri: uno solo passa anche nel filo fra due pavimenti che si
	# toccano di sbieco, dove un corpo non passa.
	for v: Vector2 in [Vector2.ZERO, Vector2(0.02, 0), Vector2(-0.02, 0), Vector2(0, 0.02), Vector2(0, -0.02)]:
		var giu := PhysicsRayQueryParameters3D.create(su + Vector3(v.x, 0, v.y), Vector3(x + v.x, FONDO, z + v.y), Strati.SOLIDO)
		giu.hit_back_faces = false
		if not _spazio.intersect_ray(giu).is_empty():
			return false
	return true


func _aria(punto: Vector3) -> bool:
	var q := PhysicsPointQueryParameters3D.new()
	q.position = punto
	q.collision_mask = Strati.SOLIDO
	return _spazio.intersect_point(q, 1).is_empty()
