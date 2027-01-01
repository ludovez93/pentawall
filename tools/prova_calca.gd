extends SceneTree

## **La calca** (tappa 28; Ludovico, 1/01/2027, A squadre nel castello grande: «Ci sono stati momenti di calca»). Dalla radice, senza finestra:
##   godot --headless --fixed-fps 60 --path . -s tools/prova_calca.gd [-- seme=28]
## Prima ogni colpo a segno chiamava due compagni di chi l'aveva preso, e allo stesso sparo partivano tutti quelli che lo sentivano: con due o tre che si tiravano, in pochi
## secondi erano in otto nella stessa stanza. Qui si guardano uno per uno i modi di arrivarci, e poi li si lascia giocare attorno a chi gioca: per quanto ne ha sei entro quindici metri.

const MAPPA := "castellone"
const ALTROVE := Vector3(0, -60, 0)
const PARTI := 5
## Sei o più attorno, entro tanti metri e allo stesso piano, per più di tanti secondi: la stessa misura di `diario_calca.gd`.
const IN_TANTI := 6
const SECONDI := 4.0
const GIOCANO := 20
const DOVE := ["MASTIO", "SCUDERIE", "LIZZA"]
const DiarioCalca := preload("res://tools/diario_calca.gd")

var _prove := 0
var _errori := 0
var _finite := 0
var _arena: Arena
var _tu: Giocatore
var _tuo := Vector3.ZERO


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	var seme := 28
	for a in OS.get_cmdline_user_args():
		if a.begins_with("seme="):
			seme = int(a.trim_prefix("seme="))
	seed(seme)
	await process_frame
	Arena.mappa = MAPPA
	Arena.modo_partita = true
	Modalita._scelta = Modalita.SQUADRE
	_arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(_arena)
	while _arena.giocatore() == null or _arena.giocatore().comandi == null:
		await process_frame
	_tu = _arena.giocatore()
	if not _arena.in_sfida():
		_arena.avvia_sfida()
	while _arena.avversari().size() < Arena.nomi_per(MAPPA).size() or _arena.conto_alla_rovescia() > 0.0:
		await process_frame
	_tuo = _tu.global_position
	for come: Callable in [_chi_accorre, _chi_sente, _chi_vede_da_lontano, _chi_segue, _giocano]:
		_tutti_a_posto()
		if await come.call():
			_finite += 1
		await process_frame
	_conta("le prove sono arrivate in fondo", _finite == PARTI, "%d parti su %d" % [_finite, PARTI])
	print("\n%d prove, %d errori" % [_prove, _errori])
	quit(1 if _errori > 0 else 0)


## Uno preso da tre arancio diversi, coi suoi quattro a venti metri: accorre uno, non tutti.
func _chi_accorre() -> bool:
	var preso := _uno("GELO")
	preso.global_position = _in_mezzo()
	var suoi := _di(0).filter(func(b: Avversario) -> bool: return b != preso)
	for i in suoi.size():
		suoi[i].global_position = _in_mezzo() + Vector3(0, 0, -20.0 - i)
	for k in 3:
		_di(1)[k].global_position = _in_mezzo() + Vector3(-8.0 + 8.0 * k, 0, 9.0)
		_arena.squadre().colpo(_arena._riga_di(_di(1)[k]), _arena._riga_di(preso), false)
	var vanno := suoi.filter(func(b: Avversario) -> bool: return b.aiuta() != null).size()
	_conta("chi è sotto tiro è aiutato", vanno >= 1)
	_conta("  ma da tre che gli sparano non arrivano tutti: lì bastano in due", vanno <= 1, "%d su 4" % vanno)
	_tutti_a_posto()
	# Chi è già lì accanto invece gli dà una mano.
	preso.global_position = _in_mezzo()
	for i in 2:
		suoi[i].global_position = _in_mezzo() + Vector3(4.0 + 3.0 * i, 0, -4.0)
	_arena.squadre().colpo(_arena._riga_di(_di(1)[0]), _arena._riga_di(preso), false)
	_conta("  chi è già lì accanto gli dà una mano", suoi.slice(0, 2).all(func(b: Avversario) -> bool: return b.aiuta() != null))
	return true


## Uno sparo solo, e tutti e sei gli arancio lo sentono: due vanno a vedere.
func _chi_sente() -> bool:
	var loro := _di(1)
	_tu.global_position = _in_mezzo()
	for i in loro.size():
		loro[i].global_position = _in_mezzo() + Vector3(0, 0, -20.0).rotated(Vector3.UP, TAU * i / loro.size())
		loro[i].bersaglio = _di(0)[0]
	Avversario.si_e_sparato(self, _in_mezzo(), _tu)
	var vanno := loro.filter(func(b: Avversario) -> bool: return b.ha_notizia()).size()
	_conta("a uno sparo che sentono in sei vanno a vedere in due", vanno == 2, "%d" % vanno)
	return true


## Uno che ne vede un altro da diciotto metri gli va incontro; se attorno a quello ci sono già due dei suoi no, e gli tira lo stesso.
func _chi_vede_da_lontano() -> bool:
	var vanno := []
	for in_compagnia: bool in [false, true]:
		_tutti_a_posto()
		var lui := _uno("TORO")
		var visto := _uno("ONDA")
		visto.global_position = _in_mezzo() + Vector3(0, 0, -18.5)
		lui.global_position = _in_mezzo()
		if in_compagnia:
			_uno("BRACE").global_position = visto.global_position + Vector3(6.0, 0, 3.0)
			_uno("RAME").global_position = visto.global_position + Vector3(-6.0, 0, 3.0)
		lui.dimentica_gli_ordini()
		lui.punta_a(visto)
		lui.set_physics_process(true)
		await _passano(0.1)
		vanno.append([bool(lui.get("_vede")), lui.combatte()])
	_conta("chi ne vede uno da lontano gli va incontro", vanno[0] == [true, true], str(vanno[0]))
	_conta("  se lì ci sono già due dei suoi va per la sua strada", vanno[1] == [true, false], str(vanno[1]))
	return true


## RAME segue LAMPO. Se LAMPO è finito dove ce n'è già un altro, e RAME è ancora lontano, va per conto suo.
func _chi_segue() -> bool:
	var squadre := _arena.squadre()
	var lui := _uno("RAME")
	var capo := _uno("LAMPO")
	var suo: Dictionary = squadre._giri.filter(func(g: Dictionary) -> bool: return g["chi"] == lui)[0]
	var segue := []
	for in_compagnia: bool in [false, true]:
		_tutti_a_posto()
		capo.global_position = _in_mezzo() + Vector3(0, 0, -19.0)
		lui.global_position = _in_mezzo()
		if in_compagnia:
			_uno("TORO").global_position = capo.global_position + Vector3(5.0, 0, 0)
		suo["meta"] = Vector3.INF
		suo["combatteva"] = false
		squadre._manda(suo)
		segue.append(suo["meta"] == Vector3.INF)
	_conta("chi segue sta dietro al suo", segue[0])
	_conta("  se il suo è dove ce n'è già un altro, e lui è ancora lontano, va per conto suo", not segue[1])
	return true


## **Uno scontro, e quanti ne richiama.** Chi gioca e ONDA contro LAMPO e TORO, nei posti dove si passa di più; gli altri otto nei posti di rientro lì attorno, a più di
## diciotto metri. Per venti secondi i quattro si tirano senza uscire: per quanto tempo chi gioca ha attorno una calca.
func _giocano() -> bool:
	var in_calca := 0
	var tutti := 0
	var insieme := 0
	var somma := 0
	var volte := 0
	var dove := PackedStringArray()
	for posto: String in DOVE:
		for quale in 4:
			var punti: Array = _arena.squadre()._i_punti()[posto]
			var qui: Vector3 = punti[quale % punti.size()]
			_schiera_attorno(qui)
			var da := 0.0
			var calca := false
			for f in 60 * GIOCANO:
				await physics_frame
				_arena.set("_tempo", 200.0)
				_arena.squadre().punti = [5, 5]
				_tu.global_position = qui
				for chi: Node3D in [_tu, _uno("ONDA"), _uno("LAMPO"), _uno("TORO")]:
					_arena._righe_di(chi)["vita"] = 5.0
				if f % 30 != 0:
					continue
				Avversario.si_e_sparato(self, qui, _tu)
				var attorno := DiarioCalca.attorno(_arena)
				insieme = maxi(insieme, attorno)
				somma += attorno
				tutti += 1
				in_calca += int(attorno >= IN_TANTI)
				da = da + 0.5 if attorno >= IN_TANTI else 0.0
				calca = calca or da > SECONDI
			volte += int(calca)
			if calca:
				dove.append(posto)
	_conta("(la premessa: attorno a chi gioca si combatte)", somma > tutti * 2, "in media %.1f" % (float(somma) / tutti))
	_conta("uno scontro non richiama tutti: chi gioca non si trova nella calca", volte <= 2 and in_calca < tutti * 0.08, "%d volte su %d (%s), %.1f %% del tempo, al massimo in %d attorno" % [volte, DOVE.size() * 4, ", ".join(dove), 100.0 * in_calca / tutti, insieme])
	return true


func _schiera_attorno(qui: Vector3) -> void:
	_tutti_a_posto()
	var rete := _arena.get_world_3d().navigation_map
	var altrove: Array = (_arena._rinascite as Array).map(func(r: Dictionary) -> Vector3: return r["dove"]).filter(func(d: Vector3) -> bool: return d.distance_to(qui) > 18.0)
	# Prima quelli al suo piano: da un altro piano non si va ad aiutare.
	var lontano := func(d: Vector3) -> float: return d.distance_to(qui) + (100.0 if absf(d.y - qui.y) > 3.0 else 0.0)
	altrove.sort_custom(func(a: Vector3, b: Vector3) -> bool: return lontano.call(a) < lontano.call(b))
	_tu.global_position = qui
	var k := 0
	for uno in _arena.avversari():
		var vicino := ["ONDA", "LAMPO", "TORO"].find(uno.personaggio)
		if vicino >= 0:
			uno.global_position = NavigationServer3D.map_get_closest_point(rete, qui + Vector3(0, 0, 4.0 if vicino == 0 else 9.0).rotated(Vector3.UP, TAU * (0.1 + vicino / 3.0))) + Vector3(0, 0.1, 0)
		else:
			uno.global_position = altrove[k] + Vector3(0, 0.1, 0)
			k += 1
		uno.punta_a(_di(1)[0] if uno.con_te else _tu)
		uno.set_physics_process(true)
	for giro: Dictionary in _arena.squadre()._giri:
		giro["meta"] = Vector3.INF
		giro["combatteva"] = false
	_arena.set("_prossima_riscelta", 0.0)


# ------------------------------------------------------------------ gli aiuti

func _tutti_a_posto() -> void:
	_arena.set("_prossima_riscelta", INF)
	_arena.set("_quiete", false)
	for uno in _arena.avversari():
		uno.set_physics_process(false)
		uno.punta_a(null)
		uno.dimentica_gli_ordini()
		uno.global_position = ALTROVE + Vector3(30.0 * _arena._riga_di(uno), 0, 0)
		uno.velocity = Vector3.ZERO
		_arena._righe_di(uno)["vita"] = 5.0
	_arena.squadre()._mischie.clear()
	_tu.global_position = _tuo
	_tu.velocity = Vector3.ZERO


func _di(squadra: int) -> Array[Avversario]:
	return _arena.avversari().filter(func(b: Avversario) -> bool: return b.squadra == squadra)


func _uno(nome: String) -> Avversario:
	for b in _arena.avversari():
		if b.personaggio == nome:
			return b
	return null


## Un posto aperto con venti metri liberi davanti, a nord: in mezzo alla LIZZA.
func _in_mezzo() -> Vector3:
	return Vector3(-39.75, 0.3, 45.25)


func _passano(secondi: float) -> void:
	for i in roundi(secondi * 60.0):
		_arena.set("_tempo", 200.0)
		await physics_frame


func _conta(cosa: String, vero: bool, dettaglio := "") -> void:
	_prove += 1
	if not vero:
		_errori += 1
	print("  %s  %s%s" % ["ok" if vero else "NO", cosa, "" if dettaglio == "" else "  (%s)" % dettaglio])
