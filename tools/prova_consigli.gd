extends SceneTree

## Collaudo dei **consigli della prima volta** e di quello che ti hanno fatto gli altri (tappa 20, passo D).
## - «Mira al cerchio bianco» arriva quando il cerchio dell'anticipo compare la prima volta, e se ne va al primo colpo a segno;
## - un consiglio che nessuno segue resta dodici secondi, se ne va, torna una volta sola, e poi basta;
## - quelli a occasione (schivata, salto, bersagli, pannelli) la prima volta che servono, mai mentre ce n'è un altro;
## - nella PALLA (27/12/2026): «tocca LANCIA» solo con la palla in mano, e non mentre quella lanciata vola; e di un bottone che
##   ha solo il disegno si mostra il disegno, non si dice dove sta: con la palla in mano il più in alto è LANCIA;
## - rallentati dal FULMINE di un altro: i secondi sotto l'orologio, e l'anello ai piedi;
## - le notizie di una partita non restano all'inizio di quella dopo;
## - nella prima partita, finché si leggono i consigli d'apertura e non si spara, nessuno prende di mira chi gioca (tappa 26, la critica).
##
## Uso:  godot --headless --fixed-fps 60 --path . -s tools/prova_consigli.gd

var _errori := 0
var _prove := 0
var _arena: Arena
var _tu: Giocatore
var _comandi: Comandi


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	Preferenze.usa("user://prova_consigli.cfg")
	Preferenze.ricomincia()
	await process_frame
	root.size = Vector2i(874, 402)
	Arena.modo_partita = true
	_arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(_arena)
	await _finche(func() -> bool: return bool(_arena.get("_sfida")), 30.0)
	_tu = _arena.giocatore()
	_comandi = _arena.comandi()
	await _il_cerchio()
	await _dodici_secondi()
	await _a_occasione()
	await _il_muretto()
	await _la_palla()
	await _rallentato()
	await _le_notizie_vecchie()
	await _il_primo_minuto()
	_conta("le prove sono arrivate in fondo", true)
	print("\nCONSIGLI: %d prove, %s" % [_prove, "tutte passate." if _errori == 0 else "%d ERRORI." % _errori])
	quit(1 if _errori > 0 else 0)


# ------------------------------------------------------------------ le prove

func _il_cerchio() -> void:
	_visti(["corri", "spara"])
	await _parti()
	await _secondi(1.0)
	_conta("senza nessuno davanti il cerchio non c'è, e non se ne parla", _comandi.dove_il_segno() == Vector2.INF
			and _comandi.testo_del_consiglio() != "Mira al cerchio bianco", _comandi.testo_del_consiglio())
	var bot := await _uno_che_corre()
	_conta("(la premessa: chi corre ha il suo cerchio)", _comandi.dove_il_segno() != Vector2.INF)
	await _secondi(0.4)
	_conta("quando il cerchio compare la prima volta: «Mira al cerchio bianco»", _comandi.testo_del_consiglio() == "Mira al cerchio bianco",
			_comandi.testo_del_consiglio())
	bot.global_position = Vector3(0, -80, 0)
	await _secondi(0.5)
	_conta("il cerchio sparisce e il consiglio resta, per poterlo leggere", _comandi.testo_del_consiglio() == "Mira al cerchio bianco",
			_comandi.testo_del_consiglio())
	bot.call("incassa", 0, _tu)
	await _secondi(1.0)
	_conta("al primo colpo a segno è fatto, e non torna più", Consigli.visto(Modalita.SCONTRO, "cerchio")
			and _comandi.testo_del_consiglio() != "Mira al cerchio bianco", _comandi.testo_del_consiglio())


func _dodici_secondi() -> void:
	# Uno appena fatto quando la partita ricomincia non deve zittire tutti gli altri.
	_comandi.consiglia("Uno", "qualunque")
	_comandi.consiglio_fatto()
	_comandi.consiglia("")
	_conta("spento mentre usciva, un consiglio non blocca quelli dopo", not _comandi.consiglio_in_uscita())
	Preferenze.ricomincia()
	_visti(["spara", "cerchio", "elimina"] + _le_occasioni())
	await _parti()
	var volte := 0
	var visto_per := 0.0
	var piu_lunga := 0.0
	var fino_a_qui := 0.0
	var tempo := 0.0
	while tempo < 90.0:
		var passo := root.get_process_delta_time()
		tempo += passo
		if _comandi.testo_del_consiglio() != "":
			volte += 1 if fino_a_qui == 0.0 else 0
			fino_a_qui += passo
			visto_per += passo
			piu_lunga = maxf(piu_lunga, fino_a_qui)
		else:
			fino_a_qui = 0.0
		await process_frame
	_conta("un consiglio che nessuno segue si vede dodici secondi, e torna una volta sola", volte == 2 and piu_lunga > 11.0 and piu_lunga < 12.5,
			"%d volte, la più lunga %.1f s, in tutto %.1f s su 90" % [volte, piu_lunga, visto_per])
	_conta("dopo, non torna nemmeno nella partita seguente", Consigli.visto(Modalita.SCONTRO, "corri"))


func _a_occasione() -> void:
	Preferenze.ricomincia()
	# Con l'aiuto alla mira spento il cerchio non c'è: «elimina» non lo aspetta (2/01/2027).
	_visti(["corri", "spara"])
	await _parti()
	_conta("col cerchio ancora da vedere non si parla di eliminare", not _arena.call("_e_il_momento", "elimina", false))
	Preferenze.prova("aiuto", "spento")
	_conta("ma senza aiuto alla mira sì, perché il cerchio non c'è", _arena.call("_e_il_momento", "elimina", false))
	Preferenze.prova("aiuto", "normale")
	_visti(["corri", "spara", "cerchio", "elimina"])
	await _parti()
	# Girati verso il vuoto, senza bersagli né pannelli davanti: silenzio.
	_tu.punta(0.0, 80.0)
	await _secondi(1.0)
	_conta("quando non serve niente non si dice niente", _comandi.testo_del_consiglio() == "", _comandi.testo_del_consiglio())
	while _tu.immune(): # al VIA è protetto (29/12/2026)
		await process_frame
	_tu.call("incassa", 0, _arena.avversari()[0])
	await _secondi(0.4)
	_conta("appena colpiti nessun consiglio: si combatte", _comandi.testo_del_consiglio() == "" , _comandi.testo_del_consiglio())
	await _secondi(2.2)
	_conta("poi, dopo il primo colpo preso: «Schiva i dardi»", _comandi.testo_del_consiglio() == "Schiva i dardi", _comandi.testo_del_consiglio())
	# Mentre c'è lui un altro aspetta, anche se è il suo momento.
	var bersaglio := _arena.bersagli_bonus()[0]
	bersaglio.riparti()
	_davanti_a(bersaglio.centro(), bersaglio)
	await _secondi(0.6)
	_conta("e mai due insieme: il bersaglio davanti aspetta", _comandi.testo_del_consiglio() == "Schiva i dardi", _comandi.testo_del_consiglio())
	_tu.schiva()
	await _secondi(1.2)
	_conta("schivato, è fatto", Consigli.visto(Modalita.SCONTRO, "schiva") and _comandi.testo_del_consiglio() == "", _comandi.testo_del_consiglio())
	var premessa := false
	for i in 40:
		_davanti_a(bersaglio.centro(), bersaglio)
		await _secondi(0.2)
		premessa = premessa or _arena._e_il_momento("bersaglio", false)
		if _comandi.testo_del_consiglio() != "":
			break
	_conta("(la premessa: il bersaglio acceso è davanti)", premessa)
	_conta("poi, col bersaglio acceso davanti: «Colpisci il bersaglio»", _comandi.testo_del_consiglio() == "Colpisci il bersaglio", _comandi.testo_del_consiglio())
	bersaglio.incassa(0, _tu)
	await _secondi(0.2)
	_conta("preso, è fatto", Consigli.visto(Modalita.SCONTRO, "bersaglio"))


## «Qui si salta» si dice solo dove saltando si passa davvero: contro le cose dell'arena alte fra il gradino e il salto si
## spinge, si legge, si salta. E contro quelle un poco più alte non si dice.
func _il_muretto() -> void:
	var tutti := ["corri", "spara", "cerchio", "elimina", "schiva", "bersaglio", "sponda"]
	Preferenze.ricomincia()
	_visti(tutti)
	await _parti()
	var detti := 0
	var passati := 0
	var a_vuoto := 0
	var alti := {}
	var spazio := _tu.get_world_3d().direct_space_state
	for r: Dictionary in _arena.get("_rinascite"):
		for k in 24:
			var verso := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 24.0)
			var da: Vector3 = r["dove"] - Vector3(0, 0.2, 0)
			var urto := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(da, da + verso * 25.0, Strati.SOLIDO))
			if urto.is_empty() or (urto["normal"] as Vector3).dot(-verso) < 0.9:
				continue
			var sopra: Vector3 = urto["position"] + verso * 0.35
			var cima := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(sopra + Vector3(0, 2.4, 0), sopra - Vector3(0, 0.5, 0), Strati.SOLIDO))
			var alto: float = (cima["position"] as Vector3).y - da.y + 0.2 if not cima.is_empty() else 0.0
			var chiave := "%.1f" % alto
			if alto < 0.6 or alto > 1.6 or int(alti.get(chiave, 0)) >= 2:
				continue
			alti[chiave] = int(alti.get(chiave, 0)) + 1
			_tu.global_position = urto["position"] - verso * 1.2 + Vector3(0, -0.1, 0)
			_tu.ferma()
			_tu.punta(Strada.giro_verso(Vector3.ZERO, verso), 0.0)
			await _spingi(1.0)
			var prima := _tu.global_position
			var lo_dice := _comandi.testo_del_consiglio() == "Qui si salta"
			_comandi.set("_salto", true)
			await _spingi(0.9)
			var passa := _tu.global_position.distance_to(prima) > 1.2
			detti += 1 if lo_dice else 0
			passati += 1 if lo_dice and passa else 0
			a_vuoto += 1 if lo_dice and not passa else 0
			if lo_dice and not passa:
				print("       non passa: alto %s in %s" % [chiave, prima.snappedf(0.1)])
			Preferenze.ricomincia()
			_visti(tutti)
			_arena.set("_saltato", false)
			await _secondi(Consigli.FRA_DUE + 1.0)
	_conta("contro una cosa bassa: «Qui si salta» (%d volte)" % detti, detti > 0, str(alti))
	_conta("e saltando si passa davvero", passati == detti, "%d su %d" % [passati, detti])


func _spingi(quanto: float) -> void:
	var passati := 0.0
	while passati < quanto:
		_comandi.set("_movimento", Vector2(0, -1))
		passati += root.get_process_delta_time()
		await process_frame
	_comandi.set("_movimento", Vector2.ZERO)


func _la_palla() -> void:
	Preferenze.ricomincia()
	for quale: String in ["prendi", "porta"]:
		Preferenze.segna_visto(Consigli.chiave(Modalita.PALLA, quale))
	_visti(["salta", "bersaglio", "sponda"])
	await _parti(Modalita.PALLA)
	var palle := _arena.palle()
	var porta: Dictionary = palle.porte()[0]
	var davanti := palle.davanti_alla_porta(0, 7.0)
	_tu.global_position = NavigationServer3D.map_get_closest_point(_tu.get_world_3d().navigation_map, davanti) + Vector3(0, 0.1, 0)
	_tu.ferma()
	# Di spalle alla porta: la palla lanciata non fa gol, e il consiglio serve ancora.
	_tu.punta(Strada.giro_verso(Vector3.ZERO, porta["verso"]), 5.0)
	palle.palle()[0].prendi(_tu)
	await _secondi(0.5)
	_conta("con la palla in mano, davanti alla porta: «tocca LANCIA»", _comandi.testo_del_consiglio().contains("LANCIA"), _comandi.testo_del_consiglio())
	_conta("(la premessa: il tasto c'è)", (_comandi.get("_lancia") as Button).visible)
	_arena.call("_lancia_la_tua")
	var letto := 0
	for i in 60:
		await process_frame
		if i >= 2 and _comandi.testo_del_consiglio().contains("LANCIA"):
			letto += 1
	_conta("(la premessa: lanciata, vola e non ha fatto gol)", int(_arena._righe_di(_tu).get("gol", 0)) == 0 and palle.portate_da(_tu).is_empty())
	_conta("lanciata, non si dice più di toccare un tasto che non c'è", letto == 0, "per %d fotogrammi su 60" % letto)
	palle.palle()[0].prendi(_tu)
	await _secondi(0.5)
	_conta("ripresa, torna", _comandi.testo_del_consiglio().contains("LANCIA"), _comandi.testo_del_consiglio())
	var a_parole := PackedStringArray()
	var senza_disegno := PackedStringArray()
	for modo in Modalita.NOMI.size():
		for quale in Consigli.di(modo):
			var detto := Consigli.testo(modo, quale)
			for dove: String in ["in alto", "in basso", "a destra", "a sinistra", "frecce"]:
				if String(detto[1]).contains(dove):
					a_parole.append(quale)
			if quale in ["schiva", "salta"] and not TastiVisiera.POSTI.has(detto[2] if detto.size() > 2 else ""):
				senza_disegno.append(quale)
	_conta("nessun consiglio dice dove sta un bottone", a_parole.is_empty(), ", ".join(a_parole))
	_conta("schivata e salto si mostrano col loro disegno", senza_disegno.is_empty(), ", ".join(senza_disegno))
	_conta("e la dorata chiude con tutti e sei i colori, come nel gioco",
			String(Consigli.testo(Modalita.PALLA, "lancia")[1]) == "Con tutti e sei i colori, la dorata chiude la partita.")
	palle.lascia_tutte(_tu)


func _rallentato() -> void:
	_visti(_le_occasioni())
	await _parti()
	var bot := _arena.avversari()[2]
	var potenziamenti := _arena.get_node("potenziamenti") as Potenziamenti
	_conta("(la premessa: prima non c'è niente)", _effetti() == "" and _tu.get_node_or_null("aura_potenziamento") == null, _effetti())
	potenziamenti._prendi(bot, potenziamenti._sfere.filter(func(s: Dictionary) -> bool: return s["tipo"] == "fulmine")[0])
	await _secondi(0.2)
	_conta("rallentato da un altro: i secondi stanno sotto l'orologio", _effetti() == "Rallentato 4" and _tu.spinta < 1.0, _effetti())
	_conta("e ai piedi c'è l'anello del fulmine", _tu.get_node_or_null("aura_potenziamento") != null)
	await _secondi(4.2)
	_conta("finito, spariscono tutti e due", _effetti() == "" and _tu.get_node_or_null("aura_potenziamento") == null and _tu.spinta == 1.0, _effetti())


func _le_notizie_vecchie() -> void:
	_comandi.notizia("Quarzo ruba i punti")
	_comandi.annuncia("TI HA COLPITO TORO", "", 5.0)
	_arena.rigioca()
	await process_frame
	_conta("la partita nuova comincia senza le notizie di quella prima", _comandi.testo_della_notizia() == ""
			and _comandi.testo_annunciato() == "", "«%s», «%s»" % [_comandi.testo_della_notizia(), _comandi.testo_annunciato()])


## Uno a sette metri, in vista, e tutti gli altri lontani: in una partita qualunque sceglie chi gioca.
func _il_primo_minuto() -> void:
	Preferenze.ricomincia()
	await _parti()
	var bot := await _uno_che_corre()
	_conta("(la premessa: chi gioca è il più vicino, e lo si vede)", _arena._si_vedono(bot, _tu) and _arena.avversari().all(func(b: Avversario) -> bool:
			return b == bot or b.global_position.distance_to(bot.global_position) > 20.0))
	_conta("la prima partita: chi legge «%s» non lo prende di mira nessuno" % _comandi.testo_del_consiglio(),
			_comandi.testo_del_consiglio() != "" and _arena._chi_attaccare(bot) != _tu)
	await _finche(func() -> bool: return Consigli.visto(Modalita.SCONTRO, "corri"), 14.0)
	_conta("e nemmeno al secondo consiglio", _arena._chi_attaccare(bot) != _tu, _comandi.testo_del_consiglio())
	_tu.sparato.emit(0)
	await _secondi(0.1)
	_conta("al suo primo dardo vale tutto come sempre", _arena._chi_attaccare(bot) == _tu)
	Preferenze.segna_visto("non serve")
	await _parti()
	bot = await _uno_che_corre()
	_conta("e nella seconda partita dal VIA, anche coi consigli ancora da leggere", _comandi.testo_del_consiglio() != "" and _arena._chi_attaccare(bot) == _tu,
			_comandi.testo_del_consiglio())
	Preferenze.ricomincia()
	await _parti()
	bot = await _uno_che_corre()
	var prima := _arena._chi_attaccare(bot)
	_arena.set("_orologio", 25.1)
	await _secondi(0.1)
	_conta("chi non fa niente ha venticinque secondi, non di più", prima != _tu and _arena._chi_attaccare(bot) == _tu)


# ------------------------------------------------------------------ gli attrezzi

func _visti(quali: Array) -> void:
	for quale: String in quali:
		Preferenze.segna_visto(Consigli.chiave(Modalita.SCONTRO, quale))


func _le_occasioni() -> Array:
	return Consigli.A_OCCASIONE.map(func(uno: Array) -> String: return uno[0])


func _effetti() -> String:
	return ", ".join((_comandi.get("_quadro") as QuadroVisiera).effetti.map(func(v: Dictionary) -> String: return v["testo"]))


## Uno scontro nuovo (o un'altra modalità), già cominciato, con gli avversari via.
func _parti(modo := Modalita.SCONTRO) -> void:
	_arena.imposta_modalita(modo)
	_arena.set("_consigli", Consigli.new())
	_arena.rigioca()
	_arena.set("_conto", 0.05)
	await _finche(func() -> bool: return _arena.avversari().size() >= 5 and _arena.conto_alla_rovescia() <= 0.0, 15.0)
	for chi in _arena.avversari():
		chi.process_mode = Node.PROCESS_MODE_DISABLED
		chi.global_position = Vector3(0, -80, 0)
	await process_frame


## Un avversario che attraversa a dodici metri, davanti e in vista.
func _uno_che_corre() -> Avversario:
	var bot := _arena.avversari()[0]
	bot.set("_immunita", 0.0)
	for r: Dictionary in _arena.get("_rinascite"):
		_tu.global_position = r["dove"]
		_tu.ferma()
		_tu.punta(_arena._verso_alla_ricomparsa(r), 0.0)
		bot.global_position = _tu.global_position - _tu.global_transform.basis.z * 7.0
		bot.velocity = _tu.global_transform.basis.x * 4.0
		await _secondi(0.15)
		if _comandi.dove_il_segno() != Vector2.INF:
			break
	return bot


## Chi gioca si mette davanti a una cosa, dove la vede.
func _davanti_a(punto: Vector3, suo: CollisionObject3D) -> void:
	for quanto: float in [8.0, 6.0, 10.0]:
		for k in 16:
			var via := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 16.0) * quanto
			var li := NavigationServer3D.map_get_closest_point(_tu.get_world_3d().navigation_map, punto + via)
			var occhi := li + Vector3(0, 1.6, 0)
			var domanda := PhysicsRayQueryParameters3D.create(occhi, punto, Strati.SOLIDO, [suo.get_rid()])
			if occhi.distance_to(punto) < 14.0 and _tu.get_world_3d().direct_space_state.intersect_ray(domanda).is_empty():
				_tu.global_position = li + Vector3(0, 0.1, 0)
				_tu.ferma()
				_tu.punta(Strada.giro_verso(li, punto), rad_to_deg(atan2(punto.y - occhi.y, Vector2(punto.x - li.x, punto.z - li.z).length())))
				return


func _finche(che: Callable, secondi: float) -> void:
	var passati := 0.0
	while passati < secondi and not che.call():
		passati += root.get_process_delta_time()
		await process_frame


func _secondi(quanti: float) -> void:
	await _finche(func() -> bool: return false, quanti)


func _conta(cosa: String, esito: bool, dettaglio := "") -> void:
	_prove += 1
	if esito:
		print("  ok   ", cosa)
	else:
		_errori += 1
		print("  NO   ", cosa, ("   (%s)" % dettaglio) if dettaglio != "" else "")
