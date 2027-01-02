extends SceneTree

## Collaudo delle **sfide del giorno** (`Sfide`, 2/01/2027): l'elenco, la data, i premi presi una volta sola, e i conti di una partita vera in
## tutte e quattro le modalità.
##
## Uso:  godot --headless --fixed-fps 60 --path . -s tools/prova_sfide.gd

var _errori := 0
var _prove := 0
var _arena: Arena


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	Preferenze.usa("user://prova_sfide.cfg")
	Preferenze.ricomincia()
	await process_frame
	_l_elenco()
	_la_data()
	_i_premi()
	_la_mezzanotte()
	_i_dati_rovinati()
	_il_conto()
	Arena.modo_partita = true
	var di_prima := Modalita.scelta()
	for modo in [Modalita.SCONTRO, Modalita.GARA, Modalita.PALLA, Modalita.SQUADRE]:
		await _una_partita(modo)
	Modalita.scegli(di_prima)
	Sfide.data_finta = ""
	_conta("le prove sono arrivate in fondo", true)
	print("\nSFIDE: %d prove, %s" % [_prove, "tutte passate." if _errori == 0 else "%d ERRORI." % _errori])
	quit(1 if _errori > 0 else 0)


static func _giorno(quanti: int) -> String:
	return Time.get_date_string_from_unix_time(Time.get_unix_time_from_datetime_string("2027-01-02T00:00:00") + quanti * 86400)


## Il primo giorno, da quanti in là, che chiede proprio quelle tre cose.
static func _giorno_con(voci: Array, da := 0) -> String:
	for i in range(da, da + 140):
		if Sfide.del_giorno(_giorno(i)).map(func(s: Dictionary) -> String: return s["voce"]) == voci:
			return _giorno(i)
	return ""


func _l_elenco() -> void:
	var tutte: Array = Sfide.FACILI + Sfide.MEDIE + Sfide.DIFFICILI
	var nomi := {}
	for s: Dictionary in tutte:
		nomi[s["nome"]] = true
	_conta("sono più di una dozzina, ognuna col suo nome", tutte.size() > 12 and nomi.size() == tutte.size(), str(tutte.size()))
	var numeri := Sfide.new().numeri(0, 0, 0, false, false)
	_conta("il gioco sa contarle tutte", tutte.all(func(s: Dictionary) -> bool: return numeri.has(s["voce"])))
	_conta("nessuna obbliga a una modalità o a una mappa", not tutte.any(func(s: Dictionary) -> bool:
			return RegEx.create_from_string("(?i)scontro|gara|palla|gol|bandier|castell|paese|arena").search(s["testo"]) != null))
	_conta("entrare e uscire senza fare niente ne muove una sola, quella delle partite finite", numeri.values().reduce(func(a: int, b: int) -> int: return a + b) == 1 and numeri["partite"] == 1)
	_conta("i tre premi fanno trecento punti al giorno", Sfide.PREMI == [50, 100, 150])
	var male := ""
	var viste := {}
	for i in 400:
		var oggi := Sfide.del_giorno(_giorno(i))
		var domani := Sfide.del_giorno(_giorno(i + 1))
		viste[str(oggi.map(func(s: Dictionary) -> String: return s["nome"]))] = true
		for s in oggi:
			if domani.has(s) or oggi.count(s) != 1:
				male += " " + _giorno(i)
	_conta("tre diverse ogni giorno, e il giorno dopo nessuna delle stesse", male == "", male)
	_conta("in un anno i terzetti sono 140", viste.size() == 140, str(viste.size()))


func _la_data() -> void:
	Sfide.data_finta = ""
	var ora := Time.get_datetime_dict_from_system()
	_conta("il giorno è quello del telefono", Sfide.oggi() == "%04d-%02d-%02d" % [ora["year"], ora["month"], ora["day"]], Sfide.oggi())
	_conta("tutto il giorno sono le stesse", Sfide.del_giorno(Sfide.oggi()) == Sfide.del_giorno(Sfide.oggi()))


func _i_premi() -> void:
	Preferenze.ricomincia()
	var oggi := _giorno_con(["colpi", "eliminazioni", "vinta"])
	var esito := _gioca(oggi, {"colpi": 7, "eliminazioni": 1})
	_conta("una partita manda avanti le sue: sette colpi di dodici, un eliminato di quattro", _fatti(oggi) == [7, 1, 0] and esito["sfide"].size() == 2, str(_fatti(oggi)))
	_conta("e finché non si chiudono non c'è premio", _guadagno(esito) == 100 + 35, str(_guadagno(esito)))
	Preferenze.usa(Preferenze.file)
	_conta("chiuso e riaperto il gioco sono ancora lì", _fatti(oggi) == [7, 1, 0], str(_fatti(oggi)))
	esito = _gioca(oggi, {"colpi": 9, "eliminazioni": 1, "vinta": 1})
	_conta("chiuse, danno il premio: cinquanta la facile, centocinquanta la difficile", _guadagno(esito) == 100 + 45 + 50 + 50 + 150 and _fatti(oggi) == [12, 2, 1], "%d %s" % [_guadagno(esito), _fatti(oggi)])
	_conta("e a fine partita si sa quali", esito["sfide"].map(func(s: Dictionary) -> bool: return s["presa"]) == [true, false, true], str(esito["sfide"]))
	esito = _gioca(oggi, {"colpi": 30, "vinta": 1})
	_conta("una sfida già premiata non si muove e non paga più", _guadagno(esito) == 100 + 150 + 50 and esito["sfide"].is_empty(), str(esito))
	# La data spostata: avanti di un giorno, di nuovo qui, indietro di uno, e di nuovo qui.
	var domani := _giorno_con(["colpi", "eliminazioni", "vinta"], 1 + _quanti(oggi))
	_conta("un altro giorno si riparte da zero", _fatti(domani) == [0, 0, 0] and not Sfide.a_che_punto(domani)[0]["presa"])
	esito = _gioca(domani, {"colpi": 12})
	_conta("e il premio si può prendere di nuovo", _guadagno(esito) == 100 + 60 + 50)
	Preferenze.usa(Preferenze.file)
	esito = _gioca(oggi, {"colpi": 40, "vinta": 1})
	_conta("rimessa indietro la data, quel giorno resta premiato", _guadagno(esito) == 100 + 200 + 50 and Sfide.a_che_punto(oggi).map(func(s: Dictionary) -> bool: return s["presa"]) == [true, false, true], str(esito))
	esito = _gioca(oggi, {"eliminazioni": 4})
	_conta("e la sfida rimasta aperta si può ancora chiudere, una volta", _guadagno(esito) == 200 and _guadagno(_gioca(oggi, {"eliminazioni": 4})) == 100)
	esito = _gioca(domani, {"colpi": 12})
	_conta("di nuovo avanti: premiato anche quello", _guadagno(esito) == 100 + 60 and esito["sfide"].is_empty(), str(esito))


## Cominciata prima di mezzanotte e finita dopo: vale per le sfide che si erano lette.
func _la_mezzanotte() -> void:
	Preferenze.ricomincia()
	var ieri := _giorno_con(["partite", "rivincita", "diversi"])
	var oggi := _giorno(1 + _quanti(ieri))
	Sfide.data_finta = ieri
	var partita := Sfide.new()
	Sfide.data_finta = oggi
	_conta("una partita a cavallo della mezzanotte vale per il giorno in cui è cominciata", partita.giorno == ieri and Sfide.new().giorno == oggi)
	_gioca(partita.giorno, {"partite": 1})
	_conta("e le sfide nuove partono intere", _fatti(oggi) == [0, 0, 0] and _fatti(ieri) == [1, 0, 0], "%s %s" % [_fatti(oggi), _fatti(ieri)])


func _i_dati_rovinati() -> void:
	var giorno := _giorno_con(["colpi", "eliminazioni", "vinta"])
	var male := ""
	for brutto: Variant in ["boh", 7, null, [], {"giorno": giorno}, {"giorno": giorno, "fatto": "x"}, {"giorno": giorno, "fatto": ["a", -5, NAN]},
			{"giorno": giorno, "fatto": [INF, {}]}, {"giorno": [], "fatto": [3, 3, 3]}]:
		Preferenze.ricomincia()
		Preferenze._dati().set_value(Preferenze.PROFILO, Sfide.A_CHE_PUNTO, brutto)
		Preferenze._dati().set_value(Preferenze.PROFILO, Sfide.PRESI, brutto)
		Preferenze._dati().save(Preferenze.file)
		Preferenze.usa(Preferenze.file)
		if _fatti(giorno) != [0, 0, 0] or _guadagno(_gioca(giorno, {"colpi": 12})) != 100 + 60 + 50 or _fatti(giorno) != [12, 0, 0]:
			male += " %s" % [brutto]
	_conta("coi dati rovinati si riparte da zero, e il premio si prende lo stesso", male == "", male)


## Il conto di una partita, voce per voce: il caso che vale e quello che manca di poco.
func _il_conto() -> void:
	var c := Sfide.new()
	c.a_segno(1, 19.9, 30.5)
	c.a_segno(2, 5.0, 35.6)
	_conta("né subito, né da lontano, né due colpi vicini", _accese(c) == ["partite"], str(_accese(c)))
	c.a_segno(2, 20.1, 40.5)
	_conta("il terzo sì: da lontano, vicino a quello prima, e terzo senza prenderne", _accese(c) == ["lontano", "partite", "pulito", "vicini"], str(_accese(c)))
	c = Sfide.new()
	for i in 4:
		c.a_segno(i % 2 + 1, 5.0, 40.0 + 10.0 * i)
		if i % 2 == 1:
			c.preso()
	_conta("chi ne prende uno in mezzo ricomincia", _accese(c) == ["partite"], str(_accese(c)))
	c.a_segno(3, 1.0, 29.0)
	_conta("un colpo entro trenta secondi è subito", _accese(c).has("subito"))
	c.a_segno(4, 1.0, 120.0)
	_conta("quattro avversari non sono cinque", not _accese(c).has("diversi"))
	c.a_segno(5, 1.0, 140.0)
	_conta("cinque sì", _accese(c).has("diversi"))
	c = Sfide.new()
	c.eliminato(1, 10.0)
	c.uscito(2)
	c.eliminato(3, 30.5)
	_conta("due eliminati con un'uscita in mezzo non sono di fila, e a venti secondi e mezzo non sono una doppietta", _accese(c) == ["partite"], str(_accese(c)))
	c.eliminato(2, 50.0)
	_conta("il terzo è la rivincita, di fila e in meno di venti secondi", _accese(c) == ["di_fila", "doppietta", "partite", "rivincita"], str(_accese(c)))
	_conta("un tiro su cinque vale da venti tiri in su", Sfide.new().numeri(4, 20, 0, false, false)["preciso"] == 1 and Sfide.new().numeri(3, 19, 0, false, false)["preciso"] == 0
			and Sfide.new().numeri(4, 21, 0, false, false)["preciso"] == 0)
	c = Sfide.new()
	for i in 3:
		c.uscito(1)
	_conta("tre uscite con un eliminato bastano, senza eliminati no", c.numeri(5, 9, 1, false, false)["duro"] == 1 and c.numeri(5, 9, 0, false, false)["duro"] == 0)
	c.uscito(1)
	_conta("quattro sono troppe", c.numeri(5, 9, 1, false, false)["duro"] == 0)


## Una partita vera: si colpisce, si è colpiti, si raccoglie, si finisce. I conti devono essere quelli della classifica.
func _una_partita(modo: int) -> void:
	var dove := String(Modalita.CHIAVI[modo])
	Modalita.scegli(modo)
	Arena.mappa = "castellone" if modo == Modalita.SQUADRE else "palestra"
	if _arena == null or modo == Modalita.SQUADRE:
		if _arena != null:
			_arena.queue_free()
			await process_frame
		_arena = load("res://scenes/arena.tscn").instantiate()
		root.add_child(_arena)
		await _attendi(func() -> bool: return _arena.in_sfida(), 60.0)
	Preferenze.ricomincia()
	var oggi := _giorno_con(["colpi", "eliminazioni", "diversi"])
	Sfide.data_finta = oggi
	await _via(modo)
	var io := _arena.giocatore()
	_arena.call("_su_potenziamento_preso", io, "turbo")
	_arena.call("_su_potenziamento_preso", _nemici()[0], "turbo")
	# Abbandonata: non conta niente.
	_arena.call("_su_colpo_valido", io, 25, 0, _nemici()[0])
	_conta("%s: mentre si gioca il colpo è contato, la sfera presa da te anche" % dove, _conto_ora()["subito"] == 1 and _conto_ora()["potenziamenti"] == 1, str(_conto_ora()))
	_arena.chiudi_sfida()
	_conta("%s: una partita abbandonata non conta" % dove, _fatti(oggi) == [0, 0, 0] and Preferenze.profilo("giocate") == 0, str(_fatti(oggi)))
	await _via(modo)
	_conta("%s: e quella nuova riparte da zero" % dove, _conto_ora()["subito"] == 0 and _conto_ora()["potenziamenti"] == 0)
	# Chi colpisci è una riga, non un nome: cinque diversi, due volte ognuno.
	for volta in 2:
		for chi in _nemici().slice(0, 5):
			_arena.call("_su_colpo_valido", io, 25, 0, chi)
			_arena.call("_su_colpo_valido", chi, 25, 0, _nemici()[5] if _nemici().size() > 5 else io)
			await process_frame
	var nemico: Node3D = _nemici()[0]
	for i in 12:
		_arena.call("_su_colpo_valido", nemico, 25, 0, io)
		if int(_conto_di("_uscite")) > 0:
			break
	_conta("%s: essere eliminato si conta" % dove, int(_conto_di("_uscite")) > 0)
	# Dopo un'uscita l'arena tiene fuori chi è colpito per un momento: i colpi si danno finché non esce.
	for i in 400:
		if int(_conto_di("_rivincita")) > 0:
			break
		_arena.call("_su_colpo_valido", io, 25, 0, nemico)
		await process_frame
	_conta("%s: e la rivincita anche" % dove, int(_conto_di("_rivincita")) == 1)
	var mia: Dictionary = _arena.get("_concorrenti")[0]
	var prima := Preferenze.profilo("esperienza")
	# Intanto è passata la mezzanotte: vale ancora per le sfide di ieri.
	Sfide.data_finta = _giorno(1 + _quanti(oggi))
	_arena.call("_finisci_la_partita")
	var colpi := int(mia["a_segno"])
	var fuori := int(mia["eliminazioni"])
	var esito: Array = _arena.comandi().get("_fine").get("_dati").get("sfide", []) if _arena.comandi().fine_aperta() else _arena.get("_podio_in_attesa").get("sfide", [])
	_conta("%s: finita, i conti sono quelli della classifica, e i cinque diversi ci sono" % dove, _fatti(oggi) == [mini(colpi, 12), mini(fuori, 4), 1] and colpi >= 10 and fuori >= 1,
			"%s, %d a segno, %d eliminati" % [_fatti(oggi), colpi, fuori])
	var premi := 0
	for s: Dictionary in esito:
		premi += int(s["premio"]) if s["presa"] else 0
	var vinta := Preferenze.profilo("vinte")
	_conta("%s: e l'esperienza è quella della partita più i premi" % dove, premi >= 150 and Preferenze.profilo("esperienza") - prima == 100 + 5 * colpi + 50 * vinta + premi,
			"%d, premi %d" % [Preferenze.profilo("esperienza") - prima, premi])


func _via(modo: int) -> void:
	_arena.imposta_modalita(modo)
	_arena.rigioca()
	_arena.set("_conto", 0.05)
	await _attendi(func() -> bool: return (_arena.get("_in_arrivo") as Array).is_empty() and _arena.conto_alla_rovescia() <= 0.0, 30.0)


func _nemici() -> Array:
	return _arena.avversari().filter(func(b: Avversario) -> bool: return not b.con_te)


func _conto_ora() -> Dictionary:
	return (_arena.get("_sfide") as Sfide).numeri(0, 0, 0, false, false)


func _conto_di(voce: String) -> Variant:
	return (_arena.get("_sfide") as Sfide).get(voce)


# ------------------------------------------------------------------ gli attrezzi

func _gioca(giorno: String, sfide: Dictionary) -> Dictionary:
	return Preferenze.segna_la_partita(Modalita.SCONTRO, {"colpi": int(sfide.get("colpi", 0)), "vinta": sfide.has("vinta"), "giorno": giorno, "sfide": sfide})


static func _guadagno(esito: Dictionary) -> int:
	return int(esito["profilo"]["dopo"]) - int(esito["profilo"]["prima"])


static func _fatti(giorno: String) -> Array:
	return Sfide.a_che_punto(giorno).map(func(s: Dictionary) -> int: return s["fatto"])


static func _quanti(giorno: String) -> int:
	return roundi((Time.get_unix_time_from_datetime_string(giorno + "T00:00:00") - Time.get_unix_time_from_datetime_string("2027-01-02T00:00:00")) / 86400.0)


static func _accese(c: Sfide) -> Array:
	var n := c.numeri(0, 0, 0, false, false)
	var fuori := n.keys().filter(func(v: String) -> bool: return int(n[v]) > 0)
	fuori.sort()
	return fuori


func _attendi(che: Callable, secondi: float) -> bool:
	var fotogrammi := roundi(secondi * 60.0)
	while fotogrammi > 0 and not bool(che.call()):
		await process_frame
		fotogrammi -= 1
	return bool(che.call())


func _conta(cosa: String, esito: bool, dettaglio := "") -> void:
	_prove += 1
	if not esito:
		_errori += 1
	print("  %s  %s%s" % ["ok" if esito else "NO", cosa, "" if esito or dettaglio == "" else "  (%s)" % dettaglio])
