extends SceneTree

## Collaudo di **dove si guarda quando si comincia e quando si rientra** (tappa 20, passo D). Il critico partiva davanti a
## una fessura fra due blocchi da cui si vede il campo e non si passa: il gioco diceva «Corri», e correva contro un muro.
##
## Da ogni partenza e da ogni ricomparsa della mappa, girati come ci mette il gioco, si corre dritto con la leva in avanti,
## col corpo vero: almeno `STRADA` metri. Dove si comincia la partita, in più, la strada va verso il mezzo del campo.
##
## Uso:  godot --headless --fixed-fps 60 --path . -s tools/prova_partenze.gd [-- mappa=paese] [tutte]
##   `tutte` scrive anche quelle che vanno bene.

const STRADA := 8.0
## A 7,62 metri al secondo otto metri sono poco più di un secondo; chi salta giù da una terrazza ci mette di più.
const SECONDI := 1.8

var _errori := 0
var _prove := 0
var _arena: Arena


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	Arena.mappa = Mappe.da_riga()
	if Arena.mappa == "":
		quit(1)
		return
	Arena.modo_partita = false
	_arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(_arena)
	for i in 20:
		await physics_frame
	await _si_vede_il_campo()
	var tutte := Mappe.argomenti().has("tutte")
	var partenze: Array = _arena.pianta()["partenze"]
	var corte := PackedStringArray()
	var lontane := PackedStringArray()
	for i in partenze.size():
		await _arena._mettiti_alla_partenza(i)
		var giro := rad_to_deg(_arena.giocatore().rotation.y)
		var fatti := await _corri()
		var detto := "partenza %d «%s»: girati a %.0f°, %.1f m" % [i, partenze[i]["nome"], giro, fatti]
		if fatti < STRADA:
			corte.append(detto)
		if tutte:
			print("       ", detto)
	_conta("%s: da ogni partenza si corre dritto per %.0f metri" % [Arena.mappa, STRADA], corte.is_empty(), "; ".join(corte))
	corte.clear()
	var posti: Array = _arena.get("_rinascite")
	var spesi := 0
	for i in posti.size():
		var da := Time.get_ticks_usec()
		var giro: float = _arena._verso_alla_ricomparsa(posti[i])
		spesi = maxi(spesi, Time.get_ticks_usec() - da)
		_arena.giocatore().global_position = posti[i]["dove"]
		_arena.giocatore().ferma()
		_arena.giocatore().punta(giro, Arena.PENDENZA_RICOMPARSA)
		var fatti := await _corri()
		var detto := "ricomparsa %d in %s: girati a %.0f°, %.1f m" % [i, (posti[i]["dove"] as Vector3).snapped(Vector3.ONE * 0.1), giro, fatti]
		if fatti < STRADA:
			corte.append(detto)
		if tutte:
			print("       ", detto)
	_conta("%s: e da ognuna delle %d ricomparse" % [Arena.mappa, posti.size()], corte.is_empty(), "; ".join(corte))
	print("       il verso di una ricomparsa si trova in %.1f ms al massimo" % (spesi / 1000.0))
	_conta("le prove sono arrivate in fondo", true)
	print("\nPARTENZE: %d prove, %s" % [_prove, "tutte passate." if _errori == 0 else "%d ERRORI." % _errori])
	quit(1 if _errori > 0 else 0)


## **Chi gioca comincia davanti al campo, non a un muro** (tappa 26, la critica: nell'ARENA si partiva in un angolo, con un blocco e il recinto davanti). Un ventaglio di
## tredici sguardi, trenta gradi per parte: al massimo tre trovano un muro entro dieci metri, e in media se ne vedono quindici. Vale per dove comincia lui, in ogni
## modalità della mappa; dalle altre partenze escono gli avversari.
func _si_vede_il_campo() -> void:
	var tu := _arena.giocatore()
	var modi: Array = Mappe.dati(Arena.mappa)["modi"]
	for modo: int in modi:
		if modo == Modalita.GARA:
			continue    # lì si parte in griglia, girati verso la prima bandiera
		_arena.imposta_modalita(modo)
		_arena.avvia_sfida()
		for i in 30:
			await physics_frame
		if modo == Modalita.SQUADRE:
			# La pianta aperta è quella dello SCONTRO: si va a mano nel primo dei posti blu.
			var suo: Array = Mappe.dati(Arena.mappa)["squadre"]["schiera"][0][0]
			tu.global_position = Vector3(suo[0], suo[1] + 0.4, suo[2])
			tu.punta(_arena._verso_con_aria(tu.global_position, suo[3]), Arena.PENDENZA_RICOMPARSA)
		var muri := 0
		var metri := 0.0
		var occhi := tu.global_position + Vector3(0, Giocatore.ALTEZZA_OCCHI, 0)
		for k in 13:
			var verso := -tu.global_transform.basis.z.rotated(Vector3.UP, deg_to_rad(5.0 * (k - 6)))
			var urto := tu.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(occhi, occhi + verso * 40.0, Strati.SOLIDO, [tu.get_rid()]))
			var quanto := 40.0 if urto.is_empty() else occhi.distance_to(urto["position"])
			muri += int(quanto < 10.0)
			metri += quanto / 13.0
		_conta("%s, %s: chi gioca comincia davanti al campo" % [Arena.mappa, Modalita.NOMI[modo]], muri <= 3 and metri >= 15.0,
				"%d sguardi su 13 su un muro, %.0f metri in media, da %s" % [muri, metri, tu.global_position.snapped(Vector3.ONE * 0.1)])
	_arena.chiudi_sfida()


## Quanti metri si fanno, in pianta, spingendo la leva in avanti: con la leva vera, e il corpo vero.
func _corri() -> float:
	var tu := _arena.giocatore()
	var da := tu.global_position
	var fatti := 0.0
	var passati := 0.0
	while passati < SECONDI and fatti < STRADA + 1.0:
		_arena.comandi().set("_movimento", Vector2(0, -1))
		await physics_frame
		passati += root.get_physics_process_delta_time()
		fatti = Vector2(tu.global_position.x - da.x, tu.global_position.z - da.z).length()
	_arena.comandi().set("_movimento", Vector2.ZERO)
	tu.ferma()
	return fatti


func _conta(cosa: String, esito: bool, dettaglio := "") -> void:
	_prove += 1
	if esito:
		print("  ok   ", cosa)
	else:
		_errori += 1
		print("  NO   ", cosa, ("   (%s)" % dettaglio) if dettaglio != "" else "")
