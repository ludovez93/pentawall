class_name QuadroVisiera
extends Control

## **Il quadro in gioco**: la fascia alta (pausa, i tre in testa, l'orologio con la doppia riga, il tuo posto), le
## notizie degli altri di lato, l'annuncio al centro e la parola grande. Niente piastre: un velo scuro solo in alto.
## Si ridisegna quando cambia qualcosa, non a ogni fotogramma. Lo riempie `Comandi`.

const VELO := 84.0
## Le righe piccole: una misura sola, che è un disegno in meno per ogni stile in più.
const S_RIGA := {"peso": 600, "largo": 100, "lettere": 0.0, "parole": 0.0}
const S_SOTTO := {"peso": 720, "largo": 108, "lettere": 0.0, "parole": 0.0}
const VITA_NOTIZIA := 3.2
## L'annuncio al centro: il posto, e quanto dura quando nessuno dice altro.
const ANNUNCIO_Y := 88.0
const ANNUNCIO_ALTO := 42.0
## Con la seconda riga, che spiega.
const ANNUNCIO_CON_DETTAGLIO := 60.0
const VITA_ANNUNCIO := 1.6
## **Quando sotto alla scritta c'è qualcosa che si sta seguendo** — il numero della bandiera da prendere, il cerchio
## dell'anticipo, la freccia — la scritta scende di tanto, sotto al mirino (tappa 20, passo D). Una volta sola per scritta.
const PIU_IN_BASSO := 136.0
const ENTRA := 0.12
const ESCE := 0.20
## La parola grande: la riga di base, e quanto dura.
const PAROLA_BASE := 122.0
const PAROLA_CORPO := 44.0
const PAROLA_DEL_PODIO := 58.0

## Il consiglio della prima volta: in basso al centro, fra i pollici. Fatto, si accende d'oro un attimo e se ne va.
const CONSIGLIO_Y := 330.0
const CONSIGLIO_ALTO := 52.0
const FATTO := 0.55
## Il tasto di cui parla, in piccolo, a sinistra delle parole: il raggio, e quanto posto si prende.
const CONSIGLIO_TASTO := 17.0
const CONSIGLIO_COL_TASTO := 44.0

var tempo := ""
var resta := 1.0
var ultimi := false
var posto := 1
var sotto := ""
var righe: Array = []
var tacche := -1
var effetti: Array = []
var pallini: Array = []
var colori_pallini: Array = []
## Le parole e la fascia alta si spengono da sole: alla festa del podio resta la parola.
var spento := false

var _u := 1.0
var _disegnato := ""
var _notizia := ""
var _vita_notizia := 0.0
var _annuncio: Control
var _testo := ""
var _dettaglio_testo := ""
var _vita_testo := 0.0
var _durata_testo := 0.0
var _parola: Control
var _grande := ""
var _dettaglio := ""
var _vita_grande := 0.0
var _durata_grande := 0.0
var _corpo_grande := PAROLA_CORPO
var _sceso := 0.0
var _spostata := false
var _consiglio: Control
var _consigliato: Array = []
var _vita_fatto := 0.0
var _eta_consiglio := 0.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_annuncio = _tela(_disegna_l_annuncio)
	_parola = _tela(_disegna_la_parola)
	_consiglio = _tela(_disegna_il_consiglio)


func _tela(come: Callable) -> Control:
	var tela := Control.new()
	tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tela.visible = false
	tela.draw.connect(come)
	add_child(tela)
	return tela


func _notification(cosa: int) -> void:
	if cosa == NOTIFICATION_RESIZED and size.y > 0.0:
		_u = Visiera.unita(size)
		_disegnato = ""


func _mezzo() -> float:
	return Visiera.largo(size) * 0.5


func _process(delta: float) -> void:
	if _vita_notizia > 0.0:
		_vita_notizia -= delta
		if _vita_notizia <= 0.0:
			_notizia = ""
	if _vita_testo > 0.0:
		_vita_testo -= delta
		_annuncio.modulate.a = _quanto_si_vede(_durata_testo, _vita_testo)
		if _vita_testo <= 0.0:
			_testo = ""
			_annuncio.visible = false
	if _vita_grande > 0.0:
		_vita_grande -= delta
		_parola.modulate.a = _quanto_si_vede(_durata_grande, _vita_grande)
		_parola.queue_redraw()
		if _vita_grande <= 0.0:
			_grande = ""
			_parola.visible = false
	if not _consigliato.is_empty():
		_eta_consiglio += delta
		if _vita_fatto > 0.0:
			_vita_fatto -= delta
			if _vita_fatto <= 0.0:
				_consigliato = []
		_consiglio.visible = not _consigliato.is_empty() and not spento
		_consiglio.modulate.a = smoothstep(0.0, 0.2, _eta_consiglio) * (clampf(_vita_fatto / ESCE, 0.0, 1.0) if _vita_fatto > 0.0 else 1.0)
	# La riga sotto l'orologio si muove a scatti di mezzo punto: sotto, l'occhio non li vede.
	var firma := str([tempo, int(resta * 240.0), ultimi, posto, sotto, righe, tacche, effetti, pallini, _notizia, spento, size])
	if firma != _disegnato:
		_disegnato = firma
		queue_redraw()


static func _quanto_si_vede(durata: float, vita: float) -> float:
	return smoothstep(0.0, ENTRA, durata - vita) * clampf(vita / ESCE, 0.0, 1.0)


# ------------------------------------------------------------------ quello che si dice

## Una notizia che riguarda un altro: piccola, di lato, sotto i tre in testa.
func notizia(testo: String) -> void:
	_notizia = testo
	_vita_notizia = VITA_NOTIZIA


func testo_della_notizia() -> String:
	return _notizia


## Quello che riguarda te, al centro, uno alla volta, con una riga che spiega se serve. Vuoto, lo spegne.
func annuncia(testo: String, durata := VITA_ANNUNCIO, dettaglio := "") -> void:
	_testo = testo
	_dettaglio_testo = dettaglio
	_rimetti_in_alto()
	_vita_testo = durata if testo != "" else 0.0
	_durata_testo = durata
	_annuncio.visible = testo != ""
	_annuncio.modulate.a = 0.0
	_annuncio.queue_redraw()


## Una parola sola, grande, con la doppia riga sotto e una riga di dettaglio. Vuota, la spegne.
func parola(testo: String, dettaglio := "", durata := 1.5, del_podio := false) -> void:
	_grande = testo
	_dettaglio = dettaglio
	_rimetti_in_alto()
	_vita_grande = durata if testo != "" else 0.0
	_durata_grande = durata
	_corpo_grande = PAROLA_DEL_PODIO if del_podio else PAROLA_CORPO
	_parola.visible = testo != ""
	_parola.modulate.a = 0.0
	_parola.queue_redraw()


## Il consiglio che si vede: che cosa fare, perché, e il tasto da mostrare se ne ha uno. Vuoto, si spegne subito.
func consiglia(che: String, perche := "", tasto := "") -> void:
	if che == "":
		_consigliato = []
		# Anche se stava uscendo: restava «in uscita» per sempre, e da lì in poi non se ne vedeva più nessuno.
		_vita_fatto = 0.0
		_consiglio.visible = false
		return
	if not _consigliato.is_empty() and _consigliato[0] == che and _vita_fatto <= 0.0:
		return
	_consigliato = [che, perche, tasto]
	_vita_fatto = 0.0
	_eta_consiglio = 0.0
	_consiglio.queue_redraw()


## È stato fatto: si accende e se ne va.
func consiglio_fatto() -> void:
	if not _consigliato.is_empty() and _vita_fatto <= 0.0:
		_vita_fatto = FATTO
		_consiglio.queue_redraw()


func testo_del_consiglio() -> String:
	return String(_consigliato[0]) if not _consigliato.is_empty() and _vita_fatto <= 0.0 else ""


func consiglio_in_uscita() -> bool:
	return _vita_fatto > 0.0


func testo_annunciato() -> String:
	return _testo if _vita_testo > 0.0 else ""


func dettaglio_annunciato() -> String:
	return _dettaglio_testo if _vita_testo > 0.0 else ""


func parola_grande() -> String:
	return _grande if _vita_grande > 0.0 else ""


## Quello che la scritta al centro non deve coprire, in riquadri dello schermo. Se lo copre e sotto al mirino è libero,
## ci va lei.
func fai_posto(cose: Array[Rect2]) -> void:
	if _spostata or cose.is_empty():
		return
	var qui := ingombro()
	if not qui.has_area() or not cose.any(func(r: Rect2) -> bool: return r.intersects(qui)):
		return
	var li := Rect2(qui.position + Vector2(0, PIU_IN_BASSO * _u), qui.size)
	if cose.any(func(r: Rect2) -> bool: return r.intersects(li)):
		return
	_spostata = true
	_sceso = PIU_IN_BASSO
	_annuncio.position.y = _sceso * _u
	_parola.position.y = _sceso * _u


func _rimetti_in_alto() -> void:
	_spostata = false
	_sceso = 0.0
	_annuncio.position.y = 0.0
	_parola.position.y = 0.0


## Il posto che si prendono le scritte al centro, sullo schermo: vuoto se non ce ne sono.
func ingombro() -> Rect2:
	var posto := _ingombro_in_alto()
	posto.position.y += _sceso * _u
	return posto


func _ingombro_in_alto() -> Rect2:
	var p := Penna.new(self, _u)
	if parola_grande() != "":
		var w := maxf(p.larga(_grande, _corpo_che_ci_sta(p), Visiera.S_TITOLO), p.larga(_dettaglio, 15, Visiera.S_NOME)) + 16.0
		return p.riquadro(_mezzo() - w * 0.5, _cima_della_parola(), w, _fondo_della_parola() - _cima_della_parola())
	if testo_annunciato() != "":
		var w := _largo_l_annuncio(p)
		return p.riquadro(_mezzo() - w * 0.5, ANNUNCIO_Y, w, _alto_l_annuncio())
	return Rect2()


## «TUTTI AL TRAGUARDO» è lunga: su uno schermo stretto si stringe, invece di uscirne.
func _corpo_che_ci_sta(p: Penna) -> float:
	return _corpo_grande * minf((_mezzo() * 2.0 - 60.0) / maxf(p.larga(_grande, _corpo_grande, Visiera.S_TITOLO), 1.0), 1.0)


func _cima_della_parola() -> float:
	return PAROLA_BASE - PAROLA_CORPO * 0.73 - 2.0


func _base_della_parola() -> float:
	return _cima_della_parola() + 2.0 + _corpo_grande * 0.73


func _fondo_della_parola() -> float:
	return _base_della_parola() + (34.0 if _dettaglio != "" else 15.0)


# ------------------------------------------------------------------ il disegno

func _draw() -> void:
	if spento or tempo == "":
		return
	var p := Penna.new(self, _u)
	var w := Visiera.largo(size)
	_velo(p, w)
	_pausa(p)
	for i in righe.size():
		_riga(p, righe[i], 27.0 + 17.0 * i)
	if _notizia != "":
		p.scritta(_notizia, 120, 80, 13.5, S_RIGA, Visiera.TESTO, Penna.SINISTRA, true)
	var m := _mezzo()
	p.cifre(tempo, m, 43, 33, Visiera.S_TITOLO, Visiera.ORO if ultimi else Visiera.BIANCO, Penna.CENTRO, true)
	p.righe(m - 60, m + 60, 51, Color(Visiera.BIANCO, 0.42))
	p.righe(m - 60, m - 60 + 120.0 * resta, 51)
	_effetti(p, m)
	# Il tuo posto, attaccato al bordo destro.
	p.dx = w - Visiera.LARGO
	p.scritta("%d°" % posto, 812, 43, 33, Visiera.S_TITOLO, Visiera.BIANCO, Penna.DESTRA, true)
	# In dieci il posto può avere due cifre: i punti e le tacche gli lasciano spazio sempre, così non ballano quando cambia.
	var fino := minf(752.0, 812.0 - p.larga("10°", 33, Visiera.S_TITOLO) - 12.0) if _in_dieci() else 752.0
	p.scritta(sotto, fino, 31, 15, S_SOTTO, Visiera.BIANCO, Penna.DESTRA, true)
	if tacche >= 0:
		for i in Arena.COLPI_PER_USCIRE:
			p.tacca(fino - 80.0 + i * 28, 39, 24, 9, i < tacche)
	_pallini(p)
	p.posa()


## Leggero e corto (26/12/2026): a 0,82 e alto un terzo dello schermo il cielo di mezzogiorno sembrava sera. A far
## leggere le scritte ci pensa il loro alone nero.
func _velo(p: Penna, w: float) -> void:
	var tinte: Array[Color] = [Color(0.024, 0.027, 0.039, 0.36), Color(0.024, 0.027, 0.039, 0.24), Color(0.024, 0.027, 0.039, 0.0)]
	var quote: Array[float] = [0.0, VELO * 0.52, VELO]
	for i in 2:
		p.rettangolo(0, quote[i], w, quote[i + 1] - quote[i], tinte[i], tinte[i + 1])


## La pausa è la doppia riga, in piedi: 44 punti da toccare, il bottone vero sta in `Comandi`.
func _pausa(p: Penna) -> void:
	for x in [75.0, 86.5]:
		p.rettangolo(x - 0.7, 23.3, 7.9, 25.4, Visiera.GOMMA)
		p.rettangolo(x, 24, 6.5, 24, Visiera.BIANCO)


## Dove si gioca in dieci o più i posti hanno due cifre.
static func _in_dieci() -> bool:
	return Arena.nomi_per(Arena.mappa).size() >= 9


func _riga(p: Penna, r: Dictionary, base: float) -> void:
	var tu := bool(r.get("tu", false))
	var stile := Visiera.S_FORTE if tu else S_RIGA
	p.scritta("%d" % int(r["posizione"]), 120, base, 13.5, stile, Visiera.ORO if tu else Visiera.TESTO,
			Penna.SINISTRA, true)
	var nomi := 142.0 if _in_dieci() else 134.0
	var fin_qui := nomi + p.scritta(Esito.nome(String(r["nome"])), nomi, base, 13.5, stile, Visiera.BIANCO, Penna.SINISTRA, true)
	if bool(r.get("cerca_la_dorata", false)):
		# Ha tutti i colori: la palla dorata accanto al nome, finché dura.
		p.tondo(fin_qui + 9.0, base - 4.6, 6.2, Visiera.GOMMA)
		p.tondo(fin_qui + 9.0, base - 4.6, 4.6, Visiera.ORO)
	p.scritta(Comandi.valore_di(r), 226, base, 13.5, stile, Visiera.BIANCO, Penna.DESTRA, true)


## I potenziamenti che hai, sotto l'orologio: la tacca nel suo colore, il nome e i secondi.
func _effetti(p: Penna, m: float) -> void:
	if effetti.is_empty():
		return
	var tutto := 0.0
	for voce: Dictionary in effetti:
		tutto += 26.0 + p.larga(String(voce["testo"]), 13.5, Visiera.S_FORTE) + 14.0
	var x := m - (tutto - 14.0) * 0.5
	for voce: Dictionary in effetti:
		p.tacca(x, 66, 20, 9, true, voce["colore"])
		x += 26.0
		x += p.scritta(String(voce["testo"]), x, 75, 13.5, Visiera.S_FORTE, Visiera.BIANCO, Penna.SINISTRA, true) + 14.0


## Le sette palle della PALLA, sotto i tuoi punti: vuota, segnata (piena), in mano (piena e più grande, col bordo
## bianco). `pallini`: 0 niente, 1 segnata, 2 portata, 3 segnata e portata.
func _pallini(p: Penna) -> void:
	for i in pallini.size():
		var x := 752.0 - 18.0 * (pallini.size() - i) + 4.0
		var stato := int(pallini[i])
		var colore: Color = colori_pallini[i] if i < colori_pallini.size() else Visiera.BIANCO
		if stato & 2:
			var forma := Visiera.sagoma(p.riquadro(x - 1.5, 37, 17, 13))
			p.pieno(forma, colore)
			p.bordo(forma, Visiera.BIANCO, 2.0)
		else:
			p.tacca(x, 39, 14, 9, stato & 1 != 0, colore)
			if stato == 0:
				p.bordo(Visiera.sagoma(p.riquadro(x, 39, 14, 9)), colore, 1.5)


func _corpo_dell_annuncio(p: Penna) -> float:
	# Le scritte lunghe si stringono un poco invece di finire sopra il tuo posto.
	var larga := p.larga(_testo, 22, Visiera.S_TITOLO)
	return 22.0 if larga <= 380.0 else maxf(22.0 * 380.0 / larga, 15.0)


func _largo_l_annuncio(p: Penna) -> float:
	return maxf(p.larga(_testo, _corpo_dell_annuncio(p), Visiera.S_TITOLO), p.larga(_dettaglio_testo, 15, Visiera.S_NOME)) + 56.0


func _alto_l_annuncio() -> float:
	return ANNUNCIO_ALTO if _dettaglio_testo == "" else ANNUNCIO_CON_DETTAGLIO


func _disegna_l_annuncio() -> void:
	if _testo == "":
		return
	var p := Penna.new(_annuncio, _u)
	var corpo := _corpo_dell_annuncio(p)
	var w := _largo_l_annuncio(p)
	var m := _mezzo()
	var forma := Visiera.sagoma(p.riquadro(m - w * 0.5, ANNUNCIO_Y, w, _alto_l_annuncio()))
	p.pieno(forma, Color(Visiera.GOMMA, 0.74))
	p.bordo(forma, Visiera.ORO, 2.0)
	p.scritta(_testo, m, ANNUNCIO_Y + 21.0 + corpo * 0.36, corpo, Visiera.S_TITOLO, Visiera.BIANCO, Penna.CENTRO)
	if _dettaglio_testo != "":
		p.scritta(_dettaglio_testo, m, ANNUNCIO_Y + 47.0, 15, Visiera.S_NOME, Visiera.BIANCO, Penna.CENTRO)
	p.posa()


func _disegna_il_consiglio() -> void:
	if _consigliato.is_empty():
		return
	var p := Penna.new(_consiglio, _u)
	var via := _vita_fatto > 0.0
	var posto := posto_del_consiglio(p, _consigliato, Visiera.largo(size))
	var m := posto.x
	var w := posto.y
	var k := posto.z
	var forma := Visiera.sagoma(p.riquadro(m - w * 0.5, CONSIGLIO_Y, w, CONSIGLIO_ALTO))
	p.pieno(forma, Visiera.ORO if via else Color(Visiera.GOMMA, 0.78))
	p.bordo(forma, Visiera.GOMMA if via else Visiera.CONTORNO, 2.0)
	var tasto := String(_consigliato[2])
	if tasto != "":
		var x := m - w * 0.5 + 14.0 + CONSIGLIO_TASTO
		var y := CONSIGLIO_Y + CONSIGLIO_ALTO * 0.5
		p.anello(x, y, CONSIGLIO_TASTO, Visiera.SULL_ORO if via else TastiVisiera.FILO, 1.6)
		TastiVisiera.segno(p, tasto, x, y, CONSIGLIO_TASTO / float(TastiVisiera.POSTI[tasto][1]), Visiera.SULL_ORO if via else Visiera.BIANCO)
		m += CONSIGLIO_COL_TASTO * 0.5
	p.scritta(_consigliato[0], m, CONSIGLIO_Y + 23.0, 15 * k, Visiera.S_NOME, Visiera.SULL_ORO if via else Visiera.BIANCO, Penna.CENTRO)
	p.scritta(_consigliato[1], m, CONSIGLIO_Y + 41.0, 13.5 * k, Visiera.S_DESCRIZIONE,
			Visiera.SULL_ORO if via else Visiera.TESTO, Penna.CENTRO)
	p.posa()


## Dove sta la targa del consiglio: il suo mezzo, quant'è larga, e di quanto si stringono le lettere. In mezzo allo schermo
## se ci sta; se no in mezzo ai due pollici, e solo se serve ancora un poco più piccola (a 667 × 375 la più lunga perde due
## decimi di punto).
static func posto_del_consiglio(p: Penna, detto: Array, largo: float) -> Vector3:
	var aria := 52.0 if detto.size() < 3 or detto[2] == "" else 52.0 - 14.0 + CONSIGLIO_COL_TASTO
	var parole := maxf(p.larga(detto[0], 15, Visiera.S_NOME), p.larga(detto[1], 13.5, Visiera.S_DESCRIZIONE))
	var fra := TastiVisiera.fra_i_pollici(largo)
	var k := minf((fra.y - fra.x - aria) / parole, 1.0)
	var w := parole * k + aria
	return Vector3(clampf(largo * 0.5, fra.x + w * 0.5, fra.y - w * 0.5), w, k)


func _disegna_la_parola() -> void:
	if _grande == "":
		return
	var p := Penna.new(_parola, _u)
	var m := _mezzo()
	var base := _base_della_parola()
	var larga := p.scritta(_grande, m, base, _corpo_che_ci_sta(p), Visiera.S_TITOLO, Visiera.BIANCO, Penna.CENTRO, true)
	# La doppia riga corre da sinistra a destra mentre la parola entra.
	var corre := smoothstep(0.0, 0.24, _durata_grande - _vita_grande)
	p.righe(m - larga * 0.5, m - larga * 0.5 + larga * corre, base + 8.0)
	if _dettaglio != "":
		p.scritta(_dettaglio, m, base + 31.0, 15 if _corpo_grande <= PAROLA_CORPO else 20, Visiera.S_NOME, Visiera.BIANCO,
				Penna.CENTRO, true)
	p.posa()
