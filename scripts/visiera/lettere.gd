class_name LettereVisiera
extends Control

## **Le lettere della partita si preparano nella Home** (26/12/2026). Una lettera nasce la prima volta che si disegna a
## quella misura, e per ognuna il motore rimanda alla scheda tutta la pagina su cui sta, fino a 1024 punti di lato: il
## primo «FUORI!» ne mandava una trentina in un fotogramma, e così la prima sfera, il primo colpo a segno, l'ingresso in
## campo. Sul telefono erano i fermi della prima volta. Qui le stesse scritte si disegnano prima, invisibili, poche per
## fotogramma, mentre l'arena si prepara; quello che resta finisce sotto il conto alla rovescia.
##
## **Le scritte non si ricopiano: le fa chi le disegna in partita** (`QuadroVisiera`, `VisieraFuori`), con la penna che
## raccoglie invece di disegnare (`Penna.raccolta`). Conta anche il posto: spostata di un quarto di punto, per il motore è
## un'altra lettera. Chi aggiunge un cartello in partita lo aggiunge qui (`prova_ingresso` guarda le lettere di quelli
## dell'arena).

## Quanto si lavora: un quarto del fotogramma appena passato (a sessanta sono quattro millesimi), la metà se si è già toccato
## GIOCA e mancano i secondi del conto. Mai meno del minimo né più del massimo, in millesimi.
const PARTE := 0.25
const PARTE_DI_FRETTA := 0.5
const MINIMO := 4.0
const MASSIMO := 30.0
## Fino a che numero si preparano i punti: si va di venticinque in venticinque.
const PUNTI_FINO_A := 2000

static var _pronte_per := Vector2.ZERO
static var _modi := {}
static var _al_lavoro: LettereVisiera = null

## Quello che manca da raccogliere, e le scritte raccolte: `[font, corpo, contorno, dove, testo]`.
var _da_raccogliere: Array[Callable] = []
var _scritte: Array = []
var _quanto := MINIMO
## I secondi di fretta che restano.
var _fretta := 0.0
var _quadro := QuadroVisiera.new()
var _fuori := VisieraFuori.new()


## Una volta per misura dello schermo e per modalità: finché lo schermo non cambia, le lettere fatte restano. Il nodo sta
## fuori dalla Home, così quello che manca non si perde quando si entra in campo.
static func prepara(da: Node, fretta := 0.0) -> void:
	var misura := da.get_viewport().get_visible_rect().size
	var modo := Modalita.scelta()
	if GiraTelefono.in_piedi(misura):
		return
	if misura != _pronte_per:
		_pronte_per = misura
		_modi.clear()
		if _al_lavoro != null:
			_al_lavoro.queue_free()
			_al_lavoro = null
	if not _modi.has(modo):
		if _al_lavoro == null:
			_al_lavoro = LettereVisiera.new(misura)
			da.get_tree().root.add_child(_al_lavoro)
		_al_lavoro._da_raccogliere.append_array(_al_lavoro.tutte(modo, _modi.is_empty()))
		_modi[modo] = true
	if _al_lavoro != null:
		_al_lavoro._fretta = fretta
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
	# Dentro l'albero, o non saprebbero quanto è grande lo schermo; spenti, perché qui si leggono e basta.
	for chi: Control in [_quadro, _fuori]:
		chi.visible = false
		chi.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(chi)


func _exit_tree() -> void:
	if _al_lavoro == self:
		_al_lavoro = null


func _process(delta: float) -> void:
	_quanto = clampf(delta * 1000.0 * (PARTE_DI_FRETTA if _fretta > 0.0 else PARTE), MINIMO, MASSIMO)
	_fretta -= delta
	if _scritte.is_empty() and _da_raccogliere.is_empty():
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	var da := Time.get_ticks_usec()
	while Time.get_ticks_usec() - da < _quanto * 1000.0:
		if _scritte.is_empty():
			if _da_raccogliere.is_empty():
				return
			_scritte = raccogli(_da_raccogliere.pop_front())
			continue
		var s: Array = _scritte.pop_back()
		if int(s[2]) > 0:
			draw_string_outline(s[0], s[3], s[4], HORIZONTAL_ALIGNMENT_LEFT, -1, s[1], s[2])
		else:
			draw_string(s[0], s[3], s[4], HORIZONTAL_ALIGNMENT_LEFT, -1, s[1])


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
func tutte(modo: int, da_capo := true) -> Array[Callable]:
	var fuori: Array[Callable] = []
	if da_capo:
		for d in 10:
			fuori.append(_la_fascia.bind("%d:%d%d" % [d, d, d], Esito.nome(Arena.NOMI[d % Arena.NOMI.size()]), d))
		for testo: String in ["3", "2", "1", "VIA!"]:
			fuori.append(_sul_campo.bind(testo, 170, 22, 170))
	for i in (Consigli.TESTI[modo] as Array).size():
		fuori.append(_il_consiglio.bind(modo, i))
	if da_capo:
		for testo: String in ["+25", "+50", "+100"]:
			fuori.append(_sul_campo.bind(testo, Comandi.PUNTI_GRANDI, 14, Comandi.PUNTI_CON_PAROLA))
		var con_parola: Array[String] = [Comandi.testo_del_colpo(50, 1), Comandi.testo_del_colpo(100, 1), Comandi.TESTO_FERMATO]
		for punti: int in Pillole.VALORI:
			con_parola.append("+%d BOTTINO" % punti)
		for punti in [100, 200, 400]:
			con_parola.append(Comandi.testo_del_colpo(punti, 0, true))
		for testo in con_parola:
			fuori.append(_sul_campo.bind(testo, Comandi.PUNTI_CON_PAROLA, 14, Comandi.PUNTI_CON_PAROLA))
	var come: String = {Modalita.SCONTRO: "Rientri con tre tacche piene.", Modalita.GARA: "Riparti dalla partenza.",
			Modalita.PALLA: "Rientri lontano da tutti."}[modo]
	for chi: String in Arena.NOMI:
		fuori.append(_chi_ti_prende.bind(chi, come))
	if modo == Modalita.GARA:
		fuori.append(_chi_ti_prende.bind("TORO", "Riparti dalla bandiera 1."))
		fuori.append(_la_parola.bind("TRAGUARDO!", "Gli altri hanno %d secondi" % int(Arena.ULTIMI)))
	else:
		fuori.append(_la_parola.bind("PUNTI DOPPI!", "Ogni colpo vale il doppio"))
	for testo in cartelli(modo):
		fuori.append(_il_cartello.bind(testo))
	for testo in notizie(modo):
		fuori.append(_la_notizia.bind(testo))
	if da_capo:
		for tipo: String in Potenziamenti.TIPI:
			fuori.append(_i_secondi.bind(Esito.nome(String(Potenziamenti.TIPI[tipo]["nome"])), int(Potenziamenti.TIPI[tipo]["durata"])))
		for punti in range(25, PUNTI_FINO_A, 25):
			fuori.append(_i_punti.bind(punti))
	return fuori


## Gli annunci al centro di una modalità.
static func cartelli(modo: int) -> Array[String]:
	var fuori: Array[String] = ["NON SEI PIÙ PRIMO", "TI HANNO COLPITO"]
	for chi: String in Arena.NOMI:
		fuori.append("TI HA COLPITO %s" % chi)
		fuori.append("%s TI HA RALLENTATO" % chi)
		if modo == Modalita.SCONTRO:
			for punti in [25, 50]:
				fuori.append("%s TI RUBA %d PUNTI" % [chi, punti])
		elif modo == Modalita.GARA:
			fuori.append("%s È ARRIVATO: HAI %d SECONDI" % [chi, int(Arena.ULTIMI)])
	for avviso: Dictionary in Arena.AVVISI_TEMPO:
		fuori.append(String(avviso["cosa"]))
	for tipo: String in Potenziamenti.TIPI:
		fuori.append(String(Potenziamenti.TIPI[tipo]["nome"]) + "!")
	if modo == Modalita.GARA:
		for i in Bandiere.COLORI.size():
			fuori.append("BANDIERA %d PRESA!" % (i + 1))
			fuori.append("PRIMA LA BANDIERA %d" % (i + 1))
	elif modo == Modalita.PALLA:
		for colore: String in Arena.NOMI_PALLE:
			fuori.append("PALLA %s: %d PUNTI" % [colore, 100])
		fuori.append_array(["GOL! +100 PUNTI", "GOL! +250 PUNTI", "ORA SEGNA LA DORATA!"])
	return fuori


## Quelle degli altri, di lato.
static func notizie(modo: int) -> Array[String]:
	var fuori: Array[String] = []
	for n: String in Arena.NOMI:
		var chi := Esito.nome(n)
		for testo: String in Arena.ANNUNCI_ALTRUI.values():
			fuori.append(testo % chi)
		for punti in [100, 200, 400]:
			fuori.append("%s prende %d punti" % [chi, punti])
		if modo == Modalita.GARA:
			fuori.append("%s è arrivato %d°" % [chi, fuori.size() % 6 + 1])
		elif modo == Modalita.PALLA:
			fuori.append("Gol dorato di %s" % chi)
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


## I punti dove si leggono: accanto ai nomi, sotto il posto, e sotto «SEI PRIMO!».
func _i_punti(punti: int) -> void:
	_quadro.sotto = "%d punti" % punti
	_quadro.righe = [{"posizione": 1, "nome": "Tu", "punti": punti, "tu": true}, {"posizione": 2, "nome": "Toro", "punti": punti}]
	_quadro.call("_draw")
	_la_parola("SEI PRIMO!", "%d PUNTI" % punti)


func _la_notizia(testo: String) -> void:
	_quadro.notizia(testo)
	_quadro.call("_draw")
	_quadro.notizia("")


## Un potenziamento sotto l'orologio, con tutti i suoi secondi.
func _i_secondi(nome: String, durata: int) -> void:
	for resto in range(1, durata + 1):
		_quadro.effetti = [{"testo": "%s %d" % [nome, resto], "colore": Visiera.ORO}]
		_quadro.call("_draw")
	_quadro.effetti = []


func _il_cartello(testo: String) -> void:
	_quadro.annuncia(testo)
	_quadro.call("_disegna_l_annuncio")


func _la_parola(testo: String, dettaglio: String) -> void:
	_quadro.parola(testo, dettaglio)
	_quadro.call("_disegna_la_parola")


func _il_consiglio(modo: int, quale: int) -> void:
	var detto := Consigli.testo(modo, quale)
	if Preferenze.visto(Consigli.chiave(modo, quale)):
		return
	_quadro.consiglia(detto[0], detto[1])
	_quadro.call("_disegna_il_consiglio")
	_quadro.consiglia("")


func _chi_ti_prende(chi: String, come: String) -> void:
	_fuori.set("_dati", {"chi": chi, "come": come, "tacche": false, "per": Arena.STACCO})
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
