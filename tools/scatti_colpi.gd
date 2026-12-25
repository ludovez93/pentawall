extends SceneTree

## Attrezzo di lavorazione: **i colpi, fotogramma per fotogramma** (tappa 18, passo 5). Una cosa che si
## dissolve non si giudica da uno scatto solo: qui ogni momento si prende tutto, dal fotogramma prima
## a quando è finito, con la camera e l'interfaccia di chi gioca, e accanto si scrive quanti pezzi si
## disegnano. I dardi sono veri; fermi sono solo gli avversari.
##
## Uso (vuole la finestra):  godot --path . --resolution 874x402 --fixed-fps 60 -s tools/scatti_colpi.gd
##           -- mappa=piana cartella=<dove> [solo=uscita]
## Momenti: bocca, bocca_altrui, muro, sponda, colpo, lontano, uscita, uscita_lontano, dietro,
## vasca_tonfo, vasca_dardo, preso_io, sei.
## Scrive `<cartella>/<momento>-<fotogramma>.png` e `<cartella>/<momento>.txt`.

const QUANTI := 44

var _arena: Arena
var _tu: Giocatore
var _bot: Array
var _cartella := "res://scatti"
var _solo := ""
var _campo := {}


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	seed(18)
	Arena.mappa = Mappe.da_riga()
	for a in Mappe.argomenti():
		if a.begins_with("cartella="):
			_cartella = a.trim_prefix("cartella=")
		elif a.begins_with("solo="):
			_solo = a.trim_prefix("solo=")
	DirAccess.make_dir_recursive_absolute(_cartella)
	Arena.modo_partita = true
	Modalita._scelta = Modalita.SCONTRO
	_arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(_arena)
	while _arena.conto_alla_rovescia() > 0.0 or _arena.avversari().size() < Arena.NOMI.size():
		await process_frame
	_tu = _arena.giocatore()
	_bot = _arena.avversari()
	_arena.set("_prossima_riscelta", INF)
	for uno: Avversario in _bot:
		uno.set_physics_process(false)
	_via()
	await _riposa(150)
	_campo = _campo_libero()
	print("campo libero: ", _campo)

	if _tocca("bocca"):
		_metti_in_campo()
		await _riposa(40)
		await _prendi("bocca", func() -> void: _tu.spara(), 30)
	if _tocca("bocca_altrui"):
		_metti_in_campo()
		var chi := _chi("BRACE")
		_piazza(chi, 7.0, 0.6, true)
		await _riposa(40)
		await _prendi("bocca_altrui", func() -> void: _tira(chi, _tu.global_position + Vector3(3.0, 1.2, 0.0)), 30)
	for voce in [["muro", Arena.GRUPPO_PARETI], ["sponda", Muratura.GRUPPO_SPONDE]]:
		if not _tocca(voce[0]):
			continue
		_via()
		var posto := _davanti_a(voce[1])
		print(voce[0], ": ", posto)
		if posto.is_empty():
			continue
		_tu.global_position = posto["dove"]
		_tu.ferma()
		_tu.punta(posto["giro"], posto.get("pendenza", 2.0))
		await _riposa(60)
		await _prendi(voce[0], func() -> void: _tu.spara())
	if _tocca("colpo"):
		var chi := _chi("LAMPO")
		await _uno_davanti(chi, 8.0)
		await _prendi("colpo", func() -> void: _tu.spara())
	if _tocca("lontano"):
		# Due che si tirano fra loro, a venti metri: chi ha preso chi.
		_metti_in_campo()
		var chi := _chi("BRACE")
		var preso := _chi("QUARZO")
		_piazza(chi, 18.0, -3.6, false)
		_piazza(preso, 19.0, 2.6, false)
		await _riposa(50)
		preso.set("_immunita", 0.0)
		await _prendi("lontano", func() -> void: _tira(chi, preso.global_position + Vector3(0, 1.0, 0)))
	for voce in [["uscita", 8.0, "NEBBIA"], ["uscita_lontano", 19.0, "TORO"]]:
		if not _tocca(voce[0]):
			continue
		var chi := _chi(voce[2])
		await _uno_davanti(chi, voce[1])
		_arena._concorrenti[_arena._riga_di(chi)]["tacche"] = 1
		_arena._mostra_le_tacche(_arena._riga_di(chi))
		await _riposa(4)
		await _prendi(voce[0], func() -> void: _tu.spara(), 60)
	if _tocca("dietro"):
		# Uno esce e un altro gli sta proprio dietro: quanto resta coperto.
		var chi := _chi("NEBBIA")
		await _uno_davanti(chi, 8.0)
		_piazza(_chi("LAMPO"), 13.0, 0.8, true)
		_arena._concorrenti[_arena._riga_di(chi)]["tacche"] = 1
		await _riposa(30)
		await _prendi("dietro", func() -> void: _tu.spara(), 80)
		for giro in 3:
			# I pezzi volano a caso: una volta sola non dice niente.
			_piazza(chi, 8.0, 0.8, true)
			chi.set("_immunita", 0.0)
			_arena._concorrenti[_arena._riga_di(chi)]["tacche"] = 1
			await _riposa(30)
			await _prendi("dietro%d" % (giro + 2), func() -> void: _tu.spara(), 80)
	if _tocca("vasca_tonfo"):
		var v := _vasca()
		_via()
		_tu.global_position = v["dove"] + Vector3(0, 3.2, 0)
		_tu.ferma()
		_tu.punta(v["giro"], -14.0)
		await _prendi("vasca_tonfo", func() -> void: pass, 70)
	if _tocca("vasca_dardo"):
		var v := _vasca()
		_via()
		_tu.global_position = v["dove"]
		_tu.ferma()
		_tu.punta(v["giro"], -13.0)
		await _riposa(50)
		await _prendi("vasca_dardo", func() -> void: _tu.spara())
	if _tocca("preso_io"):
		_metti_in_campo()
		var chi := _chi("TORO")
		_piazza(chi, 12.0, -1.6, true)
		await _riposa(40)
		_tu.set("_immunita", 0.0)
		await _prendi("preso_io", func() -> void: _tira(chi, _tu.global_position + Vector3(0, 1.0, 0)), 70)
	if _tocca("sei"):
		# Tutti insieme: tu e cinque avversari sparate nello stesso fotogramma, e due escono.
		_metti_in_campo()
		var k := 0
		for uno: Avversario in _bot:
			_piazza(uno, [8.0, 11.0, 14.0, 16.0, 19.0][k], [-3.4, 2.6, -1.8, 4.4, -5.4][k], k % 2 == 0)
			uno.set("_immunita", 0.0)
			k += 1
		for uno: Avversario in [_bot[0], _bot[2]]:
			_arena._concorrenti[_arena._riga_di(uno)]["tacche"] = 1
		_tu.set("_immunita", 0.0)
		await _mira_a((_bot[0] as Node3D).global_position + Vector3(0, 1.0, 0))
		await _prendi("sei", func() -> void:
			_tu.spara()
			_tira(_bot[0], (_bot[1] as Node3D).global_position + Vector3(0, 1.0, 0))
			_tira(_bot[1], (_bot[2] as Node3D).global_position + Vector3(0, 1.0, 0))
			_tira(_bot[2], (_bot[3] as Node3D).global_position + Vector3(0, 1.0, 0))
			_tira(_bot[3], (_bot[4] as Node3D).global_position + Vector3(0, 1.0, 0))
			_tira(_bot[4], _tu.global_position + Vector3(0, 1.0, 0)), 70)
	print("fatto")
	quit()


func _tocca(nome: String) -> bool:
	return _solo == "" or _solo.split(",").has(nome)


func _chi(nome: String) -> Avversario:
	for uno: Avversario in _bot:
		if uno.personaggio == nome:
			return uno
	return _bot[0]


func _via() -> void:
	for uno: Node3D in _bot:
		uno.global_position = Vector3(0, -80, 0)


## Un dardo vero di un avversario, dalla sua canna, con la sua strada dei punti.
func _tira(chi: Avversario, dove: Vector3) -> void:
	var da := chi._bocca()
	var esclusi: Array[RID] = [chi.get_rid()]
	var dardo := Proiettile.lancia(_arena, da, (dove - da).normalized(), esclusi, chi)
	dardo.colpito.connect(chi._su_colpo)
	chi.corpo().spara()


func _metti_in_campo() -> void:
	_via()
	_tu.global_position = _campo["dove"]
	_tu.ferma()
	_tu.punta(_campo["giro"], -3.0)


func _dove(avanti: float, destra: float) -> Vector3:
	var a := deg_to_rad(float(_campo["giro"]))
	return (_campo["dove"] as Vector3) + Vector3(-sin(a), 0, -cos(a)) * avanti + Vector3(cos(a), 0, -sin(a)) * destra


func _piazza(chi: Avversario, avanti: float, destra: float, verso_me: bool) -> void:
	chi.global_position = _dove(avanti, destra)
	chi.velocity = Vector3.ZERO
	chi.rotation.y = deg_to_rad(float(_campo["giro"]) + (180.0 if verso_me else 90.0 * signf(destra)))
	chi.reset_physics_interpolation()


func _uno_davanti(chi: Avversario, metri: float) -> void:
	_metti_in_campo()
	_piazza(chi, metri, 0.8, true)
	await _riposa(30)
	await _mira_a(chi.global_position + Vector3(0, 1.0, 0))
	chi.set("_immunita", 0.0)


func _mira_a(punto: Vector3) -> void:
	for i in 12:
		var occhio := _tu.camera().global_position
		var v := punto - occhio
		_tu.punta(rad_to_deg(atan2(-v.x, -v.z)), rad_to_deg(atan2(v.y, Vector2(v.x, v.z).length())))
		await process_frame
	await _riposa(20)


## Prima il fotogramma di quiete, poi l'azione, poi tutti i fotogrammi, uno per uno.
func _prendi(nome: String, azione: Callable, quanti := QUANTI) -> void:
	var foto: Array[Image] = []
	var righe := PackedStringArray()
	for i in quanti + 1:
		if i == 1:
			azione.call()
		await process_frame
		await RenderingServer.frame_post_draw
		foto.append(root.get_texture().get_image())
		var disegni := RenderingServer.viewport_get_render_info(root.get_viewport_rid(),
				RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
		righe.append("%d %d %d" % [i, disegni, _effetti()])
	for i in foto.size():
		foto[i].save_png("%s/%s-%02d.png" % [_cartella, nome, i])
	var testo := FileAccess.open("%s/%s.txt" % [_cartella, nome], FileAccess.WRITE)
	testo.store_string("\n".join(righe))
	print("%s: %d fotogrammi" % [nome, foto.size()])
	await _riposa(90)


## Quanti dei pezzi disegnati sono dei colpi: le particelle accese, le impronte, i gonfi, i lampi.
func _effetti() -> int:
	var conta := 0
	for nodo in Scintille.attivo.get_children():
		if nodo is CPUParticles3D and (nodo as CPUParticles3D).emitting or nodo is MeshInstance3D and (nodo as MeshInstance3D).visible:
			conta += 1
	for dardo: Proiettile in root.find_children("*", "Proiettile", true, false):
		conta += 1 if (dardo.get("_lampo") as Node3D).visible else 0
	return conta


func _riposa(quanti: int) -> void:
	for i in quanti:
		await process_frame


func _raggio(da: Vector3, a: Vector3) -> Dictionary:
	return _tu.get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(da, a, Strati.TIRO, [_tu.get_rid()]))


func _ricomparse() -> Array:
	# Prima quelle vicine al centro, dove la mappa è vestita.
	var tutte := (_arena.get("_rinascite") as Array).map(func(r: Dictionary) -> Vector3: return r["dove"])
	tutte.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_to(_mezzo()) < b.distance_to(_mezzo()))
	return tutte


## Un posto piano con venti metri liberi davanti, più largo che si può: si cerca, non si scrive a mano.
func _campo_libero() -> Dictionary:
	# Nella mappa di oggi il posto è quello di `scatti_duello.gd`.
	if Arena.mappa == Mappe.DI_SERIE:
		return {"dove": Vector3(-18.5, 0.05, -11.0), "giro": 50.0}
	var migliore := {"dove": _ricomparse()[0], "giro": 0.0, "largo": 0.0}
	for x in range(-52, 53, 4):
		for z in range(-42, 43, 4):
			var terra := _raggio(Vector3(x, 1.5, z), Vector3(x, -0.5, z))
			if terra.is_empty() or absf((terra["position"] as Vector3).y) > 0.1:
				continue
			var dove := Vector3(x, 0.05, z)
			for giro in range(0, 360, 15):
				var largo := _quanto_e_largo(dove, deg_to_rad(giro))
				if largo > float(migliore["largo"]):
					migliore = {"dove": dove, "giro": float(giro), "largo": largo}
	return migliore


func _quanto_e_largo(dove: Vector3, a: float) -> float:
	var avanti := Vector3(-sin(a), 0, -cos(a))
	var destra := Vector3(cos(a), 0, -sin(a))
	# La camera sta dietro e a destra: anche lì ci vuole posto.
	for lato in [-1.5, 0.0, 1.5, 2.5]:
		if not _raggio(dove + Vector3(0, 1.6, 0), dove + Vector3(0, 1.6, 0) - avanti * 5.0 + destra * lato).is_empty() \
				or not _raggio(dove + Vector3(0, 1.6, 0), dove + Vector3(0, 1.6, 0) + avanti * 4.0 + destra * lato).is_empty():
			return 0.0
	for metri in [4.0, 8.0, 12.0, 16.0, 19.0]:
		var sotto := _raggio(dove + avanti * metri + Vector3(0, 1.0, 0), dove + avanti * metri - Vector3(0, 1.0, 0))
		if sotto.is_empty() or absf((sotto["position"] as Vector3).y - dove.y) > 0.2:
			return 0.0
	var largo := 0.0
	for lato in [0.0, 0.8, 1.6, 2.4, 3.2, 4.0]:
		for segno in [-1.0, 1.0]:
			for alto in [0.4, 1.6]:
				var su := dove + Vector3(0, alto, 0)
				if not _raggio(su, su + avanti * 20.0 + destra * lato * segno).is_empty():
					return largo
		largo = lato + 0.1
	return largo


## Un posto davanti a una parete, o a una sponda, a sei-dieci metri: la prima cosa che si incontra
## dalla canna e dalla camera è lei.
func _davanti_a(gruppo: StringName) -> Dictionary:
	for dove: Vector3 in _ricomparse():
		for giro in range(0, 360, 5):
			for pendenza in [2.0, 8.0]:
				var a := deg_to_rad(giro)
				var p := deg_to_rad(pendenza)
				var verso := Vector3(-sin(a) * cos(p), sin(p), -cos(a) * cos(p))
				var da := dove + Vector3(0, 1.6, 0) + Vector3(cos(a), 0, -sin(a)) * 0.6
				var urto := _raggio(da, da + verso * 11.0)
				if urto.is_empty() or da.distance_to(urto["position"]) < 6.0:
					continue
				var corpo := urto["collider"] as Node
				var intorno := true
				for scarto in [-1.2, 1.2]:
					var accanto := _raggio(da, da + verso.rotated(Vector3.UP, scarto / da.distance_to(urto["position"])) * 13.0)
					intorno = intorno and not accanto.is_empty() and accanto["collider"] == corpo
				if intorno and corpo.is_in_group(gruppo) and absf((urto["normal"] as Vector3).dot(verso)) > 0.75:
					return {"dove": dove, "giro": float(giro), "pendenza": pendenza}
	return {}


func _mezzo() -> Vector3:
	return Vector3(3.6, 0, 6.6) if Arena.mappa == "piana" else Vector3.ZERO


## Un punto della vasca di palline col fondo sgombro e il cielo sopra, che guarda verso il mezzo.
func _vasca() -> Dictionary:
	var centro := _mezzo()
	for raggio in [9.0, 8.0, 10.0]:
		for giro in range(30, 390, 10):
			var dove := centro + Vector3(cos(deg_to_rad(giro)), 0, sin(deg_to_rad(giro))) * float(raggio)
			var sgombro := true
			for scarto in [Vector3.ZERO, Vector3(0.7, 0, 0), Vector3(-0.7, 0, 0), Vector3(0, 0, 0.7), Vector3(0, 0, -0.7)]:
				var sotto := _raggio(dove + scarto + Vector3(0, 5.0, 0), dove + scarto - Vector3(0, 3.0, 0))
				sgombro = sgombro and not sotto.is_empty() and absf((sotto["position"] as Vector3).y + 2.0) < 0.05
			if not sgombro:
				continue
			var v := centro - dove
			if _raggio(dove, dove - v.normalized() * 3.0).is_empty():
				return {"dove": dove - Vector3(0, 1.95, 0), "giro": rad_to_deg(atan2(-v.x, -v.z)) - 14.0}
	return {"dove": centro, "giro": 0.0}
