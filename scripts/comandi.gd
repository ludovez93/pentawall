class_name Comandi
extends CanvasLayer

## I comandi per il pollice, e il poco di interfaccia che serve al poligono.
##
## Schema: pollice sinistro sulla metà sinistra dello schermo per muoversi (la
## leva compare dove si appoggia il dito, non in un punto fisso), pollice destro
## sulla metà destra per mirare. Un tocco destro che non trascina è un colpo, e
## c'è comunque il pulsante FUOCO per chi preferisce.
##
## Tutto è ancorato ai bordi e mai a coordinate fisse: sul telefono lo schermo è
## più largo di quello di prova e i pulsanti devono restare sotto il pollice.

signal colore_richiesto
signal camera_richiesta
signal sfida_richiesta
signal livello_richiesto
## I due della partita (blocco C): il podio li accende, e la scena decide cosa
## vuol dire ricominciare o uscire.
signal rigioca_richiesta
signal uscita_richiesta
## Il pulsante LANCIA della PALLA (tappa 11, blocco D2).
signal lancio_richiesto

## **Il vestito del misto 1** (tappa 11, blocco C3a): lamelle navy inclinate, cifre in
## oro, il quadrato del posto oro, argento, bronzo. I numeri sono le misure del disegno
## approvato, sulla tela alta 720 (sul telefono 854 x 390 punti diventano 1576 x 720).
const NAVY := Color("0f1b3d")
const NAVY_CHIARO := Color("2a3a66")
const ORO := Color("ffc42e")
const ARGENTO := Color("c8d0dc")
const BRONZO := Color("b87333")
const ROSSO_FUOCO := Color("f2423b")
## Quanto pende una lamella: 0,20 sono circa undici gradi, tutte nello stesso verso.
const OBLIQUO := 0.20

const RAGGIO_LEVA := 96.0
const ZONA_MORTA := 12.0
const SOGLIA_TRASCINAMENTO := 16.0  ## pixel oltre i quali un tocco è mira, non colpo
const TEMPO_COLPO := 0.28           ## secondi entro cui un tocco breve vale come colpo
const SENSIBILITA := 0.0034

## La seconda colonna di pulsanti, quella che riempie la scena: a sinistra della
## prima e più in alto di SALTA, così non si accavalla con niente.
const COLONNA_SCENA := -300.0
const ALTEZZA_SCENA := -330.0
const PASSO_SCENA := -94.0

var _dito_sinistro := -1
var _dito_destro := -1
var _centro_leva := Vector2.ZERO
var _punta_leva := Vector2.ZERO
## Dove stava il pollice destro l'ultima volta che l'abbiamo visto. Lo teniamo
## noi invece di fidarci di `evento.relative`: sulla pagina web Godot 4.7.2
## misura quello scarto contro l'ultima posizione **dell'altro dito**, e con
## due pollici giù la visuale saltava di mezzo giro (LEARNED.md § 21).
var _punto_destro := Vector2.ZERO
var _movimento := Vector2.ZERO
var _mira := Vector2.ZERO
var _fuoco := false
var _salto := false
var _schivata := false
var _percorso_destro := 0.0
var _tempo_destro := 0.0

var _disegno: Control
var _riga_alta: Label
var _riga_bassa: Label
## L'annuncio è una lamella con dentro un testo a colori: il numero in oro vuole un
## pezzo di testo colorato da solo, e una Label tinge tutto o niente.
var _pannello_avviso: PanelContainer
var _avviso: RichTextLabel
var _testo_avviso := ""
var _tempo_avviso := 0.0
var _bottone_sfida: Button
var _bottone_livello: Button
var _pulsanti_di_scena := 0
var _classifica: VBoxContainer
var _righe_classifica: Array[Dictionary] = []
## Gli stili della colonna, fatti una volta sola all'apertura.
var _stile_riga: StyleBoxFlat
var _stile_riga_tua: StyleBoxFlat
var _stili_quadrato: Array[StyleBoxFlat] = []

## **Il colpo che si vede** (tappa 7, blocco B). Tre cose, tutte brevi: il
## marcatore sul mirino quando un colpo va a segno, la vignetta rossa sul bordo da
## cui arriva un colpo incassato, e i numeri che salgono dal punto d'impatto.
## Il marcatore durava 0,16 s, sottile e nel solo colore del dardo: sui muri rossi e arancioni
## della palestra non si vedeva (tappa 12, D3, scatti a 3× del 12/11/2026).
const DURATA_MARCATORE := 0.3
const DURATA_VIGNETTA := 0.55
const VITA_ETICHETTA := 1.0
const SALTO_ETICHETTA := 0.55
const DURATA_SALTO := 0.14
const SALITA_ETICHETTA := 70.0   ## punti di schermo percorsi salendo
const ETICHETTE_IN_RISERVA := 6  ## costruite all'apertura, mai in partita

var _marcatore := 0.0
var _vignetta := 0.0
var _verso_vignetta := Vector2(0, 1)
## `{"etichetta": Label, "punto": Vector3, "vita": float}`
var _etichette_volanti: Array[Dictionary] = []
## In GARA i colpi non fanno punti (tappa 11, blocco D1): l'etichetta che sale dal colpo
## dice che l'hai fermato, non quanto vale.
var senza_punti := false
## La freccia sul bordo dello schermo: dove sta la prossima bandiera quando non la vedi.
## `Vector3.INF`: spenta.
var _freccia_meta := Vector3.INF
var _freccia_colore := Color.WHITE
var _freccia_testo := ""
## La bandiera è nello schermo ma dietro un muro: al posto della freccia, il segnalino.
var _freccia_coperta := false
## La PALLA (tappa 11, blocco D2): il pulsante LANCIA, e i sette pallini in alto — `0`
## niente, `1` segnata, `2` portata, `3` segnata e portata. Vuoto: spenti.
var _lancia: Button
var _colore_lancia := Color.WHITE
var _anello_lancia: Panel
var _pallini: Array = []
var _colori_pallini: Array = []
const MARGINE_FRECCIA := 110.0
## La lamella dei sette pallini della PALLA: quanto è larga, e quindi quanto si sposta
## la posizione per farle posto.
const LARGO_PALLINI := 212.0
## Di quanti punti di schermo l'etichetta parte sopra il colpo: grande (tappa 11), la
## scritta coprirebbe chi l'ha preso.
var _alza_etichette := 70.0 if Aspetto.corpi_a_cartone() else 26.0
var _prossima_etichetta := 0
var _quota_ricarica := 0.0
var _tasto_fuoco: Button
## Il tasto della schivata (tappa 15, blocco B): il suo anello, quanto manca alla ricarica
## (da uno appena usata a zero) e il guizzo di quando torna pronta.
var _tasto_schivata: Button
var _arco_schivata: Control
var _quota_schivata := 0.0
var _guizzo_schivata := 0.0

## **La parola grande** (tappa 14, blocco F). Il sorpasso e i punti doppi presi da te non
## sono più una riga nella lamella: sono una parola sola, in oro col bordo navy, nella
## fascia alta fra il cronometro e il mirino. Salta fuori grande una volta e mezza, torna
## alla sua misura e sfuma negli ultimi tre decimi. Il cartello di sempre le lascia il
## posto, e `testo_annunciato()` continua a dire il testo di prima: lo leggono i collaudi
## e il pilota.
const PAROLE := {"SEI PRIMO": "SEI PRIMO!", "PUNTI DOPPI!": "DOPPIO!"}
const DURATA_PAROLA := 1.5
const SFUMA_PAROLA := 0.3
const SALTO_PAROLA := 0.5
const DURATA_SALTO_PAROLA := 0.16
## Quanto è alta: in partita le maiuscole sono 91 punti su 720, un ottavo dello schermo
## (la misura di «YOU WIN» nella pubblicità di riferimento); alla festa del podio, dove
## mirino ed etichette dei punti non ci sono, di più.
const PAROLA_IN_PARTITA := 130
const PAROLA_DEL_PODIO := 170
## La quota della cima delle maiuscole: sotto la lamella del cronometro, che finisce a 78.
const CIMA_PAROLA := 96.0
## Nel Bebas le maiuscole sono alte sette decimi del corpo, e il bordo è un diciottesimo.
const MAIUSCOLA := 0.7
const BORDO_PAROLA := 0.055
## **La striscia** sotto la parola: la faccia e il nome di chi ha fatto la cosa. Il piano
## la voleva in basso al centro, ma lì c'è la schiena di chi gioca col suo numero.
const STRISCIA_IN_PARTITA := 48.0
const STRISCIA_DEL_PODIO := 60.0
## Le sei facce: fotografie dei corpi a cartone, fatte con `tools/scatti_facce.gd`.
const FACCIA := "res://assets/ui/faccia_%s.png"

var _parola: Label
var _tempo_parola := 0.0
var _durata_parola := 0.0
var _parola_larga := 0.0
var _parola_alta := 0.0
var _scaldo_parola := 0
var _striscia: PanelContainer
var _riquadro_faccia: PanelContainer
var _faccia: TextureRect
var _nome_striscia: Label
var _dettaglio_striscia: Label
## La festa del podio: quello che ha spento, per riaccendere solo quello.
var _in_festa := false
var _spenti_dalla_festa: Array[CanvasItem] = []
static var _facce := {}


func _ready() -> void:
	layer = 10
	_costruisci()


func _process(delta: float) -> void:
	if _dito_destro != -1:
		_tempo_destro += delta
	if _tempo_avviso > 0.0:
		_tempo_avviso -= delta
		_pannello_avviso.modulate.a = clampf(_tempo_avviso, 0.0, 1.0)
		if _tempo_avviso <= 0.0:
			_testo_avviso = ""
			_avviso.text = ""
			_pannello_avviso.visible = false
	if _tempo_fischio > 0.0:
		_tempo_fischio -= delta
		_fischio.modulate.a = clampf(_tempo_fischio / 0.5, 0.0, 1.0)
		if _tempo_fischio <= 0.0:
			_fischio.text = ""
	if _tempo_parola > 0.0:
		_tempo_parola -= delta
		if _tempo_parola <= 0.0:
			_spegni_la_parola()
		else:
			_anima_la_parola()
	elif _scaldo_parola > 0:
		_scaldo_parola -= 1
		if _scaldo_parola == 0:
			_parola.visible = false
	_marcatore = maxf(_marcatore - delta, 0.0)
	_vignetta = maxf(_vignetta - delta, 0.0)
	if _guizzo_schivata > 0.0:
		_guizzo_schivata = maxf(_guizzo_schivata - delta, 0.0)
		_tasto_schivata.scale = Vector2.ONE * (1.0
				+ (GUIZZO_SCHIVATA - 1.0) * sin(PI * _guizzo_schivata / DURATA_GUIZZO))
	_muovi_le_etichette(delta)
	if _coda_avviso.visible and _pannello_avviso.visible:
		_coda_avviso.queue_redraw()
	var voluto := 1.0 if _segno_punto != Vector3.INF and _segno_chi == _segno_visto else 0.0
	_segno_quota = move_toward(_segno_quota, voluto,
			delta / (SEGNO_APPARE if voluto > 0.0 else SEGNO_SPARISCE))
	_segno_stretto = move_toward(_segno_stretto,
			1.0 if _segno_sopra and _quota_ricarica <= 0.0 else 0.0, delta / SEGNO_STRINGE)
	_disegno.queue_redraw()


## **Il segno d'anticipo** (tappa 15, blocco A; forma di Fable, 22/12/2026): un anello bianco
## e vuoto, la sede del mirino, davanti all'avversario che corre — il mirino va lì dentro.
## Una fila di pallini lime lo lega a chi indica: il lime dice di chi è, il bianco a chi
## serve. Quando il colpo andrebbe a segno diventa del colore del dardo e si stringe.
## Glielo dice chi gioca a ogni fotogramma (`Giocatore._cerca_il_segno`).
const SEGNO_RAGGIO := 30.0      ## punti della tela: il foro contiene tutto il mirino
const SEGNO_APPARE := 0.12
const SEGNO_SPARISCE := 0.10
const SEGNO_STRINGE := 0.08
const SEGNO_ORA := Color("ff731a")
const SEGNO_FILO := Color("99ff3d")
const SEGNO_LARGO_DAI_TASTI := 37.0
var _segno_punto := Vector3.INF
var _segno_chi: Node3D = null
var _segno_sopra := false
## Quello che si sta disegnando: chi cambia avversario si spegne e si riaccende, non scivola.
var _segno_visto: Node3D = null
var _segno_dove := Vector2.INF
var _segno_quota := 0.0
var _segno_stretto := 0.0


func segno_d_anticipo(punto: Vector3, chi: Node3D, sopra: bool) -> void:
	_segno_punto = punto
	_segno_chi = chi
	_segno_sopra = sopra
	if chi != null and chi != _segno_visto and _segno_quota <= 0.0:
		_segno_visto = chi


## Dove si vede adesso, sulla tela; `Vector2.INF` se non si vede. Serve anche al pilota.
func dove_il_segno() -> Vector2:
	if _segno_punto == Vector3.INF or _segno_chi != _segno_visto or _disegno == null:
		return Vector2.INF
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.is_position_behind(_segno_punto):
		return Vector2.INF
	var punto := camera.unproject_position(_segno_punto)
	if not Rect2(Vector2.ZERO, _disegno.size).grow(-SEGNO_RAGGIO).has_point(punto):
		return Vector2.INF
	for tasto: Button in [_tasto_fuoco, _lancia, _tasto_schivata]:
		if tasto != null and tasto.visible \
				and tasto.get_global_rect().grow(SEGNO_LARGO_DAI_TASTI).has_point(punto):
			return Vector2.INF
	return punto


func _disegna_il_segno() -> void:
	var dove := dove_il_segno()
	if dove != Vector2.INF:
		_segno_dove = dove
	elif _segno_punto != Vector3.INF and _segno_chi == _segno_visto:
		return
	if _segno_quota <= 0.0 or _segno_dove == Vector2.INF:
		return
	var navy := Color(NAVY.r, NAVY.g, NAVY.b, _segno_quota)
	var camera := get_viewport().get_camera_3d()
	if dove != Vector2.INF and camera != null and is_instance_valid(_segno_visto):
		var petto := camera.unproject_position(_segno_visto.global_position + Vector3(0, 0.95, 0))
		var libero := petto.distance_to(dove) - SEGNO_RAGGIO
		var quanti := clampi(int(libero / 30.0), 0, 4)
		for i in quanti:
			var qui := petto.move_toward(dove, libero * (float(i) + 0.5) / float(quanti))
			_disegno.draw_circle(qui, 5.6, navy)
			_disegno.draw_circle(qui, 3.7, Color(SEGNO_FILO, _segno_quota))
	var raggio := lerpf(SEGNO_RAGGIO, SEGNO_RAGGIO - 3.0, _segno_stretto) \
			* lerpf(1.4, 1.0, _segno_quota)
	var tratto := lerpf(4.6, 7.4, _segno_stretto)
	var tinta := Color.WHITE.lerp(SEGNO_ORA, _segno_stretto)
	tinta.a = _segno_quota
	_disegno.draw_arc(_segno_dove, raggio, 0.0, TAU, 48, navy, tratto + 5.6, true)
	_disegno.draw_arc(_segno_dove, raggio, 0.0, TAU, 48, tinta, tratto, true)


## **L'anello della ricarica** (tappa 14): quanto manca al prossimo colpo, da uno appena
## sparato a zero. Lo dice chi gioca a ogni fotogramma; lo disegna `_disegna`, attorno al
## tasto rosso — un arco bianco che si chiude in senso orario, e sparisce quando è pronto.
func ricarica(quota: float) -> void:
	_quota_ricarica = clampf(quota, 0.0, 1.0)


func quota_ricarica() -> float:
	return _quota_ricarica


## **Il tasto della schivata** (tappa 15, blocco B; misure di Fable, 22/12/2026): tondo da
## 120 nella diagonale fra SALTA e LANCIA, navy, con l'icona bianca. In ricarica si spegne
## a metà e un arco bianco gli gira nell'anello di dentro; quando è pronto fa un guizzo.
## Scatta quando il dito **scende**, non quando si alza come gli altri: chi schiva lo fa
## perché il dardo sta arrivando.
const LATO_SCHIVATA := 120.0
const POSTO_SCHIVATA := Vector2(-306, -274)
const SPENTA_SCHIVATA := 0.6    ## quanto resta del corpo in ricarica: dal 92 al 55 %
const ICONA_SPENTA := 0.4
const TRATTO_SCHIVATA := 5.0
const GUIZZO_SCHIVATA := 1.12
const DURATA_GUIZZO := 0.12


func _costruisci_la_schivata() -> void:
	var misura := Vector2(LATO_SCHIVATA, LATO_SCHIVATA)
	_tasto_schivata = _pulsante("", POSTO_SCHIVATA, misura, NAVY,
			func() -> void: _schivata = true)
	_tasto_schivata.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	_tasto_schivata.set_meta("nome", "SCHIVATA")
	_tasto_schivata.pivot_offset = misura * 0.5
	for stato in ["normal", "hover", "focus"]:
		_tasto_schivata.add_theme_stylebox_override(stato, _tondo(NAVY, 0.92, LATO_SCHIVATA))
	_tasto_schivata.add_theme_stylebox_override("pressed", _tondo(NAVY, 1.0, LATO_SCHIVATA))
	_tasto_schivata.icon = load(ICONA_SCHIVATA)
	_tasto_schivata.expand_icon = true
	_tasto_schivata.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tasto_schivata.add_theme_constant_override("icon_max_width", int(LATO_SCHIVATA * 0.62))
	_tasto_schivata.add_child(_anello(LATO_SCHIVATA, NAVY_CHIARO))
	_arco_schivata = Control.new()
	_arco_schivata.set_anchors_preset(Control.PRESET_FULL_RECT)
	_arco_schivata.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arco_schivata.draw.connect(_disegna_la_ricarica_della_schivata)
	_tasto_schivata.add_child(_arco_schivata)


func _disegna_la_ricarica_della_schivata() -> void:
	if _quota_schivata <= 0.0:
		return
	# L'anello è largo sei punti e comincia a sei dal bordo: l'arco gli corre in mezzo.
	_arco_schivata.draw_arc(Vector2.ONE * LATO_SCHIVATA * 0.5, LATO_SCHIVATA * 0.5 - 9.0,
			-PI * 0.5, -PI * 0.5 + TAU * (1.0 - _quota_schivata), 64, Color.WHITE, TRATTO_SCHIVATA, true)


## Quanto manca alla prossima schivata, da uno appena usata a zero. Lo dice chi gioca a
## ogni fotogramma.
func ricarica_schivata(quota: float) -> void:
	quota = clampf(quota, 0.0, 1.0)
	if _tasto_schivata == null or quota == _quota_schivata:
		_quota_schivata = quota
		return
	if quota > 0.0 and _quota_schivata <= 0.0:
		_tasto_schivata.self_modulate.a = SPENTA_SCHIVATA
		_accendi_l_icona_della_schivata(ICONA_SPENTA)
	elif quota <= 0.0:
		_tasto_schivata.self_modulate.a = 1.0
		_accendi_l_icona_della_schivata(1.0)
		_guizzo_schivata = DURATA_GUIZZO
	_quota_schivata = quota
	_arco_schivata.queue_redraw()


## L'icona la disegna il tasto, che in ricarica è già spento di suo: il colore toglie il resto.
func _accendi_l_icona_della_schivata(quanto: float) -> void:
	var tinta := Color(1, 1, 1, minf(quanto / _tasto_schivata.self_modulate.a, 1.0))
	for stato in ["icon_normal_color", "icon_hover_color", "icon_focus_color",
			"icon_pressed_color", "icon_hover_pressed_color"]:
		_tasto_schivata.add_theme_color_override(stato, tinta)


func quota_schivata() -> float:
	return _quota_schivata


## **Le tue tacche** (tappa 15, blocco C; misure di Fable, 22/12/2026): quanti colpi reggi
## ancora, sotto la targa in alto a destra e in coda a «COLPITO DA …». Bianche le tue —
## quelle degli altri sono lime, il colore degli avversari — e l'ultima è rossa e pulsa.
const TACCA_MIA := Vector2(40, 13)
const TACCA_AVVISO := Vector2(26, 11)
const FRA_TACCHE := 7.0
const SOTTO_LA_TARGA := 90.0
const PULSA := 2.0              ## volte al secondo
## Nello SCONTRO i punti nascono più in alto: a dodici metri coprivano le tacche di chi è
## stato colpito proprio mentre una lampeggia.
const SOPRA_LE_TACCHE := 34.0
var _tacche := -1
var _tacche_avviso := -1
var _coda_avviso: Control


## Quante te ne restano; -1 le spegne (gara, palla, partita chiusa).
func tacche(quante: int) -> void:
	_tacche = quante


func tacche_mostrate() -> int:
	return _tacche


static func _larghe_le_tacche(misura: Vector2) -> float:
	return misura.x * float(Arena.COLPI_PER_USCIRE) + FRA_TACCHE * float(Arena.COLPI_PER_USCIRE - 1)


func _disegna_tre_tacche(tela: Control, da: Vector2, misura: Vector2, quante: int) -> void:
	for i in Arena.COLPI_PER_USCIRE:
		var pezzo := Rect2(da + Vector2(float(i) * (misura.x + FRA_TACCHE), 0.0), misura)
		if i >= quante:
			tela.draw_rect(pezzo, Color(NAVY.r, NAVY.g, NAVY.b, 0.7))
			tela.draw_rect(pezzo, NAVY_CHIARO, false, 2.0)
			continue
		var tinta := Color.WHITE
		if quante == 1:
			tinta = ROSSO_FUOCO.lerp(Color.WHITE,
					0.45 * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.001 * TAU * PULSA)))
		tela.draw_rect(pezzo.grow(3.0), NAVY)
		tela.draw_rect(pezzo, tinta)


## Dove stanno le tue sullo schermo: vuoto se spente. Lo guarda anche il collaudo.
func posto_delle_tacche() -> Rect2:
	if _tacche < 0:
		return Rect2()
	var largo := _larghe_le_tacche(TACCA_MIA)
	return Rect2(_disegno.size.x - 27.0 - largo, SOTTO_LA_TARGA, largo, TACCA_MIA.y)


## Il marcatore sul mirino: un colpo è andato a segno.
func segna_il_colpo() -> void:
	_marcatore = DURATA_MARCATORE


## Un colpo incassato, e da che parte dello schermo è arrivato (destra positiva,
## giù positivo: davanti è in alto, dietro in basso).
func colpo_incassato_da(verso: Vector2) -> void:
	_vignetta = DURATA_VIGNETTA
	_verso_vignetta = verso if verso.length_squared() > 0.01 else Vector2(0, 1)


## I punti che salgono dal punto d'impatto: «+50 · DI SPONDA». Le etichette sono
## sei, in riserva; la settima riusa la più vecchia.
func punti_dal_mondo(dove: Vector3, punti: int, muri: int, bonus := false) -> void:
	scritta_dal_mondo(dove,
			TESTO_FERMATO if senza_punti and not bonus else testo_del_colpo(punti, muri, bonus))


## Una scritta qualunque che sale da un punto del mondo: i punti di un colpo, o una pillola.
func scritta_dal_mondo(dove: Vector3, testo: String) -> void:
	if _etichette_volanti.is_empty():
		return
	var voce: Dictionary = _etichette_volanti[_prossima_etichetta]
	_prossima_etichetta = (_prossima_etichetta + 1) % _etichette_volanti.size()
	voce["punto"] = dove
	voce["vita"] = VITA_ETICHETTA
	var etichetta: Label = voce["etichetta"]
	etichetta.text = testo
	etichetta.visible = true
	etichetta.modulate.a = 1.0
	# Al suo posto subito, non al prossimo giro: il colpo arriva dopo il giro dei comandi,
	# e per un fotogramma l'etichetta si vedeva dov'era rimasta (la prima volta nell'angolo
	# in alto a sinistra, sopra l'ESCI: visto nella striscia del sorpasso, 15/11/2026).
	_muovi_le_etichette(0.0)


## Il testo del colpo. Dice **di sponda**, non quanti muri: dal 05/10/2026 un colpo di
## sponda vale uguale con una o con cinque (DECISIONI.md § 20). Un bersaglio bonus vale il
## suo numero comunque lo si prenda, e dice solo quello (tappa 11, blocco F).
static func testo_del_colpo(punti: int, muri: int, bonus := false) -> String:
	if bonus:
		return "+%d · BERSAGLIO" % punti
	return ("+%d · DIRETTO" if muri <= 0 else "+%d · DI SPONDA") % punti


## L'etichetta del colpo a segno in GARA: chi l'incassa torna alla sua ultima bandiera.
const TESTO_FERMATO := "FERMATO!"


## L'annuncio grosso del colpo, al centro: «DIRETTO · 25», «DI SPONDA · 50».
static func annuncio_del_colpo(punti: int, muri: int) -> String:
	return ("DIRETTO · %d" if muri <= 0 else "DI SPONDA · %d") % punti


## Le etichette seguono il punto del mondo fotogramma per fotogramma, salendo e
## sfumando. La camera proietta nel rettangolo visibile della finestra, che con la
## tela stirata è già la misura in cui vivono i controlli (854 × 390 sul telefono
## diventano 1576 × 720 per tutti e due): nessuna trasformazione in mezzo. Con una
## in più l'etichetta finiva dieci schermi più in là — visto dal collaudo.
func _muovi_le_etichette(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	for voce in _etichette_volanti:
		if float(voce["vita"]) <= 0.0:
			continue
		voce["vita"] = float(voce["vita"]) - delta
		var etichetta: Label = voce["etichetta"]
		if float(voce["vita"]) <= 0.0 or camera == null \
				or camera.is_position_behind(voce["punto"]):
			etichetta.visible = false
			continue
		var quota := 1.0 - float(voce["vita"]) / VITA_ETICHETTA
		var dove: Vector2 = camera.unproject_position(voce["punto"])
		etichetta.position = dove - etichetta.size * 0.5 \
				- Vector2(0.0, _alza_etichette + SALITA_ETICHETTA * quota
				+ (SOPRA_LE_TACCHE if _tacche >= 0 else 0.0))
		etichetta.modulate.a = clampf((1.0 - quota) * 2.2, 0.0, 1.0)
		# I punti saltano (tappa 14): nascono grandi una volta e mezza e tornano alla loro
		# misura in poco più di un decimo di secondo.
		var eta := VITA_ETICHETTA - float(voce["vita"])
		etichetta.pivot_offset = etichetta.size * 0.5
		etichetta.scale = Vector2.ONE * (1.0 + SALTO_ETICHETTA * (1.0 - smoothstep(0.0, DURATA_SALTO, eta)))
		# **Due scritte non si coprono mai** (tappa 14): il cartello al centro ha il suo
		# posto, e un'etichetta dei punti che ci finirebbe sopra passa sotto di lui. Era
		# «SEI PRIMO» sopra «+25 · DIRETTO», nello stesso colpo che porta in testa. Lo
		# stesso con la parola grande e la sua striscia.
		var ingombro := _ingombro_delle_scritte()
		if ingombro.has_area() and ingombro.intersects(etichetta.get_global_rect()):
			etichetta.global_position.y = ingombro.end.y
	_zittisci_i_nomi_sotto(camera)


## Quanto tace un nome che finisce sotto una scritta. Si rinnova a ogni fotogramma finché
## la scritta è lì; dopo, il nome torna in un decimo di secondo.
const NOME_SOTTO_UNA_SCRITTA := 0.1


## **Due scritte non si coprono mai**, nemmeno coi nomi sopra le teste. Il nome di chi è
## stato colpito taceva già; quello di chi gli stava accanto no, e il «+25 · DIRETTO» ci
## passava sopra: QUARZO accanto a BRACE, nei fogli e3 ed f1 della tappa 14 (15/11/2026).
## Ora tace ogni nome che finirebbe sotto un'etichetta dei punti o sotto la parola grande.
func _zittisci_i_nomi_sotto(camera: Camera3D) -> void:
	if camera == null or not is_inside_tree():
		return
	var scritte: Array[Rect2] = []
	for voce in _etichette_volanti:
		var etichetta: Label = voce["etichetta"]
		if float(voce["vita"]) > 0.0 and etichetta.visible:
			# Un poco più larga: un nome che ci entra al prossimo fotogramma tace già adesso.
			scritte.append(etichetta.get_global_rect().grow(8.0))
	var ingombro := _ingombro_delle_scritte()
	if ingombro.has_area():
		scritte.append(ingombro)
	if scritte.is_empty():
		return
	for nodo in get_tree().get_nodes_in_group(Avversario.GRUPPO):
		var avversario := nodo as Avversario
		if avversario == null:
			continue
		var nome := avversario.rettangolo_del_nome(camera)
		if not nome.has_area():
			continue
		for scritta in scritte:
			if scritta.intersects(nome):
				avversario.zittisci_il_nome(NOME_SOTTO_UNA_SCRITTA)
				break


## Il posto che si prendono il cartello al centro, o la parola grande con la sua striscia:
## un rettangolo vuoto quando non c'è né l'uno né l'altra.
func _ingombro_delle_scritte() -> Rect2:
	if _pannello_avviso != null and _pannello_avviso.visible:
		return _pannello_avviso.get_global_rect().grow(6.0)
	if _parola == null or _tempo_parola <= 0.0:
		return Rect2()
	return ingombro_della_parola()


func _unhandled_input(evento: InputEvent) -> void:
	var meta := _disegno.size.x * 0.5

	if evento is InputEventScreenTouch:
		if evento.pressed:
			if evento.position.x < meta and _dito_sinistro == -1:
				_dito_sinistro = evento.index
				_centro_leva = evento.position
				_punta_leva = evento.position
			elif evento.position.x >= meta and _dito_destro == -1:
				_dito_destro = evento.index
				_punto_destro = evento.position
				_percorso_destro = 0.0
				_tempo_destro = 0.0
		else:
			if evento.index == _dito_sinistro:
				_dito_sinistro = -1
				_movimento = Vector2.ZERO
			elif evento.index == _dito_destro:
				# Tocco corto e fermo: è un colpo. Se ha trascinato, stava mirando.
				if _percorso_destro < SOGLIA_TRASCINAMENTO and _tempo_destro < TEMPO_COLPO:
					_fuoco = true
				_dito_destro = -1

	elif evento is InputEventScreenDrag:
		if evento.index == _dito_sinistro:
			_punta_leva = evento.position
			var scarto := _punta_leva - _centro_leva
			if scarto.length() < ZONA_MORTA:
				_movimento = Vector2.ZERO
			else:
				_movimento = scarto.limit_length(RAGGIO_LEVA) / RAGGIO_LEVA
		elif evento.index == _dito_destro:
			# Lo scarto se lo calcola il gioco, da dove stava questo dito la
			# volta prima. `evento.relative` sulla pagina web è quello sbagliato.
			var passo: Vector2 = evento.position - _punto_destro
			_punto_destro = evento.position
			_percorso_destro += passo.length()
			_mira += passo * SENSIBILITA


## Lo scarto della leva, da −1 a 1. La y è positiva verso il basso, come lo schermo.
func movimento() -> Vector2:
	return _movimento


## Quanto si è mirato dall'ultima lettura. Si consuma: chi la legge la azzera.
func mira_consumata() -> Vector2:
	var valore := _mira
	_mira = Vector2.ZERO
	return valore


func fuoco_richiesto() -> bool:
	var valore := _fuoco
	_fuoco = false
	return valore


func salto_richiesto() -> bool:
	var valore := _salto
	_salto = false
	return valore


func schivata_richiesta() -> bool:
	var valore := _schivata
	_schivata = false
	return valore


func scrivi_alto(testo: String) -> void:
	_riga_alta.text = testo


func scrivi_basso(testo: String) -> void:
	_riga_bassa.text = testo


## **Il fischio d'inizio**: 3 · 2 · 1 · VIA, al centro dello schermo e grande
## quanto serve. L'annuncio normale sta in alto ed è alto cinquantadue punti: per
## un conto alla rovescia è un sottotitolo, non un via.
func fischio(testo: String) -> void:
	if _fischio == null:
		# Senza scatola: il VIA è scritto sul campo, bianco col contorno navy (misto 1).
		_fischio = _etichetta(148, Color.WHITE, 10)
		_fischio.add_theme_font_override("font", carattere_titolo())
		_fischio.set_anchors_preset(Control.PRESET_CENTER)
		_fischio.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_fischio.grow_vertical = Control.GROW_DIRECTION_BOTH
		_fischio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_fischio.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_fischio.offset_left = -400
		_fischio.offset_right = 400
		_fischio.offset_top = -110
		_fischio.offset_bottom = 110
		add_child(_fischio)
	_fischio.text = testo
	_fischio.modulate.a = 1.0
	_tempo_fischio = 0.9


## **Il pulsante LANCIA** (tappa 11, blocco D2, la proposta approvata il 13/10/2026):
## compare accanto al fuoco solo quando porti una palla, nel colore di quella che parte; il
## fuoco resta il blaster, così chi porta può difendersi. Tondo come FUOCO e SALTA, sopra il
## fuoco.
func lancia(visibile: bool, colore := Color.WHITE) -> void:
	if _lancia == null:
		if not visibile:
			return
		_lancia = _pulsante("LANCIA", Vector2(-176, -334), Vector2(124, 124), NAVY,
				func() -> void: lancio_richiesto.emit())
		_lancia.set_meta("lancia", true)
		_lancia.add_theme_font_size_override("font_size", 30)
		# **Corpo navy, anello nel colore della palla** (LEARNED § 73, corretto il 25/10/2026):
		# pieno nel colore, con la palla rossa in mano LANCIA e FUOCO erano due tondi rossi
		# identici, e sotto il pollice davanti alla porta si sbagliava bottone. Il navy sta su
		# qualunque muro; il colore, che dice *quale* palla parte, è l'anello.
		for stato in ["normal", "hover", "focus"]:
			_lancia.add_theme_stylebox_override(stato, _tondo(NAVY, 0.92, 124))
		_lancia.add_theme_stylebox_override("pressed", _tondo(NAVY, 1.0, 124))
		_anello_lancia = _anello(124, colore)
		_lancia.add_child(_anello_lancia)
	if visibile and not colore.is_equal_approx(_colore_lancia):
		_colore_lancia = colore
		(_anello_lancia.get_theme_stylebox("panel") as StyleBoxFlat).border_color = colore
	_lancia.visible = visibile


func lancia_visibile() -> bool:
	return _lancia != null and _lancia.visible


func colore_del_lancio() -> Color:
	return _colore_lancia


## I sette pallini: uno per palla. Segnata, pieno nel suo colore; portata, bianco con
## l'anello del colore; né l'una né l'altra, navy chiaro.
func pallini(stati: Array, colori: Array = []) -> void:
	var c_erano := not _pallini.is_empty()
	_pallini = stati
	_colori_pallini = colori
	if c_erano != (not _pallini.is_empty()):
		_sistema_la_posizione()


## I sette pallini stanno nella loro lamella, in alto a destra accanto alla posizione:
## segnata, pieno nel colore; portata, l'anello acceso; nessuna delle due, navy chiaro.
## Si disegnano invece di costruirli perché sono sette tondi che cambiano ogni gol.
func _disegna_i_pallini() -> void:
	if _pallini.is_empty():
		return
	var alto := 60.0
	var sopra := 18.0
	var destra := _disegno.size.x - 24.0
	_disegna_unalamella(Rect2(destra - LARGO_PALLINI, sopra, LARGO_PALLINI, alto),
			Color(NAVY.r, NAVY.g, NAVY.b, 0.82))
	var passo := 28.0
	var y := sopra + alto * 0.5
	var x := destra - LARGO_PALLINI * 0.5 - passo * (float(_pallini.size()) - 1.0) * 0.5
	for i in _pallini.size():
		var colore: Color = _colori_pallini[i] if i < _colori_pallini.size() else Color.WHITE
		var stato := int(_pallini[i])
		var centro := Vector2(x + passo * float(i), y)
		if stato & 2:
			_disegno.draw_circle(centro, 10.0, Color.WHITE)
			_disegno.draw_arc(centro, 8.5, 0.0, TAU, 24, colore, 3.0, true)
		elif stato & 1:
			_disegno.draw_circle(centro, 10.0, colore)
		else:
			_disegno.draw_circle(centro, 10.0, NAVY_CHIARO)


## Una lamella disegnata a mano, per i pezzi che non sono nodi: stessa inclinazione
## degli StyleBox, cima verso destra.
func _disegna_unalamella(rett: Rect2, colore: Color) -> void:
	var pende := OBLIQUO * rett.size.y * 0.5
	_disegno.draw_colored_polygon(PackedVector2Array([
			Vector2(rett.position.x + pende, rett.position.y),
			Vector2(rett.end.x + pende, rett.position.y),
			Vector2(rett.end.x - pende, rett.end.y),
			Vector2(rett.position.x - pende, rett.end.y)]), colore)
	_disegno.draw_line(Vector2(rett.position.x + pende, rett.position.y + 1.0),
			Vector2(rett.end.x + pende, rett.position.y + 1.0),
			Color(ARGENTO.r, ARGENTO.g, ARGENTO.b, 0.5), 2.0)


## Il numero della bandiera coperta in un tondo nel suo colore, con la punta in giù verso
## il punto dove sta.
## Il disco navy col numero in oro, e attorno l'anello nel colore della bandiera: il
## colore dice quale bandiera è, il navy fa da fondo al numero su qualunque muro.
func _disegna_il_segnalino(dove: Vector2) -> void:
	var tondo := dove - Vector2(0, 46.0)
	var punta := PackedVector2Array([dove, tondo + Vector2(-16.0, 20.0), tondo + Vector2(16.0, 20.0)])
	_disegno.draw_colored_polygon(punta, Color(NAVY.r, NAVY.g, NAVY.b, 0.9))
	_disegno.draw_circle(tondo, 28.0, Color(NAVY.r, NAVY.g, NAVY.b, 0.9))
	_disegno.draw_arc(tondo, 28.0, 0.0, TAU, 32, _freccia_colore, 4.0, true)
	_numero_della_bandiera(tondo)


## L'annuncio grosso al centro, in una lamella: cosa è appena successo e quanto vale.
## **Le cifre sono oro**, il resto bianco (il disegno del misto 1, momenti 2 e 4).
## `dettaglio` serve solo agli annunci che diventano una parola grande: è quello che la
## striscia dice in oro accanto al nome («75 PUNTI»). `tacche` serve al colpo preso nello
## SCONTRO: quante te ne restano, disegnate in coda al testo; -1, niente.
func annuncia(testo: String, dettaglio := "", tacche := -1) -> void:
	_testo_avviso = testo
	_tacche_avviso = tacche
	_coda_avviso.visible = tacche >= 0
	_coda_avviso.queue_redraw()
	# Il sorpasso e i punti doppi presi da te sono una parola grande, non una riga
	# (tappa 14, blocco F): il cartello tace, il testo annunciato resta quello di sempre.
	if PAROLE.has(testo):
		_avviso.text = ""
		_pannello_avviso.visible = false
		_tempo_avviso = DURATA_PAROLA
		parola(String(PAROLE[testo]), DURATA_PAROLA, {"chi": "TU", "punti": dettaglio})
		return
	# Un cartello nuovo prende il posto della parola: due scritte non si coprono mai.
	_spegni_la_parola()
	_avviso.text = "[center]%s[/center]" % cifre_in_oro(testo)
	# Un testo a colori non dice da solo quanto è largo (la sua misura minima è zero, e
	# dentro una lamella finirebbe spezzato): la larghezza la misura il carattere.
	_avviso.custom_minimum_size.x = carattere_titolo().get_string_size(
			testo, HORIZONTAL_ALIGNMENT_LEFT, -1, 63).x + 4.0
	_pannello_avviso.visible = testo != ""
	_pannello_avviso.modulate.a = 1.0
	_tempo_avviso = 1.6


## Quello che l'annuncio dice adesso, senza i colori: lo leggono i collaudi.
func testo_annunciato() -> String:
	return _testo_avviso


## **La parola grande**, con la sua striscia. `striscia` dice di chi è la faccia (`chi`, il
## nome del concorrente), cosa c'è scritto accanto (`testo`: se manca, il nome) e, in oro,
## un numero (`punti`); vuota, niente striscia. `del_podio` è la misura della festa di
## fine partita. Una parola vuota la spegne.
func parola(testo: String, durata := DURATA_PAROLA, striscia := {}, del_podio := false) -> void:
	if testo == "":
		_spegni_la_parola()
		return
	var misura := PAROLA_DEL_PODIO if del_podio else PAROLA_IN_PARTITA
	var font := carattere_titolo()
	_parola_alta = float(misura) * MAIUSCOLA
	# Il bordo: nel motore la misura del contorno vale un quarto di punto per lato.
	var bordo := bordo_della_parola(misura)
	_parola.add_theme_font_size_override("font_size", misura)
	_parola.add_theme_constant_override("outline_size", int(round(bordo * 4.0)))
	_parola.text = testo
	# La riga è più alta delle maiuscole: si mette in modo che la loro cima stia a
	# `CIMA_PAROLA`, e da lì cresce quando salta fuori — in giù e ai lati, mai sul cronometro.
	var sopra := font.get_ascent(misura) - _parola_alta
	_parola.offset_top = CIMA_PAROLA - sopra
	_parola.offset_bottom = _parola.offset_top + font.get_height(misura)
	_parola_larga = font.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, misura).x
	_parola.pivot_offset = Vector2(_parola_larga * 0.5, sopra)
	_parola.visible = true
	_scaldo_parola = 0
	_durata_parola = maxf(durata, SFUMA_PAROLA)
	_tempo_parola = _durata_parola

	var chi := String(striscia.get("chi", ""))
	_striscia.visible = chi != ""
	if chi != "":
		var alta := STRISCIA_DEL_PODIO if del_podio else STRISCIA_IN_PARTITA
		_striscia.custom_minimum_size.y = alta
		_striscia.offset_top = CIMA_PAROLA + _parola_alta + bordo + 4.0
		_striscia.offset_bottom = _striscia.offset_top
		# La faccia nel suo riquadro, col bordo nel colore della tuta: il colore dice chi
		# è, il fondo lo dà il vestito dell'interfaccia (LEARNED § 73). Senza la
		# fotografia il riquadro non c'è, e resta il nome.
		var foto := faccia_di(chi)
		_riquadro_faccia.visible = foto != null
		_faccia.texture = foto
		_riquadro_faccia.custom_minimum_size = Vector2(alta - 6.0, alta - 6.0)
		(_riquadro_faccia.get_theme_stylebox("panel") as StyleBoxFlat).border_color = Corpo.colore_di(chi)
		_nome_striscia.text = String(striscia.get("testo", chi))
		_nome_striscia.add_theme_font_size_override("font_size", int(alta * 0.74))
		_dettaglio_striscia.text = String(striscia.get("punti", ""))
		_dettaglio_striscia.visible = _dettaglio_striscia.text != ""
		_dettaglio_striscia.add_theme_font_size_override("font_size", int(alta * 0.74))
	_anima_la_parola()


## La parola grande che si vede adesso, o niente: la leggono i collaudi.
func testo_parola() -> String:
	return _parola.text if _parola != null and _tempo_parola > 0.0 else ""


## Quanto è spesso il bordo navy di una parola alta `misura`, in punti dello schermo.
static func bordo_della_parola(misura: int) -> float:
	return roundf(float(misura) * BORDO_PAROLA)


## Il posto che si prendono la parola e la sua striscia, a misura ferma (il salto
## dell'inizio dura un decimo e mezzo): serve alle etichette dei punti, che ci passano
## sotto, e al collaudo, che controlla che non tocchi né il cronometro né il mirino.
func ingombro_della_parola() -> Rect2:
	var bordo := bordo_della_parola(_parola.get_theme_font_size("font_size"))
	var mezzo := _disegno.size.x * 0.5
	var cima := CIMA_PAROLA - bordo
	var fondo := CIMA_PAROLA + _parola_alta + bordo
	var largo := _parola_larga + bordo * 2.0
	if _striscia.visible:
		fondo = _striscia.offset_top + _striscia.custom_minimum_size.y
		largo = maxf(largo, _striscia.size.x)
	return Rect2(mezzo - largo * 0.5, cima, largo, fondo - cima).grow(4.0)


func _anima_la_parola() -> void:
	var eta := _durata_parola - _tempo_parola
	var esce := clampf(_tempo_parola / SFUMA_PAROLA, 0.0, 1.0)
	_parola.modulate.a = esce
	_parola.scale = Vector2.ONE * (1.0 + SALTO_PAROLA * (1.0 - smoothstep(0.0, DURATA_SALTO_PAROLA, eta)))
	# La striscia arriva quando la parola è tornata alla sua misura.
	_striscia.modulate.a = esce * smoothstep(0.10, 0.24, eta)
	# Le pillole dei potenziamenti stanno nella stessa fascia: tacciono finché c'è la
	# parola, e tornano mentre lei sfuma («DOPPIO!», poi la pillola coi secondi).
	if _pillole != null:
		_pillole.modulate.a = 1.0 - esce


func _spegni_la_parola() -> void:
	_tempo_parola = 0.0
	if _parola == null:
		return
	_parola.visible = false
	_striscia.visible = false
	if _pillole != null:
		_pillole.modulate.a = 1.0


## La fotografia di un concorrente, letta una volta; niente se il file non c'è.
static func faccia_di(nome: String) -> Texture2D:
	if not _facce.has(nome):
		var percorso := FACCIA % nome.to_lower()
		_facce[nome] = load(percorso) if ResourceLoader.exists(percorso) else null
	return _facce[nome]


## **La festa del podio** (tappa 14, blocco F): a partita finita, dove ci sono le tribune,
## per qualche secondo si guardano i primi tre e non si gioca. Mirino, leva, tasti e
## colonna della classifica si spengono; restano il cronometro e la posizione, come il
## tabellone di una ripresa. Spenta, si riaccende solo quello che aveva spento lei (la
## classifica la riaccende la partita che riparte).
func festa(accesa: bool) -> void:
	if accesa == _in_festa:
		return
	_in_festa = accesa
	if not accesa:
		for nodo in _spenti_dalla_festa:
			if is_instance_valid(nodo) and nodo != _classifica:
				nodo.visible = true
		_spenti_dalla_festa.clear()
		return
	var da_spegnere: Array = [_disegno, _classifica]
	for figlio in get_children():
		if figlio is Button:
			da_spegnere.append(figlio)
	for nodo in da_spegnere:
		if nodo != null and (nodo as CanvasItem).visible:
			(nodo as CanvasItem).visible = false
			_spenti_dalla_festa.append(nodo as CanvasItem)


func in_festa() -> bool:
	return _in_festa


static var _numeri: RegEx = null


## «+25 · DIRETTO» → il «+25» in oro. Vale per ogni numero del testo, col suo segno più:
## i punti, i secondi rubati, il numero della bandiera.
static func cifre_in_oro(testo: String) -> String:
	if _numeri == null:
		_numeri = RegEx.new()
		_numeri.compile("(\\+?\\d+)")
	return _numeri.sub(testo, "[color=#ffc42e]$1[/color]", true)


## Il pulsante del duello dice cosa farà, non in che stato è: acceso, l'unica
## cosa che può fare è chiudere.
func scrivi_sfida(testo: String) -> void:
	if _bottone_sfida != null:
		_bottone_sfida.text = testo


## Spegne i due pulsanti del duello, per le scene che non ne hanno uno. Si
## nascondono invece di non essere costruiti, così i sei che il pollice ha già
## imparato restano dove stanno in tutte le scene.
func spegni_il_duello() -> void:
	if _bottone_sfida != null:
		_bottone_sfida.visible = false
	if _bottone_livello != null:
		_bottone_livello.visible = false


## Un pulsante che chiede la scena, non i comandi: si impila in una **seconda
## colonna** a sinistra della prima, così i sei che il pollice ha già imparato
## non si spostano di un pixel. Serve da quando le scene sono due e ognuna ha
## roba sua da accendere.
func pulsante_di_scena(testo: String, colore: Color, azione: Callable) -> Button:
	var alto := ALTEZZA_SCENA + PASSO_SCENA * _pulsanti_di_scena
	_pulsanti_di_scena += 1
	return _pulsante(testo, Vector2(COLONNA_SCENA, alto), Vector2(126, 84), colore, azione)


## **La classifica.** In un duello bastava una riga — «TU 25 — LUI 0» — perché i
## nomi erano due e la differenza si leggeva a colpo d'occhio. In sei quella riga
## non si legge più: serve una colonna, ordinata, dove la propria posizione si
## trova senza cercarla.
##
## Sta in alto a sinistra perché è l'unica fascia dello schermo che non ha né
## pulsanti né pollici sopra, e le righe si costruiscono una volta sola: in
## partita cambiano i numeri, non i nodi.
##
## Ogni riga è `{"posizione": int, "nome": String, "punti": int, "tu": bool}`, già
## in ordine. La posizione arriva dal dato e non dall'ordine delle righe, perché
## in partita se ne mostrano quattro su sei: le prime tre e la tua.
func classifica(righe: Array) -> void:
	_classifica.visible = not _in_festa
	for i in _righe_classifica.size():
		var riga: Dictionary = _righe_classifica[i]
		var pannello: PanelContainer = riga["pannello"]
		if i >= righe.size():
			pannello.visible = false
			continue
		pannello.visible = true
		var dato: Dictionary = righe[i]
		var tuo := bool(dato.get("tu", false))
		var posto := int(dato["posizione"])
		(riga["posizione"] as Label).text = "%d" % posto
		(riga["nome"] as Label).text = String(dato["nome"])
		(riga["punti"] as Label).text = valore_di(dato)
		# La tua riga è bianca col testo navy: l'oro resta al primo.
		var tinta := NAVY if tuo else Color.WHITE
		for chiave in ["nome", "punti"]:
			(riga[chiave] as Label).add_theme_color_override("font_color", tinta)
		pannello.add_theme_stylebox_override("panel",
				_stile_riga_tua if tuo else _stile_riga)
		(riga["quadrato"] as PanelContainer).add_theme_stylebox_override("panel",
				_stili_quadrato[mini(posto, 4) - 1])
		(riga["posizione"] as Label).add_theme_color_override("font_color",
				NAVY if posto <= 3 else Color.WHITE)


## Il numero di una riga: i punti, o quello che la riga dice al loro posto — in GARA le
## bandiere, «3/7».
static func valore_di(dato: Dictionary) -> String:
	return String(dato["testo"]) if dato.has("testo") else "%d" % int(dato["punti"])


## Si spegne quando la partita non c'è: fuori dalla sfida l'arena è un posto in
## cui si gira per guardarla, e una classifica ferma a zero è rumore.
func spegni_la_classifica() -> void:
	if _classifica != null:
		_classifica.visible = false


## La colonna sta a sinistra, sotto l'ESCI: righe larghe 250 e alte 44, la quarta
## finisce a 286, lontana dalla fascia dove si appoggia il pollice sinistro.
## **Gli stili si fanno una volta sola**: in partita la classifica si riscrive a ogni
## colpo, e fabbricare sei StyleBox per riga sessanta volte al secondo è lavoro buttato.
func _costruisci_la_classifica() -> void:
	_stile_riga = lamella(NAVY, 0.82, 10, 18)
	_stile_riga_tua = lamella(Color.WHITE, 1.0, 10, 18)
	for posto in [1, 2, 3, 4]:
		_stili_quadrato.append(_quadrato(colore_del_posto(posto)))

	_classifica = VBoxContainer.new()
	_classifica.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_classifica.position = Vector2(24, 92)
	_classifica.add_theme_constant_override("separation", 6)
	_classifica.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_classifica)

	for i in 8:
		var pannello := PanelContainer.new()
		pannello.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pannello.custom_minimum_size = Vector2(250, 44)
		pannello.add_theme_stylebox_override("panel", _stile_riga)
		var riga := HBoxContainer.new()
		riga.add_theme_constant_override("separation", 12)
		riga.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pannello.add_child(riga)

		# Il quadrato del posto: oro, argento, bronzo, e navy chiaro dal quarto in giù.
		var quadrato := PanelContainer.new()
		quadrato.mouse_filter = Control.MOUSE_FILTER_IGNORE
		quadrato.custom_minimum_size = Vector2(36, 32)
		quadrato.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		quadrato.add_theme_stylebox_override("panel", _stili_quadrato[0])
		var posizione := _etichetta(28, NAVY)
		posizione.add_theme_font_override("font", carattere_titolo())
		posizione.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		posizione.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		quadrato.add_child(posizione)
		riga.add_child(quadrato)

		var nome := _etichetta(26, Color.WHITE)
		nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var punti := _etichetta(30, Color.WHITE)
		punti.add_theme_font_override("font", carattere_titolo())
		punti.custom_minimum_size = Vector2(58, 0)
		punti.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		punti.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		for pezzo in [nome, punti]:
			riga.add_child(pezzo)

		_classifica.add_child(pannello)
		_righe_classifica.append({"pannello": pannello, "quadrato": quadrato,
				"posizione": posizione, "nome": nome, "punti": punti})


func _disegna() -> void:
	_disegna_la_vignetta()
	_disegna_la_freccia()
	_disegna_i_pallini()
	if _tacche >= 0:
		_disegna_tre_tacche(_disegno, posto_delle_tacche().position, TACCA_MIA, _tacche)
	_disegna_il_segno()
	var chiaro := Color(1, 1, 1, 0.5)
	# Il mirino: al centro, sempre, in tutte e due le visuali.
	var centro := _disegno.size * 0.5
	_disegno.draw_circle(centro, 3.0, Color(1, 1, 1, 0.9))
	for verso in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		_disegno.draw_line(centro + verso * 11.0, centro + verso * 20.0, chiaro, 2.0)
	# Il marcatore del colpo a segno: quattro tacche in diagonale, nel colore del
	# dardo sopra un'anima navy (il colore dice «tuo», il fondo lo dà il vestito:
	# LEARNED § 73), che si aprono e spariscono in tre decimi di secondo.
	if _marcatore > 0.0:
		var quota := _marcatore / DURATA_MARCATORE
		var tinta := Proiettile.colore_riservato
		tinta.a = quota
		var anima := Color(NAVY.r, NAVY.g, NAVY.b, 0.85 * quota)
		var apertura := 14.0 + (1.0 - quota) * 10.0
		for verso in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var v: Vector2 = (verso as Vector2).normalized()
			_disegno.draw_line(centro + v * (apertura - 1.5), centro + v * (apertura + 17.5), anima, 8.0)
			_disegno.draw_line(centro + v * apertura, centro + v * (apertura + 16.0), tinta, 4.0)

	# L'anello della ricarica attorno al tasto rosso: fuori dal tasto, mai sopra l'icona.
	if _tasto_fuoco != null and _tasto_fuoco.visible and _quota_ricarica > 0.0:
		var tasto := _tasto_fuoco.get_global_rect()
		var mezzo := tasto.get_center() - _disegno.global_position
		var raggio := tasto.size.x * 0.5 + 15.0
		_disegno.draw_arc(mezzo, raggio, 0.0, TAU, 64, Color(NAVY.r, NAVY.g, NAVY.b, 0.7), 13.0, true)
		_disegno.draw_arc(mezzo, raggio, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - _quota_ricarica), 64,
				Color(1, 1, 1, 0.97), 9.0, true)

	if _dito_sinistro != -1:
		_disegno.draw_arc(_centro_leva, RAGGIO_LEVA, 0.0, TAU, 40, Color(1, 1, 1, 0.28), 3.0)
		var punta := _centro_leva + (_punta_leva - _centro_leva).limit_length(RAGGIO_LEVA)
		_disegno.draw_circle(punta, 34.0, Color(1, 1, 1, 0.22))
		_disegno.draw_arc(punta, 34.0, 0.0, TAU, 28, Color(1, 1, 1, 0.6), 2.0)
	else:
		# Il segno di dove si appoggia il pollice sinistro, tenue.
		var riposo := Vector2(RAGGIO_LEVA + 60.0, _disegno.size.y - RAGGIO_LEVA - 50.0)
		_disegno.draw_arc(riposo, RAGGIO_LEVA * 0.8, 0.0, TAU, 40, Color(1, 1, 1, 0.12), 2.0)


## La vignetta del colpo incassato: una fascia rossa sul bordo da cui è arrivato,
## piena sul bordo e trasparente verso il centro. Se arriva di traverso si
## accendono due bordi, ognuno per quanto gli spetta: non è un radar, è un avviso.
func _disegna_la_vignetta() -> void:
	if _vignetta <= 0.0:
		return
	var forza := clampf(_vignetta / DURATA_VIGNETTA, 0.0, 1.0)
	var misura := _disegno.size
	var verso := _verso_vignetta
	for lato in [
		{"peso": maxf(verso.x, 0.0), "da": Vector2(misura.x, 0), "a": Vector2(misura.x, misura.y),
			"dentro": Vector2(-misura.x * 0.32, 0)},
		{"peso": maxf(-verso.x, 0.0), "da": Vector2(0, 0), "a": Vector2(0, misura.y),
			"dentro": Vector2(misura.x * 0.32, 0)},
		{"peso": maxf(-verso.y, 0.0), "da": Vector2(0, 0), "a": Vector2(misura.x, 0),
			"dentro": Vector2(0, misura.y * 0.34)},
		{"peso": maxf(verso.y, 0.0), "da": Vector2(0, misura.y), "a": Vector2(misura.x, misura.y),
			"dentro": Vector2(0, -misura.y * 0.34)},
	]:
		var peso: float = lato["peso"]
		if peso < 0.3:
			continue
		var bordo := Color(0.95, 0.12, 0.16, 0.62 * forza * peso)
		var niente := Color(0.95, 0.12, 0.16, 0.0)
		var da: Vector2 = lato["da"]
		var a: Vector2 = lato["a"]
		var dentro: Vector2 = lato["dentro"]
		_disegno.draw_polygon(
				PackedVector2Array([da, a, a + dentro, da + dentro]),
				PackedColorArray([bordo, bordo, niente, niente]))


func _costruisci() -> void:
	_disegno = Control.new()
	_disegno.set_anchors_preset(Control.PRESET_FULL_RECT)
	_disegno.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_disegno.draw.connect(_disegna)
	add_child(_disegno)

	# Le etichette dei punti che salgono dal colpo: nascono qui, spente, e in
	# partita cambiano solo testo e posizione.
	for i in ETICHETTE_IN_RISERVA:
		# I punti saltano fuori dove succede, in Bebas col contorno navy: sono l'unica
		# scritta che vive sulla scena nuda, e senza contorno sul cielo chiaro sparisce.
		# 50 (era 37, tappa 12, D3): a 37 sul telefono erano 14 punti d'altezza in piena azione.
		# In oro e più grande (tappa 14): l'oro è il colore dei punti presi.
		var etichetta := _etichetta(62, ORO, 12)
		etichetta.add_theme_font_override("font", carattere_titolo())
		etichetta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		etichetta.visible = false
		add_child(etichetta)
		_etichette_volanti.append({"etichetta": etichetta, "punto": Vector3.ZERO, "vita": 0.0})

	_riga_alta = _etichetta(30, Color(1, 1, 1, 0.95), 6)
	_riga_alta.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_riga_alta.position = Vector2(28, 20)
	_riga_alta.size = Vector2(700, 44)
	add_child(_riga_alta)

	_riga_bassa = _etichetta(20, Color(1, 1, 1, 0.6), 6)
	_riga_bassa.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_riga_bassa.position = Vector2(28, 62)
	_riga_bassa.size = Vector2(900, 40)
	add_child(_riga_bassa)

	# La lamella dell'annuncio: centrata, il suo centro a 236 come nel disegno.
	_pannello_avviso = PanelContainer.new()
	_pannello_avviso.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_pannello_avviso.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_pannello_avviso.offset_top = 196
	_pannello_avviso.custom_minimum_size = Vector2(0, 80)
	_pannello_avviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pannello_avviso.add_theme_stylebox_override("panel", lamella(NAVY, 0.85, 60, 60))
	_pannello_avviso.visible = false
	add_child(_pannello_avviso)
	_avviso = RichTextLabel.new()
	_avviso.bbcode_enabled = true
	_avviso.fit_content = true
	_avviso.scroll_active = false
	_avviso.autowrap_mode = TextServer.AUTOWRAP_OFF
	_avviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_avviso.add_theme_font_override("normal_font", carattere_titolo())
	_avviso.add_theme_font_size_override("normal_font_size", 63)
	_avviso.add_theme_color_override("default_color", Color.WHITE)
	var riga_avviso := HBoxContainer.new()
	riga_avviso.add_theme_constant_override("separation", 22)
	riga_avviso.alignment = BoxContainer.ALIGNMENT_CENTER
	riga_avviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pannello_avviso.add_child(riga_avviso)
	riga_avviso.add_child(_avviso)
	_coda_avviso = Control.new()
	_coda_avviso.custom_minimum_size = Vector2(_larghe_le_tacche(TACCA_AVVISO), TACCA_AVVISO.y)
	_coda_avviso.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_coda_avviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coda_avviso.visible = false
	_coda_avviso.draw.connect(func() -> void:
		_disegna_tre_tacche(_coda_avviso, Vector2.ZERO, TACCA_AVVISO, _tacche_avviso))
	riga_avviso.add_child(_coda_avviso)
	_costruisci_la_parola()

	_pulsante("FUOCO", Vector2(-190, -190), Vector2(150, 150), Color(0.95, 0.3, 0.35),
			func() -> void: _fuoco = true)
	_pulsante("SALTA", Vector2(-352, -150), Vector2(112, 112), Color(0.2, 0.6, 1.0),
			func() -> void: _salto = true)
	_pulsante("VISUALE", Vector2(-160, -330), Vector2(120, 96), Color(0.35, 0.4, 0.55),
			func() -> void: camera_richiesta.emit())
	_pulsante("COLORE", Vector2(-160, -430), Vector2(120, 84), Color(0.35, 0.4, 0.55),
			func() -> void: colore_richiesto.emit())
	# I due della tappa 2: accendere il duello, e cambiare avversario senza
	# uscire dalla partita — i tre livelli si confrontano col pollice, non a
	# parole (MIGLIORIE.md § 1).
	_bottone_sfida = _pulsante("SFIDA", Vector2(-160, -524), Vector2(120, 84),
			Color(0.2, 0.75, 0.45), func() -> void: sfida_richiesta.emit())
	_bottone_livello = _pulsante("LIVELLO", Vector2(-160, -618), Vector2(120, 84),
			Color(0.35, 0.4, 0.55), func() -> void: livello_richiesto.emit())
	# La classifica si costruisce qui, spenta, insieme a tutto il resto: farla
	# nascere al primo colpo di una partita vorrebbe dire pagare ventiquattro
	# etichette e i loro caratteri **nel fotogramma in cui si preme SFIDA**, che è
	# esattamente il momento in cui non si può (misurato il 27/08/2026).
	_costruisci_la_classifica()
	_classifica.visible = false


## La parola grande e la sua striscia nascono qui, spente, come tutto il resto: in
## partita cambiano testo e misura, non i nodi.
func _costruisci_la_parola() -> void:
	_parola = _etichetta(PAROLA_IN_PARTITA, ORO, 28)
	_parola.add_theme_font_override("font", carattere_titolo())
	_parola.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_parola.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_parola.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_parola.visible = false
	add_child(_parola)

	_striscia = PanelContainer.new()
	_striscia.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_striscia.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_striscia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Quasi piena: sopra i cartelloni delle tribune, a 0,88 le loro scritte si leggevano
	# attraverso (visto a 3×, 15/11/2026).
	_striscia.add_theme_stylebox_override("panel", lamella(NAVY, 0.95, 10, 22))
	_striscia.visible = false
	add_child(_striscia)
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 12)
	riga.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_striscia.add_child(riga)

	_riquadro_faccia = PanelContainer.new()
	_riquadro_faccia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_riquadro_faccia.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var cornice := StyleBoxFlat.new()
	cornice.bg_color = NAVY_CHIARO
	cornice.set_corner_radius_all(3)
	cornice.set_border_width_all(3)
	cornice.set_content_margin_all(3)
	cornice.anti_aliasing = true
	_riquadro_faccia.add_theme_stylebox_override("panel", cornice)
	_faccia = TextureRect.new()
	_faccia.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_faccia.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	# La fotografia è larga 256 e sul telefono si vede a una ventina di punti: senza le
	# sue copie rimpicciolite sgranerebbe.
	_faccia.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_faccia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_riquadro_faccia.add_child(_faccia)
	riga.add_child(_riquadro_faccia)

	_nome_striscia = _etichetta(34, Color.WHITE)
	_nome_striscia.add_theme_font_override("font", carattere_titolo())
	_nome_striscia.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	riga.add_child(_nome_striscia)
	_dettaglio_striscia = _etichetta(30, ORO)
	_dettaglio_striscia.add_theme_font_override("font", carattere_titolo())
	_dettaglio_striscia.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	riga.add_child(_dettaglio_striscia)


func _pulsante(testo: String, scarto: Vector2, misura: Vector2, colore: Color,
		azione: Callable) -> Button:
	var pulsante := Button.new()
	pulsante.text = testo
	pulsante.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	pulsante.offset_left = scarto.x
	pulsante.offset_top = scarto.y
	pulsante.offset_right = scarto.x + misura.x
	pulsante.offset_bottom = scarto.y + misura.y
	pulsante.add_theme_font_size_override("font_size", 22)
	pulsante.add_theme_font_override("font", carattere_titolo())
	pulsante.add_theme_color_override("font_color", Color(1, 1, 1, 0.92))
	for stato in ["normal", "hover", "focus"]:
		pulsante.add_theme_stylebox_override(stato, _sfondo(colore, 0.34))
	pulsante.add_theme_stylebox_override("pressed", _sfondo(colore, 0.75))
	pulsante.pressed.connect(azione)
	add_child(pulsante)
	return pulsante


const ICONA_FUOCO := "res://assets/ui/fuoco.svg"
const ICONA_SALTA := "res://assets/ui/salta.svg"
const ICONA_ESCI := "res://assets/ui/esci.svg"
const ICONA_SCHIVATA := "res://assets/ui/schivata.svg"


## Un pulsante tondo: pieno, senza bordo a caramella, con un'ombra morbida.
func _tondo(colore: Color, opacita: float, lato: float) -> StyleBoxFlat:
	var stile := StyleBoxFlat.new()
	stile.bg_color = Color(colore.r, colore.g, colore.b, opacita)
	stile.set_corner_radius_all(int(lato * 0.5))
	stile.anti_aliasing = true
	stile.shadow_color = Color(0, 0, 0, 0.25)
	stile.shadow_size = 8
	stile.shadow_offset = Vector2(0, 3)
	return stile


## L'anello dentro un pulsante tondo: un pannello vuoto col solo bordo, sei punti dentro
## il suo. Navy nel FUOCO, nel colore della palla portata nel LANCIA.
func _anello(lato: float, colore := NAVY) -> Panel:
	var anello := Panel.new()
	anello.set_anchors_preset(Control.PRESET_FULL_RECT)
	anello.offset_left = 6
	anello.offset_top = 6
	anello.offset_right = -6
	anello.offset_bottom = -6
	anello.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stile := StyleBoxFlat.new()
	stile.bg_color = Color(0, 0, 0, 0)
	stile.set_corner_radius_all(int(lato * 0.5))
	stile.set_border_width_all(6)
	stile.border_color = colore
	stile.anti_aliasing = true
	anello.add_theme_stylebox_override("panel", stile)
	return anello


func _sfondo(colore: Color, opacita: float) -> StyleBoxFlat:
	var stile := StyleBoxFlat.new()
	stile.bg_color = Color(colore.r, colore.g, colore.b, opacita)
	stile.set_corner_radius_all(22)
	stile.border_width_bottom = 2
	stile.border_width_top = 2
	stile.border_width_left = 2
	stile.border_width_right = 2
	stile.border_color = Color(1, 1, 1, 0.25)
	return stile


## Un'etichetta dell'interfaccia. **Il contorno si chiede**: dentro una lamella il testo
## sta su un fondo e un contorno lo sporcherebbe; sulla scena nuda (il VIA, i punti che
## salgono, i numeri delle bandiere) senza contorno non si legge.
func _etichetta(dimensione: int, colore: Color, contorno := 0) -> Label:
	var etichetta := Label.new()
	etichetta.add_theme_font_size_override("font_size", dimensione)
	etichetta.add_theme_color_override("font_color", colore)
	if contorno > 0:
		etichetta.add_theme_color_override("font_outline_color", NAVY)
		etichetta.add_theme_constant_override("outline_size", contorno)
	etichetta.add_theme_font_override("font", carattere_testo())
	etichetta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return etichetta


## **Una lamella**: il pezzo di cui è fatta tutta l'interfaccia. Navy all'82 % con il
## filo d'argento in cima, che tiene il profilo anche sopra i muri blu; oro per la tua
## riga del podio e per RIGIOCA; bianca per la tua riga della classifica.
static func lamella(colore: Color, opacita := 0.82, margine_sx := 20, margine_dx := 20) -> StyleBoxFlat:
	var stile := StyleBoxFlat.new()
	stile.bg_color = Color(colore.r, colore.g, colore.b, opacita)
	stile.set_corner_radius_all(4)
	stile.skew = Vector2(OBLIQUO, 0.0)
	stile.border_width_top = 2
	stile.border_color = Color(ARGENTO.r, ARGENTO.g, ARGENTO.b, 0.5)
	stile.shadow_color = Color(0, 0, 0, 0.3)
	stile.shadow_size = 10
	stile.shadow_offset = Vector2(0, 4)
	stile.content_margin_left = margine_sx
	stile.content_margin_right = margine_dx
	stile.content_margin_top = 0
	stile.content_margin_bottom = 0
	stile.anti_aliasing = true
	return stile


## Il quadrato del posto dentro la riga: pende come la lamella, la cifra dentro sta dritta.
func _quadrato(colore: Color) -> StyleBoxFlat:
	var stile := StyleBoxFlat.new()
	stile.bg_color = colore
	stile.set_corner_radius_all(3)
	stile.skew = Vector2(OBLIQUO, 0.0)
	stile.anti_aliasing = true
	return stile


## Oro al primo, argento al secondo, bronzo al terzo; dal quarto in giu' navy chiaro.
static func colore_del_posto(posto: int) -> Color:
	match posto:
		1: return ORO
		2: return ARGENTO
		3: return BRONZO
	return NAVY_CHIARO



# ------------------------------------------------------------------ la partita

## I due caratteri dell'interfaccia (tappa 11, blocco C3a, il misto 1 scelto il
## 24/10/2026): le cifre e i titoli in **Bebas Neue**, i testi in **Barlow Condensed**
## SemiBold. Russo One ed Exo 2 venivano dalla Home al neon e non da un'arena-giocattolo.
## Tutti e due SIL OFL. Caricati una volta; se mancano si torna a quello del motore.
const CARATTERE_TESTO := "res://assets/font/BarlowCondensed-SemiBold.ttf"
const CARATTERE_TITOLO := "res://assets/font/BebasNeue-Regular.ttf"
static var _testo: Font = null
static var _titolo: Font = null

var _cronometro: Label
var _pannello_posizione: PanelContainer
var _posizione_grande: Label
var _punti_piccoli: Label
var _in_partita := false
var _bottone_esci: Button
var _podio: Control
var _podio_posizione: Label
var _podio_tempo: Label
var _righe_podio: Array[Dictionary] = []
var _fischio: Label
var _tempo_fischio := 0.0
var _pillole: HBoxContainer


static func carattere_testo() -> Font:
	if _testo == null:
		# Il file è già SemiBold: il peso non si chiede più al motore (Exo 2 era
		# variabile, Barlow Condensed no, e una FontVariation su un carattere fisso
		# non fa niente).
		var base: Font = load(CARATTERE_TESTO) if ResourceLoader.exists(CARATTERE_TESTO) else null
		_testo = base if base != null else ThemeDB.fallback_font
	return _testo


static func carattere_titolo() -> Font:
	if _titolo == null:
		if ResourceLoader.exists(CARATTERE_TITOLO):
			_titolo = load(CARATTERE_TITOLO)
		else:
			_titolo = ThemeDB.fallback_font
	return _titolo


## L'interfaccia della partita al posto di quella di collaudo: via la riga
## tecnica e i pulsanti di prova, dentro il cronometro, la posizione e i punti.
## Restano il mirino, la leva, FUOCO e SALTA: quelli sono il gioco.
func modalita_partita(tempo: String, posizione: int, punti: int, sotto := "") -> void:
	if not _in_partita:
		_accendi_la_partita()
		_in_partita = true
	_cronometro.text = tempo
	_posizione_grande.text = "%d°" % posizione
	# In GARA, al posto dei punti, la bandiera che devi toccare: «· BANDIERA 3 DI 7».
	_punti_piccoli.text = ("· " + sotto) if sotto != "" else "%d PUNTI" % punti


## **La freccia della GARA** (tappa 11, blocco D1): quando la prossima bandiera è fuori
## dallo schermo, sul bordo una freccia nel suo colore dice da che parte girarsi, col
## numero accanto. Quando è nello schermo ma dietro un muro (`coperta`), sopra il punto dove
## sta compare il suo numero in un tondo, che punta giù: dalla griglia la prima bandiera è
## dietro un muro, e senza niente non si sapeva dove andare (scatto del 23/10/2026). In
## vista, niente: c'è la colonna. `Vector3.INF` la spegne.
func freccia(meta: Vector3, colore := Color.WHITE, testo := "", coperta := false) -> void:
	_freccia_meta = meta
	_freccia_colore = colore
	_freccia_testo = testo
	_freccia_coperta = coperta


## Il segnalino della bandiera coperta, se c'è: il punto dello schermo sopra cui sta.
## `Vector2.INF` quando non c'è.
func dove_il_segnalino() -> Vector2:
	if _freccia_meta == Vector3.INF or not _freccia_coperta or _disegno == null:
		return Vector2.INF
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.is_position_behind(_freccia_meta):
		return Vector2.INF
	var punto := camera.unproject_position(_freccia_meta)
	if not Rect2(Vector2.ZERO, _disegno.size).grow(-MARGINE_FRECCIA).has_point(punto):
		return Vector2.INF
	return punto


## Se la freccia è sul bordo in questo momento, e dove: serve al collaudo. `Vector2.INF`
## quando non c'è (spenta, o la bandiera è sullo schermo).
func dove_la_freccia() -> Vector2:
	if _freccia_meta == Vector3.INF or _disegno == null:
		return Vector2.INF
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return Vector2.INF
	var misura := _disegno.size
	var centro := misura * 0.5
	var dietro := camera.is_position_behind(_freccia_meta)
	var punto := camera.unproject_position(_freccia_meta)
	if not dietro and Rect2(Vector2.ZERO, misura).grow(-MARGINE_FRECCIA).has_point(punto):
		return Vector2.INF
	var verso := punto - centro
	if dietro:
		# Alle spalle la proiezione esce rovesciata: si raddrizza, e la freccia va sempre
		# verso il basso — dietro è giù, come la vignetta del colpo incassato.
		verso = Vector2(-verso.x, absf(verso.y) + misura.y * 0.5)
	if verso.length_squared() < 1.0:
		verso = Vector2(0, 1)
	verso = verso.normalized()
	var t := minf((centro.x - MARGINE_FRECCIA) / maxf(absf(verso.x), 0.001),
			(centro.y - MARGINE_FRECCIA) / maxf(absf(verso.y), 0.001))
	return centro + verso * t


func _disegna_la_freccia() -> void:
	var segnalino := dove_il_segnalino()
	if segnalino != Vector2.INF:
		_disegna_il_segnalino(segnalino)
		return
	var dove := dove_la_freccia()
	if dove == Vector2.INF:
		return
	var verso := (dove - _disegno.size * 0.5).normalized()
	var lato := Vector2(-verso.y, verso.x)
	# Grande e col bordo bianco: piccola e blu, sul pavimento chiaro si perdeva (23/10/2026).
	var punta := dove + verso * 34.0
	var dietro := dove - verso * 20.0
	var tre := PackedVector2Array([punta, dietro + lato * 32.0, dietro - lato * 32.0])
	_disegno.draw_colored_polygon(tre, Color(NAVY.r, NAVY.g, NAVY.b, 0.9))
	_disegno.draw_polyline(PackedVector2Array([punta, dietro + lato * 32.0, dietro - lato * 32.0,
			punta]), _freccia_colore, 4.0, true)
	if _freccia_testo == "":
		return
	# Il numero in un disco navy con l'anello nel colore della bandiera, dietro la freccia.
	var tondo := dove - verso * 64.0
	_disegno.draw_circle(tondo, 28.0, Color(NAVY.r, NAVY.g, NAVY.b, 0.9))
	_disegno.draw_arc(tondo, 28.0, 0.0, TAU, 32, _freccia_colore, 4.0, true)
	_numero_della_bandiera(tondo)


## Il numero della bandiera dentro il disco: Bebas oro, col contorno navy.
func _numero_della_bandiera(tondo: Vector2) -> void:
	var font := carattere_titolo()
	var dove_testo := tondo + Vector2(-40.0, 14.0)
	_disegno.draw_string_outline(font, dove_testo, _freccia_testo, HORIZONTAL_ALIGNMENT_CENTER,
			80.0, 38, 8, NAVY)
	_disegno.draw_string(font, dove_testo, _freccia_testo, HORIZONTAL_ALIGNMENT_CENTER, 80.0, 38,
			ORO)


## Il giro che si fa una volta sola, quando la partita comincia: costa
## l'attraversamento di tutti i pulsanti, e in partita si chiama sessanta volte
## al secondo.
func _accendi_la_partita() -> void:
	_riga_alta.visible = false
	_riga_bassa.visible = false
	# I due pulsanti del gioco: **tondi e a icona** (tappa 8, blocco G), come in ogni
	# sparatutto per telefono di oggi — il dardo che parte, le due frecce in su. E
	# coprenti: a un terzo di opacità il loro colore lo faceva il muro dietro.
	# Il rosso del fuoco e il navy del salto: gli stessi due colori di tutto il resto.
	var pieni := {"FUOCO": ROSSO_FUOCO, "SALTA": NAVY}
	var coprenza := {"FUOCO": 0.92, "SALTA": 0.70}
	var icone := {"FUOCO": ICONA_FUOCO, "SALTA": ICONA_SALTA}
	for figlio in get_children():
		if not (figlio is Button):
			continue
		var pulsante := figlio as Button
		if pulsante.has_meta("lancia") or pulsante == _tasto_schivata:
			continue
		if not pieni.has(pulsante.text):
			pulsante.visible = false
			continue
		if pulsante.text == "FUOCO":
			_tasto_fuoco = pulsante
		var lato := pulsante.offset_right - pulsante.offset_left
		var coprente: float = coprenza[pulsante.text]
		for stato in ["normal", "hover", "focus"]:
			pulsante.add_theme_stylebox_override(stato, _tondo(pieni[pulsante.text], coprente, lato))
		pulsante.add_theme_stylebox_override("pressed",
				_tondo(pieni[pulsante.text], minf(coprente + 0.3, 1.0), lato))
		# L'anello navy dentro il FUOCO, a sei dal bordo: è quello che lo stacca da
		# qualunque muro rosso gli finisca dietro.
		if pulsante.text == "FUOCO" and not pulsante.has_meta("anello"):
			pulsante.add_child(_anello(lato))
			pulsante.set_meta("anello", true)
		pulsante.set_meta("nome", pulsante.text)
		pulsante.icon = load(icone[pulsante.text])
		pulsante.expand_icon = true
		pulsante.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pulsante.add_theme_constant_override("icon_max_width", int(lato * 0.52))
		pulsante.text = ""
	if _tasto_schivata == null:
		_costruisci_la_schivata()
	if _cronometro == null:
		_costruisci_la_partita()
	# La porta della stanza. Sul telefono il gioco sta a schermo intero e non ha
	# un tasto indietro: senza questo, una partita da tre minuti è una stanza
	# senza uscita. Piccolo e spento, in alto a sinistra, dove non passa nessun
	# pollice.
	if _bottone_esci == null:
		_bottone_esci = _pulsante("", Vector2.ZERO, Vector2(64, 60),
				NAVY, func() -> void: uscita_richiesta.emit())
		_bottone_esci.set_anchors_preset(Control.PRESET_TOP_LEFT)
		_bottone_esci.offset_left = 24
		_bottone_esci.offset_top = 18
		_bottone_esci.offset_right = 24 + 64
		_bottone_esci.offset_bottom = 18 + 60
		for stato in ["normal", "hover", "focus"]:
			_bottone_esci.add_theme_stylebox_override(stato, lamella(NAVY, 0.82, 0, 0))
		_bottone_esci.add_theme_stylebox_override("pressed", lamella(NAVY, 0.95, 0, 0))
		_bottone_esci.set_meta("nome", "ESCI")
		_bottone_esci.icon = load(ICONA_ESCI)
		_bottone_esci.expand_icon = true
		_bottone_esci.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_bottone_esci.add_theme_constant_override("icon_max_width", 33)
	_bottone_esci.visible = true
	# La parola grande si scalda adesso, trasparente, per tre fotogrammi: le sue lettere
	# a 130 punti si disegnano la prima volta durante il conto alla rovescia, non nel
	# colpo che porta in testa. E la faccia di chi gioca si legge qui, non allora.
	if _tempo_parola <= 0.0:
		_parola.add_theme_font_size_override("font_size", PAROLA_IN_PARTITA)
		_parola.text = "SEI PRIMO! DOPPIO!"
		_parola.modulate.a = 0.0
		_parola.visible = true
		_scaldo_parola = 3
	faccia_di("TU")


## **Il tabellone** (misto 1): il cronometro in una lamella al centro, la posizione in
## una a destra, la colonna della classifica a sinistra. Tutto nella fascia alta, che è
## l'unica senza pollici sopra.
func _costruisci_la_partita() -> void:
	var pillola := PanelContainer.new()
	pillola.set_anchors_preset(Control.PRESET_CENTER_TOP)
	pillola.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pillola.offset_top = 18
	pillola.custom_minimum_size = Vector2(164, 60)
	pillola.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pillola.add_theme_stylebox_override("panel", lamella(NAVY, 0.82))
	add_child(pillola)
	_cronometro = _etichetta(52, Color.WHITE)
	_cronometro.add_theme_font_override("font", carattere_titolo())
	_cronometro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cronometro.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pillola.add_child(_cronometro)

	# La posizione e quello che le sta accanto — i punti, o la bandiera in GARA — stanno
	# nella stessa lamella, che **cresce col testo**: «BANDIERA 3 DI 7» è lungo il doppio
	# di «25 PUNTI», e una larghezza fissa lo manderebbe a capo.
	_pannello_posizione = PanelContainer.new()
	_pannello_posizione.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_pannello_posizione.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_pannello_posizione.offset_top = 18
	_pannello_posizione.custom_minimum_size = Vector2(300, 60)
	_pannello_posizione.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pannello_posizione.add_theme_stylebox_override("panel", lamella(NAVY, 0.82))
	add_child(_pannello_posizione)
	var dentro := HBoxContainer.new()
	dentro.add_theme_constant_override("separation", 12)
	dentro.alignment = BoxContainer.ALIGNMENT_CENTER
	dentro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pannello_posizione.add_child(dentro)

	_posizione_grande = _etichetta(55, Color.WHITE)
	_posizione_grande.add_theme_font_override("font", carattere_titolo())
	_posizione_grande.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dentro.add_child(_posizione_grande)

	_punti_piccoli = _etichetta(26, Color.WHITE)
	_punti_piccoli.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dentro.add_child(_punti_piccoli)
	_sistema_la_posizione()


## Dove finisce la lamella della posizione: contro il bordo destro, o più a sinistra per
## lasciare il posto ai sette pallini della PALLA.
func _sistema_la_posizione() -> void:
	if _pannello_posizione == null:
		return
	var margine := 24.0 if _pallini.is_empty() else 24.0 + LARGO_PALLINI + 12.0
	_pannello_posizione.offset_left = -margine
	_pannello_posizione.offset_right = -margine


# ------------------------------------------------------------------- il podio

## **Il podio.** Scaduto il tempo, la partita si guarda da fuori: i sei in ordine
## d'arrivo, la tua posizione grande, e **RIGIOCA a un tocco** — che è il momento
## in cui il gioco chiede «un'altra?», la domanda di tutta la tappa 7.
##
## Le righe arrivano già ordinate da chi tiene il punteggio: qui si scrivono e
## basta. Si costruisce la prima volta che serve e poi si riaccende: a fine
## partita un fotogramma lento non si vede, ma il podio si riapre a ogni RIGIOCA.
func podio(righe: Array, posizione: int, tempo := "") -> void:
	if _podio == null:
		_costruisci_il_podio()
	# **Il verdetto sta nel titolo, non in un annuncio sopra il podio** (corretto il
	# 25/10/2026): annuncio e podio partivano nello stesso istante e nello stesso posto, e
	# «HAI VINTO» copriva la tua riga della classifica prima di sbiadirci dietro. Chi ha
	# vinto, quando non sei tu, si legge nella prima riga, quella col quadrato oro.
	annuncia("")
	_podio_posizione.text = "HAI VINTO" if posizione == 1 else "SEI %d°" % posizione
	# Il tempo, quando la partita l'ha chiusa un traguardo e non il cronometro: in una gara
	# è il risultato, e il podio copre il quadrante.
	_podio_tempo.text = tempo
	_podio_tempo.visible = tempo != ""
	for i in _righe_podio.size():
		var riga: Dictionary = _righe_podio[i]
		var scatola: PanelContainer = riga["riga"]
		if i >= righe.size():
			scatola.visible = false
			continue
		scatola.visible = true
		var dato: Dictionary = righe[i]
		var tuo := bool(dato.get("tu", false))
		var posto := int(dato["posizione"])
		(riga["posizione"] as Label).text = "%d" % posto
		(riga["nome"] as Label).text = String(dato["nome"])
		(riga["punti"] as Label).text = valore_di(dato)
		var tinta := NAVY if tuo else Color.WHITE
		for chiave in ["nome", "punti"]:
			(riga[chiave] as Label).add_theme_color_override("font_color", tinta)
		scatola.add_theme_stylebox_override("panel",
				_stile_riga_tua if tuo else _stile_riga)
		(riga["quadrato"] as PanelContainer).add_theme_stylebox_override("panel",
				_stili_quadrato[mini(posto, 4) - 1])
		(riga["posizione"] as Label).add_theme_color_override("font_color",
				NAVY if posto <= 3 else Color.WHITE)
	_podio.visible = true
	# La colonna di sinistra dice le stesse cose del podio, in piccolo: si spegne.
	spegni_la_classifica()
	if _bottone_esci != null:
		_bottone_esci.visible = false


## **Le pillole dei potenziamenti** (tappa 8, blocco H; tutte insieme dalla tappa 11):
## sotto il cronometro, una per potenziamento, nel colore della sua palla e con i
## secondi che restano. `voci`: `[{"testo", "colore"}]`; vuoto = spente.
func potenziamenti(voci: Array) -> void:
	if _pillole == null:
		if voci.is_empty():
			return
		# Larga quanto lo schermo e centrata dentro: con una pillola o con sei, la fila
		# resta sotto il cronometro.
		_pillole = HBoxContainer.new()
		_pillole.set_anchors_preset(Control.PRESET_TOP_WIDE)
		_pillole.offset_top = 90
		_pillole.alignment = BoxContainer.ALIGNMENT_CENTER
		_pillole.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pillole.add_theme_constant_override("separation", 8)
		add_child(_pillole)
	while _pillole.get_child_count() < voci.size():
		_pillole.add_child(_pillola())
	for i in _pillole.get_child_count():
		var pillola := _pillole.get_child(i) as PanelContainer
		pillola.visible = i < voci.size()
		if not pillola.visible:
			continue
		var colore: Color = voci[i]["colore"]
		(pillola.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = Color(colore.r, colore.g, colore.b, 0.92)
		var testo := pillola.get_child(0) as Label
		testo.text = String(voci[i]["testo"])
		# Scritta bianca sul colore scuro, navy su quello chiaro: il giallo del punti
		# doppi con sopra il bianco non si leggeva.
		testo.add_theme_color_override("font_color",
				NAVY if colore.get_luminance() > 0.55 else Color.WHITE)
	_pillole.visible = not voci.is_empty()


func _pillola() -> PanelContainer:
	var pillola := PanelContainer.new()
	pillola.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pillola.custom_minimum_size = Vector2(0, 40)
	pillola.add_theme_stylebox_override("panel", lamella(Color.WHITE, 0.92, 18, 18))
	var testo := _etichetta(24, Color.WHITE)
	testo.add_theme_font_override("font", carattere_titolo())
	testo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pillola.add_child(testo)
	return pillola


func spegni_il_podio() -> void:
	if _podio != null:
		_podio.visible = false
	if _bottone_esci != null and _in_partita:
		_bottone_esci.visible = true


## **Il podio del misto 1**: niente pannello scuro: un velo navy su tutto, il titolo in
## una lamella oro e sotto le sei righe, la tua bianca. I due pulsanti chiudono la pila.
func _costruisci_il_podio() -> void:
	_podio = Control.new()
	_podio.set_anchors_preset(Control.PRESET_FULL_RECT)
	_podio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_podio)

	var velo := ColorRect.new()
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo.color = Color(NAVY.r, NAVY.g, NAVY.b, 0.4)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_podio.add_child(velo)

	var colonna := VBoxContainer.new()
	colonna.set_anchors_preset(Control.PRESET_CENTER)
	colonna.grow_horizontal = Control.GROW_DIRECTION_BOTH
	colonna.grow_vertical = Control.GROW_DIRECTION_BOTH
	colonna.add_theme_constant_override("separation", 6)
	colonna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_podio.add_child(colonna)

	var titolo := PanelContainer.new()
	titolo.custom_minimum_size = Vector2(420, 64)
	titolo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	titolo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	titolo.add_theme_stylebox_override("panel", lamella(ORO, 1.0))
	_podio_posizione = _etichetta(52, NAVY)
	_podio_posizione.add_theme_font_override("font", carattere_titolo())
	_podio_posizione.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_podio_posizione.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	titolo.add_child(_podio_posizione)
	colonna.add_child(titolo)

	# Sotto il titolo, in oro sul velo: «IN 44,6 S». Si accende solo quando c'è un tempo da
	# dire, cioè quando la partita è finita a un traguardo. Il contorno navy perché l'oro,
	# da solo sul cielo azzurro dietro il podio, spariva (LEARNED § 73).
	_podio_tempo = _etichetta(32, ORO, 8)
	_podio_tempo.add_theme_font_override("font", carattere_titolo())
	_podio_tempo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_podio_tempo.visible = false
	colonna.add_child(_podio_tempo)

	for i in 6:
		var scatola := PanelContainer.new()
		scatola.custom_minimum_size = Vector2(560, 48)
		scatola.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		scatola.mouse_filter = Control.MOUSE_FILTER_IGNORE
		scatola.add_theme_stylebox_override("panel", _stile_riga)
		var riga := HBoxContainer.new()
		riga.add_theme_constant_override("separation", 16)
		riga.mouse_filter = Control.MOUSE_FILTER_IGNORE
		scatola.add_child(riga)

		var quadrato := PanelContainer.new()
		quadrato.mouse_filter = Control.MOUSE_FILTER_IGNORE
		quadrato.custom_minimum_size = Vector2(36, 32)
		quadrato.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		quadrato.add_theme_stylebox_override("panel", _stili_quadrato[0])
		var posizione := _etichetta(28, NAVY)
		posizione.add_theme_font_override("font", carattere_titolo())
		posizione.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		posizione.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		quadrato.add_child(posizione)
		riga.add_child(quadrato)

		var nome := _etichetta(28, Color.WHITE)
		nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var punti := _etichetta(30, Color.WHITE)
		punti.add_theme_font_override("font", carattere_titolo())
		punti.custom_minimum_size = Vector2(90, 0)
		punti.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		punti.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		for pezzo in [nome, punti]:
			riga.add_child(pezzo)

		colonna.add_child(scatola)
		_righe_podio.append({"riga": scatola, "quadrato": quadrato,
				"posizione": posizione, "nome": nome, "punti": punti})

	var tasti := HBoxContainer.new()
	tasti.add_theme_constant_override("separation", 20)
	tasti.alignment = BoxContainer.ALIGNMENT_CENTER
	tasti.custom_minimum_size = Vector2(0, 90)
	tasti.mouse_filter = Control.MOUSE_FILTER_IGNORE
	colonna.add_child(tasti)
	tasti.add_child(_tasto_del_podio("RIGIOCA", ORO, NAVY,
			func() -> void: rigioca_richiesta.emit()))
	tasti.add_child(_tasto_del_podio("ESCI", NAVY, Color.WHITE,
			func() -> void: uscita_richiesta.emit()))


## I pulsanti del podio stanno **dentro** il pannello, quindi non si posizionano
## come gli altri: li mette in fila il contenitore.
func _tasto_del_podio(testo: String, colore: Color, tinta: Color, azione: Callable) -> Button:
	var pulsante := Button.new()
	pulsante.text = testo
	pulsante.custom_minimum_size = Vector2(240, 80)
	pulsante.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pulsante.add_theme_font_size_override("font_size", 34)
	pulsante.add_theme_font_override("font", carattere_titolo())
	pulsante.add_theme_color_override("font_color", tinta)
	pulsante.add_theme_color_override("font_hover_color", tinta)
	pulsante.add_theme_color_override("font_pressed_color", tinta)
	for stato in ["normal", "hover", "focus"]:
		pulsante.add_theme_stylebox_override(stato, lamella(colore, 0.95))
	pulsante.add_theme_stylebox_override("pressed", lamella(colore, 1.0))
	pulsante.pressed.connect(azione)
	return pulsante
