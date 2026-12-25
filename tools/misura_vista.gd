extends SceneTree

## **Quanti pezzi si disegnano, e se ne manca qualcuno** (tappa 17, blocco B): la stessa
## inquadratura con la tabella di vista e con tutto acceso. Vuole la finestra.
##
## Uso:  godot --path . --resolution 854x390 --fixed-fps 60 -s tools/misura_vista.gd
##           -- mappa=piana [casuali=60] [scatti] [modo=1|2]
##
## Si guarda dalla camera vera di chi gioca, col suo braccio: da ogni posto in cui si ricompare,
## in ogni apertura e dai piani più alti in otto direzioni; poi da `casuali` punti a caso della
## rete di cammino, a terra e a mezz'aria, guardando dove capita. Per ognuna:
## - i **pezzi disegnati** (`chiamate=` della sonda), con la tabella e senza;
## - le due immagini, **pixel per pixel**: un pixel diverso (più di `RUMORE` su 255: sotto è
##   l'arrotondamento della scheda sugli spigoli) è qualcosa che mancava, e si dice da dove e quale gruppo. Con
##   `scatti` si salvano in `scatti/vista-*.png`. Con `controprova` si spegne apposta il primo
##   gruppo della tabella dappertutto: deve uscire rosso.
## In fondo il conto peggiore, e quanto pesa un avversario: il tetto è 200, con cinque in vista.
##
## I bersagli del poligono sono spenti, come in partita. Sulla palestra, che non ha tabella, misura
## soltanto; lì si gioca anche la GARA (`modo=1`: le sette bandiere) e la PALLA (`modo=2`: porte, cannoni e palle).

const Cuoco := preload("res://tools/cuoci_vista.gd")
const TETTO := 200
const DIREZIONI := 8
const RUMORE := 10.0

var _arena: Arena
var _tu: Giocatore
var _vista: Vista


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	Arena.mappa = Mappe.da_riga()
	if Arena.mappa == "":
		quit(1)
		return
	var casuali := 60
	var modo := Modalita.SCONTRO
	for a in Mappe.argomenti():
		if a.begins_with("casuali="):
			casuali = int(a.trim_prefix("casuali="))
		elif a.begins_with("modo="):
			modo = int(a.trim_prefix("modo="))
	_arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(_arena)
	for i in 8:
		await process_frame
		await physics_frame
	(_arena.get("_comandi") as CanvasLayer).visible = false
	for bersaglio: Bersaglio in _arena._bersagli:
		bersaglio.metti_in_pausa(true)
	_arena.bandiere().mostra(modo == Modalita.GARA)
	_arena.palle().mostra(modo == Modalita.PALLA)
	if modo == Modalita.PALLA:
		_arena.palle().riparti()
	_vista = _arena.get_node_or_null("vista") as Vista
	if _vista != null and Mappe.argomenti().has("controprova"):
		for i in _vista._insiemi.size():
			_vista._insiemi[i] &= ~1
	_tu = _arena.giocatore()
	# Fermo dove lo si mette, anche a mezz'aria: si muove solo la camera.
	_tu.set_physics_process(false)
	NavigationServer3D.map_force_update(_arena.get_world_3d().navigation_map)

	var peggio := {}
	var mancanti := 0
	var viste := 0
	var somma := [0, 0]
	for posa in _pose(casuali):
		var conto: Array = await _guarda(posa)
		viste += 1
		somma[0] += int(conto[0])
		somma[1] += int(conto[1])
		if conto[2] != "":
			mancanti += 1
			print("  MANCA %s, camera in %s: %s" % [_dove(posa), _tre(_tu.camera().global_position), conto[2]])
		var tipo: String = posa["tipo"]
		if not peggio.has(tipo) or int(conto[0]) > int(peggio[tipo][0]):
			peggio[tipo] = [conto[0], conto[1], _dove(posa), conto[3]]
	print("%s, %s: %d inquadrature" % [Mappe.dati(Arena.mappa)["nome"], Modalita.NOMI[modo], viste])
	print("  in media %.0f pezzi con la tabella, %.0f senza" % [float(somma[0]) / viste, float(somma[1]) / viste])
	var massimo := 0
	for tipo: String in peggio:
		print("  %-12s al massimo %3d pezzi (senza tabella %3d, %d triangoli), %s" % [tipo, peggio[tipo][0], peggio[tipo][1],
				peggio[tipo][3], peggio[tipo][2]])
		massimo = maxi(massimo, int(peggio[tipo][0]))
	var corpo := await _quanto_pesa_un_corpo()
	print("  un avversario in vista: %d pezzi; il caso peggiore con cinque: %d (tetto %d)%s" % [corpo,
			massimo + 5 * corpo, TETTO, "" if massimo + 5 * corpo <= TETTO else "  OLTRE"])
	if _vista == null:
		print("  senza tabella: niente da confrontare")
	else:
		print("%s: %d inquadrature su %d con qualcosa che manca" % ["VERDE" if mancanti == 0 else "ROSSO", mancanti, viste])
	quit(1 if mancanti > 0 else 0)


func _pose(casuali: int) -> Array[Dictionary]:
	var fuori: Array[Dictionary] = []
	var fermi: Array = []
	for r in _arena.get("_rinascite"):
		fermi.append(["ricomparse", (r["dove"] as Vector3) - Vector3(0, 0.35, 0)])
	var pianta := _arena.pianta()
	for a: Dictionary in pianta.get("aperture", []):
		fermi.append(["aperture", Vector3((float(a["da"][0]) + float(a["a"][0])) * 0.5, float(a["quota"]) + 0.05,
				(float(a["da"][1]) + float(a["a"][1])) * 0.5)])
	var cima := -INF
	for z: Dictionary in pianta["zone"]:
		cima = maxf(cima, float(z["quota"]))
	for z: Dictionary in pianta["zone"]:
		if float(z["quota"]) < cima - 0.1:
			continue
		var centro := Vector2.ZERO
		for p in Posti.contorno(z["poligono"]):
			centro += p / float((z["poligono"] as Array).size())
		for p in Posti.contorno(z["poligono"]):
			var qui := centro.lerp(p, 0.7)
			fermi.append(["cime", Vector3(qui.x, cima + 0.05, qui.y)])
	for f: Array in fermi:
		for k in DIREZIONI:
			fuori.append({"tipo": f[0], "dove": f[1], "giro": 360.0 * k / DIREZIONI, "pende": -4.0})
	var caso := RandomNumberGenerator.new()
	caso.seed = 2512
	seed(2512)
	for i in casuali:
		var salto := 0.0 if i % 3 else caso.randf_range(0.3, 1.06)
		fuori.append({"tipo": "a caso", "giro": caso.randf_range(0.0, 360.0), "pende": caso.randf_range(-60.0, 40.0),
				"dove": Cuoco.punto_a_caso(_arena) + Vector3(0, 0.05 + salto, 0)})
	return fuori


## `[pezzi con la tabella, pezzi senza, cosa manca, triangoli]`.
func _guarda(posa: Dictionary) -> Array:
	_tu.global_position = posa["dove"]
	_tu.punta(posa["giro"], posa["pende"])
	_tu.reset_physics_interpolation()
	for i in 4:
		await process_frame
		await physics_frame
	paused = true
	var con := await _scatta()
	var pezzi: int = con[1]
	if _vista == null:
		paused = false
		return [pezzi, pezzi, "", con[2]]
	var voluti := _vista.da_qui(_tu.camera().global_position)
	_vista.mostra(_vista.tutti())
	var senza := await _scatta()
	var manca := ""
	if _diverse(con[0], senza[0]):
		var spenti := PackedStringArray()
		for g in _vista._pezzi.size():
			if voluti & (1 << g):
				continue
			_vista.mostra(_vista.tutti() ^ (1 << g))
			if _diverse((await _scatta())[0], senza[0]):
				spenti.append(_nome(g))
		manca = "%s (scarto %s)" % [", ".join(spenti), str((con[0] as Image).compute_image_metrics(senza[0], false))]
	if Mappe.argomenti().has("scatti"):
		(con[0] as Image).save_png("res://scatti/vista-%s-%d-con.png" % [posa["tipo"], Engine.get_process_frames()])
	paused = false
	return [pezzi, senza[1], manca, con[2]]


func _diverse(a: Image, b: Image) -> bool:
	return a.get_data() != b.get_data() and float(a.compute_image_metrics(b, false)["max"]) > RUMORE


func _scatta() -> Array:
	await process_frame
	await RenderingServer.frame_post_draw
	var vp := root.get_viewport_rid()
	return [root.get_texture().get_image(), _info(vp, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
			_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)]


func _info(vp: RID, cosa: int) -> int:
	return RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, cosa)


func _quanto_pesa_un_corpo() -> int:
	var davanti := -_tu.global_transform.basis.z
	_tu.punta(rad_to_deg(_tu.global_rotation.y), 0.0)
	for i in 4:
		await physics_frame
	var prima: int = (await _scatta())[1]
	var bot := Avversario.crea(_arena, _tu.global_position + davanti * 2.5, 0, "BRACE")
	bot.set_physics_process(false)
	for i in 6:
		await process_frame
	var dopo: int = (await _scatta())[1]
	bot.queue_free()
	return dopo - prima


func _nome(g: int) -> String:
	for nodo in _arena.find_children("*", "", true, false):
		if nodo.has_meta(Posti.GRUPPO) and (_vista._pezzi[g].has(nodo) or (nodo.get_child_count() > 0
				and nodo.find_children("*", "VisualInstance3D", true, false).any(func(n: Node) -> bool: return _vista._pezzi[g].has(n)))):
			return String(nodo.get_meta(Posti.GRUPPO))
	return "gruppo %d" % g


func _dove(posa: Dictionary) -> String:
	return "%s in %s girato a %.0f, %.0f gradi" % [posa["tipo"], _tre(posa["dove"]), posa["giro"], posa["pende"]]


func _tre(p: Vector3) -> String:
	return "(%.1f; %.1f; %.1f)" % [p.x, p.y, p.z]
