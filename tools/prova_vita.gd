extends SceneTree

## Collaudo della **vita** (tappa 26, 30/12/2026): nello SCONTRO cinque colpi per uscire, ogni dardo conta, e dopo cinque secondi senza colpi torna da
## sola in due; la barra, il bordo dello schermo, i punti, le raffiche degli avversari, il numero della sonda. In GARA e nella PALLA un colpo, come prima.
##
## Uso:  godot --headless --fixed-fps 60 --path . -s tools/prova_vita.gd [-- mappa=castellone dodici=1]

const ALTROVE := Vector3(0, -60, 0)

var _errori := 0
var _prove := 0
## Quante parti sono arrivate in fondo: uno script che inciampa salta il resto e prosegue lo stesso (22/12/2026).
var _finite := 0
var _parti := 7
var _arena: Arena
var _comandi: Comandi
var _tu: Giocatore


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	seed(26)
	await process_frame
	_le_raffiche_degli_avversari()
	Arena.mappa = Mappe.da_riga()
	_arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(_arena)
	while _arena.giocatore() == null or _arena.giocatore().comandi == null:
		await process_frame
	_tu = _arena.giocatore()
	_comandi = _tu.comandi
	await _al_via(Modalita.SCONTRO)
	await _la_vita_di_un_avversario()
	await _la_tua()
	await _dove_si_legge()
	await _i_punti()
	await _i_suoni()
	await _niente_nasce()
	_arena.chiudi_sfida()
	await process_frame
	_conta("chiusa la partita la barra se ne va, e in palestra un colpo dà di nuovo pace e 25 punti", _comandi.vita_mostrata() < 0.0
			and _tu.pace == Giocatore.IMMUNITA and _tu.vale == 25)
	for modo: int in [Modalita.GARA, Modalita.PALLA]:
		if (Mappe.dati(Arena.mappa)["modi"] as Array).has(modo):
			_parti += 1
			await _un_colpo_solo(modo)
	_conta("le prove sono arrivate in fondo", _finite == _parti, "%d parti su %d" % [_finite, _parti])
	print("\n%d prove, %d errori" % [_prove, _errori])
	quit(1 if _errori > 0 else 0)


# ------------------------------------------------------------------ gli avversari

## Senza arena: quanto passa fra un dardo e l'altro, contato su quattrocento dardi a livello.
func _le_raffiche_degli_avversari() -> void:
	var al_secondo: Array[float] = []
	var con_te: Array[float] = []
	var aspetta: Array[float] = []
	for livello in 3:
		var bot := Avversario.new()
		bot._livello = livello
		bot._vita = 1.0
		var t := 0.0
		var di_fila := 1
		var piu_lunga := 1
		var pause: Array[float] = []
		for i in 400:
			var fra := bot._fra_quanto()
			t += fra
			if fra > 0.4:
				pause.append(fra)
				piu_lunga = maxi(piu_lunga, di_fila)
				di_fila = 1
			else:
				di_fila += 1
		al_secondo.append(400.0 / t)
		var modi: Dictionary = Avversario.TARATURE[livello]
		con_te.append(float(modi["errore_duello"]) * float(modi["errore_con_te"]))
		aspetta.append(float(modi["riflessi_con_te"]))
		_conta("%s: raffiche corte, e pause mai uguali" % Avversario.TARATURE[livello]["nome"], piu_lunga <= 6 and piu_lunga >= 2
				and float(pause.max()) - float(pause.min()) > 0.3 and float(pause.min()) >= 0.5, "%d di fila, pause da %.2f a %.2f s, %.2f dardi al secondo" % [
				piu_lunga, pause.min(), pause.max(), al_secondo[-1]])
		bot._vita = -1.0
		_conta("  e fuori dallo SCONTRO un dardo alla volta, come prima", is_equal_approx(bot._fra_quanto(),
				Avversario.CADENZA * float(Avversario.TARATURE[livello]["ricarica"])) and is_equal_approx(bot._fra_quanto(), bot._fra_quanto()))
		bot.free()
	_conta("più il livello è duro, più sparano, meno sbagliano con te e prima si accorgono; nessuno come una mitragliatrice", al_secondo[0] < al_secondo[1]
			and al_secondo[1] < al_secondo[2] and con_te[0] > con_te[1] and con_te[1] > con_te[2] and aspetta[0] > aspetta[1] and aspetta[1] > aspetta[2]
			and al_secondo[2] < 3.5, "al secondo %s, gradi %s, secondi %s" % [al_secondo, con_te, aspetta])
	_finite += 1


func _la_vita_di_un_avversario() -> void:
	var tutti := _arena.avversari()
	var lui := tutti[0]
	var pieni := 0
	for b in tutti:
		pieni += int(_arena.vita_di(b) == 5.0 and b._vita == 1.0 and b._barra != null and b._barra.texture == Avversario.disegno_della_barra(1.0, false))
	_conta("al via tutti hanno cinque colpi, e la barra piena", _arena.vita_di(_tu) == 5.0 and _comandi.vita_mostrata() == 1.0 and pieni == tutti.size(),
			"%d avversari su %d" % [pieni, tutti.size()])
	# Una raffica: un dardo ogni due decimi, e contano tutti.
	var qui := lui.global_position
	var validi := 0
	for i in 4:
		validi += int(lui.incassa(0, _tu))
		await _passano(0.2)
	_conta("quattro dardi di una raffica contano tutti e quattro, e non lo spostano", validi == 4 and is_equal_approx(_arena.vita_di(lui), 1.0)
			and _in_piano(lui.global_position, qui) < 6.0 and is_equal_approx(lui._vita, 0.2), "%d validi, vita %.1f" % [validi, _arena.vita_di(lui)])
	var campo := _arena.pillole().in_campo().size()
	var quinto := lui.incassa(0, _tu)
	var sesto := lui.incassa(0, _tu)
	await _passano(0.1)
	_conta("il quinto lo fa uscire, e un dardo arrivato insieme non lo prende due volte", quinto and not sesto
			and int(_arena._righe_di(_tu)["eliminazioni"]) == 1 and _in_piano(lui.global_position, qui) > 8.0)
	_conta("  rientra con la vita piena e la sua protezione, e lascia la pillola", _arena.vita_di(lui) == 5.0 and lui._vita == 1.0
			and not lui.incassa(0, _tu) and _arena.pillole().in_campo().size() == campo + 1)

	# La vita che torna.
	var altro := tutti[1]
	for i in 4:
		altro.incassa(0, _tu)
		await _passano(0.2)
	await _passano(Arena.SENZA_COLPI - 0.5)
	_conta("prima di cinque secondi non torna", is_equal_approx(_arena.vita_di(altro), 1.0), "%.2f" % _arena.vita_di(altro))
	await _passano(1.0)
	var a_meta := _arena.vita_di(altro)
	_conta("dopo cinque secondi senza colpi torna, e la barra sale con lei", a_meta > 1.5 and a_meta < 4.0 and absf(altro._vita * 5.0 - a_meta) < 0.01
			and altro._barra.texture == Avversario.disegno_della_barra(a_meta / 5.0, false), "%.2f" % a_meta)
	altro.incassa(0, _tu)
	var dopo := _arena.vita_di(altro)
	await _passano(Arena.SENZA_COLPI - 0.5)
	_conta("un colpo la ferma, e i cinque secondi ricominciano", is_equal_approx(dopo, a_meta - 1.0) and is_equal_approx(_arena.vita_di(altro), dopo),
			"da %.2f a %.2f, poi %.2f" % [a_meta, dopo, _arena.vita_di(altro)])
	await _passano(0.6 + Arena.TORNA_IN)
	_conta("e in due secondi è piena, mai di più", _arena.vita_di(altro) == 5.0 and altro._vita == 1.0, "%.2f" % _arena.vita_di(altro))
	_finite += 1


func _la_tua() -> void:
	var lui := _arena.avversari()[0]
	_tu.set("_immunita", 0.0)
	var validi := 0
	for i in 2:
		validi += int(_tu.incassa(0, lui))
		await _passano(0.2)
	await _passano(0.4)
	_conta("anche a te contano tutti; con tre colpi ancora da reggere il bordo è spento", validi == 2 and is_equal_approx(_comandi.vita_mostrata(), 0.6)
			and _comandi.bordo_della_vita().x == 0.0, "%.2f, bordo %s" % [_comandi.vita_mostrata(), _comandi.bordo_della_vita()])
	_tu.incassa(0, lui)
	await _passano(0.4)
	var a_due := _comandi.bordo_della_vita().x
	_tu.incassa(0, lui)
	await _passano(0.4)
	var a_uno := _comandi.bordo_della_vita()
	_conta("a due il bordo si accende, all'ultimo è pieno e rosso", a_due > 0.4 and a_uno.x > a_due and a_uno.y == 0.0, "%.2f, poi %s" % [a_due, a_uno])
	await _passano(Arena.SENZA_COLPI + 0.3)
	var torna := _comandi.bordo_della_vita()
	_conta("quando la vita torna il bordo diventa d'oro e si ritira con lei", torna.y > 0.9 and torna.x < a_uno.x and torna.x > 0.0
			and _comandi.vita_mostrata() > 0.3, "%s, vita %.2f" % [torna, _comandi.vita_mostrata()])
	await _passano(Arena.TORNA_IN + 0.5)
	_conta("  e piena la vita non resta niente", _comandi.bordo_della_vita().x == 0.0 and _comandi.vita_mostrata() == 1.0)
	# FUORI!
	for i in 5:
		_tu.incassa(0, lui)
		await _passano(0.1)
	var riga: String = (_comandi.get("_fuori") as VisieraFuori)._dati.get("come", "")
	_conta("al quinto sei fuori: il bordo si spegne, e si dice che rientri con la vita piena", _arena.fuori() and riga == "Rientri con la vita piena.", riga)
	await _passano(Arena.STACCO + 0.4)
	_conta("  e rientri con la vita piena, protetto per due secondi e mezzo", not _arena.fuori() and _arena.vita_di(_tu) == 5.0 and _comandi.vita_mostrata() == 1.0
			and _comandi.bordo_della_vita().x == 0.0 and not _tu.incassa(0, lui) and float(_tu.get("_immunita")) > Arena.PROTEZIONE_TUA - 1.0
			and float(_tu.get("_immunita")) <= Arena.PROTEZIONE_TUA)
	var numeri := _arena.numeri_di_gioco()
	var atteso := (float(_arena.get("_orologio")) - Arena.STACCO) / 1.0
	_conta("la sonda dice quanto è durata in media una vita", int(numeri["uscite"]) == 1 and absf(float(numeri["vita"]) - atteso) <= 1.0
			and (_arena.get("_sonda") as Sonda).riga("").contains("&vita=%d" % int(numeri["vita"])), str(numeri))
	_finite += 1


## La tua barra si vede senza cercarla (30/12/2026): in basso al centro, larga, fra i pollici, con tutte e due le mani e i bottoni di ogni misura; non copre niente, e il
## consiglio le lascia il posto. Fino a quel giorno era 80 per 9 in alto a destra, sotto alla parola «eliminati».
func _dove_si_legge() -> void:
	var quadro: QuadroVisiera = _comandi.get("_quadro")
	var di_prima := root.size
	var male := PackedStringArray()
	var barra := Rect2()
	# Il quadro c'è solo in partita, coi suoi bottoni.
	_comandi.modalita_partita("2:59", 1, 0)
	for schermo: Vector2i in [Vector2i(854, 390), Vector2i(667, 375)]:
		root.size = schermo
		for mano: String in ["destra", "sinistra"]:
			for grandi: String in ["piccoli", "normali", "grandi"]:
				Preferenze.prova("mano", mano)
				Preferenze.prova("bottoni", grandi)
				await _passano(0.1)
				var u := Visiera.unita(root.get_visible_rect().size)
				var tutto := root.get_visible_rect().size / u
				barra = quadro.call("posto_della_vita") if quadro.has_method("posto_della_vita") else Rect2()
				barra = Rect2(barra.position / u, barra.size / u)
				var come := "%s, %s, %s: %s" % [schermo, mano, grandi, barra]
				if barra.size.x < 200.0 or barra.size.y < 14.0 or barra.position.y < tutto.y * 0.85 or barra.end.y > tutto.y - 14.0 or absf(barra.get_center().x - tutto.x * 0.5) > 20.0:
					male.append("posto " + come)
				for figlio in _comandi.get_children():
					if figlio is Button and (figlio as Button).visible and (figlio as Button).get_global_rect().intersects(Rect2(barra.position * u, barra.size * u)):
						male.append("bottone " + come)
				if Rect2(TastiVisiera.leva(tutto.x), Vector2.ZERO).grow(52.0).intersects(barra):
					male.append("leva " + come)
				var detto := Consigli.testo(Modalita.SCONTRO, "spara")
				var suo := QuadroVisiera.posto_del_consiglio(Penna.new(quadro, u), detto, tutto.x)
				var cima: float = quadro.call("cima_del_consiglio") if quadro.has_method("cima_del_consiglio") else QuadroVisiera.CONSIGLIO_Y
				if Rect2(suo.x - suo.y * 0.5, cima, suo.y, QuadroVisiera.CONSIGLIO_ALTO).intersects(barra) or cima < tutto.y * 0.75:
					male.append("consiglio " + come)
	_conta("la barra sta in basso al centro, larga 200, e non tocca bottoni, leva e consiglio: due mani, tre misure, due schermi", male.is_empty(), "; ".join(male.slice(0, 3)))
	Preferenze.prova("mano", "destra")
	Preferenze.prova("bottoni", "normali")
	root.size = di_prima
	await _passano(0.1)
	var cambia := []
	for quota: float in [1.0, 0.6, 0.4, 0.2]:
		_comandi.vita(quota)
		await _passano(0.5)
		cambia.append(quadro.call("vita_bassa") if quadro.has_method("vita_bassa") else null)
	_comandi.vita(0.3, true)
	cambia.append(quadro.call("vita_bassa") if quadro.has_method("vita_bassa") else null)
	_conta("  quieta finché si reggono tre colpi, accesa a due e a uno, e di nuovo quieta mentre torna", cambia == [false, false, true, true, false], str(cambia))
	_comandi.vita(1.0)
	quadro.tempo = ""
	_finite += 1


func _i_punti() -> void:
	var tutti := _arena.avversari()
	var lui := tutti[2]
	var mia: Dictionary = _arena._righe_di(_tu)
	mia["punti"] = 0
	_colpo(lui, 0)
	var dritto := int(mia["punti"])
	_colpo(lui, 2)
	_conta("un colpo vale 10, di sponda il doppio", dritto == 10 and int(mia["punti"]) == 30, "%d, poi %d" % [dritto, mia["punti"]])
	_conta("  e una raffica è una scritta sola, che cresce", _scritte() == ["+30 DI SPONDA"], str(_scritte()))
	_colpo(lui, 0)
	_colpo(lui, 0)
	_colpo(lui, 0)
	_conta("far uscire qualcuno vale 50 in più: quanto cinque colpi", int(mia["punti"]) == 110 and Arena.PUNTI_ELIMINAZIONE >= Arena.PUNTI_COLPO * Arena.COLPI_PER_USCIRE,
			str(mia["punti"]))
	_conta("  e la scritta fa la somma", _scritte() == ["+110 ELIMINATO"], str(_scritte()))
	await _passano(1.2)
	# I PUNTI DOPPI, e il LADRO.
	var effetti: Dictionary = (_arena.get("_potenziamenti") as Potenziamenti).get("_effetti")
	effetti[_tu.get_instance_id()] = {"doppio": 9.0, "ladro": 9.0}
	_tu.moltiplicatore_punti = 2
	lui = tutti[3]
	var sua: Dictionary = _arena._righe_di(lui)
	sua["punti"] = 500
	mia["punti"] = 0
	for i in 5:
		_colpo(lui, 0)
	_conta("coi PUNTI DOPPI vale tutto il doppio, e il LADRO porta via quello che il colpo dà", int(mia["punti"]) == 200 and int(sua["punti"]) == 300
			and _scritte() == ["+200 ELIMINATO"], "%d, a lui %d, %s" % [mia["punti"], sua["punti"], _scritte()])
	effetti.erase(_tu.get_instance_id())
	_tu.moltiplicatore_punti = 1
	var detto := Consigli.testo(Modalita.SCONTRO, "elimina")
	_conta("il consiglio dice le stesse cose", String(detto[0]).contains("%d punti" % Arena.PUNTI_COLPO) and String(detto[1]).contains("%d punti" % Arena.PUNTI_ELIMINAZIONE)
			and String(detto[1]).to_lower().contains("quinto") and Arena.COLPI_PER_USCIRE == 5, str(detto))
	await _passano(1.2)
	_finite += 1


## Cinque colpi in fila non si tagliano la coda.
func _i_suoni() -> void:
	var male := []
	for quale: Array in [["colpo", func() -> void: Suoni.colpo_a_segno(0)], ["incassato", Suoni.colpo_incassato]]:
		var voci: Array = [Suoni.attivo._mie[quale[0]]] + Suoni.attivo._altre[quale[0]]
		# Il suono va a tempo vero, la partita no: si aspetta che tacciano quelli di prima.
		var da := Time.get_ticks_msec()
		while _che_suonano(voci) > 0 and Time.get_ticks_msec() - da < 3000:
			await process_frame
		var suonano := []
		for i in 3:
			(quale[1] as Callable).call()
			suonano.append(_che_suonano(voci))
		if suonano != [1, 2, 3] or voci[1].volume_db >= voci[0].volume_db:
			male.append("%s %s" % [quale[0], suonano])
	_conta("tre colpi in fila suonano su tre voci, i seguenti più piano", male.is_empty(), str(male))
	_finite += 1


func _che_suonano(voci: Array) -> int:
	return voci.filter(func(v: AudioStreamPlayer) -> bool: return v.playing).size()


## Una raffica su tre avversari, la vita bassa, la ricarica, il fuori e il rientro: in scena non nasce niente, e i disegni della barra ci sono già tutti.
func _niente_nasce() -> void:
	var tutti := _arena.avversari()
	# Chi rientra può cadere su una sfera colorata, e il suo alone nasce lì (da sempre, non c'entra con la vita): qui le sfere si tolgono.
	var sfere := _arena.get("_potenziamenti") as Potenziamenti
	sfere.escludi(Potenziamenti.TIPI.keys())
	sfere.riparti()
	await _passano(0.2)
	var nodi := _arena.get_tree().get_node_count()
	var chi_c_era := _tutti_i_nodi()
	var disegni := Avversario._disegni_barra.size()
	var piu := 0
	for giro in 24:
		for i in 3:
			_colpo(tutti[i], 0)
			(tutti[i] as Avversario).set("_immunita", 0.0)
		if giro < 9:
			_tu.set("_immunita", 0.0)
			_tu.incassa(0, tutti[0])
		await _passano(0.2)
		piu = maxi(piu, _arena.get_tree().get_node_count() - nodi)
	await _passano(Arena.SENZA_COLPI + Arena.TORNA_IN + 0.2)
	var nuovi := []
	for n: Node in _tutti_i_nodi():
		if not chi_c_era.has(n):
			nuovi.append("%s %s" % [n.get_path(), n.get_class()])
	_conta("raffica su tre, vita bassa, fuori, rientro e ricarica: non nasce e non muore niente", piu <= 0 and _arena.get_tree().get_node_count() == nodi
			and Avversario._disegni_barra.size() == disegni and disegni == (Avversario.PASSI_BARRA + 1) * 2, "%d in più al massimo, alla fine %d, disegni %d %s" % [
			piu, _arena.get_tree().get_node_count() - nodi, disegni, nuovi])
	_finite += 1


func _tutti_i_nodi() -> Dictionary:
	var tutti := {}
	for n in root.find_children("*", "", true, false):
		tutti[n] = true
	return tutti


func _un_colpo_solo(modo: int) -> void:
	await _al_via(modo)
	var lui := _arena.avversari()[0]
	lui.set("_immunita", 0.0)
	var qui := lui.global_position
	# In gara si riparte dall'ultima bandiera: lontano da lì, per vedere che si sposta.
	lui.global_position = _tu.global_position + Vector3(9, 0.2, 9)
	qui = lui.global_position
	var prima := int(_arena._righe_di(_tu)["punti"])
	var vale := lui.incassa(0, _tu)
	var pace := float(lui.get("_immunita"))
	await _passano(0.2)
	_conta("%s: un colpo e si è fuori, senza barra, con la pace di prima" % Modalita.NOMI[modo], vale and pace >= Avversario.IMMUNITA and lui._vita < 0.0
			and _comandi.vita_mostrata() < 0.0 and _tu.pace == Giocatore.IMMUNITA and _in_piano(lui.global_position, qui) > 1.0
			and int(_arena._righe_di(_tu)["eliminazioni"]) == 1 and not _arena.numeri_di_gioco().has("vita")
			and (modo == Modalita.GARA or int(_arena._righe_di(_tu)["punti"]) - prima == 25), "vale %s, pace %.2f, vita %.1f, a %.1f m, %s" % [vale, pace, lui._vita,
			_in_piano(lui.global_position, qui), _arena.numeri_di_gioco()])
	_arena.chiudi_sfida()
	await process_frame
	_finite += 1


# ------------------------------------------------------------------ gli attrezzi

## In partita, dopo il VIA, con gli avversari fermi: i colpi sono solo quelli della prova.
func _al_via(modo: int) -> void:
	_arena.imposta_modalita(modo)
	_arena.avvia_sfida()
	while _arena.avversari().size() < Arena.nomi_per(Arena.mappa).size() or _arena.conto_alla_rovescia() > 0.0:
		await process_frame
	for uno in _arena.avversari():
		uno.punta_a(null)
		uno.set_physics_process(false)
		uno.set("_immunita", 0.0)
	_arena.set("_prossima_riscelta", INF)


## Un colpo di chi gioca, per la strada di un dardo che arriva: i punti, e la scritta che sale.
func _colpo(chi: Avversario, muri: int) -> void:
	_tu._su_colpo(chi, chi.global_position + Vector3(0, 1.1, 0), Vector3.UP, muri)


func _scritte() -> Array[String]:
	var accese: Array[String] = []
	for voce: Dictionary in _comandi.get("_etichette_volanti"):
		if float(voce["vita"]) > 0.0:
			accese.append((voce["etichetta"] as Label).text)
	return accese


func _passano(secondi: float) -> void:
	for i in roundi(secondi * 60.0):
		await process_frame


func _in_piano(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _conta(cosa: String, vero: bool, dettaglio := "") -> void:
	_prove += 1
	if not vero:
		_errori += 1
	print("  %s  %s%s" % ["ok" if vero else "NO", cosa, "" if dettaglio == "" else "  (%s)" % dettaglio])
