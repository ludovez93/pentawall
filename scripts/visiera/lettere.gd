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

## Quanto si lavora in un fotogramma, in millesimi: poco, la Home si muove.
const AL_FOTOGRAMMA := 4.0
## Fino a che numero si preparano i punti: si va di venticinque in venticinque.
const PUNTI_FINO_A := 2000

static var _pronte_per := Vector2.ZERO
static var _al_lavoro: LettereVisiera = null

## Quello che manca da raccogliere, e le scritte raccolte: `[font, corpo, contorno, dove, testo]`.
var _da_raccogliere: Array[Callable] = []
var _scritte: Array = []
var _quadro := QuadroVisiera.new()
var _fuori := VisieraFuori.new()


## Una volta per misura dello schermo: finché non cambia, le lettere fatte restano. Il nodo sta fuori dalla Home, così
## quello che manca non si perde quando si entra in campo.
static func prepara(da: Node) -> void:
	var misura := da.get_viewport().get_visible_rect().size
	if misura == _pronte_per or GiraTelefono.in_piedi(misura):
		return
	_pronte_per = misura
	if _al_lavoro != null:
		_al_lavoro.queue_free()
	_al_lavoro = LettereVisiera.new(misura)
	da.get_tree().root.add_child(_al_lavoro)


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
	_da_raccogliere = tutte()


func _exit_tree() -> void:
	if _al_lavoro == self:
		_al_lavoro = null


func _process(_delta: float) -> void:
	if _scritte.is_empty() and _da_raccogliere.is_empty():
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	var da := Time.get_ticks_usec()
	while Time.get_ticks_usec() - da < AL_FOTOGRAMMA * 1000.0:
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

## Dalla più urgente: quello che c'è entrando in campo, i colpi, «FUORI!», le sfere, il resto.
func tutte() -> Array[Callable]:
	var fuori: Array[Callable] = []
	var nomi := Arena.NOMI.map(func(n: String) -> String: return Esito.nome(n))
	for d in 10:
		fuori.append(_la_fascia.bind("%d:%d%d" % [d, d, d], nomi[d % nomi.size()], d))
	for testo: String in ["3", "2", "1", "VIA!"]:
		fuori.append(_sul_campo.bind(testo, 170, 22, 170))
	for modo: int in Consigli.TESTI:
		for i in (Consigli.TESTI[modo] as Array).size():
			fuori.append(_il_consiglio.bind(modo, i))
	for testo: String in ["+25", "+50", "+100"]:
		fuori.append(_sul_campo.bind(testo, Comandi.PUNTI_GRANDI, 14, Comandi.PUNTI_CON_PAROLA))
	for punti: int in Pillole.VALORI:
		fuori.append(_sul_campo.bind("+%d BOTTINO" % punti, Comandi.PUNTI_CON_PAROLA, 14, Comandi.PUNTI_CON_PAROLA))
	for testo: String in [Comandi.testo_del_colpo(50, 1), Comandi.testo_del_colpo(100, 1), Comandi.testo_del_colpo(100, 0, true),
			Comandi.testo_del_colpo(200, 0, true), Comandi.testo_del_colpo(400, 0, true), Comandi.TESTO_FERMATO]:
		fuori.append(_sul_campo.bind(testo, Comandi.PUNTI_CON_PAROLA, 14, Comandi.PUNTI_CON_PAROLA))
	for chi: String in Arena.NOMI:
		fuori.append(_chi_ti_prende.bind(chi, "Rientri con tre tacche piene."))
	for come: String in ["Riparti dalla partenza.", "Rientri lontano da tutti."]:
		fuori.append(_chi_ti_prende.bind(String(Arena.NOMI[0]), come))
	fuori.append(_la_parola.bind("PUNTI DOPPI!", "Ogni colpo vale il doppio"))
	fuori.append(_la_parola.bind("TRAGUARDO!", "Gli altri hanno %d secondi" % int(Arena.ULTIMI)))
	for testo in cartelli():
		fuori.append(_il_cartello.bind(testo))
	for testo in notizie():
		fuori.append(_la_notizia.bind(testo))
	for tipo: String in Potenziamenti.TIPI:
		fuori.append(_i_secondi.bind(Esito.nome(String(Potenziamenti.TIPI[tipo]["nome"])), int(Potenziamenti.TIPI[tipo]["durata"])))
	for punti in range(25, PUNTI_FINO_A, 25):
		fuori.append(_i_punti.bind(punti))
	return fuori


## Gli annunci al centro.
static func cartelli() -> Array[String]:
	var fuori: Array[String] = ["NON SEI PIÙ PRIMO", "TI HANNO COLPITO"]
	for avviso: Dictionary in Arena.AVVISI_TEMPO:
		fuori.append(String(avviso["cosa"]))
	for tipo: String in Potenziamenti.TIPI:
		fuori.append(String(Potenziamenti.TIPI[tipo]["nome"]) + "!")
	for chi: String in Arena.NOMI:
		fuori.append("TI HA COLPITO %s" % chi)
		fuori.append("%s TI HA RALLENTATO" % chi)
		for punti in [25, 50]:
			fuori.append("%s TI RUBA %d PUNTI" % [chi, punti])
		fuori.append("%s È ARRIVATO: HAI %d SECONDI" % [chi, int(Arena.ULTIMI)])
	for i in 7:
		fuori.append("BANDIERA %d PRESA!" % (i + 1))
		fuori.append("PRIMA LA BANDIERA %d" % (i + 1))
	for colore: String in Arena.NOMI_PALLE:
		fuori.append("PALLA %s: %d PUNTI" % [colore, 100])
	fuori.append_array(["GOL! +100 PUNTI", "GOL! +250 PUNTI", "ORA SEGNA LA DORATA!"])
	return fuori


## Quelle degli altri, di lato.
static func notizie() -> Array[String]:
	var fuori: Array[String] = []
	for n: String in Arena.NOMI:
		var chi := Esito.nome(n)
		for testo: String in Arena.ANNUNCI_ALTRUI.values():
			fuori.append(testo % chi)
		for punti in [100, 200, 400]:
			fuori.append("%s prende %d punti" % [chi, punti])
		fuori.append("%s è arrivato %d°" % [chi, fuori.size() % 6 + 1])
		fuori.append("Gol dorato di %s" % chi)
	for i in 7:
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
