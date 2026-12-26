extends SceneTree

## Attrezzo di lavorazione: **i piedi dell'umano sulle scale e sui pendii del PAESE** (tappa 19, passo S2, fermata 2).
##
## Chi gioca vero sale, scende e taglia di lato le scale. Per ogni piede piantato dice quanto la suola sta sopra (per aria)
## o sotto (dentro) il pavimento: quello su cui si cammina (la fisica) e quello che si vede (i triangoli del vestito).
##
##   godot --headless --fixed-fps 60 --path . -s tools/banco_scale.gd [-- foto=cartella ogni=4]

## nome, da dove parte, verso dove guarda (gradi), leva, secondi
const GIRI := [
	["scalone, su", Vector3(7.2, 0.1, -1.2), 0.0, Vector2(0, 1), 1.5],
	["scalone, giu'", Vector3(7.2, 3.7, -12.0), 180.0, Vector2(0, 1), 1.6],
	["scalone, su piano", Vector3(7.2, 0.1, -2.4), 0.0, Vector2(0, 0.3), 3.0],
	["scalone, di lato", Vector3(5.6, 1.9, -6.6), 0.0, Vector2(1, 0), 0.40],
	["scalone, giu' all'indietro", Vector3(7.2, 3.7, -11.4), 0.0, Vector2(0, -1), 1.4],
	["scala del ballatoio, su", Vector3(-5.7, 0.1, 10.4), 0.0, Vector2(0, 1), 1.4],
	["scala del ballatoio, giu'", Vector3(-5.7, 3.7, 1.6), 180.0, Vector2(0, 1), 1.4],
	["scalone, fermo a meta'", Vector3(7.2, 1.9, -6.6), 0.0, Vector2.ZERO, 1.2],
	["scalone, fermo di fianco", Vector3(7.2, 1.9, -6.6), 90.0, Vector2.ZERO, 1.2],
	["selciato", Vector3(-8.0, 0.1, 10.0), -90.0, Vector2(0, 1), 1.2],
]

var _banco: Object
var _forme: Array = []
var _tu: Giocatore
var _finti: Node
var _foto := ""
var _ogni := 4
var _dati := {}


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	for q in OS.get_cmdline_user_args():
		if q.begins_with("foto="): _foto = q.trim_prefix("foto=")
		if q.begins_with("ogni="): _ogni = int(q.trim_prefix("ogni="))
	_banco = load("res://tools/banco_umano.gd").new()
	Arena.mappa = "paese"
	Arena.modo_partita = true
	Modalita._scelta = Modalita.SCONTRO
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	for i in 400:
		await process_frame
		if i > 60 and float(arena.conto_alla_rovescia()) <= 0.0:
			break
	for i in arena.avversari().size():
		var bot: Avversario = arena.avversari()[i]
		bot.set_physics_process(false)
		bot.global_position = Vector3(0, -40.0 - 4.0 * i, 0)
	_tu = arena.giocatore()
	_finti = load("res://tools/banco_umano.gd").Finti.new()
	root.add_child(_finti)
	_tu.comandi = _finti
	for nodo in arena.find_children("*", "MeshInstance3D", true, false):
		var m := nodo as MeshInstance3D
		if m.is_visible_in_tree() and m.mesh is ArrayMesh and not _tu.is_ancestor_of(m) and m.mesh.get_faces().size() > 200:
			_forme.append([m, (m.mesh as Mesh).generate_triangle_mesh(), m.global_transform.affine_inverse()])
	print("forme che si vedono: %d" % _forme.size())
	var ultimo = load("res://tools/banco_umano.gd").Ultimo.new()
	ultimo.process_priority = 1000
	var nome := [""]
	ultimo.chiama = func() -> void:
		if nome[0] != "":
			_guarda_i_piedi(nome[0])
	root.add_child(ultimo)
	var foto := 0
	for giro: Array in GIRI:
		nome[0] = ""
		_finti.leva = Vector2.ZERO
		_tu.global_position = giro[1]
		_tu.velocity = Vector3.ZERO
		_tu.punta(giro[2], 0.0)
		for i in 40:
			await process_frame
		nome[0] = giro[0]
		_finti.leva = giro[3]
		for i in int(float(giro[4]) * 60.0):
			await process_frame
			if _foto != "" and i % _ogni == 0:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg("%s/%02d-%03d.jpg" % [_foto, foto, i], 0.92)
		foto += 1
	nome[0] = ""
	for q: String in _dati:
		for quale in ["fisica", "vista"]:
			var l: Array = _dati[q][quale]
			l.sort()
			if l.is_empty():
				continue
			print("SCALE %-28s %s: %3d letture, dentro %5.1f cm, mezzo %5.1f, per aria %5.1f; oltre 4 cm %2.0f%%" % [q, quale, l.size(),
					float(l[int(l.size() * 0.05)]) * 100.0, float(l[l.size() / 2]) * 100.0, float(l[int(l.size() * 0.95)]) * 100.0,
					100.0 * l.filter(func(v: float) -> bool: return absf(v) > 0.04).size() / l.size()])
	quit()


func _guarda_i_piedi(nome: String) -> void:
	if not _dati.has(nome):
		_dati[nome] = {"fisica": [], "vista": []}
	var s := _tu.corpo().get("_scheletro") as Skeleton3D
	var a: Assetto = _tu.corpo().get("_assetto")
	for lato in 2:
		var piede: Transform3D = s.global_transform * (_banco.call("_posa", s, "foot_" + ["l", "r"][lato]) as Transform3D)
		var avampiede: Transform3D = s.global_transform * (_banco.call("_posa", s, "ball_" + ["l", "r"][lato]) as Transform3D)
		if not a.piede_fermo(lato) or not _tu.is_on_floor():
			continue
		var suola := avampiede * Vector3(0, -0.027, 0.0)
		var da := suola + Vector3(0, 0.5, 0)
		var giu := suola - Vector3(0, 0.6, 0)
		var d := PhysicsRayQueryParameters3D.create(da, giu, Strati.SOLIDO)
		var urto := _tu.get_world_3d().direct_space_state.intersect_ray(d)
		if not urto.is_empty():
			(_dati[nome]["fisica"] as Array).append(suola.y - (urto["position"] as Vector3).y)
		var alto := -INF
		for f: Array in _forme:
			var t := (f[1] as TriangleMesh).intersect_segment((f[2] as Transform3D) * da, (f[2] as Transform3D) * giu)
			if not t.is_empty():
				alto = maxf(alto, ((f[0] as Node3D).global_transform * (t["position"] as Vector3)).y)
		if alto > -INF:
			(_dati[nome]["vista"] as Array).append(suola.y - alto)
