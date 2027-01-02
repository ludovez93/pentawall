extends SceneTree

## Collaudo di **dove si guarda quando si comincia e quando si rientra** (tappa 20, passo D). Il critico partiva davanti a
## una fessura fra due blocchi da cui si vede il campo e non si passa: il gioco diceva «Corri», e correva contro un muro.
##
## Da ogni partenza e da ogni ricomparsa della mappa, girati come ci mette il gioco, si corre dritto con la leva in avanti,
## col corpo vero: almeno `STRADA` metri. Dove si comincia la partita, in più, la strada va verso il mezzo del campo.
##
## Uso:  godot --headless --fixed-fps 60 --path . -s tools/prova_partenze.gd [-- mappa=paese] [tutte]
##   `tutte` scrive anche quelle che vanno bene.

const InVista := preload("res://tools/personaggio_in_vista.gd")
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
	await _nessun_palo_davanti()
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
			tu.punta(await _arena._verso_con_aria(tu.global_position, suo[3]), Arena.PENDENZA_RICOMPARSA)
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


## **Appena si compare non c'è un palo davanti** (1/01/2027): i pali non spostano la camera da dietro, e a una rinascita del PAESE ce n'era uno su mezzo personaggio, a un'altra sul mirino a
## tre metri. Da ogni posto in cui il gioco mette qualcuno, schieramenti delle squadre compresi, con la camera vera ferma al suo posto: dal personaggio al mirino, e sul mirino cinque metri avanti.
func _nessun_palo_davanti() -> void:
	var tu := _arena.giocatore()
	var posti := InVista.posti(_arena, Modalita.SCONTRO)
	for squadra: Array in Mappe.dati(Arena.mappa).get("squadre", {}).get("schiera", []):
		for p: Array in squadra:
			var dove := Vector3(p[0], p[1] + 0.4, p[2])
			posti.append({"nome": "schierati in %s" % dove.snapped(Vector3.ONE * 0.1), "dove": dove, "giro": await _arena._verso_con_aria(dove, p[3])})
	var guai := PackedStringArray()
	for posto in posti:
		for da_dietro: bool in [true, false]:
			if tu.in_prima_persona() == da_dietro:
				tu.cambia_camera()
			tu.global_position = posto["dove"]
			tu.ferma()
			tu.punta(float(posto["giro"]), Arena.PENDENZA_RICOMPARSA)
			for i in 45:
				await physics_frame
			await process_frame
			var palo := _palo_davanti(tu, da_dietro)
			if palo != "":
				guai.append("%s %s: %s" % [posto["nome"], "da dietro" if da_dietro else "dagli occhi", palo])
	_conta("%s: appena si compare nessun palo sta davanti al personaggio o al mirino (%d posti, da dietro e dagli occhi)" % [Arena.mappa, posti.size()], guai.is_empty(), "; ".join(guai))


func _palo_davanti(tu: Giocatore, da_dietro: bool) -> String:
	var camera := tu.camera()
	var da := camera.global_position
	var mete: Array[Vector3] = []
	var testa := tu.global_position + Vector3(0, Giocatore.ALTEZZA_OCCHI, 0)
	# Un raggio ogni quarto di grado: un'asta larga quattro dita, a otto metri, ne copre meno di mezzo.
	for k in range(-12, 13):
		mete.append(da + (-camera.global_basis.z).rotated(Vector3.UP, deg_to_rad(k * 0.25)) * (5.0 + (da.distance_to(testa) if da_dietro else 0.0)))
	if da_dietro:
		for lato: float in [-0.25, 0.0, 0.25, 0.5]:
			mete.append(testa + camera.global_basis.x * lato)
	for meta in mete:
		var urto := tu.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(da, meta, Strati.SOLIDO, [tu.get_rid()]))
		if not urto.is_empty() and Arena.sottili.has(urto["rid"]):
			return "a %.1f m" % da.distance_to(urto["position"])
	return ""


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
