extends SceneTree

## **La visuale finisce dentro le cose?** (27/12/2026) Nel castello quello che si vede non è fatto degli stessi numeri di quello che ferma:
## qui le forme vere diventano un solido a parte, che il gioco non conosce, e da tanti posti in cui si cammina, girandosi, si guarda dove sta
## la camera: se una cosa la tocca e se ne vede un pezzo addosso (`dentro`), se una cosa a meno di un metro copre lo schermo (`tappata`), se il personaggio è
## nascosto da una cosa che non è un solido (`nascosto`), se un muro è tagliato e ci si vede attraverso (`bucata`). Dice quali cose sono, e dove.
##
## Uso:  godot --headless --path . --fixed-fps 60 -s tools/camera_dentro.gd -- mappa=castello punti=200 [dove=x,y,z] [elenco=<file>]

const VISTO := 1 << 20
const SCHERMO := Vector2i(1280, 585)
const PENDENZE: Array[float] = [-14.0, 0.0, 12.0]
const VERSI := 8

var _arena: Arena
var _tu: Giocatore
var _righe := PackedStringArray()


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	var quanti := 200
	var elenco := ""
	var solo := Vector3.INF
	for a in OS.get_cmdline_user_args():
		if a.begins_with("punti="):
			quanti = int(a.trim_prefix("punti="))
		elif a.begins_with("elenco="):
			elenco = a.trim_prefix("elenco=")
		elif a.begins_with("dove="):
			var q := a.trim_prefix("dove=").split_floats(",")
			solo = Vector3(q[0], q[1], q[2])
	Arena.mappa = Mappe.da_riga()
	Arena.modo_partita = true
	Modalita._scelta = Modalita.PALLA if Arena.mappa == "castello" else Modalita.SCONTRO
	var schermo := SubViewport.new()
	schermo.size = SCHERMO
	root.add_child(schermo)
	_arena = load("res://scenes/arena.tscn").instantiate()
	schermo.add_child(_arena)
	while _arena.conto_alla_rovescia() > 0.0 or _arena.avversari().size() < Arena.NOMI.size():
		await process_frame
	_arena.set("_tempo", 100000.0)
	_tu = _arena.giocatore()
	for bot in _arena.avversari():
		bot.process_mode = Node.PROCESS_MODE_DISABLED
		bot.global_position = Vector3(0, -80, 0)
	_fai_il_visto()
	seed(11)
	var punti: Array[Vector3] = []
	var mappa := _arena.get_world_3d().navigation_map
	for i in quanti if solo == Vector3.INF else 1:
		punti.append(NavigationServer3D.map_get_random_point(mappa, 1, true) + Vector3(0, 0.1, 0) if solo == Vector3.INF else solo)
	var conto := {"viste": 0, "dentro": 0, "tappata": 0, "nascosto": 0, "bucata": 0}
	var colpevoli := {}
	for dove in punti:
		for v in VERSI:
			for pende in PENDENZE:
				_tu.global_position = dove
				_tu.ferma()
				_tu.punta(v * 360.0 / VERSI, pende)
				# Quello che sta addosso si salta scorrendo (`Giocatore._salta_quello_addosso`): qui già arrivati in fondo.
				_tu.set("_saltato", 9.0)
				for i in 3:
					await physics_frame
					await process_frame
				var esito := _guarda()
				conto["viste"] += 1
				for che in ["dentro", "tappata", "nascosto", "bucata"]:
					if esito[che]:
						conto[che] += 1
				if esito["dentro"] or esito["tappata"] or esito["nascosto"] or esito["bucata"]:
					var chi: String = esito["chi"]
					if not colpevoli.has(chi):
						colpevoli[chi] = 0
					colpevoli[chi] += 1
					_righe.append("%s giro %d pende %d camera %s %s%s%s copre %.0f%% %s" % [_tu.global_position.snappedf(0.01), v * 45, pende,
							_tu.camera().global_position.snappedf(0.01), "DENTRO " if esito["dentro"] else "", "TAPPATA " if esito["tappata"] else "",
							("NASCOSTO " if esito["nascosto"] else "") + ("BUCATA " if esito["bucata"] else ""), esito["copre"] * 100.0, chi])
	print("CAMERA %s: %d viste da %d posti; dentro %d (%.1f %%), tappata %d (%.1f %%), nascosto %d (%.1f %%), bucata %d (%.1f %%)" % [Arena.mappa, conto["viste"], punti.size(),
			conto["dentro"], conto["dentro"] * 100.0 / conto["viste"], conto["tappata"], conto["tappata"] * 100.0 / conto["viste"],
			conto["nascosto"], conto["nascosto"] * 100.0 / conto["viste"], conto["bucata"], conto["bucata"] * 100.0 / conto["viste"]])
	var nomi := colpevoli.keys()
	nomi.sort_custom(func(a: String, b: String) -> bool: return colpevoli[a] > colpevoli[b])
	for n: String in nomi.slice(0, 40):
		print("  %4d  %s" % [colpevoli[n], n])
	if elenco != "":
		var f := FileAccess.open(elenco, FileAccess.WRITE)
		f.store_string("\n".join(_righe))
		f.close()
	quit()


func _fai_il_visto() -> void:
	var tutte: Array = []
	var alto := _arena.get_node_or_null("alto livello")
	tutte = alto.get("_fisse") if alto != null else _arena.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool:
		return m.is_visible_in_tree() and m.has_meta(Posti.GRUPPO))
	var triangoli := 0
	for m: MeshInstance3D in tutte:
		var forma := ConcavePolygonShape3D.new()
		# Da dietro una forma non si vede (la scheda la salta), e quindi non copre niente; le foglie e le stoffe si vedono da tutte e due le parti.
		forma.backface_collision = _doppia(m)
		var facce := m.mesh.get_faces()
		triangoli += facce.size() / 3
		forma.set_faces(facce)
		var corpo := StaticBody3D.new()
		corpo.collision_layer = VISTO
		corpo.collision_mask = 0
		corpo.name = "visto_%s" % m.name
		corpo.set_meta("nome", String(m.name))
		var nodo := CollisionShape3D.new()
		nodo.shape = forma
		corpo.add_child(nodo)
		_arena.add_child(corpo)
		corpo.global_transform = m.global_transform
	print("visto: %d forme, %d triangoli" % [tutte.size(), triangoli])


func _doppia(m: MeshInstance3D) -> bool:
	var s := m.material_override as ShaderMaterial
	return s == null or s.shader.code.contains("cull_disabled")


func _guarda() -> Dictionary:
	var spazio := _arena.get_world_3d().direct_space_state
	var camera := _tu.camera()
	var occhio := camera.global_position
	var fuori := {"bucata": false, "dentro": false, "tappata": false, "nascosto": false, "copre": 0.0, "chi": ""}
	var palla := SphereShape3D.new()
	palla.radius = 0.1
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = palla
	q.transform.origin = occhio
	q.collision_mask = VISTO
	var tocca := spazio.intersect_shape(q, 1)
	var chi := {}
	var casco: Vector3 = _tu.call("_casco")
	var vicino := minf(1.0, occhio.distance_to(casco) - 0.35)
	var alto := tan(deg_to_rad(camera.fov) * 0.5)
	var largo := alto * float(SCHERMO.x) / float(SCHERMO.y)
	var coperti := 0
	for x in 9:
		for y in 5:
			var verso := camera.global_basis * Vector3((x - 4) / 4.0 * largo * 0.95, (y - 2) / 2.0 * alto * 0.95, -1.0)
			var urto := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(occhio + verso * camera.near, occhio + verso * maxf(vicino, camera.near + 0.1), VISTO))
			var saltato := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(occhio, occhio + verso * camera.near, VISTO))
			if camera.near > 0.06 and not saltato.is_empty() and _c_e_un_solido(saltato["position"], spazio):
				fuori["bucata"] = true
				_segna(chi, saltato["collider"], saltato["position"], spazio)
			if not urto.is_empty():
				coperti += 1
				_segna(chi, urto["collider"], urto["position"], spazio)
	fuori["copre"] = coperti / 45.0
	fuori["tappata"] = coperti >= 14
	fuori["dentro"] = coperti >= 5 and not tocca.is_empty()
	var visto := 0
	for punto: Vector3 in [casco, _tu.global_position + Vector3(0, 1.1, 0), _tu.global_position + Vector3(0, 0.6, 0)]:
		var verso := punto - occhio
		var urto := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(occhio + verso * camera.near / maxf(verso.dot(-camera.global_basis.z), 0.1), punto, VISTO))
		if urto.is_empty():
			visto += 1
		elif visto == 0:
			_segna(chi, urto["collider"], urto["position"], spazio)
	fuori["nascosto"] = visto == 0
	var primo := ""
	for n: String in chi:
		if primo == "" or chi[n] > chi[primo]:
			primo = n
	fuori["chi"] = primo
	return fuori


## La cosa, il metro quadro in cui sta, e se lì c'è anche un solido.
func _segna(chi: Dictionary, corpo: Node, dove: Vector3, spazio: PhysicsDirectSpaceState3D) -> void:
	var n := "%s a (%d, %d, %d) %s" % [corpo.get_meta("nome"), roundi(dove.x / 2.0) * 2, roundi(dove.y / 2.0) * 2, roundi(dove.z / 2.0) * 2,
			"solido" if _c_e_un_solido(dove, spazio) else "SENZA SOLIDO"]
	chi[n] = int(chi.get(n, 0)) + 1


func _c_e_un_solido(dove: Vector3, spazio: PhysicsDirectSpaceState3D) -> bool:
	var palla := SphereShape3D.new()
	palla.radius = 0.12
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = palla
	q.transform.origin = dove
	q.collision_mask = Strati.SOLIDO
	return not spazio.intersect_shape(q, 1).is_empty()
