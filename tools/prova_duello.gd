extends SceneTree

## Collaudo del **duello** (tappa 15, blocchi B e C).
##
## La schivata, nella stanza vuota di `prova_mira`: un dardo tirato al petto da 12 metri che
## a stare fermi prende, a metà volo si schiva; e tutto quello che un balzo non deve fare
## (partire due volte di fila, finire dall'altra parte dell'arena dopo una ricomparsa).
##
## Il quinto colpo e la pillola (tappa 26; erano tre dalla 15), nell'arena vera (PARCO GONFIABILE): i primi quattro lasciano dove
## si è, il quinto fa uscire e lascia la pillola giusta; in gara e nella palla basta ancora un
## colpo; le barre dicono sempre quello che conta l'arena. La vita che torna e il resto li prova `prova_vita`.
##
## Uso:  godot --headless --fixed-fps 60 --path . -s tools/prova_duello.gd

class Pollice extends Node:
	var leva := Vector2.ZERO
	var balzo := false
	func mira_consumata() -> Vector2:
		return Vector2.ZERO
	func fuoco_richiesto() -> bool:
		return false
	func salto_richiesto() -> bool:
		return false
	func schivata_richiesta() -> bool:
		var b := balzo
		balzo = false
		return b
	func movimento() -> Vector2:
		return leva

const DA := 12.0                ## metri: da quanto lontano arriva il dardo
const CASA := Vector3(0, 0.05, 0)

var _errori := 0
var _prove := 0
var _tu: Giocatore
var _pollice := Pollice.new()
var _stanza: Node3D
var _in_fondo := false


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	seed(15)
	await process_frame
	await _la_schivata()
	await _il_quinto_colpo()
	# Uno script che inciampa salta il resto e arriva qui lo stesso: senza questa riga
	# diceva «0 errori» dopo dieci prove saltate (22/12/2026).
	_conta("le prove sono arrivate in fondo", _in_fondo)
	print("\n%d prove, %d errori" % [_prove, _errori])
	quit(1 if _errori > 0 else 0)


# ------------------------------------------------------------------ l'angolo

## Con un muro per parte se ne esce andando avanti (2/01/2027). Girando lato a ogni fotogramma restava piantato a sparare.
func _nell_angolo() -> void:
	var qui := CASA + Vector3(0.0, 0.0, 40.0)
	var muri := [_scatola(Vector3(0.4, 4.0, 4.0), qui + Vector3(1.2, 1.0, 0.0)), _scatola(Vector3(0.4, 4.0, 4.0), qui + Vector3(-1.2, 1.0, 0.0))]
	var bot := Avversario.crea(_stanza, qui, 1)
	bot.set_physics_process(false)
	var lui := Node3D.new()
	_stanza.add_child(lui)
	lui.global_position = qui + Vector3(0.0, 0.0, -7.0)
	bot.bersaglio = lui
	await physics_frame
	await physics_frame
	var avanti := 0
	for i in 60:
		avanti += int(bot._direzione_tattica(1.0 / 60.0).z < -0.5)
		await physics_frame
	_conta("stretto fra due muri esce in avanti, non gira sul posto", avanti >= 50, "%d fotogrammi su 60" % avanti)
	_conta("e fuori dallo SCONTRO il suo segno resta lime", bot._tinta_dei_segni() == Color(Avversario.ALONI[0]["colore"]))
	for cosa: Node in [bot, lui] + muri:
		cosa.queue_free()
	await physics_frame


func _segnato_in_arancio(b: Avversario) -> bool:
	var contorno: Color = (b._contorni[1]["materiale"] as StandardMaterial3D).albedo_color
	return b._tinta_dei_segni() == Corpo.SEGNI[1] and Color(contorno, 1.0).is_equal_approx(Corpo.SEGNI[1])


# ------------------------------------------------------------------ la schivata

func _la_schivata() -> void:
	_stanza = Node3D.new()
	root.add_child(_stanza)
	_scatola(Vector3(160, 1, 160), Vector3(0, -0.5, 0))
	_tu = Giocatore.new()
	_tu.comandi = _pollice
	_stanza.add_child(_tu)
	_stanza.add_child(_pollice)
	for i in 20:
		await physics_frame

	# Il dardo: dritto al petto, alla velocità di quelli degli avversari.
	_conta("controprova: a stare fermi il dardo da %d metri prende" % int(DA),
			await _un_dardo(Vector2.ZERO, false))
	for caso: Array in [["a leva ferma", Vector2.ZERO], ["a sinistra", Vector2(-1, 0)],
			["a destra", Vector2(1, 0)], ["in diagonale", Vector2(0.7, -0.7)]]:
		_conta("schivando %s a metà volo va a vuoto" % caso[0], not await _un_dardo(caso[1], true))

	# Quanto e dove porta.
	for caso: Array in [["avanti", Vector2(0, -1), Vector3(0, 0, -1)],
			["indietro", Vector2(0, 1), Vector3(0, 0, 1)], ["a destra", Vector2(1, 0), Vector3(1, 0, 0)]]:
		await _a_casa()
		_pollice.leva = caso[1]
		var fatti := await _un_balzo()
		var verso: Vector3 = caso[2]
		_conta("il balzo %s porta fra 3,4 e 4,4 metri da quella parte" % caso[0],
				fatti.dot(verso) > 3.4 and fatti.dot(verso) < 4.4
				and (fatti - verso * fatti.dot(verso)).length() < 0.3, str(fatti))
		_conta("  e finito il balzo si corre, non si vola", _piano(_tu.velocity) <= Giocatore.VELOCITA + 0.1,
				"%.1f m/s" % _piano(_tu.velocity))
	_pollice.leva = Vector2.ZERO

	# Chi correva dall'altra parte cambia verso subito.
	await _a_casa()
	_pollice.leva = Vector2(1, 0)
	for i in 40:
		await physics_frame
	_pollice.leva = Vector2(-1, 0)
	var indietro := await _un_balzo()
	_conta("anche correndo dall'altra parte il balzo è intero", indietro.x < -3.4, str(indietro))
	_pollice.leva = Vector2.ZERO

	# La ricarica: un secondo balzo prima del tempo non parte, dopo sì.
	await _a_casa()
	var primo := _tu.schiva()
	for i in 60:
		await physics_frame
	var presto := _tu.schiva()
	for i in 40:
		await physics_frame
	_conta("un secondo balzo dopo un secondo non parte, dopo uno e sette sì",
			primo and not presto and _tu.schiva())

	# In aria vale, e non fa salire: il balzetto è solo da terra.
	await _a_casa()
	_tu.salta()
	for i in 8:
		await physics_frame
	var su := _tu.velocity.y
	_pollice.leva = Vector2(1, 0)
	_pollice.balzo = true
	await physics_frame
	await physics_frame
	_conta("in aria il balzo parte e non fa risalire", _tu.in_schivata() and _tu.velocity.y < su,
			"da %.1f a %.1f m/s" % [su, _tu.velocity.y])
	_pollice.leva = Vector2.ZERO

	# Spostato di colpo (la ricomparsa), il balzo non continua di là.
	await _a_casa()
	_tu.schiva()
	for i in 4:
		await physics_frame
	_tu.global_position = Vector3(30, 0.05, 30)
	_tu.ferma()
	for i in 30:
		await physics_frame
	_conta("chi ricompare a metà balzo resta dove ricompare",
			Vector2(_tu.global_position.x - 30.0, _tu.global_position.z - 30.0).length() < 0.05,
			str(_tu.global_position))

	# A leva ferma, col muro da una parte, si balza dall'altra. Tutte e due le parti: con una
	# sola passerebbe anche un balzo che va sempre di là.
	for lato in [1.0, -1.0]:
		var muro := _scatola(Vector3(1, 3, 8), Vector3(lato * 1.4, 1.5, 0))
		await _a_casa()
		var via := await _un_balzo()
		_conta("a leva ferma si balza lontano dal muro a %s" % ("destra" if lato > 0.0 else "sinistra"),
				via.x * lato < -3.4, str(via))
		muro.queue_free()
		await physics_frame

	# Il FULMINE di un altro la accorcia, il TURBO non la allunga.
	_tu.spinta = Potenziamenti.FRENO_FULMINE
	await _a_casa()
	_pollice.leva = Vector2(1, 0)
	var corto := await _un_balzo()
	_tu.spinta = Potenziamenti.SPINTA_TURBO
	await _a_casa()
	_pollice.leva = Vector2(1, 0)
	var turbo := await _un_balzo()
	_tu.spinta = 1.0
	_pollice.leva = Vector2.ZERO
	_conta("col FULMINE addosso è la metà, col TURBO è quello di sempre",
			corto.x < 2.3 and turbo.x > 3.4 and turbo.x < 4.4, "%.1f e %.1f m" % [corto.x, turbo.x])
	await _nell_angolo()
	_stanza.queue_free()
	await process_frame


# ------------------------------------------------------------------ il quinto colpo

func _il_quinto_colpo() -> void:
	_conta("la pillola vale quanto era in alto chi esce: 100, 75, 50, 25, e 25 anche il quinto",
			Pillole.valore_di(90, [90, 60, 40, 20, 10, 0]) == 100
			and Pillole.valore_di(60, [90, 60, 40, 20, 10, 0]) == 75
			and Pillole.valore_di(40, [90, 60, 40, 20, 10, 0]) == 50
			and Pillole.valore_di(20, [90, 60, 40, 20, 10, 0]) == 25
			and Pillole.valore_di(10, [90, 60, 40, 20, 10, 0]) == 25)
	_conta("a pari punti valgono uguale, e a zero è la più piccola",
			Pillole.valore_di(50, [50, 50, 0]) == 100 and Pillole.valore_di(0, [0, 0, 0]) == 25)

	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	while arena.giocatore() == null or arena.giocatore().comandi == null:
		await process_frame
	_tu = arena.giocatore()
	var comandi: Comandi = _tu.comandi
	await _al_via(arena, Modalita.SCONTRO)
	var bot := arena.avversari()
	var lui := bot[0]
	_conta("al via tutti reggono cinque colpi, e la tua barra è piena", arena.vita_di(_tu) == 5.0
			and arena.vita_di(lui) == 5.0 and comandi.vita_mostrata() == 1.0 and lui._vita == 1.0)

	# Quattro colpi su di lui: resta dov'è, coi punti a chi spara.
	_posa(lui, Vector3(-22.0, 0.1, -8.0))
	await physics_frame
	var qui := lui.global_position
	for i in 4:
		await _colpisci(lui, _tu)
	_conta("dopo quattro colpi è ancora lì, e ne regge uno", _lontano(lui, qui) < 6.0
			and arena.vita_di(lui) == 1.0 and is_equal_approx(lui._vita, 0.2),
			"spostato di %.1f m, vita %.1f" % [_lontano(lui, qui), arena.vita_di(lui)])
	_conta("ogni colpo vale 10", int(arena.punteggi()[0]) == 40, str(arena.punteggi()))
	_conta("chi resta dov'è non lascia niente", arena.pillole().in_campo().is_empty())

	# Il quinto: esce, ricompare intero, e la pillola sta dove stava. Vale 75: ha 60 punti, e
	# davanti a lui c'è uno solo.
	_punti_di(arena, lui, 60)
	_punti_di(arena, _tu, 200)
	qui = lui.global_position
	await _colpisci(lui, _tu)
	_conta("il quinto colpo lo fa uscire: ricompare lontano con la vita piena",
			_lontano(lui, qui) > 8.0 and arena.vita_di(lui) == 5.0 and lui._vita == 1.0,
			"a %.1f m, vita %.1f" % [_lontano(lui, qui), arena.vita_di(lui)])
	_conta("e vale 60: il colpo, e i 50 dell'eliminazione", int(arena.punteggi()[0]) == 260, str(arena.punteggi()))
	var campo := arena.pillole().in_campo()
	_conta("e lascia una pillola da 75, sul pavimento dove stava", campo.size() == 1
			and int(campo[0]["valore"]) == 75 and _in_piano(campo[0]["dove"], qui) < 1.0
			and absf((campo[0]["dove"] as Vector3).y) < 0.1, str(campo))
	if campo.is_empty():
		return

	# La prende chi ci passa: i 75 del numero scritto, anche coi PUNTI DOPPI.
	var effetti: Dictionary = (arena.get("_potenziamenti") as Potenziamenti).get("_effetti")
	effetti[_tu.get_instance_id()] = {"doppio": 9.0}
	var miei := int(arena.punteggi()[0])
	_posa(_tu, (campo[0]["dove"] as Vector3) + Vector3(0, 0.1, 0))
	for i in 24:
		await physics_frame
	effetti.erase(_tu.get_instance_id())
	_conta("passandoci sopra i 75 sono tuoi, e la pillola non c'è più",
			int(arena.punteggi()[0]) == miei + 75 and arena.pillole().in_campo().is_empty(),
			"+%d" % (int(arena.punteggi()[0]) - miei))
	var detto := ""
	for voce: Dictionary in comandi.get("_etichette_volanti"):
		detto += " " + (voce["etichetta"] as Label).text if float(voce["vita"]) > 0.0 else ""
	_conta("lo dice «+75 BOTTINO»", detto.contains("+75 BOTTINO"), detto)

	# Tu: quattro colpi e sei ancora lì, la barra dice quanto ti resta; il quinto ti sposta.
	_posa(_tu, Vector3(-22.0, 0.1, -8.0))
	await physics_frame
	qui = _tu.global_position
	for i in 4:
		await _colpisci(_tu, lui)
	_conta("quattro colpi non ti spostano, e ne reggi ancora uno", _lontano(_tu, qui) < 6.0
			and is_equal_approx(comandi.vita_mostrata(), 0.2), "a %.1f m, %.2f" % [_lontano(_tu, qui), comandi.vita_mostrata()])
	_conta("«TI HA COLPITO …» dice chi", comandi.testo_annunciato() == "TI HA COLPITO %s" % lui.personaggio,
			comandi.testo_annunciato())
	qui = _tu.global_position
	_tu.schiva()
	await _colpisci(_tu, lui)
	_conta("il quinto ti butta fuori per un secondo, e lo schermo dice da chi", arena.fuori() and not _tu.visible
			and comandi.testo_di_fuori() == "Ti ha preso %s" % Esito.nome(lui.personaggio), comandi.testo_di_fuori())
	var fuori_da := Time.get_ticks_msec()
	while arena.fuori() and Time.get_ticks_msec() - fuori_da < 4000:
		await process_frame
	for i in 12:
		await physics_frame
	_conta("poi rientri altrove, e la sonda lo conta", _tu.visible and _lontano(_tu, qui) > 8.0
			and comandi.vita_mostrata() == 1.0 and int(arena.numeri_di_gioco()["uscite"]) == 1
			and int(arena.numeri_di_gioco()["pillole"]) == 1, str(arena.numeri_di_gioco()))
	# I conti della classifica finale: cinque colpi a testa, e il quinto butta fuori.
	var tue: Dictionary = arena._righe_di(_tu)
	var sue: Dictionary = arena._righe_di(lui)
	_conta("colpi a segno ed eliminazioni si contano per tutti", int(tue["a_segno"]) == 5
			and int(tue["eliminazioni"]) == 1 and int(sue["a_segno"]) == 5 and int(sue["eliminazioni"]) == 1,
			"tu %s e %s, lui %s e %s" % [tue["a_segno"], tue["eliminazioni"], sue["a_segno"], sue["eliminazioni"]])
	_conta("nello SCONTRO contorno e anello sono arancio", bot.all(_segnato_in_arancio))
	# A pari punti passa chi ne ha eliminati di più; a pari anche di quelli, chi è entrato prima (2/01/2027).
	var com_era := [tue["punti"], sue["punti"], sue["eliminazioni"]]
	tue["punti"] = 9000
	sue["punti"] = 9000
	var pari := [arena.classifica()[0]["tu"]]
	sue["eliminazioni"] = 2
	pari.append(arena.classifica()[0]["tu"])
	_conta("a pari punti passa chi ne ha eliminati di più, se no chi è entrato prima", pari == [true, false], str(pari))
	tue["punti"] = com_era[0]
	sue["punti"] = com_era[1]
	sue["eliminazioni"] = com_era[2]
	# Nessun respiro dopo un colpo, nemmeno a «facile» (fino alla tappa 26 il secondo aspettava un secondo e mezzo).
	_tu.set("_immunita", 0.0)
	_tu.incassa(0, lui)
	_conta("preso un colpo, il seguente vale subito", float(_tu.get("_immunita")) == 0.0 and _tu.incassa(0, lui),
			"%.1f s" % float(_tu.get("_immunita")))

	# I colpi sparati si contano anche loro, per «3 su 5» nella classifica finale: due a vuoto a testa.
	for chi: Node3D in [_tu, lui]:
		for k in 2:
			Proiettile.lancia(arena, Vector3(0, 30, 0), Vector3.RIGHT, [], chi)
	_conta("e i colpi sparati, anche quelli a vuoto", int(tue["tiri"]) == int(tue["a_segno"]) + 2
			and int(sue["tiri"]) == int(sue["a_segno"]) + 2 and int(arena.classifica()[0]["tiri"]) >= int(arena.classifica()[0]["colpi"]),
			"tu %s su %s, lui %s su %s" % [tue["a_segno"], tue["tiri"], sue["a_segno"], sue["tiri"]])

	# Dieci secondi a terra e sparisce, da sola.
	_conta("la tua pillola è a terra", arena.pillole().in_campo().size() == 1)
	# Il secondo fuori è già passato, con la pillola a terra.
	for i in int(Pillole.DURATA * 60.0) - 60 - int(Arena.STACCO * 60.0) - 12:
		await physics_frame
	var ancora := arena.pillole().in_campo().size()
	for i in 90:
		await physics_frame
	_conta("dopo dieci secondi non c'è più, dopo nove sì", ancora == 1 and arena.pillole().in_campo().is_empty(),
			"dopo nove %d, dopo %d" % [ancora, arena.pillole().in_campo().size()])

	# Una a metà di un salto si posa a terra; più di quante ce ne stanno, e la vecchia cede.
	arena.pillole().lascia(Vector3(-22.0, 1.0, -8.0), 25)
	_conta("chi esce in aria la lascia sul pavimento",
			absf((arena.pillole().in_campo()[0]["dove"] as Vector3).y) < 0.1)
	for i in Pillole.IN_RISERVA + 2:
		arena.pillole().lascia(Vector3(-22.0 + float(i) * 0.1, 0.5, -8.0), 25)
	_conta("a terra non ce ne sono mai più di %d" % Pillole.IN_RISERVA,
			arena.pillole().in_campo().size() == Pillole.IN_RISERVA)
	arena.chiudi_sfida()
	await process_frame
	_conta("chiusa la partita spariscono, e la barra con loro", arena.pillole().in_campo().is_empty()
			and comandi.vita_mostrata() < 0.0)

	# Gara e palla: basta un colpo, senza barra né pillola.
	for modo: int in [Modalita.GARA, Modalita.PALLA]:
		await _al_via(arena, modo)
		lui = arena.avversari()[0]
		_posa(lui, Vector3(-22.0, 0.1, -8.0))
		await physics_frame
		qui = lui.global_position
		await _colpisci(lui, _tu)
		_conta("%s: al primo colpo si riparte, senza barra né pillola" % Modalita.NOMI[modo],
				_lontano(lui, qui) > 8.0 and lui._vita < 0.0
				and comandi.vita_mostrata() < 0.0 and arena.pillole().in_campo().is_empty(),
				"a %.1f m" % _lontano(lui, qui))
		arena.chiudi_sfida()
		await process_frame
	arena.queue_free()
	await process_frame
	_in_fondo = true


## In partita, dopo il VIA, con gli avversari fermi: i colpi sono solo quelli della prova.
func _al_via(arena: Arena, modo: int) -> void:
	arena.imposta_modalita(modo)
	arena.avvia_sfida()
	while arena.avversari().size() < 5 or arena.conto_alla_rovescia() > 0.0:
		await process_frame
	for uno in arena.avversari():
		uno.set_physics_process(false)
	arena.set("_prossima_riscelta", INF)


## Un colpo che vale, senza aspettare l'immunità di quello prima; poi il tempo di ricomparire.
func _colpisci(chi: Node3D, da: Node3D) -> void:
	chi.set("_immunita", 0.0)
	chi.call("incassa", 0, da)
	await process_frame
	await process_frame
	await physics_frame


func _posa(chi: Node3D, dove: Vector3) -> void:
	chi.global_position = dove
	chi.set("velocity", Vector3.ZERO)


func _punti_di(arena: Arena, chi: Node3D, quanti: int) -> void:
	for riga: Dictionary in arena.get("_concorrenti"):
		if riga["corpo"] == chi:
			riga["punti"] = quanti


func _lontano(chi: Node3D, da: Vector3) -> float:
	return _in_piano(chi.global_position, da)


func _in_piano(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# ------------------------------------------------------------------ gli attrezzi

## Un dardo dritto al petto da `DA` metri; a metà volo, se `schiva`, il pollice preme. Rende
## vero se ha preso.
func _un_dardo(leva: Vector2, schiva: bool) -> bool:
	await _a_casa()
	var petto := _tu.global_position + Vector3(0, Giocatore.ALTEZZA_DEL_PETTO, 0)
	var da := petto + Vector3(0, 0, -DA)
	var preso := [false]
	var dardo := Proiettile.lancia(_stanza, da, petto - da)
	dardo.colpito.connect(func(corpo: Object, _p: Vector3, _n: Vector3, _m: int) -> void:
		preso[0] = preso[0] or corpo == _tu)
	var volo := DA / dardo.corsa()
	var passato := 0.0
	var fatto := false
	while passato < volo * 2.0:
		await physics_frame
		passato += 1.0 / 60.0
		if schiva and not fatto and passato >= volo * 0.5:
			fatto = true
			_pollice.leva = leva
			_pollice.balzo = true
	_pollice.leva = Vector2.ZERO
	if dardo.numero != 0:
		dardo.queue_free()
	return preso[0]


## Un balzo col pollice, dall'inizio alla fine: di quanto ci si è spostati.
func _un_balzo() -> Vector3:
	var prima := _tu.global_position
	_pollice.balzo = true
	await physics_frame
	await physics_frame
	while _tu.in_schivata():
		await physics_frame
	var fatti := _tu.global_position - prima
	fatti.y = 0.0
	return fatti


## Fermo al centro della stanza, girato verso −Z, con la schivata carica.
func _a_casa() -> void:
	_pollice.leva = Vector2.ZERO
	_tu.global_position = CASA
	_tu.punta(0.0, 0.0)
	_tu.ferma()
	_tu.set("_ricarica_schivata", 0.0)
	for i in 6:
		await physics_frame


func _piano(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()


func _scatola(misura: Vector3, dove: Vector3) -> StaticBody3D:
	var corpo := StaticBody3D.new()
	corpo.collision_layer = Strati.OSTACOLO
	var forma := CollisionShape3D.new()
	var scatola := BoxShape3D.new()
	scatola.size = misura
	forma.shape = scatola
	corpo.add_child(forma)
	corpo.position = dove
	_stanza.add_child(corpo)
	return corpo


func _conta(cosa: String, esito: bool, dettaglio := "") -> void:
	_prove += 1
	if esito:
		print("  ok   ", cosa)
	else:
		_errori += 1
		print("  NO   ", cosa, ("   (%s)" % dettaglio) if dettaglio != "" else "")
