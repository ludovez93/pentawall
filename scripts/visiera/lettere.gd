class_name LettereVisiera
extends Control

## **Le lettere della partita si preparano nella Home** (26/12/2026). Una lettera nasce la prima volta che si disegna a
## quella misura, e per ognuna il motore rimanda alla scheda tutta la pagina su cui sta, fino a 1024 punti di lato: il
## primo «FUORI!» ne mandava una trentina in un fotogramma, e così la prima sfera, il primo colpo a segno, l'ingresso in
## campo. Sul telefono erano i fermi della prima volta. Qui le stesse scritte si disegnano prima, invisibili, poche per
## fotogramma, mentre l'arena si prepara; quello che resta finisce sotto il conto alla rovescia.
##
## **Le scritte non si ricopiano: le fa chi le disegna in partita** (`QuadroVisiera`, `VisieraFuori`, `VisieraFine`), con la
## penna che raccoglie invece di disegnare (`Penna.raccolta`). Conta anche il posto: spostata di un quarto di punto, per il
## motore è un'altra lettera. Dove una scritta cambia coi numeri, e le sue lettere cadono ogni volta altrove, si preparano le
## lettere una per una, in tutti e quattro i posti (`_a_quarti`).
##
## **Chi aggiunge una scritta in partita o alla fine la aggiunge qui**: `prova_lettere` gioca una partita per modalità e dice
## quale manca.
##
## Prima quelle della partita, poi quelle della fine (`_poi`). Chi tocca GIOCA appena si apre il gioco se le trova da finire in
## campo: lì se ne fa una a fotogramma.

## Quanto si lavora: un quarto del fotogramma appena passato (a sessanta sono quattro millesimi), la metà se si è già toccato
## GIOCA e mancano i secondi del conto. Mai meno del minimo né più del massimo, in millesimi.
##
## **Il fotogramma si conta senza le lettere** (`_speso`): contandole, un fotogramma lungo ne chiamava di più, e quello dopo era lungo per colpa loro. Chi
## toccava GIOCA appena aperto il gioco vedeva tutto il conto alla rovescia a sedici fotogrammi al secondo (2/01/2027, `PROBLEMI.md` n. 19).
const PARTE := 0.25
const PARTE_DI_FRETTA := 0.5
const MINIMO := 4.0
const MASSIMO := 30.0
const CIFRE := "0123456789"

static var _pronte_per := Vector2.ZERO
static var _modi := {}
static var _al_lavoro: LettereVisiera = null

## Quello che manca da raccogliere, e le scritte raccolte: `[font, corpo, contorno, dove, testo]`.
var _da_raccogliere: Array[Callable] = []
var _poi: Array[Callable] = []
var _scritte: Array = []
var _quanto := MINIMO
var _speso := 0.0
## I secondi di fretta che restano; finiti, si sta giocando.
var _fretta := 0.0
var _in_campo := false
var _u := 1.0
var _quadro := QuadroVisiera.new()
var _fuori := VisieraFuori.new()
var _fine := VisieraFine.new()


## Una volta per misura dello schermo e per modalità: finché lo schermo non cambia, le lettere fatte restano. Il nodo sta
## fuori dalla Home, così quello che manca non si perde quando si entra in campo.
static func prepara(da: Node, fretta := 0.0) -> void:
	var misura := da.get_viewport().get_visible_rect().size
	var modo := Modalita.scelta()
	if misura != _pronte_per:
		_pronte_per = misura
		_modi.clear()
		if _al_lavoro != null:
			_al_lavoro.queue_free()
			_al_lavoro = null
	# Il podio c'è solo nello SCONTRO, dove ci sono le tribune (`Arena._festa_possibile`).
	# Quanti si è in campo cambia posti e misure: i nomi dei primi tre, le righe della classifica. Una mappa con più gente vuole le sue, e così chi
	# sceglie un altro personaggio, che cambia un nome (`Arena.nomi_per`).
	var chi := ", ".join(PackedStringArray(_nomi()))
	var per_il_podio := "podio " + chi
	var podio := modo == Modalita.SCONTRO and bool(Mappe.dati(Arena.mappa).get("apertura", false)) and not _modi.has(per_il_podio)
	var caso := "%d con %s" % [modo, chi]
	var fine := "fine con " + chi
	if podio or not _modi.has(caso):
		if _al_lavoro == null:
			_al_lavoro = LettereVisiera.new(misura)
			da.get_tree().root.add_child(_al_lavoro)
		if not _modi.has(caso):
			_al_lavoro._da_raccogliere.append_array(_al_lavoro.della_partita(modo, _modi.is_empty()))
			# La fine a squadre è un'altra schermata e non scrive le lettere comuni: le fa la prima delle altre modalità.
			_al_lavoro._poi.append_array(_al_lavoro.della_fine(modo, not _modi.has(fine)))
			_modi[caso] = true
			if modo != Modalita.SQUADRE:
				_modi[fine] = true
		if podio:
			_al_lavoro._poi.append_array(_al_lavoro.del_podio())
			_modi[per_il_podio] = true
	if _al_lavoro != null:
		_al_lavoro._fretta = fretta
		_al_lavoro._in_campo = fretta > 0.0
		_al_lavoro.set_process(true)


## Ferme fino al prossimo `prepara`: chi ha toccato GIOCA e aspetta l'arena non aspetta anche loro.
static func sospendi() -> void:
	if _al_lavoro != null:
		_al_lavoro.set_process(false)


func _init(misura: Vector2) -> void:
	name = "lettere"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	modulate.a = 0.0
	size = misura
	_u = Visiera.unita(misura)
	# Dentro l'albero, o non saprebbero quanto è grande lo schermo; spenti, perché qui si leggono e basta.
	for chi: Control in [_quadro, _fuori, _fine]:
		chi.visible = false
		chi.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(chi)


func _exit_tree() -> void:
	if _al_lavoro == self:
		_al_lavoro = null


func _process(delta: float) -> void:
	_quanto = clampf((delta * 1000.0 - _speso) * (PARTE_DI_FRETTA if _fretta > 0.0 else PARTE), MINIMO, MASSIMO)
	if _in_campo and _fretta <= 0.0:
		_quanto = 0.0
	_fretta -= delta
	if _scritte.is_empty() and _da_raccogliere.is_empty() and _poi.is_empty():
		# Da subito: chi chiede altre lettere in questo stesso fotogramma non le dà a chi se ne sta andando.
		_al_lavoro = null
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	var da := Time.get_ticks_usec()
	var fatte := 0
	while fatte == 0 or Time.get_ticks_usec() - da < _quanto * 1000.0:
		if _scritte.is_empty():
			var coda := _poi if _da_raccogliere.is_empty() else _da_raccogliere
			if coda.is_empty():
				break
			_scritte = raccogli(coda.pop_front())
			continue
		var s: Array = _scritte.pop_back()
		fatte += 1
		if int(s[2]) > 0:
			draw_string_outline(s[0], s[3], s[4], HORIZONTAL_ALIGNMENT_LEFT, -1, s[1], s[2])
		else:
			draw_string(s[0], s[3], s[4], HORIZONTAL_ALIGNMENT_LEFT, -1, s[1])
	_speso = (Time.get_ticks_usec() - da) / 1000.0


## Le scritte che `come` disegnerebbe.
static func raccogli(come: Callable) -> Array:
	var prese := []
	Penna.raccolta = prese
	come.call()
	Penna.raccolta = null
	return prese


# ------------------------------------------------------------------ che cosa si scrive in partita

## Dalla più urgente: quello che c'è entrando in campo, i colpi, «FUORI!», gli annunci, le sfere, i punti. `da_capo`: anche
## quello che è uguale in tutte le modalità.
func della_partita(modo: int, da_capo := true) -> Array[Callable]:
	var fuori: Array[Callable] = []
	if da_capo:
		for d in 10:
			fuori.append(_la_fascia.bind("%d:%d%d" % [d, d, d], Esito.nome(_nomi()[d % _nomi().size()]), d))
		for testo: String in ["3", "2", "1", "VIA!"]:
			fuori.append(_sul_campo.bind(testo, 170, 22, 170))
	for quale in Consigli.di(modo):
		fuori.append(_il_consiglio.bind(modo, quale))
	if da_capo:
		for testo: String in ["+25", "+50", "+100"]:
			fuori.append(_sul_campo.bind(testo, Comandi.PUNTI_GRANDI, 14, Comandi.PUNTI_CON_PAROLA))
		var con_parola: Array[String] = [Comandi.testo_del_colpo(50, 1), Comandi.testo_del_colpo(100, 1), Comandi.TESTO_FERMATO]
		for punti: int in Pillole.VALORI:
			con_parola.append("+%d BOTTINO" % punti)
		# I bersagli, e gli stessi coi PUNTI DOPPI.
		for punti in [100, 200, 400, 800]:
			con_parola.append(Comandi.testo_del_colpo(punti, 0, true))
		for testo in con_parola:
			fuori.append(_sul_campo.bind(testo, Comandi.PUNTI_CON_PAROLA, 14, Comandi.PUNTI_CON_PAROLA))
	if modo == Modalita.SCONTRO:
		# Lì i punti di una raffica si sommano nella stessa scritta: le somme che capitano, da «+10» a «+150 ELIMINATO», e il doppio coi PUNTI DOPPI.
		for decine in range(1, 10):
			fuori.append(_sul_campo.bind("+%d" % (decine * Arena.PUNTI_COLPO), Comandi.PUNTI_GRANDI, 14, Comandi.PUNTI_CON_PAROLA))
		for decine: int in [6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 18, 20]:
			fuori.append(_sul_campo.bind("+%d %s" % [decine * Arena.PUNTI_COLPO, Comandi.ELIMINATO], Comandi.PUNTI_CON_PAROLA, 14, Comandi.PUNTI_CON_PAROLA))
		for decine in range(2, 7):
			fuori.append(_sul_campo.bind(Comandi.testo_del_colpo(decine * Arena.PUNTI_COLPO, 1), Comandi.PUNTI_CON_PAROLA, 14, Comandi.PUNTI_CON_PAROLA))
		fuori.append(_a_quarti.bind("1234567890", 15.0, QuadroVisiera.S_SOTTO, true))
	var come: String = {Modalita.SCONTRO: Arena.COME_RIENTRI, Modalita.GARA: "Riparti dalla partenza.",
			Modalita.PALLA: "Rientri lontano da tutti.", Modalita.SQUADRE: Arena.COME_RIENTRI_DAI_TUOI}[modo]
	if modo == Modalita.SQUADRE:
		fuori.append_array(_di_squadra())
	for chi: String in (_nomi() + [""] if modo != Modalita.SQUADRE else _di(1)):
		fuori.append(_chi_ti_prende.bind(chi, come))
	if modo == Modalita.GARA:
		for i in range(1, Bandiere.COLORI.size()):
			fuori.append(_chi_ti_prende.bind("TORO", "Riparti dalla bandiera %d." % i))
		# Il numero della bandiera nel suo disco: segue la freccia, e cade dappertutto.
		fuori.append(_a_quarti.bind("1234567", 32.0 / _u, Visiera.S_TITOLO))
		for i in Bandiere.COLORI.size() + 1:
			fuori.append(_le_bandiere.bind(i))
		fuori.append(_la_parola.bind("TRAGUARDO!", "Gli altri hanno %d secondi" % int(Arena.ULTIMI)))
		for posto in range(2, 7):
			fuori.append(_la_parola.bind("TRAGUARDO!", "Sei arrivato %d°" % posto))
		fuori.append(_chi_guarda_gli_arrivi)
	elif modo != Modalita.SQUADRE:
		fuori.append(_la_parola.bind("PUNTI DOPPI!", "Ogni colpo vale il doppio"))
	if modo == Modalita.PALLA:
		fuori.append(_il_tasto_lancia)
	if modo != Modalita.SQUADRE:
		fuori.append(_la_parola.bind("SEI PRIMO!", ""))
	var detti := cartelli(modo)
	# Gli stessi annunci in piccolo, mentre si combatte: sono tanti, e si preparano per lettera.
	fuori.append(_a_quarti.bind(CIFRE + "".join(PackedStringArray(detti.keys())), QuadroVisiera.PICCOLO_CORPO, Visiera.S_TITOLO))
	var spiegati := "".join(PackedStringArray(detti.values()))
	if spiegati != "":
		fuori.append(_a_quarti.bind(spiegati, QuadroVisiera.PICCOLO_DETTAGLIO, Visiera.S_NOME))
	for testo: String in detti:
		fuori.append(_il_cartello.bind(testo, detti[testo]))
	for testo in notizie(modo):
		fuori.append(_la_notizia.bind(testo))
	if da_capo:
		# I potenziamenti sotto l'orologio, coi secondi: con due o tre insieme ognuno sta in un posto diverso.
		var effetti := "Rallentato"
		for tipo: String in Potenziamenti.TIPI:
			effetti += Esito.nome(String(Potenziamenti.TIPI[tipo]["nome"]))
		fuori.append(_a_quarti.bind(CIFRE + ":" + effetti, 13.5, Visiera.S_FORTE, true))
		# I punti accanto ai nomi, sotto il posto, e sotto «SEI PRIMO!».
		fuori.append(_a_quarti.bind(CIFRE + ":", 13.5, QuadroVisiera.S_RIGA, true))
		# I nomi dei primi tre stanno in un posto o in un altro secondo quanti si è in campo (`QuadroVisiera._in_dieci`), e la mappa può cambiare dopo. L'alfabeto è per le notizie: «Toro ha i punti doppi» sposta ogni lettera secondo il nome.
		fuori.append(_a_quarti.bind("".join((Corpo.PERSONAGGI.keys() + Corpo.PRESTATI.keys()).map(func(n: String) -> String: return Esito.nome(n))) + "abcdefghilmnopqrstuvz", 13.5, QuadroVisiera.S_RIGA, true))
		fuori.append(_a_quarti.bind(CIFRE + "punti", 15, QuadroVisiera.S_SOTTO, true))
		fuori.append(_a_quarti.bind(CIFRE + "PUNTI", 15, Visiera.S_NOME, true))
	return fuori


## Gli avversari di questa mappa: in dieci sono nove.
static func _nomi() -> Array:
	return Arena.nomi_per(Arena.mappa)


## I nomi di una squadra, senza chi gioca.
static func _di(quale: int) -> Array:
	return _nomi().filter(func(n: String) -> bool: return Corpo.squadra_di(n) == quale)


## Quello che c'è solo A SQUADRE: i due punteggi, da zero al traguardo, i compagni, il mirino su di loro, le notizie.
func _di_squadra() -> Array[Callable]:
	var fuori: Array[Callable] = [_sul_campo.bind(Comandi.UNO_IN_PIU, Comandi.PUNTI_CON_PAROLA, 14, Comandi.PUNTI_CON_PAROLA)]
	for chi: String in _di(0):
		fuori.append(_il_compagno.bind(Esito.nome(chi)))
	for n in Modalita.TRAGUARDO + 1:
		fuori.append(_i_punteggi.bind(n))
	fuori.append(func() -> void: _quadro.call("_disegna_la_regola"))
	# I metri del posto dove si combatte: la targa segue lo schermo, e cadono dappertutto.
	fuori.append(_a_quarti.bind(CIFRE + "m", Comandi.TARGA_CORPO, Visiera.S_FORTE))
	var lettere := "HaieliminatoTuavetelimina"
	for chi: String in _nomi():
		lettere += Esito.nome(chi)
	fuori.append(_a_quarti.bind(lettere, 13.5, QuadroVisiera.S_RIGA, true))
	return fuori


func _il_compagno(chi: String) -> void:
	CompagniVisiera.disegna(Penna.new(self, _u), chi)
	var p := Penna.new(self, _u)
	TastiVisiera.mirino_su_un_compagno(p, Visiera.largo(size) * 0.5, Visiera.ALTO * 0.5, chi)
	p.posa()


## Le due targhe con lo stesso numero, e gli eliminati di chi gioca.
func _i_punteggi(n: int) -> void:
	_quadro.righe = []
	_quadro.squadre = [n, n]
	_quadro.posto = n
	_quadro.sotto = Comandi.TU
	_quadro.call("_draw")
	_quadro.squadre = []


## Quello che c'è dal fischio alla classifica (`Arena._finisci_la_partita`, `VisieraFine`).
func della_fine(modo: int, da_capo := true) -> Array[Callable]:
	var fuori: Array[Callable] = []
	var perche: Array[String] = ["TEMPO SCADUTO"]
	if modo == Modalita.SQUADRE:
		return _fine_a_squadre()
	if modo != Modalita.SCONTRO:
		perche.append("TUTTI AL TRAGUARDO" if modo == Modalita.GARA else "GOL DORATO")
	for testo in perche:
		fuori.append(_la_parola.bind(testo, "", true))
	var nomi := _nomi()
	var corpo := VisieraFine.corpo_della_riga(nomi.size() + 1)
	for chi: String in ["TU"] + nomi:
		var righe := [{"nome": chi, "tu": chi == "TU"}]
		fuori.append(_la_parola.bind(perche[0], Esito.chi_ha_vinto(modo, righe, "", 1), true))
		if modo == Modalita.PALLA:
			fuori.append(_la_parola.bind(perche[0], Esito.chi_ha_vinto(modo, righe, chi), true))
	if modo == Modalita.GARA:
		fuori.append(_la_parola.bind(perche[0], Esito.chi_ha_vinto(modo, [], "", 0), true))
	for posto in range(1, nomi.size() + 2):
		fuori.append(_la_classifica.bind(modo, posto))
	if da_capo:
		for stile: Dictionary in [VisieraFine.S_TUA, VisieraFine.S_ALTRI]:
			fuori.append(_a_quarti.bind(CIFRE + "su", corpo, stile))
		fuori.append(_a_quarti.bind(CIFRE + "Nessun colpi a segno: il tuo primo nuovo record è!.", 14, VisieraFine.S_PRIMA))
		fuori.append(_a_quarti.bind(CIFRE + "colpi a segno: il tuo primo nuovo record è!.", 13, VisieraFine.S_PRIMA_STRETTA))
		fuori.append(_a_quarti.bind("abcdefghilmnopqrstuvzèìù023456:.,ATBQLNGHS", 15, Visiera.S_DESCRIZIONE))
		fuori.append(_a_quarti.bind(CIFRE + "abcdeglmnoprstuvù:.,!PINO", 13.5, Visiera.S_DESCRIZIONE))
		fuori.append(_a_quarti.bind(CIFRE + "Livelo+", 13.5, VisieraFine.S_LIVELLO))
		fuori.append_array(_delle_sfide())
	if modo == Modalita.GARA:
		for stile: Dictionary in [VisieraFine.S_TUA, VisieraFine.S_ALTRI]:
			fuori.append(_a_quarti.bind(":,bandiere", corpo, stile))
	return fuori


func _fine_a_squadre() -> Array[Callable]:
	var fuori: Array[Callable] = []
	for chi in [-1, 0, 1]:
		for testo: String in ["TEMPO SCADUTO", "%d ELIMINATI" % Modalita.TRAGUARDO]:
			fuori.append(_la_parola.bind(testo, Esito.che_squadra_ha_vinto(chi), true))
		fuori.append(_le_colonne.bind(chi))
	for stile: Dictionary in [VisieraFine.S_TUA, VisieraFine.S_ALTRI]:
		fuori.append(_a_quarti.bind(CIFRE, VisieraFine.CORPO_A_SQUADRE, stile))
	fuori.append(_a_quarti.bind(CIFRE, 25, Visiera.S_TITOLO))
	fuori.append(_a_quarti.bind(CIFRE + "Nessun colpi a segno: il tuo primo nuovo record è!.", 14, VisieraFine.S_PRIMA))
	fuori.append(_a_quarti.bind(CIFRE + "colpi a segno: il tuo primo nuovo record è!.", 13, VisieraFine.S_PRIMA_STRETTA))
	fuori.append(_a_quarti.bind(CIFRE + "Tempscadutoiblugliranvtihe:,.IG", 15, Visiera.S_DESCRIZIONE))
	fuori.append(_a_quarti.bind(CIFRE + "abcdeglmnoprstuvù:.,!PI", 13.5, Visiera.S_DESCRIZIONE))
	fuori.append(_a_quarti.bind(CIFRE + "Livelo+", 13.5, VisieraFine.S_LIVELLO))
	fuori.append_array(_delle_sfide())
	return fuori


## Le sfide di oggi, andate avanti o superate (`VisieraFine._su_di_te`).
func _delle_sfide() -> Array[Callable]:
	var nomi := "".join(Sfide.del_giorno(Sfide.oggi()).map(func(s: Dictionary) -> String: return s["nome"]))
	return [_a_quarti.bind(CIFRE + "Sfida: " + nomi, 13, Visiera.S_DESCRIZIONE), _a_quarti.bind(CIFRE + "Superata: +" + nomi, 13, VisieraFine.S_LIVELLO)]


func _le_colonne(chi: int) -> void:
	var colonne := []
	for quale in 2:
		colonne.append({"nome": Squadre.NOMI[quale], "punti": 0, "righe": ((["TU"] if quale == 0 else []) + _di(quale)).map(func(n: String) -> Dictionary:
			return {"nome": Esito.nome(n), "tu": n == "TU", "eliminati": 0, "uscite": 0})})
	_fine.set("_dati", {"titolo": Esito.titolo_a_squadre(chi), "vince": chi, "motivo": "", "squadre": colonne, "righe": [], "su_di_te": []})
	_fine.call("_disegna_davanti")
	for b in _fine.get_children():
		if b is BottoneVisiera:
			b.call("_draw")


## La festa dello SCONTRO: il posto, e chi ha vinto coi suoi punti (`Arena._apri_la_festa`).
func del_podio() -> Array[Callable]:
	var fuori: Array[Callable] = []
	for posto in range(1, _nomi().size() + 2):
		fuori.append(_la_parola.bind(Esito.titolo(posto), "", true))
	fuori.append(_a_quarti.bind(CIFRE + "Vince con punti" + "".join(PackedStringArray(_nomi().map(Esito.nome))), 20, Visiera.S_NOME, true))
	return fuori


## Gli annunci al centro di una modalità, ognuno con la riga che lo spiega.
static func cartelli(modo: int) -> Dictionary:
	var fuori := {"NON SEI PIÙ PRIMO": "", "TI HANNO COLPITO": ""} if modo != Modalita.SQUADRE else {}
	if modo == Modalita.SQUADRE:
		for quale: String in Squadre.NOMI:
			fuori["%s IN TESTA" % quale] = ""
			for quanti in range(1, Squadre.QUASI + 1):
				fuori["%s: ANCORA %d" % [quale, quanti]] = ""
		for chi: String in _di(1):
			fuori["%s TI HA RALLENTATO" % chi] = ""
	for chi: String in _nomi() if modo != Modalita.SQUADRE else []:
		fuori["TI HA COLPITO %s" % chi] = ""
		fuori["%s TI HA RALLENTATO" % chi] = ""
		if modo == Modalita.GARA:
			fuori["%s È ARRIVATO: HAI %d SECONDI" % [chi, int(Arena.ULTIMI)]] = ""
		else:
			for punti in [25, 50, 75, 100]:
				fuori["%s TI RUBA %d PUNTI" % [chi, punti]] = ""
	for avviso: Dictionary in Arena.AVVISI_TEMPO:
		fuori[String(avviso["cosa"])] = ""
	for tipo: String in Potenziamenti.TIPI:
		fuori[String(Potenziamenti.TIPI[tipo]["nome"]) + "!"] = ""
	if modo == Modalita.GARA:
		for i in Bandiere.COLORI.size():
			fuori["BANDIERA %d PRESA!" % (i + 1)] = ""
			fuori["PRIMA LA BANDIERA %d" % (i + 1)] = ""
	elif modo == Modalita.PALLA:
		for i in Palla.VALORI.size():
			fuori["PALLA %s: %d PUNTI" % [Arena.NOMI_PALLE[i], Palla.VALORI[i]]] = ""
			for volte in [1, 2]:
				fuori["GOL! +%d PUNTI" % (Palla.VALORI[i] * volte)] = "Ti mancano dei colori: si continua." if i == Palla.DORATA else ""
		fuori["HAI TUTTI I COLORI"] = "Se segni la dorata, è finita."
		for chi: String in _nomi():
			fuori["%s HA TUTTI I COLORI" % chi] = "Se segna la dorata, è finita."
			fuori["%s SEGNA LA DORATA" % chi] = "Ma gli mancano dei colori: si continua."
	return fuori


## Quelle degli altri, di lato.
static func notizie(modo: int) -> Array[String]:
	var fuori: Array[String] = []
	if modo == Modalita.SQUADRE:
		return fuori       # le loro lettere sono in `_di_squadra`
	for n: String in _nomi():
		var chi := Esito.nome(n)
		for testo: String in Arena.ANNUNCI_ALTRUI.values():
			fuori.append(testo % chi)
		for punti in [100, 200, 400]:
			fuori.append("%s prende %d punti" % [chi, punti])
		if modo == Modalita.GARA:
			for posto in range(2, 7):
				fuori.append("%s è arrivato %d°" % [chi, posto])
	if modo == Modalita.GARA:
		for i in Bandiere.COLORI.size():
			fuori.append("Bandiera %d presa" % (i + 1))
	return fuori


# ------------------------------------------------------------------ chi le disegna

func _la_fascia(tempo: String, nome: String, cifra: int) -> void:
	_quadro.tempo = tempo
	_quadro.posto = cifra
	_quadro.sotto = "%d punti" % (cifra * 25)
	_quadro.righe = [{"posizione": cifra, "nome": nome, "punti": cifra * 25}, {"posizione": cifra, "nome": "Tu", "punti": cifra * 25, "tu": true}]
	_quadro.call("_draw")


## Le bandiere al posto dei punti: sotto il tuo posto, e accanto ai nomi.
func _le_bandiere(quante: int) -> void:
	var su := " su %d" % Bandiere.COLORI.size()
	_quadro.sotto = Esito.bandiere(quante) + su
	_quadro.righe = [{"posizione": 1, "nome": "Tu", "testo": str(quante) + su, "tu": true}, {"posizione": 2, "nome": "Toro", "testo": str(quante) + su}]
	_quadro.call("_draw")


func _la_notizia(testo: String) -> void:
	_quadro.notizia(testo)
	_quadro.call("_draw")
	_quadro.notizia("")


func _il_cartello(testo: String, dettaglio := "") -> void:
	_quadro.annuncia(testo, QuadroVisiera.VITA_ANNUNCIO, dettaglio)
	_quadro.call("_disegna_l_annuncio")


func _la_parola(testo: String, dettaglio: String, della_fine_ := false) -> void:
	_quadro.parola(testo, dettaglio, 1.5, della_fine_)
	_quadro.call("_disegna_la_parola")


## La riga che si legge mentre arrivano gli altri (`Comandi._disegna_il_mirino`).
func _chi_guarda_gli_arrivi() -> void:
	var p := Penna.new(self, _u)
	Comandi.tocca_per_la_classifica(p, Visiera.largo(size))
	p.posa()


## Il tasto che compare con la prima palla in mano, grande come lo fa `Comandi._disponi_i_tasti`.
func _il_tasto_lancia() -> void:
	var tasto := Control.new()
	tasto.size = Vector2.ONE * (TastiVisiera.raggio("LANCIA") + TastiVisiera.ATTORNO) * 2.0 * _u
	TastiVisiera.lancia(tasto, _u, false, Visiera.ORO)
	tasto.free()


## La schermata finale in un posto di arrivo: il titolo, le colonne, i nomi, i bottoni. I numeri e le frasi, che cambiano ogni
## volta, si preparano a parte.
func _la_classifica(modo: int, posto: int) -> void:
	var righe := []
	var nomi: Array = ["TU"] + _nomi()
	for i in nomi.size():
		righe.append({"posizione": i + 1, "nome": Esito.nome(nomi[i]), "tu": i == 0, "valore": "", "gol": "",
				"eliminazioni": "", "colpi": 0, "tiri": 0})
	_fine.set("_dati", {"titolo": Esito.titolo(posto), "motivo": "", "misura": Arena.misura_della_fine(modo),
			"coi_gol": modo == Modalita.PALLA, "righe": righe, "su_di_te": []})
	_fine.call("_disegna_davanti")
	for b in _fine.get_children():
		if b is BottoneVisiera:
			b.call("_draw")


## Le stesse lettere, una per una, in tutti e quattro i posti in cui il motore le distingue (lo spazio compreso: lo conta).
func _a_quarti(lettere: String, corpo: float, stile: Dictionary, ombra := false) -> void:
	var p := Penna.new(self, _u)
	var viste := {}
	for lettera in " " + lettere:
		if not viste.has(lettera):
			viste[lettera] = true
			for quarto in 4:
				p.scritta(lettera, 0.25 * quarto / _u, 0.0, corpo, stile, Visiera.BIANCO, Penna.SINISTRA, ombra)
	p.posa()


func _il_consiglio(modo: int, quale: String) -> void:
	var detto := Consigli.testo(modo, quale)
	if Consigli.visto(modo, quale):
		return
	_quadro.consiglia(detto[0], detto[1], detto[2])
	_quadro.call("_disegna_il_consiglio")
	_quadro.consiglia("")


func _chi_ti_prende(chi: String, come: String) -> void:
	_fuori.set("_dati", {"chi": chi, "come": come, "vita": false, "per": Arena.STACCO})
	# Da spento non dice chi ti ha preso; si rispegne subito, e non fa in tempo a disegnarsi.
	_fuori.visible = true
	_fuori.call("_disegna_davanti")
	_fuori.visible = false


## Quelle che stanno sul campo e non nel quadro (i punti che salgono, il fischio) sono `Label`: stessa lettera, a filo del
## loro bordo, prima il contorno e poi il pieno.
func _sul_campo(testo: String, corpo: int, contorno: int, del_carattere: int) -> void:
	var font := Visiera.carattere(Visiera.S_TITOLO, del_carattere)
	Penna.raccolta.append([font, corpo, contorno, Vector2.ZERO, testo])
	Penna.raccolta.append([font, corpo, 0, Vector2.ZERO, testo])
