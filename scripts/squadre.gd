class_name Squadre
extends RefCounted

## **A SQUADRE, sei contro sei** (tappa 26, pezzo 4, 30/12/2026; Ludovico: «C'è da organizzare una modalità deathmatch, 6 contro 6 tipo, per vedere se tiene»).
## Blu contro arancio, chi gioca è blu. Vince chi arriva per primo a `Modalita.TRAGUARDO` eliminati, o chi è avanti allo scadere. Vita, sparo e ricarica sono
## quelli dello SCONTRO. Qui stanno il punteggio, dove si rientra, dove vanno i dieci o undici che non sono chi gioca, e che cosa si dice. Corpi, colpi e tempo
## restano dell'arena, che tiene un oggetto di questi finché si gioca a squadre.
##
## **Fra compagni i dardi passano**: in una porta stretta, con uno davanti, a fermarsi non si sparava più, e gli spari di dietro erano tutti sprecati.
##
## **Che cosa resta in campo**: TURBO, FANTASMA, RADAR e FULMINE, che servono a una squadra (il FULMINE rallenta solo gli altri). Bottini, bersagli bonus, LADRO e
## PUNTI DOPPI no: danno punti, e qui si contano solo gli eliminati.

## **Dieci minuti** (Ludovico, 1/01/2027: «10 minuti, poi se non bastano vincono quelli con più punti»); erano cinque, e ai quaranta non ci si arrivava mai. Pari allo
## scadere è pareggio, com'era: la fine lo dice.
const DURATA := 600.0
const BLU := 0
const ARANCIO := 1
const NOMI: Array[String] = ["BLU", "ARANCIO"]
## Le sfere che danno punti.
const FUORI_DI_QUI := ["doppio", "ladro"]

# ------------------------------------------------------------------ come si muovono

## Come si combatte qui: si insiste più di quando si è tutti contro tutti, e finito uno scontro si riparte prima. Da quando ci si sparge (pezzo 5) gli scontri sono fra due o tre:
## si va incontro a chi si vede da più lontano, si finisce quello che si è cominciato, e si cerca dove l'altro è sparito.
const GIRO := {"addosso": 36.0, "duello": 18.0, "tregua": 2.5, "memoria": 8.0, "sfere": 6.0}
## In quanto passa il turno di tutti, in secondi: in un fotogramma se ne guarda uno solo.
const OGNI := 0.5
## **Ognuno per sé, su tutta la mappa** (tappa 26, pezzo 5, 31/12/2026; Ludovico: «i duelli però erano sempre in un certo punto della mappa»). Prima si andava tutti
## dall'avversario più vicino, e più volentieri dove si combatteva già: il 64 % degli scontri stava al MASTIO e alle SCUDERIE. Adesso ognuno sceglie uno degli undici
## posti, lontano, ci va per una strada sua, combatte chi incontra, e dopo va da un'altra parte. **Nessuno sa dove sono gli avversari**: li vede, li sente sparare da
## vicino, o niente.
##
## Il voto di un posto: i secondi da quando non ci si va (fino a `MEMORIA_DEI_POSTI`), un po' di caso, e `PESI`. `VICINO`: di qua non è un viaggio. `GIA_IN_DUE`: ci vanno già
## due dei suoi. Quello da cui si viene non si ripete.
const MEMORIA_DEI_POSTI := 60.0
const A_CASO := 40.0
const VICINO := 30.0
const GIA_IN_DUE := 60.0
## Più volentieri dalla parte di là dal `confine`, dove rientrano gli altri: è da lì che vengono. Così ci si incrocia per strada, ognuno per la sua, e non si gira a vuoto.
const DI_LA := 60.0
## Quanti secondi in più o in meno vale un posto: nel MASTIO, alle SCUDERIE e alla CAPPELLA ci si passa comunque; sulle MURA, nelle SEGRETE e agli angoli solo se ci si va apposta.
const PESI := {"MASTIO": -100.0, "SCUDERIE": -35.0, "CAPPELLA": -20.0, "MURA": 25.0, "SEGRETE": 25.0, "PALAZZO": 30.0, "CHIOSTRO": 10.0, "PONTE": 20.0, "ARMERIA": 25.0}
## **Una strada sua**: oltre `DRITTI` metri si guardano la via diritta e qualche posto di lato da cui passare, e si sceglie un po' a caso (`A_CASO_LA_STRADA`): costa la
## strada in più, metà dei metri, e costa passare `IN_MEZZO`, dove passerebbero tutti, e dove si è già combattuto tanto.
const DRITTI := 35.0
const ALLUNGA := 1.6
const QUANTE_STRADE := 10
const A_CASO_LA_STRADA := 40.0
const IN_MEZZO := {"MASTIO": 120.0, "SCUDERIE": 45.0, "CAPPELLA": 35.0}
## **Dove si è già combattuto tanto non ci si va apposta**: ogni colpo a segno pesa sul suo posto, e in `SI_SCORDA` secondi pesa la metà. Se una zona si riempie, chi sceglie dove
## andare sceglie altrove; chi sente sparare lì accanto ci va lo stesso. È il contrario della regola di prima.
const AFFOLLA := 7.0
const AFFOLLA_FINO_A := 140.0
const SI_SCORDA := 30.0
## **Tre modi di fare**, due persone per modo e per squadra, sempre le stesse. Chi CORRE gira di continuo e combatte da vicino; chi si APPOSTA va in un posto buono, in alto o a un
## angolo (`Mappe`, «poste»), lo tiene fra dieci e venti secondi e poi cambia; chi SEGUE sta con un compagno che corre. Fra i blu chi gioca è uno di quelli che corrono, e QUARZO sta con
## lui; se chi gioca sta fermo da `FERMO` secondi, o è fuori, QUARZO va per conto suo, e così chi ha perso il suo oltre `LO_PERDE` metri.
enum {CORRE, APPOSTA, SEGUE}
const MODI := {"ONDA": CORRE, "NEBBIA": APPOSTA, "GELO": APPOSTA, "QUARZO": SEGUE, "CORVO": SEGUE,
		"LAMPO": CORRE, "TORO": CORRE, "DUNA": APPOSTA, "MOSTO": APPOSTA, "BRACE": SEGUE, "RAME": SEGUE}
const CON_CHI := {"QUARZO": "TU", "CORVO": "ONDA", "BRACE": "TORO", "RAME": "LAMPO"}
const FERMO := 8.0
const LO_PERDE := 60.0
## Quanto sta dietro, e di quanto gli taglia la strada quando è lontano, in secondi.
const DIETRO := 3.0
const GLI_TAGLIA := 2.0
## Da quanti metri si sente sparare, e ci si va: chi corre da più lontano degli altri. Erano 40 e 26, finché ci andavano tutti quelli che sentivano; da quando ce ne vanno al massimo
## due (`Avversario.ci_sono_gia`, tappa 28) si sente da più lontano, se no fra uno scontro e l'altro si girava a vuoto.
const ORECCHIO := {CORRE: 54.0, SEGUE: 40.0, APPOSTA: 40.0}
const TIENE := Vector2(10.0, 20.0)
## Si va più volentieri dove, fra `UN_TIRO` metri, c'è uno scontro che ha sentito, fino a `SENTE` metri: chi si apposta serve lì, non dove non passa nessuno.
const DOVE_SI_SPARA := 30.0
const UN_TIRO := Vector2(9.0, 28.0)
const SENTE := 50.0
## Da una posta all'altra non si attraversa la mappa.
const POSTA_LONTANA := 60.0
## A tanti metri un posto è raggiunto; e dopo tanti secondi si cambia comunque.
const ARRIVATO := 4.0
const PAZIENZA := 35.0
## Chi è sotto tiro è aiutato da chi sta entro tanti metri, due al massimo per ognuno che gli spara; e da lontano solo se lì non sono già in due (`Avversario.ci_sono_gia`).
const AIUTO := 36.0
const AIUTANO := 2
## Sotto a tanta vita, preso un colpo, ci si va a riparare quante volte su cento, e fin dove.
const POCA_VITA := 2.0
const SI_RIPARA := 0.75
const RIPARO_FINO_A := 30.0

## **Quanto sbagliano la mira fra loro** (`Avversario.mano`; con chi gioca vale sempre lo scarto dello SCONTRO). `mano`: tutti, quante volte tanto che nello SCONTRO:
## qui si combatte in gruppo, e con la mira di là si usciva ogni ventisette secondi. `da_soli` e `con_te`: quella dei blu, per quanto fa chi gioca. Se non fa niente i suoi
## cinque compagni mirano meglio e reggono da soli i sei di là; più ne elimina lui, meno ne fanno loro: così serve, e non vince da solo. `recupera`: per ogni eliminato
## di differenza chi è indietro mira un po' meglio e chi è avanti un po' peggio, e la partita resta aperta. Misurato col pilota (`tappa26/squadre/NOTE.md`).
## Da quando si vede chi sbuca (`Avversario._guarda_se_lo_vede`, 2/01/2027) si tirano più della metà dei dardi in più: `mano` era 1,6, `su_di_te` 0,4 e il tetto di `MANO` 2,8. Con quelli la
## partita finiva in sei minuti invece di otto e mezzo, e chi gioca durava la metà (`tappa29/COM.md`).
##
## **Chi spara a chi gioca** (la critica, 30/12/2026: «da piena a un colpo dalla fine in 0,8 secondi»). `raffica`: quanti dardi di fila, al massimo: il quarto è di un'altra.
## `respiro`: quanti secondi, almeno, fra l'ultimo dardo di una raffica che gli arriva e il primo della seguente, **chiunque la tiri**: in due non ci si somma, chi
## arriva secondo aspetta il suo turno. `su_di_te`: quante volte tanto che nello SCONTRO sbagliano la mira: un po' meno, perché di dardi ne arrivano meno. `occupato`: se
## c'è già uno che gli tira, chi gioca conta come se fosse tanti metri più in là: il secondo se la prende con un altro, se ne vede uno, invece di stare ad aspettare.
static var taratura := {"mano": 3.0, "da_soli": 0.9, "con_te": 2.1, "recupera": 0.05, "raffica": 3.0, "respiro": 1.1, "su_di_te": 0.8, "occupato": 10.0}
const MANO := Vector2(0.45, 4.5)
## La parte degli eliminati blu che fa chi gioca quando la partita la porta lui.
const TANTO := 0.6

# ------------------------------------------------------------------ dove si rientra

## Un posto dall'altra parte del campo vale tanti metri in meno, e uno che un avversario vede cento: si rientra dai propri finché lì ce n'è uno che nessuno vede e con
## ventisei metri attorno; se no ci si sposta.
const DALLA_TUA := 16.0
const IN_VISTA := 100.0
## Oltre, un posto vale l'altro.
const LONTANO := 42.0
## Per tanti secondi, dopo che uno ci è rientrato, un posto è occupato.
const OCCUPATO := 5.0
## Per chi gioca, che conta i secondi a piedi: quanti ne vale stare dalla parte dei suoi.
const DALLA_TUA_A_PIEDI := 5.0

# ------------------------------------------------------------------ che cosa si dice

## Fra «siete in testa» e il prossimo, almeno tanto.
const FRA_DUE_SORPASSI := 12.0
## Si dice quando a una squadra ne mancano tanti; e da lì in poi, o negli ultimi trenta secondi, si dice ogni eliminato.
const QUASI := 5
const ALLA_FINE := 30.0
## Chi hai colpito da meno di tanto e lo elimina un compagno: l'avete fatto in due.
const IN_DUE := 6.0

## Durante il 3-2-1, in ogni partita: chi sei e che cosa fai. I consigli vengono dopo.
const REGOLA: Array[String] = ["Sei dei ", "BLU", ": elimina gli ", "ARANCIO", ", avete %d minuti" % int(DURATA / 60.0)]

var punti: Array[int] = [0, 0]

var _arena: Arena
var _righe: Array[Dictionary]
## Il giro di ognuno: `chi`, il suo `modo`, la sua `squadra`, il `posto` e il punto a cui va (`meta`; mentre segue qualcuno non ne ha), da dove passa (`via`), da quando (`da`), quando è stato
## in ogni posto (`stato`), verso dove guarda dalla posta (`guarda`), e se ha appena combattuto.
var _giri: Array[Dictionary] = []
var _turno := 0
var _fra := 0.0
var _orologio := 0.0
var _confine := 0.0
var _occupati := {}
## I punti dove si va, e le poste, posto per posto. Sono fermi: si cercano una volta sola.
var _punti := {}
var _poste: Array[Dictionary] = []
var _griglia := {}
## Quanti colpi a segno, posto per posto, coi vecchi che pesano sempre meno: `[quanti, quando]`.
var _folla := {}
## Dove si combatte: `[dove, quando]`, i colpi degli ultimi secondi.
var _mischie: Array[Array] = []
var _tuo_posto := Vector3.INF
var _fermo_da := 0.0
var _colpiti_da_te := {}
var _in_testa := -1
var _detto_in_testa := -100.0
var _detto_quasi := [false, false]


static func nome(quale: int) -> String:
	return Esito.nome(NOMI[quale])


static func altra(quale: int) -> int:
	return 1 - quale


func _init(arena: Arena, righe: Array[Dictionary], confine: float) -> void:
	_arena = arena
	_righe = righe
	_confine = confine


## Chi è appena entrato in campo impara chi sono i suoi. Si richiama a ognuno che arriva: entrano uno per fotogramma.
func schiera() -> void:
	for quale in 2:
		var corpi: Array[Node3D] = []
		var fisici: Array[RID] = []
		for riga in _righe:
			if int(riga["squadra"]) == quale and riga["corpo"] != null:
				corpi.append(riga["corpo"])
				fisici.append((riga["corpo"] as CollisionObject3D).get_rid())
		for corpo in corpi:
			corpo.set("amici", fisici)
			if corpo is Avversario:
				(corpo as Avversario).compagni = corpi
	_giri.clear()
	for riga in _righe:
		if riga["corpo"] is Avversario:
			var bot: Avversario = riga["corpo"]
			var modo: int = MODI.get(String(riga["nome"]), CORRE)
			bot.da_vicino = modo == CORRE
			bot.orecchio = ORECCHIO[modo]
			_giri.append({"chi": bot, "nome": String(riga["nome"]), "modo": modo, "squadra": bot.squadra, "posto": "", "meta": Vector3.INF, "via": Vector3.INF, "guarda": Vector3.FORWARD,
					"da": 0.0, "stato": {}, "combatteva": false})


# ------------------------------------------------------------------ il comando

## Uno alla volta: se è arrivato, o se ha finito uno scontro, dove va adesso.
func pensa(delta: float) -> void:
	_orologio += delta
	var tu := _arena.giocatore()
	if _tuo_posto == Vector3.INF or tu.global_position.distance_to(_tuo_posto) > 3.0:
		_tuo_posto = tu.global_position
		_fermo_da = 0.0
	else:
		_fermo_da += delta
	while not _mischie.is_empty() and _orologio - float(_mischie[0][1]) > 8.0:
		_mischie.pop_front()
	_fra -= delta
	if _fra > 0.0 or _giri.is_empty():
		return
	_fra = OGNI / _giri.size()
	_turno = (_turno + 1) % _giri.size()
	_manda(_giri[_turno])


func _manda(giro: Dictionary) -> void:
	var bot: Avversario = giro["chi"]
	bot.mano = mano_di(bot.squadra)
	if bot.combatte():
		giro["combatteva"] = true
		return
	# Al riparo, sulla sua posta, o andando a vedere chi ha sentito: il giro aspetta.
	if bot.al_riparo() or bot.appostato() or bot.ha_notizia():
		return
	var qui := bot.global_position
	if int(giro["modo"]) == SEGUE:
		var capo := _chi_segue(giro)
		# Se il suo è finito dove ce ne sono già, e lui non è ancora lì, per adesso va per conto suo.
		if capo != null and capo.global_position.distance_to(qui) > Avversario.LI_ACCANTO and bot.ci_sono_gia(capo.global_position):
			capo = null
		if capo != null:
			giro["meta"] = Vector3.INF
			giro["posto"] = ""
			bot.vai_in(_accanto_a(capo, qui))
			return
	elif int(giro["modo"]) == APPOSTA:
		if giro["meta"] != Vector3.INF and not giro["combatteva"] and qui.distance_to(giro["meta"]) < SULLA_POSTA:
			bot.apposta(giro["meta"], giro["guarda"], randf_range(TIENE.x, TIENE.y))
			giro["combatteva"] = true      # finita la posta si cambia
			return
	if giro["via"] != Vector3.INF and qui.distance_to(giro["via"]) < ARRIVATO:
		giro["via"] = Vector3.INF
	if giro["meta"] == Vector3.INF or giro["combatteva"] or (qui.distance_to(giro["meta"]) < ARRIVATO and int(giro["modo"]) != APPOSTA) or _orologio - float(giro["da"]) > PAZIENZA:
		if int(giro["modo"]) != APPOSTA or not _un_altra_posta(giro):
			_un_altro_giro(giro)
	bot.vai_in(giro["via"] if giro["via"] != Vector3.INF else giro["meta"])


## A quanti metri dalla posta ci si è: di lì in poi la tiene lui (`Avversario.apposta`).
const SULLA_POSTA := 2.5


## Il compagno con cui sta chi segue, o nessuno: fuori, perso di vista da un pezzo, o chi gioca fermo da un po'.
func _chi_segue(giro: Dictionary) -> Node3D:
	var suo: String = CON_CHI.get(giro["nome"], "")
	for riga in _righe:
		if String(riga["nome"]) != suo or riga["corpo"] == null or not _arena._in_gioco(riga):
			continue
		var corpo: Node3D = riga["corpo"]
		if corpo == _arena.giocatore() and (_arena.fuori() or _fermo_da >= FERMO):
			return null
		return corpo if corpo.global_position.distance_to((giro["chi"] as Node3D).global_position) < LO_PERDE else null
	return null


## Un passo dietro a lui, dalla parte da cui si arriva; se è lontano gli si taglia la strada.
func _accanto_a(capo: Node3D, qui: Vector3) -> Vector3:
	var corre: Vector3 = (capo.get("velocity") as Vector3) * Vector3(1, 0, 1)
	var dove := capo.global_position
	var lontano := qui.distance_to(dove)
	if lontano > 12.0:
		dove += corre * GLI_TAGLIA
	else:
		dove += (qui - dove).normalized() * DIETRO + corre * 0.4
	var punto := NavigationServer3D.map_get_closest_point(_arena.get_world_3d().navigation_map, dove)
	return punto if absf(punto.y - capo.global_position.y) < 1.8 else capo.global_position


## Un'altra posta: non troppo lontana, non dove è appena stato, non dove sta o va un compagno; e più volentieri in un posto dove non va da un pezzo.
func _un_altra_posta(giro: Dictionary) -> bool:
	if _poste.is_empty():
		for p: Array in Mappe.dati(_arena.mappa)["squadre"].get("poste", []):
			var dove := Vector3(p[0], p[1], p[2])
			_poste.append({"dove": dove, "guarda": Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(p[3])), "posto": Posti.posto_di(_arena.pianta(), dove)})
	var qui := (giro["chi"] as Node3D).global_position
	var stato: Dictionary = giro["stato"]
	stato[giro["posto"]] = _orologio
	var meglio := -INF
	var scelta := {}
	for posta in _poste:
		var lontano := _lontani(posta["dove"], qui)
		if lontano < 8.0 or posta["dove"] == giro["meta"] or _gia_presa(giro, posta["dove"]):
			continue
		var voto := minf(_orologio - float(stato.get(posta["posto"], -MEMORIA_DEI_POSTI)), MEMORIA_DEI_POSTI) + randf() * A_CASO + float(PESI.get(posta["posto"], 0.0)) \
				- maxf(lontano - POSTA_LONTANA * 0.5, 0.0) * 2.0 + (DI_LA if parte_di(posta["dove"]) != int(giro["squadra"]) else 0.0) - _affollato(posta["posto"])
		if _si_spara_davanti_a(posta["dove"], qui):
			voto += DOVE_SI_SPARA
		if voto > meglio:
			meglio = voto
			scelta = posta
	if scelta.is_empty():
		return false
	giro["posto"] = scelta["posto"]
	giro["meta"] = scelta["dove"]
	giro["guarda"] = scelta["guarda"]
	giro["via"] = Vector3.INF
	giro["da"] = _orologio
	giro["combatteva"] = false
	return true


## Da quella posta si tiene d'occhio uno scontro che ha sentito: né troppo sotto, né troppo lontano.
func _si_spara_davanti_a(posta: Vector3, qui: Vector3) -> bool:
	for mischia in _mischie:
		var lontano := _lontani(mischia[0], posta)
		if lontano > UN_TIRO.x and lontano < UN_TIRO.y and (mischia[0] as Vector3).distance_to(qui) < SENTE:
			return true
	return false


## Lì, o lì accanto, sta o va già uno dei suoi.
func _gia_presa(giro: Dictionary, dove: Vector3) -> bool:
	for altro in _giri:
		if not is_same(altro, giro) and altro["squadra"] == giro["squadra"] and altro["meta"] != Vector3.INF and (altro["meta"] as Vector3).distance_to(dove) < 12.0:
			return true
	return false


## Un posto lontano, dove non è stato da poco e dove non stanno già andando in due dei suoi, e da dove passare.
func _un_altro_giro(giro: Dictionary) -> void:
	var qui := (giro["chi"] as Node3D).global_position
	var stato: Dictionary = giro["stato"]
	var adesso := Posti.posto_di(_arena.pianta(), qui)
	var veniva: String = giro["posto"]
	stato[adesso] = _orologio
	# Anche quello a cui andava: se non ci è arrivato c'era da combattere prima, o la strada non andava.
	stato[veniva] = _orologio
	var ci_vanno := {}
	for altro in _giri:
		if not is_same(altro, giro) and int(altro["squadra"]) == int(giro["squadra"]):
			ci_vanno[altro["posto"]] = int(ci_vanno.get(altro["posto"], 0)) + 1
	var meglio := -INF
	for posto: String in _i_punti():
		if posto == adesso or posto == veniva:
			continue
		var dove: Vector3 = (_punti[posto] as Array).pick_random()
		var voto := minf(_orologio - float(stato.get(posto, -MEMORIA_DEI_POSTI)), MEMORIA_DEI_POSTI) + randf() * A_CASO + float(PESI.get(posto, 0.0)) - _affollato(posto)
		if _lontani(dove, qui) < VICINO:
			voto -= MEMORIA_DEI_POSTI
		if parte_di(dove) != int(giro["squadra"]):
			voto += DI_LA
		if int(ci_vanno.get(posto, 0)) >= 2:
			voto -= GIA_IN_DUE
		if voto > meglio:
			meglio = voto
			giro["posto"] = posto
			giro["meta"] = dove
	giro["via"] = _da_dove_passa(qui, giro["meta"])
	giro["da"] = _orologio
	giro["combatteva"] = false


## Da dove si passa per arrivarci: un posto di lato, o nessuno se conviene andare diritti.
func _da_dove_passa(da: Vector3, a: Vector3) -> Vector3:
	var dritto := _lontani(da, a)
	var via := Vector3.INF
	if dritto < DRITTI:
		return via
	var meno := randf() * A_CASO_LA_STRADA + _in_mezzo(da, a)
	for k in QUANTE_STRADE:
		var dove: Vector3 = _arena._rinascite.pick_random()["dove"]
		var primo := _lontani(da, dove)
		var poi := _lontani(dove, a)
		if primo < VICINO * 0.5 or poi < VICINO * 0.5 or primo + poi > dritto * ALLUNGA:
			continue
		var voto := randf() * A_CASO_LA_STRADA + (primo + poi - dritto) * 0.5 + _in_mezzo(da, dove) + _in_mezzo(dove, a)
		if voto < meno:
			meno = voto
			via = dove
	return via


## Quanto di quel pezzo di strada, a volo d'uccello, passa da dove si è già combattuto tanto.
func _in_mezzo(da: Vector3, a: Vector3) -> float:
	var quanto := 0.0
	for k in 5:
		var posto := _posto_in(da.lerp(a, (k + 0.5) / 5.0))
		quanto += (float(IN_MEZZO.get(posto, 0.0)) + _affollato(posto)) / 5.0
	return quanto


func _affollato(posto: String) -> float:
	if not _folla.has(posto):
		return 0.0
	return minf(float(_folla[posto][0]) * pow(0.5, (_orologio - float(_folla[posto][1])) / SI_SCORDA) * AFFOLLA, AFFOLLA_FINO_A)


func _si_combatte_a(posto: String) -> void:
	_folla[posto] = [_affollato(posto) / AFFOLLA + 1.0, _orologio]


## In che posto si è a terra, da una griglia di quattro metri fatta una volta: si chiede centinaia di volte a ogni viaggio.
func _posto_in(dove: Vector3) -> String:
	var casa := Vector2i(floori(dove.x / 4.0), floori(dove.z / 4.0))
	if not _griglia.has(casa):
		_griglia[casa] = Posti.posto_di(_arena.pianta(), Vector3(casa.x * 4.0 + 2.0, 0.0, casa.y * 4.0 + 2.0))
	return _griglia[casa]


## I posti di rientro, a mucchi: sono sparsi su tutta la mappa e la rete di cammino ci arriva.
func _i_punti() -> Dictionary:
	if _punti.is_empty():
		for r: Dictionary in _arena._rinascite:
			var posto := Posti.posto_di(_arena.pianta(), r["dove"])
			if not _punti.has(posto):
				_punti[posto] = []
			_punti[posto].append(r["dove"])
	return _punti


## Uno appena rientrato riceve il suo giro adesso, non al suo turno, o resterebbe lì fermo ad aspettarlo.
func rientrato(chi: Node3D) -> void:
	for giro in _giri:
		if giro["chi"] == chi:
			giro["meta"] = Vector3.INF
			giro["combatteva"] = false
			_manda(giro)


## Quante volte tanto sbagliano quelli di una squadra (`Avversario.mano`).
func mano_di(quale: int) -> float:
	var sua := 1.0
	if quale == BLU:
		var tua := float(_righe[0]["eliminazioni"]) / float(punti[BLU] + 4)
		# Piano all'inizio: chi ne fa uno su cinque, come un compagno bravo, toglie poco ai suoi.
		sua = lerpf(taratura["da_soli"], taratura["con_te"], pow(clampf(tua / TANTO, 0.0, 1.0), 2.4))
	return clampf(taratura["mano"] * sua * exp(taratura["recupera"] * (punti[quale] - punti[altra(quale)])), MANO.x, MANO.y)


## Chi attaccare, per uno che si guarda intorno: il più vicino che si vede, uno della squadra di là; e se non vede nessuno chi sta sparando a un compagno.
func chi_attaccare(bot: Avversario) -> Node3D:
	var ti_puntano := 0
	var puntati := {}
	for altro in _arena.avversari():
		if altro != bot and altro.squadra == bot.squadra and altro.bersaglio != null:
			puntati[altro.bersaglio] = int(puntati.get(altro.bersaglio, 0)) + 1
	ti_puntano = int(puntati.get(_arena.giocatore(), 0))
	var altri: Array = []
	for riga in _righe:
		var corpo: Node3D = riga["corpo"]
		if corpo == null or int(riga["squadra"]) == bot.squadra or not is_instance_valid(corpo) or not _arena._in_gioco(riga):
			continue
		if _arena._potenziamenti.ha(corpo, "fantasma") or (_arena.in_quiete() and corpo == _arena.giocatore()):
			continue
		if corpo == _arena.giocatore() and ti_puntano >= int(Avversario.TARATURE[bot.livello()]["addosso_a_te"]):
			continue
		# Non tutti sullo stesso: chi è già preso di mira conta un po' più lontano.
		var ognuno := float(taratura["occupato"]) if corpo == _arena.giocatore() else 3.0
		altri.append([bot.global_position.distance_to(corpo.global_position) + ognuno * int(puntati.get(corpo, 0)), corpo])
	if altri.is_empty():
		return null
	altri.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var attuale := bot.bersaglio
	for i in mini(Arena.CANDIDATI_VISTA, altri.size()):
		var corpo: Node3D = altri[i][1]
		if not _arena._si_vedono(bot, corpo):
			continue
		# Chi ce l'ha già davanti se lo tiene, se non è molto più lontano.
		if attuale != null and attuale != corpo and is_instance_valid(attuale):
			for voce: Array in altri:
				if voce[1] == attuale and float(voce[0]) <= float(altri[i][0]) * Arena.AFFEZIONE and _arena._si_vedono(bot, attuale):
					return attuale
		return corpo
	var aiuto := bot.aiuta()
	if aiuto != null and altri.any(func(v: Array) -> bool: return v[1] == aiuto):
		return aiuto
	return altri[0][1]


# ------------------------------------------------------------------ quando qualcuno è preso

## Un colpo a segno. Chi è vicino va ad aiutare chi l'ha preso, e chi ha poca vita si ripara. `esce`: era l'ultimo.
func colpo(autore: int, vittima: int, esce: bool) -> void:
	if vittima < 0:
		return
	var corpo: Node3D = _righe[vittima]["corpo"]
	_mischie.append([corpo.global_position, _orologio])
	_si_combatte_a(Posti.posto_di(_arena.pianta(), corpo.global_position))
	if _mischie.size() > 24:
		_mischie.pop_front()
	if autore == 0:
		_colpiti_da_te[vittima] = _orologio
	if autore < 0:
		return
	var chi_spara: Node3D = _righe[autore]["corpo"]
	if esce:
		punti[int(_righe[autore]["squadra"])] += 1
		_righe[vittima]["uscite"] = int(_righe[vittima]["uscite"]) + 1
		_racconta(autore, vittima)
		_colpiti_da_te.erase(vittima)
		return
	_chiama_aiuto(corpo, chi_spara, int(_righe[vittima]["squadra"]))
	if corpo is Avversario and float(_righe[vittima]["vita"]) <= POCA_VITA and not (corpo as Avversario).al_riparo() and randf() < SI_RIPARA:
		_ripara(corpo as Avversario, chi_spara.global_position)


func _chiama_aiuto(di: Node3D, da_chi: Node3D, quale: int) -> void:
	var vicini: Array = []
	var gia := 0
	for bot in _arena.avversari():
		if bot == di or bot.squadra != quale:
			continue
		if bot.bersaglio == da_chi and (bot.combatte() or bot.aiuta() == da_chi):
			gia += 1
		elif not bot.combatte() and not bot.al_riparo() and not bot.appostato() and bot.aiuta() == null:
			var lontano := bot.global_position.distance_to(di.global_position)
			if lontano < AIUTO and absf(bot.global_position.y - di.global_position.y) < 3.5:
				vicini.append([lontano, bot])
	vicini.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for voce: Array in vicini.slice(0, maxi(AIUTANO - gia, 0)):
		# Chi è già lì dà una mano; da più lontano si va solo se lì in due non ci sono.
		if float(voce[0]) > Avversario.LI_ACCANTO and (voce[1] as Avversario).ci_sono_gia(di.global_position):
			return
		(voce[1] as Avversario).accorri(da_chi)


## Il posto più vicino da cui chi spara non lo vede: fra quelli della mappa e otto attorno a lui, meglio se dalla parte opposta.
func _ripara(bot: Avversario, da: Vector3) -> void:
	var qui := bot.global_position
	var via := (qui - da) * Vector3(1, 0, 1)
	via = via.normalized() if via.length() > 0.1 else Vector3.FORWARD
	var rete := _arena.get_world_3d().navigation_map
	var posti: Array = []
	for k in 8:
		var voluto := qui + via.rotated(Vector3.UP, TAU * k / 8.0) * 9.0
		var punto := NavigationServer3D.map_get_closest_point(rete, voluto)
		if punto.distance_to(voluto) < 2.5:
			posti.append(punto)
	for r: Dictionary in _arena._rinascite:
		posti.append(r["dove"])
	var voti: Array = []
	for dove: Vector3 in posti:
		var verso := dove - qui
		var lontano := verso.length()
		if lontano > 4.0 and lontano < RIPARO_FINO_A:
			voti.append([lontano - 7.0 * (verso / lontano).dot(via), dove])
	voti.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var spazio := _arena.get_world_3d().direct_space_state
	for voce: Array in voti.slice(0, 12):
		var domanda := PhysicsRayQueryParameters3D.create(da + Vector3(0, 1.5, 0), (voce[1] as Vector3) + Vector3(0, 1.0, 0), Strati.SOLIDO)
		if not spazio.intersect_ray(domanda).is_empty():
			bot.riparati(voce[1], da)
			return


# ------------------------------------------------------------------ il rientro

## Di che parte è un posto: a ponente i blu, a levante gli arancio.
func parte_di(dove: Vector3) -> int:
	return BLU if dove.x < _confine else ARANCIO


## I corpi di quelli contro cui gioca `chi`, in campo.
func contro(quale: int) -> Array[Node3D]:
	var fuori: Array[Node3D] = []
	for riga in _righe:
		if int(riga["squadra"]) != quale and riga["corpo"] != null and _arena._in_gioco(riga):
			fuori.append(riga["corpo"])
	return fuori


## Se lì è appena rientrato qualcuno, o c'è qualcuno.
func occupato(posto: int, dove: Vector3, chi: Node3D) -> bool:
	if _orologio < float(_occupati.get(posto, -1.0)):
		return true
	for riga in _righe:
		var corpo: Node3D = riga["corpo"]
		if corpo != null and corpo != chi and _arena._in_gioco(riga) and corpo.global_position.distance_to(dove) < 2.5:
			return true
	return false


func occupa(posto: int) -> void:
	_occupati[posto] = _orologio + OCCUPATO


## Dove rientra uno che non è chi gioca: dalla parte dei suoi, lontano dagli avversari e dove nessuno lo vede. Se quella parte è invasa, altrove.
func dove_rientra(chi: Node3D, quale: int, posti: Array[Dictionary]) -> Dictionary:
	var nemici := contro(quale)
	var voti: Array = []
	for i in posti.size():
		var dove: Vector3 = posti[i]["dove"]
		if occupato(i, dove, chi) or dove.distance_to(chi.global_position) < Arena.SCARTO_MINIMO * 0.5:
			continue
		var vicino := LONTANO
		for nemico in nemici:
			vicino = minf(vicino, dove.distance_to(nemico.global_position))
		voti.append([vicino - (0.0 if parte_di(dove) == quale else DALLA_TUA) + randf() * 6.0, i])
	voti.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var migliore := 0
	var meglio := -INF
	for voce: Array in voti:
		if float(voce[0]) <= meglio:
			break
		var visti := 0
		for nemico in nemici:
			visti += int(_arena._in_vista(posti[voce[1]]["dove"], nemico))
		var voto := float(voce[0]) - IN_VISTA * visti
		if voto > meglio:
			meglio = voto
			migliore = voce[1]
	occupa(migliore)
	return posti[migliore]


# ------------------------------------------------------------------ il punteggio

## Chi è arrivato al traguardo, o meno uno.
func arrivata() -> int:
	for quale in 2:
		if punti[quale] >= Modalita.TRAGUARDO:
			return quale
	return -1


## Chi vince adesso, o meno uno se sono pari.
func davanti() -> int:
	return -1 if punti[BLU] == punti[ARANCIO] else BLU if punti[BLU] > punti[ARANCIO] else ARANCIO


# ------------------------------------------------------------------ dove si combatte

## **Dove si va, per chi gioca** (30/12/2026; il critico: 65 secondi di corsa dietro ai compagni senza vedere un arancio): il posto dove si combatte più vicino a lui, mai un
## avversario preciso. Sono i colpi degli ultimi otto secondi e chi sta sparando adesso, a mucchi di `UN_POSTO` metri; un colpo solo conta se non c'è di meglio. Cambia al massimo
## ogni `CAMBIA_POSTO` secondi, e solo per uno più vicino di un bel po': il segno non saltella.
##
## **Se non combatte nessuno, dove ci si incontrerà** (1/01/2027). Prima era la meta del compagno più vicino, che arrivato cambia strada: il segno andava avanti e indietro fra due posti
## vuoti, e chi lo seguiva girava anche un minuto e mezzo. Adesso è uno dei posti di rientro, che sono sempre quelli: il più vicino dove sta andando un arancio che ci
## arriverà insieme a lui, meglio se ci va anche uno dei suoi (`_dove_ci_si_incontra`). Si tiene finché non è smentito: ci si è arrivati, o lì non ci va e non c'è più nessun arancio. Uno scontro lontano vale meno di un incontro vicino.
const CAMBIA_POSTO := 3.0
const UN_POSTO := 14.0
const PIU_VICINO := 0.7
## Più vicino di così ci si è già.
const CI_SEI := 9.0
## Quanti metri in più vale un posto dove ci si incontrerà soltanto, e in meno se ci va anche uno dei suoi; e in più, anche se ci si combatte, per ognuno
## oltre a tre, di tutte e due le squadre: la calca no.
const NON_ANCORA := 20.0
const CON_UNO_DEI_TUOI := 10.0
const IN_TANTI := 15.0
## Chi ci sta andando conta se ci arriva insieme a chi gioca: di tanti metri più lontano o più vicino, al massimo. Se no uno dei due arriva e non c'è nessuno. Chi ci si apposta aspetta.
const INSIEME_A_TE := Vector2(-25.0, 15.0)
var _punto := Vector3.INF
var _punto_da := -100.0


func dove_si_combatte() -> Vector3:
	var passato := _orologio - _punto_da
	if passato < (CAMBIA_POSTO if _punto != Vector3.INF else 0.5):
		return _punto
	if passato > CAMBIA_POSTO * 2.0:
		_punto = Vector3.INF      # nessuno lo guardava più: si sceglie da capo
	var tu := _arena.giocatore().global_position
	var colpi: Array[Vector3] = []
	for m in _mischie:
		colpi.append(m[0])
	for bot in _arena.avversari():
		if bot.combatte() and bot.bersaglio != _arena.giocatore():
			colpi.append(bot.global_position)
	var nuovo := _il_mucchio(tu, colpi, 2)
	if nuovo == Vector3.INF:
		nuovo = _il_mucchio(tu, colpi, 1)
	var tutti := _chi_va_dove()
	var quanto := _lontani(nuovo, tu) + _di_troppo(nuovo, tutti) if nuovo != Vector3.INF else INF
	var incontro := _dove_ci_si_incontra(tu, tutti)
	if incontro[1] < quanto:
		nuovo = incontro[0]
		quanto = incontro[1]
	_punto_da = _orologio
	if _punto != Vector3.INF and _lontani(_punto, tu) > CI_SEI:
		var ancora := 0.0 if colpi.any(func(c: Vector3) -> bool: return _lontani(c, _punto) < UN_POSTO) else NON_ANCORA if _ci_vanno(ARANCIO, _punto, tutti) > 0 else INF
		if quanto > (_lontani(_punto, tu) + ancora) * PIU_VICINO:
			return _punto
	_punto = nuovo
	return _punto


## Dei posti di rientro, il più vicino dove si incontrerà un arancio, e quanto costa. Se non se ne incontra nessuno, il più vicino dove ce n'è uno.
func _dove_ci_si_incontra(tu: Vector3, tutti: Array[Array]) -> Array:
	var meglio := [Vector3.INF, INF]
	for insieme: bool in [true, false]:
		for r: Dictionary in _arena._rinascite:
			var lontano := _lontani(r["dove"], tu)
			var loro := _ci_vanno(ARANCIO, r["dove"], tutti, tu if insieme else Vector3.INF) if lontano > CI_SEI else 0
			if loro > 0:
				var quanto := lontano + NON_ANCORA - (CON_UNO_DEI_TUOI if _ci_vanno(BLU, r["dove"], tutti) > 0 else 0.0) + _di_troppo(r["dove"], tutti)
				if quanto < meglio[1]:
					meglio = [r["dove"], quanto]
		if meglio[1] < INF:
			break
	return meglio


## Quanti metri in più costa un posto dove sono già in tanti: chi gioca farebbe calca.
static func _di_troppo(la: Vector3, tutti: Array[Array]) -> float:
	return IN_TANTI * maxi(_ci_vanno(BLU, la, tutti) + _ci_vanno(ARANCIO, la, tutti) - 3, 0)


## Chi è in campo, chi gioca escluso: `[squadra, dove sta, dove va, se quando arriva ci resta]`. Chi ha appena combattuto cambierà strada, e chi segue un compagno una meta non ce l'ha:
## di loro conta dove stanno.
func _chi_va_dove() -> Array[Array]:
	var fuori: Array[Array] = []
	for giro in _giri:
		var chi: Node3D = giro["chi"]
		if chi == null or _arena._in_gioco(_arena._righe_di(chi)):
			fuori.append([int(giro["squadra"]), chi.global_position if chi != null else giro["meta"], Vector3.INF if giro.get("combatteva", false) else giro["meta"],
					int(giro.get("modo", APPOSTA)) == APPOSTA])
	return fuori


## Quanti di una squadra ci vanno o ci sono. Con `tu`, solo quelli che ci arrivano quando ci arriva lui.
static func _ci_vanno(quale: int, la: Vector3, tutti: Array[Array], tu := Vector3.INF) -> int:
	var quanti := 0
	for voce in tutti:
		if voce[0] != quale:
			continue
		var suo := _lontani(voce[1], la)
		if tu == Vector3.INF or voce[2] == Vector3.INF:
			quanti += int(suo < UN_POSTO or (voce[2] != Vector3.INF and _lontani(voce[2], la) < UN_POSTO))
		elif _lontani(voce[2], la) < UN_POSTO:
			var prima := suo - _lontani(tu, la)
			quanti += int(prima < INSIEME_A_TE.y and (voce[3] or prima > INSIEME_A_TE.x))
	return quanti


## Il mucchio più vicino con almeno `almeno` colpi: non il suo mezzo, che può stare dentro a un muro, ma il colpo che ci sta più vicino.
func _il_mucchio(tu: Vector3, colpi: Array[Vector3], almeno: int) -> Vector3:
	var meno := INF
	var dove := Vector3.INF
	for c in colpi:
		var suoi := colpi.filter(func(q: Vector3) -> bool: return _lontani(q, c) < UN_POSTO)
		if suoi.size() < almeno:
			continue
		var mezzo := Vector3.ZERO
		for q: Vector3 in suoi:
			mezzo += q / suoi.size()
		var quanto := _lontani(mezzo, tu)
		if quanto > CI_SEI and quanto < meno:
			meno = quanto
			dove = suoi.reduce(func(a: Vector3, b: Vector3) -> Vector3: return a if a.distance_to(mezzo) <= b.distance_to(mezzo) else b)
	return dove


## Un piano sopra o sotto è più strada di quanta sembra.
static func _lontani(a: Vector3, b: Vector3) -> float:
	return Vector3(a.x - b.x, (a.y - b.y) * 3.0, a.z - b.z).length()


## Le notizie, poche: chi ha eliminato chi quando c'entra chi gioca, o quando sta per finire. Chi elimina lui lo dice già la scritta sopra all'eliminato, e chi elimina
## lui la schermata «FUORI!».
func _racconta(autore: int, vittima: int) -> void:
	var comandi := _arena.comandi()
	var chi := Esito.nome(String(_righe[autore]["nome"]))
	var di := Esito.nome(String(_righe[vittima]["nome"]))
	var quale := int(_righe[autore]["squadra"])
	var sta_per_finire := maxi(punti[0], punti[1]) > Modalita.TRAGUARDO - QUASI or _arena.tempo_rimasto() <= ALLA_FINE
	if autore == 0 or vittima == 0:
		if autore == 0 and sta_per_finire:
			comandi.notizia("Hai eliminato %s" % di)
	elif quale == BLU and _orologio - float(_colpiti_da_te.get(vittima, -100.0)) < IN_DUE:
		comandi.notizia("Tu e %s avete eliminato %s" % [chi, di])
	elif sta_per_finire:
		comandi.notizia("%s elimina %s" % [chi, di])
	if arrivata() >= 0 or _arena.fuori() or vittima == 0:
		return
	# «Almeno», non «esattamente»: se il trentacinquesimo sei tu, o sei fuori in quel momento, lo dice il seguente coi numeri giusti.
	if punti[quale] >= Modalita.TRAGUARDO - QUASI and not _detto_quasi[quale]:
		_detto_quasi[quale] = true
		comandi.annuncia("%s: ANCORA %d" % [NOMI[quale], Modalita.TRAGUARDO - punti[quale]])
		return
	var primi := davanti()
	if primi >= 0 and primi != _in_testa:
		var gia := _in_testa
		_in_testa = primi
		# I primi eliminati della partita non sono un sorpasso.
		if gia >= 0 and _orologio - _detto_in_testa > FRA_DUE_SORPASSI:
			_detto_in_testa = _orologio
			comandi.annuncia("%s IN TESTA" % NOMI[primi])


## Le due colonne della fine: chi c'era, quanti ne ha eliminati e quante volte è uscito, dal migliore.
func colonne() -> Array:
	var fuori := []
	for quale in 2:
		var righe: Array[Dictionary] = []
		for i in _righe.size():
			var riga := _righe[i]
			if int(riga["squadra"]) == quale:
				righe.append({"nome": Esito.nome(String(riga["nome"])), "tu": i == 0, "eliminati": int(riga["eliminazioni"]), "uscite": int(riga["uscite"]), "ordine": i})
		righe.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			if a["eliminati"] != b["eliminati"]:
				return a["eliminati"] > b["eliminati"]
			return a["uscite"] < b["uscite"] if a["uscite"] != b["uscite"] else a["ordine"] < b["ordine"])
		fuori.append({"nome": NOMI[quale], "punti": punti[quale], "righe": righe})
	return fuori
