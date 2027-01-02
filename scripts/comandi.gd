class_name Comandi
extends CanvasLayer

## I comandi per il pollice, e il poco di interfaccia che serve al poligono.
##
## Schema: pollice sinistro sulla metà sinistra dello schermo per muoversi (la
## leva compare dove si appoggia il dito, non in un punto fisso), pollice destro
## sulla metà destra per mirare. Un tocco destro che non trascina è un colpo, e
## c'è comunque il pulsante FUOCO per chi preferisce. **Si mira anche trascinando dai
## bottoni** (tappa 20): il dito che parte lì sopra gira la visuale come sullo schermo libero.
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

## **Il vestito del misto 1** (tappa 11, blocco C3a): lamelle navy inclinate, cifre in oro. In partita non
## c'è più (tappa 20: «La visiera», `scripts/visiera/`); lo usano ancora i tabelloni e i banchi di prova.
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
const SENSIBILITA := 0.0034          ## radianti per punto della tela; in partita per `Preferenze.mira()`

## La seconda colonna di pulsanti, quella che riempie la scena: a sinistra della
## prima e più in alto di SALTA, così non si accavalla con niente.
const COLONNA_SCENA := -300.0
const ALTEZZA_SCENA := -330.0
const PASSO_SCENA := -94.0

var _dito_sinistro := -1
var _dito_destro := -1
## Il dito che tiene giù il fuoco: può essere lo stesso che mira, o un altro.
var _dito_fuoco := -1
## Il mouse vero che lo tiene giù (sul PC), e se da quando è sceso un dardo è già partito.
var _topo_sul_fuoco := false
var _topo_ha_sparato := false
## E quello che tiene giù LANCIA: anche la palla parte alzando il dito, dovunque sia arrivato.
var _dito_lancia := -1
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
var _testo_avviso := ""
var _tempo_avviso := 0.0
var _bottone_sfida: Button
var _bottone_livello: Button
var _pulsanti_di_scena := 0
## **Le schermate della Visiera** (tappa 20): il quadro in gioco, FUORI!, la pausa e la fine. Nascono con i
## comandi, spente, e qui si decide solo quando si aprono.
var _quadro: QuadroVisiera
## A SQUADRE: i segni dei compagni, chi si ha sotto al mirino, e se si gioca così.
var _compagni: CompagniVisiera
var _sotto_al_mirino := ""
var _a_squadre := false
var _fuori: VisieraFuori
var _pausa: VisieraPausa
var _impostazioni: VisieraImpostazioni
var _fine: VisieraFine
## Il mirino e la leva hanno un foglio loro: si ridisegnano solo quando cambiano.
var _mirino: Control
var _leva: Control
## Quanti punti dello schermo vale un punto del disegno, e il giro delle preferenze già applicato.
var _u := 1.0
var _giro_preferenze := -1
var _mancino := false
var _sensibilita := SENSIBILITA

## **Il colpo che si vede** (tappa 7, blocco B). Tre cose, tutte brevi: il
## marcatore sul mirino quando un colpo va a segno, la vignetta rossa sul bordo da
## cui arriva un colpo incassato, e i numeri che salgono dal punto d'impatto.
## Il marcatore durava 0,16 s, sottile e nel solo colore del dardo: sui muri rossi e arancioni
## della palestra non si vedeva (tappa 12, D3, scatti a 3× del 12/11/2026).
const DURATA_MARCATORE := 0.3
const DURATA_VIGNETTA := 0.55
const PUNTI_GRANDI := 48
const PUNTI_CON_PAROLA := 36
const ARIA_SOPRA := 0.3         ## in parti del corpo, sopra le maiuscole; altrettanta sotto
const VITA_ETICHETTA := 1.0
const SALTO_ETICHETTA := 0.55
const DURATA_SALTO := 0.14
const SALITA_ETICHETTA := 70.0   ## punti di schermo percorsi salendo
const ETICHETTE_IN_RISERVA := 6  ## costruite all'apertura, mai in partita

## **Si combatte**: si spara o si è colpiti, e per `MISCHIA` secondi dopo. Nel terzo di mezzo dello schermo restano il mirino, il segno del colpo, l'arco di chi ti spara
## e i punti che hai preso: gli annunci vanno in alto e piccoli (`QuadroVisiera`), i consigli aspettano.
const MISCHIA := 2.0
var _mischia := 0.0
var _marcatore := 0.0
var _vignetta := 0.0
var _verso_vignetta := Vector2(0, 1)
## `{"etichetta": Label, "punto": Vector3, "vita": float}`
var _etichette_volanti: Array[Dictionary] = []
## In GARA i colpi non fanno punti (tappa 11, blocco D1): l'etichetta che sale dal colpo
## dice che l'hai fermato, non quanto vale.
var senza_punti := false
## La freccia attorno al mirino: dove sta la prossima bandiera quando non la vedi.
## `Vector3.INF`: spenta.
var _freccia_meta := Vector3.INF
var _freccia_colore := Color.WHITE
var _freccia_testo := ""
## La bandiera è nello schermo ma dietro un muro: sopra il punto dove sta, il segnalino.
var _freccia_coperta := false
## Il verso della prossima svolta, in gradi (`Strada.giro`): `NAN` se alla meta ci si va dritti.
var _freccia_giro := NAN
## A SQUADRE la meta è il posto dove si combatte: invece del disco una targa coi metri, che c'è anche in vista. Quanto è coperta, da 0 a 1, cambia piano.
var _freccia_a_targa := false
var _targa_coperta := 0.0
## Da che parte sta il disco della freccia che punta in su: a sinistra (−1) o a destra (1).
var _freccia_disco := 1.0
## La PALLA (tappa 11, blocco D2): il pulsante LANCIA, e i sette pallini in alto — `0`
## niente, `1` segnata, `2` portata, `3` segnata e portata. Vuoto: spenti.
var _lancia: Button
var _colore_lancia := Color.WHITE
const MARGINE_FRECCIA := 110.0
## **La freccia sta attorno al mirino, non sul bordo dello schermo** (tappa 20, C1): sul bordo finiva sotto LANCIA e sotto
## il fuoco, cioè sotto il pollice. Mezze misure del riquadro su cui corre, in punti: fra i pollici, sotto l'annuncio e
## sopra il consiglio.
const RIQUADRO_FRECCIA := Vector2(186, 84)
## In su c'è meno posto: fra l'annuncio e il mirino.
const FRECCIA_IN_SU := 50.0
## Con la targa gira più larga, su un ovale: ai lati c'è posto fin quasi al bordo, e in basso agli angoli ci sono i pollici.
const OVALE_TARGA := Vector2(300, 84)
const TARGA_ALTA := 24.0
const TARGA_SOPRA := 24.0
const TARGA_CORPO := 16.0
## Di quanti punti di schermo l'etichetta parte sopra il colpo: grande (tappa 11), la
## scritta coprirebbe chi l'ha preso.
const ALZA_ETICHETTE := 70.0
var _prossima_etichetta := 0
var _quota_ricarica := 0.0
var _tasto_fuoco: Button
## **Il fuoco si riempie subito, tenendolo premuto** (tappa 20): lo sparo resta al rilascio, ma fino a qui
## tenendo giù il dito non succedeva niente, e sembrava rotto. Da zero a uno in `RIEMPIE` secondi.
const RIEMPIE := 0.22
var _carica := 0.0
var _tasto_salta: Button
## Il tasto della schivata (tappa 15, blocco B): quanto manca alla ricarica (da uno appena usata a zero) e
## il guizzo di quando torna pronta.
var _tasto_schivata: Button
var _quota_schivata := 0.0
var _guizzo_schivata := 0.0

## **La parola grande** (tappa 14, blocco F; nella Visiera dalla tappa 20): il sorpasso, i punti doppi presi
## da te, il traguardo. Il testo annunciato resta quello: lo leggono i collaudi e il pilota.
const PAROLE := ["SEI PRIMO!", "PUNTI DOPPI!", "TRAGUARDO!"]
const DURATA_PAROLA := 1.5

## La festa del podio: quello che ha spento, per riaccendere solo quello.
var _in_festa := false
var _spenti_dalla_festa: Array[CanvasItem] = []


func _ready() -> void:
	layer = 10
	_costruisci()
	if visible:
		_scalda_le_schermate()


## Costruiti spenti dietro la Home (`Arena.metti_in_piedi`), qui si accendono.
func accendi() -> void:
	visible = true
	_scalda_le_schermate()


## In pausa i tocchi non arrivano: quello che si stava premendo si lascia adesso, o la leva resterebbe giù.
func _notification(cosa: int) -> void:
	if cosa == NOTIFICATION_PAUSED:
		_lascia_tutto()
	elif (cosa == NOTIFICATION_APPLICATION_FOCUS_OUT or cosa == NOTIFICATION_WM_WINDOW_FOCUS_OUT) and Preferenze.a_raffica():
		# Il telefono è passato ad altro: il dito che teneva il fuoco potrebbe non dire mai che si è alzato.
		_smetti_di_sparare()


## Il fuoco non lo tiene più nessuno, e niente resta in coda. Per ricominciare il dito si deve riappoggiare.
func _smetti_di_sparare() -> void:
	_dito_fuoco = -1
	_topo_sul_fuoco = false
	_fuoco = false
	_carica = 0.0


func _lascia_tutto() -> void:
	_dito_sinistro = -1
	_dito_destro = -1
	_dito_lancia = -1
	_movimento = Vector2.ZERO
	_mira = Vector2.ZERO
	_smetti_di_sparare()
	_salto = false
	_schivata = false
	if _leva != null:
		_leva.queue_redraw()


func _process(delta: float) -> void:
	if _dito_destro != -1:
		_tempo_destro += delta
	if _tempo_avviso > 0.0:
		_tempo_avviso -= delta
		if _tempo_avviso <= 0.0:
			_testo_avviso = ""
	if _tempo_fischio > 0.0:
		_tempo_fischio -= delta
		_fischio.modulate.a = clampf(_tempo_fischio / 0.5, 0.0, 1.0)
		if _tempo_fischio <= 0.0:
			_fischio.text = ""
	_marcatore = maxf(_marcatore - delta, 0.0)
	_muovi_la_mischia(delta)
	_vignetta = maxf(_vignetta - delta, 0.0)
	_muovi_la_vita(delta)
	_muovi_chi_colpisce(delta)
	if _in_partita:
		_disponi_i_tasti()
		_muovi_il_fuoco(delta)
	if _guizzo_schivata > 0.0:
		_guizzo_schivata = maxf(_guizzo_schivata - delta, 0.0)
		_tasto_schivata.scale = Vector2.ONE * (1.0
				+ (GUIZZO_SCHIVATA - 1.0) * sin(PI * _guizzo_schivata / DURATA_GUIZZO))
	if _in_partita and not _in_festa:
		_quadro.fai_posto(_da_non_coprire())
	_muovi_le_etichette(delta)
	_targa_coperta = move_toward(_targa_coperta, float(_freccia_coperta), delta / 0.3)
	if _in_partita and _a_squadre:
		_compagni.occupati = _gia_scritto()
	var voluto := 1.0 if _segno_punto != Vector3.INF and _segno_chi == _segno_visto else 0.0
	_segno_quota = move_toward(_segno_quota, voluto,
			delta / (SEGNO_APPARE if voluto > 0.0 else SEGNO_SPARISCE))
	_segno_stretto = move_toward(_segno_stretto,
			1.0 if _segno_sopra and _quota_ricarica <= 0.0 else 0.0, delta / SEGNO_STRINGE)
	_disegno.queue_redraw()


## Un dardo è partito, o ne è arrivato uno.
func si_combatte() -> void:
	_mischia = MISCHIA


func in_mischia() -> bool:
	return _mischia > 0.0


## Il terzo di mezzo dello schermo, per largo e per alto.
func terzo_di_mezzo() -> Rect2:
	return Rect2(_disegno.size / 3.0, _disegno.size / 3.0)


func _muovi_la_mischia(delta: float) -> void:
	var prima := _quadro.mischia
	# Col dito sul fuoco si sta già mirando, anche se il dardo parte quando lo si alza.
	_mischia = MISCHIA if _dito_fuoco != -1 or _topo_sul_fuoco else maxf(_mischia - delta, 0.0)
	_quadro.mischia = in_mischia()
	_compagni.libero = terzo_di_mezzo() if in_mischia() else Rect2()
	if _quadro.mischia != prima and _sotto_al_mirino != "":
		_mirino.queue_redraw()


## Il fuoco si riempie mentre lo si tiene giù; si ridisegna solo se qualcosa si muove.
func _muovi_il_fuoco(delta: float) -> void:
	var prima := _carica
	# Trascinando il dito esce dal cerchio e il colpo resta in canna: si guarda il dito, non il bottone (che vale per il mouse).
	var giu := _dito_fuoco != -1 or _tasto_fuoco.button_pressed
	# A raffica è pieno proprio quando si entra in mira.
	_carica = minf(_carica + delta / (Giocatore.ATTESA_MIRA if Preferenze.a_raffica() else RIEMPIE), 1.0) if giu else 0.0
	if _carica != prima or _quota_ricarica > 0.0 or _fuoco_acceso:
		_tasto_fuoco.queue_redraw()
	_fuoco_acceso = _carica > 0.0 or _quota_ricarica > 0.0


var _fuoco_acceso := false


## Quanto è pieno il fuoco adesso, da zero a uno: lo guarda anche la linea di mira.
func carica_del_fuoco() -> float:
	return _carica


## I tasti vanno al loro posto quando cambia lo schermo o una preferenza (mano che spara, grandezza).
func _disponi_i_tasti() -> void:
	var u := Visiera.unita(_disegno.size)
	if _giro_preferenze == Preferenze.giro and is_equal_approx(u, _u) and _largo_disposto == _disegno.size.x:
		return
	_giro_preferenze = Preferenze.giro
	_u = u
	_largo_disposto = _disegno.size.x
	_mancino = Preferenze.mancino()
	_sensibilita = SENSIBILITA * Preferenze.mira()
	var w := Visiera.largo(_disegno.size)
	for tasto: Button in [_tasto_fuoco, _tasto_salta, _tasto_schivata, _lancia]:
		if tasto == null:
			continue
		var nome := String(tasto.get_meta("nome"))
		var mezzo := (TastiVisiera.raggio(nome) + (0.0 if nome == "FUOCO" else TastiVisiera.ATTORNO)) * u
		tasto.set_anchors_preset(Control.PRESET_TOP_LEFT)
		tasto.position = TastiVisiera.centro(nome, w) * u - Vector2.ONE * mezzo
		tasto.size = Vector2.ONE * mezzo * 2.0
		tasto.pivot_offset = Vector2.ONE * mezzo
		tasto.queue_redraw()
	if _bottone_pausa != null:
		_bottone_pausa.position = Vector2(62, 14) * u
		_bottone_pausa.size = Vector2(44, 44) * u
	_mirino.queue_redraw()
	_leva.queue_redraw()


var _largo_disposto := 0.0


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
	var p := Penna.new(_disegno, 1.0)
	var nero := Color(Visiera.GOMMA, _segno_quota)
	var camera := get_viewport().get_camera_3d()
	if dove != Vector2.INF and camera != null and is_instance_valid(_segno_visto):
		var petto := camera.unproject_position(_segno_visto.global_position + Vector3(0, 0.95, 0))
		var libero := petto.distance_to(dove) - SEGNO_RAGGIO
		var quanti := clampi(int(libero / 30.0), 0, 4)
		for i in quanti:
			var qui := petto.move_toward(dove, libero * (float(i) + 0.5) / float(quanti))
			p.tondo(qui.x, qui.y, 5.6, nero)
			p.tondo(qui.x, qui.y, 3.7, Color(Corpo.SEGNI[1] if _a_squadre else SEGNO_FILO, _segno_quota))
	var raggio := lerpf(SEGNO_RAGGIO, SEGNO_RAGGIO - 3.0, _segno_stretto) \
			* lerpf(1.4, 1.0, _segno_quota)
	var tratto := lerpf(4.6, 7.4, _segno_stretto)
	var tinta := Color.WHITE.lerp(SEGNO_ORA, _segno_stretto)
	tinta.a = _segno_quota
	p.anello(_segno_dove.x, _segno_dove.y, raggio, nero, tratto + 5.6)
	p.anello(_segno_dove.x, _segno_dove.y, raggio, tinta, tratto)
	p.posa()


## **L'anello della ricarica** (tappa 14): quanto manca al prossimo colpo, da uno appena
## sparato a zero. Lo dice chi gioca a ogni fotogramma; lo disegna il tasto del fuoco: il suo anello
## d'oro si richiude in senso orario (`TastiVisiera.fuoco`).
func ricarica(quota: float) -> void:
	_quota_ricarica = clampf(quota, 0.0, 1.0)


func quota_ricarica() -> float:
	return _quota_ricarica


## **Il tasto della schivata** (tappa 15, blocco B). In ricarica si spegne e l'anello gli si richiude; quando
## è pronto fa un guizzo. Scatta quando il dito **scende**, non quando si alza come gli altri: chi schiva lo
## fa perché il dardo sta arrivando.
const GUIZZO_SCHIVATA := 1.12
const DURATA_GUIZZO := 0.12


## Quanto manca alla prossima schivata, da uno appena usata a zero. Lo dice chi gioca a
## ogni fotogramma.
func ricarica_schivata(quota: float) -> void:
	quota = clampf(quota, 0.0, 1.0)
	if _tasto_schivata != null and quota != _quota_schivata:
		if quota <= 0.0:
			_guizzo_schivata = DURATA_GUIZZO
		_tasto_schivata.queue_redraw()
	_quota_schivata = quota


func quota_schivata() -> float:
	return _quota_schivata


## **La tua vita** (tappa 26): da 0 a 1, la barra in basso al centro la disegna il quadro; meno di zero la spegne (gara,
## palla, partita chiusa). `torna`: si sta ricaricando. Quando è bassa lo dice anche il bordo dello schermo (`_disegna_la_vita`).
##
## Nello SCONTRO i punti che salgono nascono più in alto: a dodici metri coprivano la barra di chi è stato
## colpito proprio mentre lampeggia.
const SOPRA_LA_BARRA := 34.0
## Il bordo: quanto entra nello schermo, uguale sui quattro lati (in parti dell'altezza), quanto è acceso sul filo, quanto a un terzo della strada, e in quanto si
## accende e si spegne. Fino al 30/12/2026 era un velo largo l'undici per cento per parte, che sbiadiva la scena finché la vita non tornava (Ludovico).
const BORDO_ENTRA := 0.075
const BORDO_ACCESO := 0.88
const BORDO_A_UN_TERZO := 0.30
const BORDO_TINTA := Color(0.78, 0.02, 0.05)
const BORDO_CAMBIA := 0.25
var _bordo := 0.0
var _torna := 0.0
var _batte := 0.0


func vita(quota: float, torna := false) -> void:
	_quadro.vita = quota
	_quadro.torna = torna and quota < 1.0


func vita_mostrata() -> float:
	return _quadro.vita


## Quanto è acceso il bordo adesso, da 0 a 1, e quanto è d'oro (la vita torna): lo legge il collaudo.
func bordo_della_vita() -> Vector2:
	return Vector2(_bordo, _torna)


func _muovi_la_vita(delta: float) -> void:
	var quota: float = _quadro.vita
	var voluto := 0.0
	if quota >= 0.0 and quota < 1.0 and not _fuori.visible:
		# A due colpi dalla fine si accende, all'ultimo è pieno. Mentre torna si ritira con lei, fino in fondo.
		voluto = (1.0 - quota) if _quadro.torna else (0.0 if quota > QuadroVisiera.VITA_BASSA + 0.001 else (1.0 if quota <= 0.2 else 0.65))
	_bordo = move_toward(_bordo, voluto, delta / BORDO_CAMBIA)
	_torna = move_toward(_torna, 1.0 if _quadro.torna else 0.0, delta / BORDO_CAMBIA)
	_batte = fmod(_batte + delta * (1.5 if quota <= 0.2 else 1.0), 1.0) if _bordo > 0.0 else 0.0


## **La vita bassa si vede senza guardare la barra**: un bordo rosso scuro, stretto, che sfuma in fretta e batte piano; la scena resta com'è. Il colpo appena
## preso è un'altra cosa (`_disegna_la_vignetta`): forte, per mezzo secondo. Quando la vita torna il bordo diventa d'oro, smette di battere e si ritira.
## Quattro lati di due strisce, che si toccano agli angoli: nessun disegno sopra a un altro.
func _disegna_la_vita() -> void:
	if _bordo <= 0.01:
		return
	var misura := _disegno.size
	var tinta := BORDO_TINTA.lerp(Visiera.ORO, _torna)
	var batte := lerpf(0.86 + 0.14 * cos(TAU * _batte), 1.0, _torna)
	var quanto := BORDO_ACCESO * lerpf(1.0, 0.75, _torna) * _bordo * batte
	var largo := misura.y * BORDO_ENTRA * lerpf(0.6, 1.0, _bordo)
	var prima := 0.0
	var tinte: Array[Color] = [Color(tinta, quanto), Color(tinta, quanto * BORDO_A_UN_TERZO), Color(tinta, 0.0)]
	for passo in 2:
		var dopo: float = [largo * 0.34, largo][passo]
		var da := Rect2(Vector2.ZERO, misura).grow(-prima)
		var a := Rect2(Vector2.ZERO, misura).grow(-dopo)
		var fuori_ := [da.position, Vector2(da.end.x, da.position.y), da.end, Vector2(da.position.x, da.end.y)]
		var qui := [a.position, Vector2(a.end.x, a.position.y), a.end, Vector2(a.position.x, a.end.y)]
		for i in 4:
			var k := (i + 1) % 4
			_disegno.draw_polygon(PackedVector2Array([fuori_[i], fuori_[k], qui[k], qui[i]]), PackedColorArray([tinte[passo], tinte[passo], tinte[passo + 1], tinte[passo + 1]]))
		prima = dopo


## Il marcatore sul mirino: un colpo è andato a segno.
func segna_il_colpo() -> void:
	_marcatore = DURATA_MARCATORE


## Un colpo incassato, e da che parte dello schermo è arrivato (destra positiva,
## giù positivo: davanti è in alto, dietro in basso).
func colpo_incassato_da(verso: Vector2) -> void:
	si_combatte()
	_vignetta = DURATA_VIGNETTA
	_verso_vignetta = verso if verso.length_squared() > 0.01 else Vector2(0, 1)


## **Chi ti ha colpito, quando non si vede** (tappa 25): chi gioca dagli occhi non ha davanti il proprio corpo che si piega, e la fascia rossa dice
## solo il lato. Un arco d'oro attorno al mirino, con la punta verso chi ha tirato: resta girato verso il suo posto mentre ci si volta, e quando
## entra nell'inquadratura se ne va. Il posto è quello di quando ha tirato: dice da dove, non lo segue.
const ARCO_DURA := 1.2
const ARCHI := 3
## In punti dal mirino, e in radianti da una parte e dall'altra: largo un quattordicesimo dello schermo, a un quarto dell'altezza, dove l'occhio sta già.
const ARCO_LONTANO := 98.0
const ARCO_LARGO := 0.30
const ARCO_SPESSO := 6.5
const ARCO_TINTA := Visiera.ORO
var _chi_colpisce: Array[Dictionary] = []      ## {"punto", "vita", "luce"}


func segna_chi_colpisce(punto: Vector3) -> void:
	_chi_colpisce = _chi_colpisce.filter(func(s: Dictionary) -> bool: return (s["punto"] as Vector3).distance_to(punto) > 2.5)
	if _chi_colpisce.size() >= ARCHI:
		_chi_colpisce.pop_front()
	_chi_colpisce.append({"punto": punto, "vita": ARCO_DURA, "luce": 0.0 if _in_vista(punto) else 1.0})


## Gli archi accesi adesso, dal più vecchio: da che parte puntano, sullo schermo (destra positiva, giù è dietro), e quanto si vedono. Lo legge il collaudo.
func archi_dei_colpi() -> Array[Vector3]:
	var tutte: Array[Vector3] = []
	for s in _chi_colpisce:
		var verso := _da_che_parte(s["punto"])
		tutte.append(Vector3(verso.x, verso.y, float(s["luce"]) * clampf(float(s["vita"]) / 0.35, 0.0, 1.0)))
	return tutte


func _in_vista(punto: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	return camera != null and not camera.is_position_behind(punto) \
			and Rect2(Vector2.ZERO, _disegno.size).grow(-20.0).has_point(camera.unproject_position(punto))


func _da_che_parte(punto: Vector3) -> Vector2:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return Vector2(0, 1)
	var scarto := punto - camera.global_position
	var avanti := -camera.global_basis.z
	var verso := Vector2(scarto.x * -avanti.z + scarto.z * avanti.x, -(scarto.x * avanti.x + scarto.z * avanti.z))
	return verso.normalized() if verso.length_squared() > 0.0001 else Vector2(0, 1)


func _muovi_chi_colpisce(delta: float) -> void:
	for s in _chi_colpisce:
		s["vita"] = float(s["vita"]) - delta
		s["luce"] = move_toward(float(s["luce"]), 0.0 if _in_vista(s["punto"]) else 1.0, delta / 0.15)
	_chi_colpisce = _chi_colpisce.filter(func(s: Dictionary) -> bool: return float(s["vita"]) > 0.0)


func _disegna_chi_colpisce() -> void:
	if _chi_colpisce.is_empty():
		return
	var p := Penna.new(_disegno, Visiera.unita(_disegno.size))
	var mezzo := Vector2(Visiera.largo(_disegno.size), Visiera.ALTO) * 0.5
	var quali := archi_dei_colpi()
	for i in quali.size():
		var eta := ARCO_DURA - float(_chi_colpisce[i]["vita"])
		p.alfa = quali[i].z
		if p.alfa <= 0.0:
			continue
		# Entra da fuori con un colpo secco, in un decimo.
		var lontano := ARCO_LONTANO + 22.0 * pow(1.0 - minf(eta / 0.12, 1.0), 2.0)
		var dove := atan2(quali[i].y, quali[i].x)
		var punta := PackedVector2Array()
		for q: Vector2 in [Vector2(lontano + ARCO_SPESSO * 0.5 + 9.5, 0), Vector2(lontano, 9.0), Vector2(lontano, -9.0)]:
			q = mezzo + q.rotated(dove)
			punta.append(p.punto(q.x, q.y))
		var nero := Color(Visiera.GOMMA, 0.85)
		p.bordo(punta, nero, 5.0)
		p.anello(mezzo.x, mezzo.y, lontano, nero, ARCO_SPESSO + 5.0, dove - ARCO_LARGO - 0.025, dove + ARCO_LARGO + 0.025)
		p.pieno(punta, ARCO_TINTA)
		p.anello(mezzo.x, mezzo.y, lontano, ARCO_TINTA, ARCO_SPESSO, dove - ARCO_LARGO, dove + ARCO_LARGO)
	p.alfa = 1.0
	p.posa()


## I punti che salgono dal punto d'impatto: «+50 DI SPONDA». Le etichette sono
## sei, in riserva; la settima riusa la più vecchia.
## **Una raffica è una scritta sola** (tappa 26): cinque numeri al secondo sopra la stessa testa non si leggono. `chi`: su chi si somma; finché la sua
## scritta è accesa il numero cresce lì, e quando esce dice «+100 ELIMINATO».
func punti_dal_mondo(dove: Vector3, punti: int, muri: int, bonus := false, chi: Object = null, eliminato := false) -> void:
	if chi == null:
		scritta_dal_mondo(dove,
				TESTO_FERMATO if senza_punti and not bonus else testo_del_colpo(punti, muri, bonus))
		return
	if _a_squadre:
		# Lì non ci sono punti: i colpi si leggono dalla barra di chi li prende, e si scrive solo quello che conta.
		if eliminato:
			scritta_dal_mondo(dove, UNO_IN_PIU)
		return
	var quale := chi.get_instance_id()
	var somma := punti
	for i in _etichette_volanti.size():
		var voce: Dictionary = _etichette_volanti[i]
		if int(voce.get("chi", 0)) == quale and float(voce["vita"]) > 0.0:
			somma += int(voce["somma"])
			_prossima_etichetta = i
	var testo := "+%d %s" % [somma, ELIMINATO] if eliminato else testo_del_colpo(somma, muri)
	var ultima: Dictionary = _etichette_volanti[_prossima_etichetta] if not _etichette_volanti.is_empty() else {}
	scritta_dal_mondo(dove, testo)
	if not ultima.is_empty():
		ultima["chi"] = quale if not eliminato else 0
		ultima["somma"] = somma


const ELIMINATO := "ELIMINATO"
const UNO_IN_PIU := "+1 ELIMINATO"


## Una scritta qualunque che sale da un punto del mondo: i punti di un colpo, o una pillola.
func scritta_dal_mondo(dove: Vector3, testo: String) -> void:
	if _etichette_volanti.is_empty():
		return
	var voce: Dictionary = _etichette_volanti[_prossima_etichetta]
	_prossima_etichetta = (_prossima_etichetta + 1) % _etichette_volanti.size()
	voce["punto"] = dove
	voce["vita"] = VITA_ETICHETTA
	voce["chi"] = 0
	var etichetta: Label = voce["etichetta"]
	# I punti da soli grandi, quelli con una parola accanto più piccoli: il carattere è largo.
	etichetta.add_theme_font_size_override("font_size", PUNTI_GRANDI if testo.length() <= 5 else PUNTI_CON_PAROLA)
	etichetta.text = testo
	etichetta.reset_size()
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
		return "+%d BERSAGLIO" % punti
	return ("+%d" if muri <= 0 else "+%d DI SPONDA") % punti


## L'etichetta del colpo a segno in GARA: chi l'incassa torna alla sua ultima bandiera.
const TESTO_FERMATO := "FERMATO!"


## L'annuncio grosso del colpo, al centro, fuori dalla partita: «+25 PUNTI», «+50 DI SPONDA».
static func annuncio_del_colpo(punti: int, muri: int) -> String:
	return ("+%d PUNTI" if muri <= 0 else "+%d DI SPONDA") % punti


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
				- Vector2(0.0, ALZA_ETICHETTE + SALITA_ETICHETTA * quota
				+ (SOPRA_LA_BARRA if _quadro.vita >= 0.0 else 0.0))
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
			# La riga del carattere ha aria sopra le lettere: la si toglie, o i punti scendono sul mirino.
			etichetta.global_position.y = ingombro.end.y - ARIA_SOPRA * etichetta.get_theme_font_size("font_size")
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
	for ingombro: Rect2 in [_ingombro_delle_scritte(), _quadro.ingombro_della_notizia()]:
		if ingombro.has_area():
			scritte.append(ingombro)
	# Anche fra loro (30/12/2026: «BRAMOSTO»): di due nomi nello stesso posto resta quello di chi è più vicino. A SQUADRE se ne legge comunque uno solo (`CompagniVisiera`).
	var in_ordine: Array = []
	for nodo in get_tree().get_nodes_in_group(Avversario.GRUPPO):
		var avversario := nodo as Avversario
		if avversario != null and avversario.visible and not avversario.con_te and avversario.si_mostra():
			var lontano := camera.global_position.distance_to(avversario.global_position)
			if lontano < Avversario.PORTATA_NOMI_APERTA:
				in_ordine.append([lontano, avversario])
	in_ordine.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for voce: Array in in_ordine:
		var nome := (voce[1] as Avversario).rettangolo_del_nome(camera)
		if not nome.has_area():
			continue
		if scritte.any(func(r: Rect2) -> bool: return r.intersects(nome)):
			(voce[1] as Avversario).zittisci_il_nome(NOME_SOTTO_UNA_SCRITTA)
		elif not _a_squadre:
			scritte.append(nome)


## Quello che si sta seguendo con gli occhi, e una scritta grande non deve coprire: il cerchio dell'anticipo, il numero della
## tua bandiera (nel mondo, o nel suo segnalino) e la freccia.
func _da_non_coprire() -> Array[Rect2]:
	var cose: Array[Rect2] = []
	var cerchio := dove_il_segno()
	if cerchio != Vector2.INF:
		cose.append(Rect2(cerchio, Vector2.ZERO).grow(SEGNO_RAGGIO + 6.0))
	if _freccia_meta == Vector3.INF:
		return cose
	var freccia_ := dove_la_freccia()
	if freccia_ != Vector2.INF and not is_nan(_freccia_giro):
		cose.append(Rect2(freccia_, Vector2.ZERO).grow(30.0))
	var segnalino := dove_il_segnalino()
	if segnalino != Vector2.INF:
		cose.append(Rect2(segnalino - Vector2(0, 46.0), Vector2.ZERO).grow(30.0))
	var camera := get_viewport().get_camera_3d()
	if not _freccia_coperta and _freccia_testo.is_valid_int() and camera != null and not camera.is_position_behind(_freccia_meta):
		# Il numero sull'asta è alto un metro e sessanta: quanto prende sullo schermo dipende da quanto è lontano.
		var alto := NUMERO_ALTO * _disegno.size.y * 0.5 / tan(deg_to_rad(camera.fov) * 0.5) \
				/ maxf(camera.global_position.distance_to(_freccia_meta), 1.0)
		cose.append(Rect2(camera.unproject_position(_freccia_meta), Vector2.ZERO).grow(alto * 0.5 + 4.0))
	return cose


## A SQUADRE, dove i nomi dei compagni non devono andare: la targa del punto caldo, la riga degli eliminati e le scritte al centro.
func _gia_scritto() -> Array[Rect2]:
	var fuori_: Array[Rect2] = []
	for ingombro: Rect2 in [_ingombro_delle_scritte(), _quadro.ingombro_della_notizia()]:
		if ingombro.has_area():
			fuori_.append(ingombro.grow(2.0))
	var segnalino := dove_il_segnalino()
	if _freccia_a_targa and segnalino != Vector2.INF:
		var targa := posto_della_targa(Penna.new(_disegno, _u), segnalino / _u - Vector2(0, TARGA_SOPRA))
		fuori_.append(Rect2(targa.position * _u, targa.size * _u).grow(4.0))
	return fuori_


## Quanto è alto, in metri, il numero in cima all'asta (`Bandiere._asta`).
const NUMERO_ALTO := 1.6


## Il posto che si prendono le scritte al centro (l'annuncio, o la parola grande): un rettangolo vuoto
## quando non ce ne sono.
func _ingombro_delle_scritte() -> Rect2:
	var posto := _quadro.ingombro()
	return posto.grow(6.0) if posto.has_area() else posto


func _unhandled_input(evento: InputEvent) -> void:
	var meta := _disegno.size.x * 0.5

	if evento is InputEventScreenTouch:
		_leva.queue_redraw()
		if evento.pressed:
			# Chi spara con la sinistra ha la leva a destra e mira dall'altra parte (`Preferenze`).
			var dalla_leva: bool = (evento.position.x < meta) != _mancino
			if dalla_leva and _dito_sinistro == -1:
				_dito_sinistro = evento.index
				_centro_leva = evento.position
				_punta_leva = evento.position
			elif not dalla_leva:
				_comincia_a_mirare(evento.index, evento.position)
		else:
			if evento.index == _dito_sinistro:
				_dito_sinistro = -1
				_movimento = Vector2.ZERO
			elif evento.index == _dito_destro:
				# Tocco corto e fermo: è un colpo. Se ha trascinato, stava mirando.
				if _percorso_destro < SOGLIA_TRASCINAMENTO and _tempo_destro < TEMPO_COLPO and not _fuori.visible:
					_fuoco = true
				_dito_destro = -1

	elif evento is InputEventScreenDrag:
		if evento.index == _dito_sinistro:
			_leva.queue_redraw()
			_punta_leva = evento.position
			var scarto := _punta_leva - _centro_leva
			if scarto.length() < ZONA_MORTA:
				_movimento = Vector2.ZERO
			else:
				_movimento = scarto.limit_length(RAGGIO_LEVA) / RAGGIO_LEVA
		else:
			_mira_col_dito(evento.index, evento.position)


## Un dito alla volta comanda la mira: il primo che arriva, e finché non si alza resta il suo.
func _comincia_a_mirare(dito: int, dove: Vector2) -> void:
	if _dito_destro != -1:
		return
	_dito_destro = dito
	_punto_destro = dove
	_percorso_destro = 0.0
	_tempo_destro = 0.0


func _mira_col_dito(dito: int, dove: Vector2) -> void:
	if dito != _dito_destro:
		return
	# Lo scarto se lo calcola il gioco, da dove stava questo dito la
	# volta prima. `evento.relative` sulla pagina web è quello sbagliato.
	var passo := dove - _punto_destro
	_punto_destro = dove
	_percorso_destro += passo.length()
	# Mentre si è fuori il dito si segue e basta: al rientro la visuale non fa il salto di quello che ha strisciato intanto.
	if not _fuori.visible:
		_mira += passo * _sensibilita


## **Si mira anche da questo bottone** (tappa 20): il dito che ci si appoggia fa quello che fa il bottone, e trascinando
## gira la visuale. Il motore continua a dare al bottone il dito che ci è partito sopra, anche quando ne esce.
func _si_mira_da(tasto: Button) -> Button:
	tasto.gui_input.connect(func(evento: InputEvent) -> void: _dito_su_un_tasto(tasto, evento))
	return tasto


func _dito_su_un_tasto(tasto: Button, evento: InputEvent) -> void:
	if evento is InputEventScreenDrag:
		var dove := tasto.get_global_transform_with_canvas() * (evento as InputEventScreenDrag).position
		if _dito_destro == -1 and evento.index == _dito_fuoco and Preferenze.a_raffica():
			# Mirava un altro dito, che si è alzato: chi tiene premuto il fuoco prende la visuale da dov'è, senza salto.
			_comincia_a_mirare(evento.index, dove)
		_mira_col_dito(evento.index, dove)
	elif evento is InputEventMouseButton and evento.pressed:
		# Vero o finto: quello finto arriva prima del suo dito, che lo dice subito dopo. Il secondo dito finto mouse non ne ha, e per lui il
		# «giù» del bottone arriva dopo: non si guarda quello.
		tasto.set_meta("col_dito", false)
	elif evento is InputEventScreenTouch and evento.pressed:
		tasto.set_meta("col_dito", true)
		_comincia_a_mirare(evento.index, tasto.get_global_transform_with_canvas() * (evento as InputEventScreenTouch).position)
		if tasto.has_meta("fuoco"):
			# L'ultimo arrivato: se il telefono si è perso l'alzata di uno di prima, il fuoco non resta muto.
			_dito_fuoco = evento.index
			# **A raffica il dardo parte adesso** (tappa 26); quanto a lungo si tiene lo legge chi gioca (`fuoco_tenuto`).
			_fuoco = _fuoco or Preferenze.a_raffica()
		elif tasto.has_meta("lancia"):
			_dito_lancia = evento.index
	elif evento is InputEventScreenTouch:
		if evento.index == _dito_destro:
			_dito_destro = -1
		if evento.index == _dito_fuoco:
			_dito_fuoco = -1
			if Preferenze.a_raffica():
				_fuoco = _fuoco and not evento.canceled
			else:
				# **Un colpo alla volta: parte qui, dovunque sia arrivato il dito.** Un tocco che il telefono si riprende (una notifica) no.
				_fuoco = _fuoco or not evento.canceled
		if evento.index == _dito_lancia:
			_dito_lancia = -1
			if not evento.canceled:
				lancio_richiesto.emit()


## Il bottone ha detto «premuto». Col dito il colpo l'ha già deciso `_dito_su_un_tasto`, e il finto mouse del telefono non
## deve farne partire un altro: né quando il dito si alza, né quando il bottone sparisce sotto il dito (chi viene preso col
## pollice sul fuoco: il motore glielo dà per premuto, e il colpo restava in coda per il rientro). Col mouse vero il colpo è questo.
func _fuoco_dal_bottone(tasto: Button) -> void:
	if not tasto.get_meta("col_dito", false) and not (Preferenze.a_raffica() and _topo_ha_sparato):
		_fuoco = true


## A raffica anche il mouse spara quando scende. Si guarda alla fine del giro degli eventi: il finto mouse del telefono arriva prima
## del suo dito, e lì il dito l'ha già detto.
func _topo_sul_bottone(tasto: Button, giu: bool) -> void:
	if not giu:
		_topo_sul_fuoco = false
		return
	_topo_ha_sparato = false
	if not Preferenze.a_raffica():
		return
	await get_tree().process_frame
	if is_instance_valid(tasto) and tasto.button_pressed and not tasto.get_meta("col_dito", false):
		_topo_sul_fuoco = true
		_topo_ha_sparato = true
		_fuoco = true


func _lancio_dal_bottone() -> void:
	if not _lancia.get_meta("col_dito", false):
		lancio_richiesto.emit()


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


## Il fuoco è tenuto giù adesso, da un dito o dal mouse sul bottone. Da quanto, lo conta chi gioca: dal VIA, o da quando è in campo.
func fuoco_tenuto() -> bool:
	return _dito_fuoco != -1 or _topo_sul_fuoco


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


## **Il fischio d'inizio**: 3, 2, 1, VIA!, al centro dello schermo e grande quanto serve.
func fischio(testo: String) -> void:
	_fischio.text = testo
	_fischio.modulate.a = 1.0
	_tempo_fischio = 0.9


## **Il pulsante LANCIA** (tappa 11, blocco D2, la proposta approvata il 13/10/2026): compare sopra il fuoco
## solo quando porti una palla, con l'anello nel colore di quella che parte (il fondo resta scuro: pieno nel
## colore, con la palla rossa in mano, si confondeva col fuoco — LEARNED § 73).
func lancia(visibile: bool, colore := Color.WHITE) -> void:
	if _lancia == null:
		if not visibile:
			return
		_lancia = _si_mira_da(_tasto("LANCIA", _lancio_dal_bottone))
		_lancia.set_meta("lancia", true)
		_lancia.draw.connect(func() -> void:
			TastiVisiera.lancia(_lancia, _u, _lancia.button_pressed, _colore_lancia))
		_giro_preferenze = -1
	if visibile and not colore.is_equal_approx(_colore_lancia):
		_colore_lancia = colore
		_lancia.queue_redraw()
	_lancia.visible = visibile and not _guarda and not _fuori.visible


func lancia_visibile() -> bool:
	return _lancia != null and _lancia.visible


func colore_del_lancio() -> Color:
	return _colore_lancia


## Le sette palle, sotto i tuoi punti: le disegna il quadro.
func pallini(stati: Array, colori: Array = []) -> void:
	_quadro.pallini = stati
	_quadro.colori_pallini = colori


## Il numero della bandiera coperta in un disco nero con l'anello nel suo colore, e la punta in giù verso il
## punto dove sta: il colore dice quale bandiera è, il nero fa da fondo su qualunque muro.
func _disegna_il_segnalino(dove: Vector2) -> void:
	var tondo := dove - Vector2(0, 46.0)
	var punta := PackedVector2Array([dove, tondo + Vector2(-16.0, 20.0), tondo + Vector2(16.0, 20.0)])
	var p := Penna.new(_disegno, 1.0)
	p.pieno(punta, Color(Visiera.GOMMA, 0.8))
	_disco(p, tondo)
	p.posa()


## **Quello che riguarda te**, al centro, uno alla volta: cosa è appena successo. `dettaglio` è la riga sotto («150 PUNTI»
## sotto alla parola grande, «Se segna la dorata, è finita.» sotto a un annuncio). Le cose degli altri sono `notizia`.
func annuncia(testo: String, dettaglio := "", durata := QuadroVisiera.VITA_ANNUNCIO) -> void:
	_testo_avviso = testo
	_tempo_avviso = durata if testo != "" else 0.0
	# Uno alla volta: il VIA! lascia il posto a quello che succede dopo.
	if testo != "" and _tempo_fischio > 0.0:
		_tempo_fischio = minf(_tempo_fischio, 0.1)
	if PAROLE.has(testo):
		_quadro.annuncia("")
		_quadro.parola(testo, dettaglio, DURATA_PAROLA)
		_tempo_avviso = DURATA_PAROLA
		return
	# Un annuncio nuovo prende il posto della parola: due scritte non si coprono mai.
	_quadro.parola("")
	_quadro.annuncia(testo, durata, dettaglio)


## La riga sotto all'annuncio, se c'è.
func dettaglio_annunciato() -> String:
	return _quadro.dettaglio_annunciato()


## Una cosa successa a un altro: piccola, di lato, sotto i tre in testa.
func notizia(testo: String) -> void:
	_quadro.notizia(testo)


func testo_della_notizia() -> String:
	return _quadro.testo_della_notizia()


## Il consiglio della prima volta (`Consigli`): che cosa fare, perché, e il tasto da mostrare. Vuoto, si spegne.
func consiglia(che: String, perche := "", tasto := "") -> void:
	_quadro.consiglia(che, perche, tasto)


## La regola di una partita a squadre, mentre il conto scende.
func regola(accesa: bool) -> void:
	_quadro.regola(accesa)


func testo_della_regola() -> String:
	return _quadro.testo_della_regola()


func consiglio_fatto() -> void:
	_quadro.consiglio_fatto()


func testo_del_consiglio() -> String:
	return _quadro.testo_del_consiglio()


func consiglio_in_uscita() -> bool:
	return _quadro.consiglio_in_uscita()


## Quello che l'annuncio dice adesso: lo leggono i collaudi.
func testo_annunciato() -> String:
	return _testo_avviso


## **La parola grande**, con la sua riga di dettaglio. `del_podio` è la misura della festa di fine partita.
## Una parola vuota la spegne.
func parola(testo: String, dettaglio := "", durata := DURATA_PAROLA, del_podio := false) -> void:
	_quadro.annuncia("")
	_quadro.parola(testo, dettaglio, durata, del_podio)


## La parola grande che si vede adesso, o niente: la leggono i collaudi.
func testo_parola() -> String:
	return _quadro.parola_grande()


## Il posto che si prendono la parola e la sua riga: serve al collaudo, che controlla che non tocchi né
## l'orologio né il mirino.
func ingombro_della_parola() -> Rect2:
	return _quadro.ingombro() if testo_parola() != "" else Rect2()


## **La festa del podio** (tappa 14, blocco F): a partita finita, dove ci sono le tribune, per qualche secondo
## si guardano i primi tre e non si gioca. Si spegne tutto tranne la parola grande. Spenta, si riaccende solo
## quello che aveva spento lei.
func festa(accesa: bool) -> void:
	if accesa == _in_festa:
		return
	_in_festa = accesa
	_quadro.spento = accesa
	_accendi_i_comandi(not accesa)


## **Sei arrivato e guardi gli altri** (GARA, tappa 20): via mirino, leva e tasti; restano l'orologio, i tre in
## testa e la pausa, e in basso si dice che un tocco basta.
func guarda_gli_arrivi(accesi: bool) -> void:
	if accesi == _guarda:
		return
	_guarda = accesi
	_accendi_i_comandi(not accesi)
	if _bottone_pausa != null:
		_bottone_pausa.visible = true
	_mirino.visible = true
	_mirino.queue_redraw()


var _guarda := false


## `lascia`: le dita appoggiate si dimenticano. Fuori per un secondo no: il pollice sulla leva è ancora lì, e al
## rientro si corre già (il pilota ci era rimasto fermo due secondi, 26/12/2026).
func _accendi_i_comandi(accesi: bool, lascia := true) -> void:
	if accesi:
		for nodo in _spenti_dalla_festa:
			if is_instance_valid(nodo):
				nodo.visible = true
		_spenti_dalla_festa.clear()
		return
	if lascia:
		_lascia_tutto()
	var da_spegnere: Array = [_disegno, _leva, _mirino, _compagni]
	for figlio in get_children():
		if figlio is Button:
			da_spegnere.append(figlio)
	for nodo: CanvasItem in da_spegnere:
		if nodo.visible:
			nodo.visible = false
			_spenti_dalla_festa.append(nodo)


# ------------------------------------------------------------------ fuori, pausa, fine

## **FUORI!** (`VisieraFuori`): `dati` è `{"chi", "come", "vita", "per"}`; vuoto, si torna in campo.
func fuori(dati: Dictionary) -> void:
	# Le dita già giù continuano a comandare leva e mira, ma quello che stavano per fare è finito lì: niente colpo in coda.
	_smetti_di_sparare()
	_dito_lancia = -1
	_tempo_destro = TEMPO_COLPO
	_mira = Vector2.ZERO
	_salto = false
	_schivata = false
	if dati.is_empty():
		if _fuori.visible:
			_fuori.chiudi()
			_quadro.visible = true
			_accendi_i_comandi(true)
		return
	_quadro.visible = false
	_vignetta = 0.0
	_mischia = 0.0
	_chi_colpisce.clear()
	_spegni_i_punti()
	_accendi_i_comandi(false, false)
	dati["mappa"] = _mappa()
	_fuori.racconta(dati)


func si_vede_fuori() -> bool:
	return _fuori.visible


func testo_di_fuori() -> String:
	return _fuori.dice()


## **La pausa**: si ferma tutto il gioco, e si riparte da lì. Fuori dalla partita, e a partita finita, non c'è.
func metti_in_pausa() -> void:
	if not _in_partita or in_pausa() or _fine.visible or _fuori.visible or _in_festa:
		return
	_lascia_tutto()
	_spegni_i_punti()
	_pausa.ferma(_mappa(), _quadro.tempo, "Blu %d, Arancio %d." % [_quadro.squadre[0], _quadro.squadre[1]] if _a_squadre
			else "Sei %d° con %s." % [_quadro.posto, _quadro.sotto.get_slice(" su ", 0)])
	# Sotto il velo si vede il campo, non i comandi. Fuori e arrivo hanno già spento i loro.
	_spenti_dalla_pausa.clear()
	for figlio in get_children():
		if (figlio is Button or figlio in [_quadro, _disegno, _mirino, _leva, _fischio, _compagni]) and (figlio as CanvasItem).visible:
			(figlio as CanvasItem).visible = false
			_spenti_dalla_pausa.append(figlio)
	get_tree().paused = true


var _spenti_dalla_pausa: Array[CanvasItem] = []


func riprendi() -> void:
	get_tree().paused = false
	_pausa.chiudi()
	for nodo in _spenti_dalla_pausa:
		nodo.visible = true
	_spenti_dalla_pausa.clear()


## I punti che stavano salendo: sotto un velo resterebbero lì, fermi, dietro alle scritte.
func _spegni_i_punti() -> void:
	for voce in _etichette_volanti:
		voce["vita"] = 0.0
		(voce["etichetta"] as Label).visible = false


func in_pausa() -> bool:
	return _pausa.visible or (_impostazioni != null and _impostazioni.aperta())


## Un tocco lì è per la pausa, non per il campo.
func sul_tasto_di_pausa(dove: Vector2) -> bool:
	return _bottone_pausa != null and _bottone_pausa.visible and _bottone_pausa.get_global_rect().has_point(dove)


## Le impostazioni si aprono sopra al gioco fermo: chiuse, si torna alla pausa, e quello che si è cambiato vale già.
func _impostazioni_dalla_pausa() -> void:
	if _impostazioni == null:
		_impostazioni = VisieraImpostazioni.new()
		_impostazioni.in_partita = true
		add_child(_impostazioni)
		_impostazioni.chiusa.connect(func() -> void:
			_pausa._scrivi_la_visuale()
			_impostazioni.vai_a(_pausa, true))
		_impostazioni.visuale.connect(_visuale_a_gioco_fermo)
	_impostazioni.prepara(_mappa())
	_pausa.vai_a(_impostazioni)


## La visuale cambiata dalla pausa vale subito, anche se i fotogrammi del gioco sono fermi: dietro al velo si vede già quella nuova.
func _visuale_a_gioco_fermo() -> void:
	var arena := get_parent()
	if arena != null and arena.has_method("giocatore"):
		(arena.call("giocatore") as Giocatore).visuale_subito()


## La mappa che si gioca, per il riflesso nella visiera.
func _mappa() -> String:
	var arena := get_parent()
	return String(arena.call("mappa_aperta")) if arena != null and arena.has_method("mappa_aperta") else Mappe.DI_SERIE


## **La fine** (`VisieraFine`): `dati` li prepara l'arena. Sotto non si gioca più: comandi e quadro spenti.
func fine(dati: Dictionary) -> void:
	annuncia("")
	_quadro.parola("")
	_quadro.spento = true
	_accendi_i_comandi(false)
	_fine.racconta(dati)
	# Il muro della schermata copre tutto: la scena sotto non si disegna, e il telefono riposa.
	get_viewport().disable_3d = true


## Se c'è qualcosa da premere sul campo: alla fine, fuori e all'arrivo no.
func tasti_accesi() -> bool:
	for figlio in get_children():
		if figlio is Button and (figlio as Button).visible:
			return true
	return false


func fine_aperta() -> bool:
	return _fine.visible


## Quello che c'è scritto nella schermata finale.
func dati_della_fine() -> Dictionary:
	return _fine.dati()


func chiudi_la_fine() -> void:
	if not _fine.visible:
		return
	_fine.chiudi()
	get_viewport().disable_3d = false
	_quadro.spento = false
	_accendi_i_comandi(true)


func _exit_tree() -> void:
	# Chi esce dalla fine non deve lasciare la Home senza la sua scena.
	if _fine != null and _fine.visible:
		get_viewport().disable_3d = false


func in_festa() -> bool:
	return _in_festa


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


## **La classifica**: tre righe in alto a sinistra, i primi tre o i primi due e te. Ogni riga è
## `{"posizione", "nome", "punti", "tu"}`, già in ordine; le disegna il quadro.
func classifica(righe: Array) -> void:
	_quadro.righe = righe.slice(0, 3)


## Il numero di una riga: i punti, o quello che la riga dice al loro posto — in GARA le bandiere, «3 su 7», o
## il tempo di chi è arrivato.
static func valore_di(dato: Dictionary) -> String:
	return String(dato["testo"]) if dato.has("testo") else "%d" % int(dato["punti"])


## Fuori dalla sfida l'arena è un posto in cui si gira per guardarla, e il quadro della partita è rumore.
func spegni_la_classifica() -> void:
	_quadro.righe = []
	_quadro.tempo = ""


func _disegna() -> void:
	_disegna_la_vita()
	_disegna_la_vignetta()
	_disegna_chi_colpisce()
	_disegna_la_freccia()
	_disegna_il_segno()
	var centro := _disegno.size * 0.5
	# Il marcatore del colpo a segno: quattro tacche in diagonale, nel colore del
	# dardo sopra un'anima nera (il colore dice «tuo», il fondo lo stacca dal muro:
	# LEARNED § 73), che si aprono e spariscono in tre decimi di secondo.
	if _marcatore > 0.0:
		var quota := _marcatore / DURATA_MARCATORE
		var tinta := Proiettile.colore_riservato
		tinta.a = quota
		var anima := Color(Visiera.GOMMA, 0.85 * quota)
		var apertura := 14.0 + (1.0 - quota) * 10.0
		for verso in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var v: Vector2 = (verso as Vector2).normalized()
			_disegno.draw_line(centro + v * (apertura - 1.5), centro + v * (apertura + 17.5), anima, 8.0)
			_disegno.draw_line(centro + v * apertura, centro + v * (apertura + 16.0), tinta, 4.0)


## Il mirino, al centro in tutte e due le visuali; o, mentre si guardano gli arrivi, la riga che dice come si
## va avanti.
func _disegna_il_mirino() -> void:
	var p := Penna.new(_mirino, Visiera.unita(_mirino.size))
	var w := Visiera.largo(_mirino.size)
	if _guarda:
		tocca_per_la_classifica(p, w)
	elif _sotto_al_mirino != "":
		TastiVisiera.mirino_su_un_compagno(p, w * 0.5, Visiera.ALTO * 0.5, _sotto_al_mirino if not in_mischia() else "")
	else:
		TastiVisiera.mirino(p, w * 0.5, Visiera.ALTO * 0.5)
	p.posa()


static func tocca_per_la_classifica(p: Penna, w: float) -> void:
	p.scritta("Tocca per vedere la classifica.", w * 0.5, 372, 15, Visiera.S_NOME, Visiera.BIANCO, Penna.CENTRO, true)


func _disegna_la_leva() -> void:
	var u := Visiera.unita(_leva.size)
	var p := Penna.new(_leva, u)
	if _dito_sinistro != -1:
		TastiVisiera.disegna_la_leva(p, _centro_leva / u,
				(_centro_leva + (_punta_leva - _centro_leva).limit_length(RAGGIO_LEVA)) / u, true)
	elif _in_partita:
		var riposo := TastiVisiera.leva(Visiera.largo(_leva.size))
		TastiVisiera.disegna_la_leva(p, riposo, riposo, false)
	p.posa()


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
	_mirino = _foglio(_disegna_il_mirino)
	_leva = _foglio(_disegna_la_leva)
	_compagni = CompagniVisiera.new()
	add_child(_compagni)

	# Le etichette dei punti che salgono dal colpo: nascono qui, spente, e in
	# partita cambiano solo testo e posizione.
	for i in ETICHETTE_IN_RISERVA:
		# I punti saltano fuori dove succede, col contorno nero: vivono sulla scena nuda, e senza
		# contorno sul cielo chiaro spariscono. In oro: è il colore dei punti presi (tappa 14).
		var etichetta := _etichetta(PUNTI_GRANDI, Visiera.ORO, 14)
		etichetta.add_theme_color_override("font_outline_color", Visiera.GOMMA)
		etichetta.add_theme_font_override("font", Visiera.carattere(Visiera.S_TITOLO, PUNTI_CON_PAROLA))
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

	# Il fischio d'inizio sta sul campo: bianco, enorme, col contorno nero.
	_fischio = _etichetta(170, Visiera.BIANCO, 22)
	_fischio.add_theme_color_override("font_outline_color", Color(Visiera.GOMMA, 0.8))
	_fischio.add_theme_font_override("font", Visiera.carattere(Visiera.S_TITOLO, 170))
	_fischio.set_anchors_preset(Control.PRESET_CENTER)
	_fischio.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_fischio.grow_vertical = Control.GROW_DIRECTION_BOTH
	_fischio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fischio.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_fischio)
	_quadro = QuadroVisiera.new()
	add_child(_quadro)

	var fuoco := _si_mira_da(_pulsante("FUOCO", Vector2(-190, -190), Vector2(150, 150), Color(0.95, 0.3, 0.35),
			func() -> void: pass))
	fuoco.set_meta("fuoco", true)
	fuoco.pressed.connect(_fuoco_dal_bottone.bind(fuoco))
	fuoco.button_down.connect(_topo_sul_bottone.bind(fuoco, true))
	fuoco.button_up.connect(_topo_sul_bottone.bind(fuoco, false))
	_si_mira_da(_pulsante("SALTA", Vector2(-352, -150), Vector2(112, 112), Color(0.2, 0.6, 1.0),
			func() -> void: _salto = true))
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
	# Le schermate nascono qui, spente, sopra a tutto il resto.
	_fuori = VisieraFuori.new()
	_pausa = VisieraPausa.new()
	_fine = VisieraFine.new()
	for schermata: SchermataVisiera in [_fuori, _pausa, _fine]:
		add_child(schermata)
	_pausa.ripresa.connect(riprendi)
	_pausa.uscita.connect(func() -> void:
		riprendi()
		uscita_richiesta.emit())
	_pausa.visuale.connect(_visuale_a_gioco_fermo)
	_pausa.impostazioni.connect(_impostazioni_dalla_pausa)
	_fine.rigioca.connect(func() -> void: rigioca_richiesta.emit())
	_fine.casa.connect(func() -> void: uscita_richiesta.emit())


## Un foglio grande quanto lo schermo, che si ridisegna solo quando glielo si chiede.
func _foglio(come: Callable) -> Control:
	var foglio := Control.new()
	foglio.set_anchors_preset(Control.PRESET_FULL_RECT)
	foglio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foglio.draw.connect(come)
	foglio.resized.connect(foglio.queue_redraw)
	add_child(foglio)
	return foglio


func _pulsante(testo: String, scarto: Vector2, misura: Vector2, colore: Color,
		azione: Callable) -> Button:
	var pulsante := Button.new()
	pulsante.text = testo
	pulsante.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	pulsante.offset_left = scarto.x
	pulsante.offset_top = scarto.y
	pulsante.offset_right = scarto.x + misura.x
	pulsante.offset_bottom = scarto.y + misura.y
	pulsante.add_theme_font_size_override("font_size", 17)
	pulsante.add_theme_font_override("font", Visiera.carattere(Visiera.S_FORTE, 17))
	pulsante.add_theme_color_override("font_color", Color(1, 1, 1, 0.92))
	for stato in ["normal", "hover", "focus"]:
		pulsante.add_theme_stylebox_override(stato, _sfondo(colore, 0.34))
	pulsante.add_theme_stylebox_override("pressed", _sfondo(colore, 0.75))
	pulsante.pressed.connect(azione)
	add_child(pulsante)
	return pulsante


## **Un tasto che si tocca solo dov'è tondo.** Un bottone del motore prende il dito in tutto il suo quadrato: quello della schivata
## arrivava con l'angolo a otto punti dallo sparo, dove non si vede niente, e sparando partiva lo scatto (Ludovico, 27/12/2026).
class TastoTondo extends Button:
	func _has_point(punto: Vector2) -> bool:
		return punto.distance_to(size * 0.5) <= size.x * 0.5


## Un tasto della partita: si disegna da sé (`TastiVisiera`), qui c'è solo dove si tocca. Il nome lo cercano
## i collaudi e il pilota.
func _tasto(nome: String, azione: Callable, tondo := false) -> Button:
	var tasto: Button = TastoTondo.new() if tondo else Button.new()
	_spoglia(tasto)
	tasto.set_meta("nome", nome)
	tasto.pressed.connect(azione)
	for quando: Signal in [tasto.button_down, tasto.button_up]:
		quando.connect(tasto.queue_redraw)
	add_child(tasto)
	# Sotto il quadro e le schermate, che si devono poter toccare sopra.
	move_child(tasto, _quadro.get_index())
	return tasto


func _spoglia(tasto: Button) -> void:
	tasto.text = ""
	tasto.focus_mode = Control.FOCUS_NONE
	for stato in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		tasto.add_theme_stylebox_override(stato, StyleBoxEmpty.new())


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
	etichetta.add_theme_font_override("font", Visiera.carattere(Visiera.S_PICCOLA, dimensione))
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


## Oro al primo, argento al secondo, bronzo al terzo; dal quarto in giu' navy chiaro.
static func colore_del_posto(posto: int) -> Color:
	match posto:
		1: return ORO
		2: return ARGENTO
		3: return BRONZO
	return NAVY_CHIARO


# ------------------------------------------------------------------ la partita

var _in_partita := false
var _bottone_pausa: Button
var _fischio: Label
var _tempo_fischio := 0.0


## L'interfaccia della partita al posto di quella di collaudo: via la riga tecnica e i pulsanti di prova,
## dentro il quadro. `sotto`: in GARA, al posto dei punti, quante bandiere hai; `resta`: quanta partita manca,
## da uno a zero; `ultimi`: sono gli ultimi venti secondi della gara, e l'orologio diventa oro.
func modalita_partita(tempo: String, posizione: int, punti: int, sotto := "", resta := 1.0, ultimi := false) -> void:
	if not _in_partita:
		_accendi_la_partita()
		_in_partita = true
	_quadro.tempo = tempo
	_quadro.posto = posizione
	_quadro.sotto = sotto if sotto != "" else "1 punto" if punti == 1 else "%d punti" % punti
	_quadro.resta = resta
	_quadro.ultimi = ultimi


## **A SQUADRE** (tappa 26, pezzo 4): si accende e si spegne con la partita.
func a_squadre(si: bool) -> void:
	_a_squadre = si
	# Quelli della partita di prima se ne stanno andando.
	_compagni.segui([])
	if not si:
		_quadro.squadre = []
		_quadro.regola(false)
		mirino_su("")


## Al posto della classifica e dei punti: i punti delle due squadre, e quanti ne hai eliminati tu: «Tu 14».
func partita_a_squadre(tempo: String, punti: Array[int], eliminati: int, resta: float) -> void:
	modalita_partita(tempo, eliminati, 0, TU, resta)
	_quadro.squadre = punti


const TU := "Tu"


func segui_i_compagni(chi: Array, contro: Array) -> void:
	_compagni.segui(chi, contro)


func compagni() -> CompagniVisiera:
	return _compagni


## Il compagno che si ha sotto al mirino; vuoto, nessuno.
func mirino_su(chi: String) -> void:
	if chi != _sotto_al_mirino:
		_sotto_al_mirino = chi
		_mirino.queue_redraw()


func sotto_al_mirino() -> String:
	return _sotto_al_mirino


## **La freccia della GARA** (tappa 11, blocco D1): quando la prossima bandiera è fuori
## dallo schermo, attorno al mirino una freccia nel suo colore dice da che parte girarsi, col
## numero accanto. Quando è nello schermo ma dietro un muro (`coperta`), sopra il punto dove
## sta compare il suo numero in un tondo, che punta giù: dalla griglia la prima bandiera è
## dietro un muro, e senza niente non si sapeva dove andare (scatto del 23/10/2026). In
## vista, niente: c'è la colonna. `Vector3.INF` la spegne.
##
## **Quando per arrivarci bisogna girare** (`giro`, tappa 20, passo D) la freccia c'è sempre, e dice da che parte: in su è
## dritto davanti, di lato è la svolta, in giù è dietro. Fino a qui diceva dove sta la meta, e portava contro i muri.
func freccia(meta: Vector3, colore := Color.WHITE, testo := "", coperta := false, giro := NAN) -> void:
	_freccia_meta = meta
	_freccia_a_targa = false
	_freccia_giro = giro
	_freccia_colore = colore
	_freccia_testo = testo
	_freccia_coperta = coperta


## **Dove si va, A SQUADRE** (`Squadre.dove_si_combatte`): la stessa freccia, con due dardi incrociati e i metri su una targa navy, che non è il colore di
## nessuna squadra. In vista la targa sta sopra al posto, piena; dietro ai muri ci sta lo stesso, più tenue; fuori dallo schermo sta accanto alla freccia.
func punto_caldo(dove: Vector3, metri := 0, coperto := false) -> void:
	if dove == Vector3.INF:
		freccia(dove)
		return
	if not _freccia_a_targa:
		_targa_coperta = float(coperto)
	freccia(dove, Visiera.BIANCO, "%d m" % metri, coperto)
	_freccia_a_targa = true


## Come si vede adesso il segno del punto caldo: «», «in vista», «coperto», «fuori»; per i collaudi.
func punto_caldo_mostrato() -> String:
	if not _freccia_a_targa or not _disegno.is_visible_in_tree():
		return ""
	if dove_il_segnalino() != Vector2.INF:
		return "coperto" if _freccia_coperta else "in vista"
	return "fuori" if dove_la_freccia() != Vector2.INF else ""


## Il segnalino della bandiera coperta, se c'è: il punto dello schermo sopra cui sta. La targa delle squadre c'è anche in vista.
## `Vector2.INF` quando non c'è.
func dove_il_segnalino() -> Vector2:
	if _freccia_meta == Vector3.INF or not (_freccia_coperta or _freccia_a_targa) or _disegno == null:
		return Vector2.INF
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.is_position_behind(_freccia_meta):
		return Vector2.INF
	var punto := camera.unproject_position(_freccia_meta)
	if _freccia_a_targa and _nel_mezzo_dello_scontro(punto / _u - Vector2(0, TARGA_SOPRA)):
		return Vector2.INF
	return punto if _si_vede_li(punto) else Vector2.INF


## Se un punto dello schermo si vede: dentro il margine, e non sotto un tasto.
func _si_vede_li(punto: Vector2) -> bool:
	if not Rect2(Vector2.ZERO, _disegno.size).grow(-MARGINE_FRECCIA).has_point(punto):
		return false
	for tasto: Button in [_tasto_fuoco, _tasto_salta, _tasto_schivata, _lancia]:
		if tasto != null and tasto.visible and tasto.get_global_rect().grow(24.0).has_point(punto):
			return false
	return true


## Se la freccia si vede in questo momento, e dove: serve al collaudo. `Vector2.INF`
## quando non c'è (spenta, o la bandiera è sullo schermo).
func dove_la_freccia() -> Vector2:
	if _freccia_meta == Vector3.INF or _disegno == null:
		return Vector2.INF
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return Vector2.INF
	var misura := _disegno.size
	var centro := misura * 0.5
	if not is_nan(_freccia_giro):
		var avanti := -camera.global_transform.basis.z
		var scarto := angle_difference(atan2(-avanti.x, -avanti.z), deg_to_rad(_freccia_giro))
		return centro + _sul_riquadro(Vector2(-sin(scarto), -cos(scarto)), misura)
	var dietro := camera.is_position_behind(_freccia_meta)
	var punto := camera.unproject_position(_freccia_meta)
	if not dietro and _si_vede_li(punto):
		return Vector2.INF
	var verso := punto - centro
	if dietro:
		# Alle spalle la proiezione esce rovesciata: si raddrizza, e la freccia va sempre
		# verso il basso — dietro è giù, come la vignetta del colpo incassato.
		verso = Vector2(-verso.x, absf(verso.y) + misura.y * 0.5)
	if verso.length_squared() < 1.0:
		verso = Vector2(0, 1)
	verso = verso.normalized()
	if _freccia_a_targa:
		var ovale := Vector2(OVALE_TARGA.x, FRECCIA_IN_SU if verso.y < 0.0 else OVALE_TARGA.y) * Visiera.unita(misura)
		var qui := centro + verso / (verso / ovale).length()
		return Vector2.INF if _nel_mezzo_dello_scontro(_dietro_la_freccia(qui, verso)) else qui
	return centro + _sul_riquadro(verso, misura)


static func _sul_riquadro(verso: Vector2, misura: Vector2) -> Vector2:
	var mezzo := Vector2(RIQUADRO_FRECCIA.x, FRECCIA_IN_SU if verso.y < 0.0 else RIQUADRO_FRECCIA.y) * Visiera.unita(misura)
	return verso * minf(mezzo.x / maxf(absf(verso.x), 0.001), mezzo.y / maxf(absf(verso.y), 0.001))


func _disegna_la_freccia() -> void:
	var segnalino := dove_il_segnalino()
	var dove := dove_la_freccia()
	if _freccia_a_targa and segnalino != Vector2.INF:
		var q := Penna.new(_disegno, _u)
		q.alfa = lerpf(1.0, 0.72, _targa_coperta)
		_targa(q, segnalino / _u - Vector2(0, TARGA_SOPRA), true)
		q.posa()
		return
	# Il segnalino proprio dietro alla freccia che punta in su: resta la freccia, col suo disco.
	if segnalino != Vector2.INF and (dove == Vector2.INF or (segnalino - Vector2(0, 46.0)).distance_to(dove) > 84.0):
		_disegna_il_segnalino(segnalino)
	else:
		segnalino = Vector2.INF
	if dove == Vector2.INF or (segnalino != Vector2.INF and is_nan(_freccia_giro)):
		return
	var verso := (dove - _disegno.size * 0.5).normalized()
	var lato := Vector2(-verso.y, verso.x)
	# Bianca col bordo nero, come il mirino: è quella che si segue, e nera col filo di colore si perdeva sui tabelloni e sui
	# muri scuri (26/12/2026). Di che bandiera è lo dice il disco.
	var punta := dove + verso * 34.0
	var incavo := dove - verso * 10.0
	var sinistra := dove - verso * 26.0 - lato * 33.0
	var destra := dove - verso * 26.0 + lato * 33.0
	var p := Penna.new(_disegno, 1.0)
	p.bordo(PackedVector2Array([punta, destra, incavo, sinistra]), Color(Visiera.GOMMA, 0.9), 12.0)
	p.pieno(PackedVector2Array([punta, destra, incavo]), Visiera.BIANCO)
	p.pieno(PackedVector2Array([punta, incavo, sinistra]), Visiera.BIANCO)
	if _freccia_a_targa:
		p.posa()
		p = Penna.new(_disegno, _u)
		_targa(p, _dietro_la_freccia(dove, verso), false)
	elif _freccia_testo != "" and segnalino == Vector2.INF:
		# Il disco sta dietro alla freccia; quando punta in su lì c'è il mirino, e le passa di fianco.
		if absf(verso.x) > 0.35:
			_freccia_disco = -signf(verso.x)
		_disco(p, dove + (-verso * 64.0).lerp(Vector2(_freccia_disco * 66.0, 6.0), smoothstep(0.35, 0.75, -verso.y)))
	p.posa()


## La targa del posto dove si combatte, col centro in `dove`, in punti: i due dardi, i metri e, se sta sopra al posto, la punta che lo indica.
func _targa(p: Penna, dove: Vector2, con_la_punta: bool) -> void:
	var posto := posto_della_targa(p, dove)
	var forma := Visiera.sagoma(p.riquadro(posto.position.x, posto.position.y, posto.size.x, posto.size.y))
	var punta := PackedVector2Array([p.punto(dove.x - 7.0, posto.end.y - 2.0), p.punto(dove.x + 7.0, posto.end.y - 2.0), p.punto(dove.x, posto.end.y + 9.0)])
	p.bordo(forma, Visiera.BIANCO, 3.4)
	if con_la_punta:
		p.bordo(punta, Visiera.BIANCO, 3.4)
		p.pieno(punta, Visiera.NAVY)
	p.pieno(forma, Visiera.NAVY)
	SegniVisiera.scontro(p, posto.position.x + 18.0, dove.y, 8.5, Visiera.BIANCO)
	p.scritta(_freccia_testo, posto.position.x + 31.0, dove.y + TARGA_CORPO * 0.36, TARGA_CORPO, Visiera.S_FORTE)


## Accanto alla freccia, in punti: di lato le sta di fianco, sopra e sotto dalla parte del mirino.
func _dietro_la_freccia(dove: Vector2, verso: Vector2) -> Vector2:
	return dove / _u - verso * lerpf(24.0, 50.0, absf(verso.x))


## La targa in quel punto starebbe nel terzo di mezzo mentre si combatte: allora non c'è.
func _nel_mezzo_dello_scontro(dove: Vector2) -> bool:
	return in_mischia() and terzo_di_mezzo().intersects(Rect2(dove * _u, Vector2.ZERO).grow_individual(42.0 * _u, TARGA_ALTA * 0.5 * _u, 42.0 * _u, (TARGA_ALTA * 0.5 + 9.0) * _u))


func posto_della_targa(p: Penna, dove: Vector2) -> Rect2:
	# Di due misure sole, per due e per tre cifre: non balla mentre i metri calano.
	var w := 31.0 + p.larga("88 m" if _freccia_testo.length() < 5 else "888 m", TARGA_CORPO, Visiera.S_FORTE) + 12.0
	return Rect2(dove.x - w * 0.5, dove.y - TARGA_ALTA * 0.5, w, TARGA_ALTA)


## Il disco nero con l'anello nel colore della bandiera e il suo numero dentro.
func _disco(p: Penna, centro: Vector2) -> void:
	p.tondo(centro.x, centro.y, 28.0, Color(Visiera.GOMMA, 0.8))
	p.anello(centro.x, centro.y, 28.0, _freccia_colore, 4.0)
	if _freccia_testo in ["palla", "porta"]:
		_figurina(p, centro)
		return
	p.scritta(_freccia_testo, centro.x, centro.y + 11.8, 32, Visiera.S_TITOLO, Visiera.BIANCO, Penna.CENTRO)


## Nella PALLA il disco non ha un numero: ha una palla a spicchi, o una porta con la rete.
func _figurina(p: Penna, centro: Vector2) -> void:
	if _freccia_testo == "palla":
		p.tondo(centro.x, centro.y, 16.0, Color.WHITE)
		for k in 3:
			var spicchio := PackedVector2Array([centro])
			for i in 7:
				spicchio.append(centro + Vector2.from_angle(TAU * (k / 3.0 + i / 36.0) - PI * 0.5) * 16.0)
			p.pieno(spicchio, _freccia_colore)
		return
	for i in 3:
		p.linea(PackedVector2Array([centro + Vector2(-8.0 + 8.0 * i, -10.0), centro + Vector2(-8.0 + 8.0 * i, 12.0)]),
				Color(1, 1, 1, 0.45), 1.6)
	for y in [-3.0, 5.0]:
		p.linea(PackedVector2Array([centro + Vector2(-15.0, y), centro + Vector2(15.0, y)]), Color(1, 1, 1, 0.45), 1.6)
	p.linea(PackedVector2Array([centro + Vector2(-16.0, 12.0), centro + Vector2(-16.0, -11.0), centro + Vector2(16.0, -11.0),
			centro + Vector2(16.0, 12.0)]), Color.WHITE, 4.0)


## Il giro che si fa una volta sola, quando la partita comincia: via i pulsanti di prova, e i quattro del
## gioco prendono il vestito e il posto della Visiera.
func _accendi_la_partita() -> void:
	_riga_alta.visible = false
	_riga_bassa.visible = false
	for figlio in get_children():
		if not (figlio is Button) or figlio == _lancia:
			continue
		var pulsante := figlio as Button
		match pulsante.text:
			"FUOCO":
				_tasto_fuoco = pulsante
			"SALTA":
				_tasto_salta = pulsante
			_:
				pulsante.visible = false
				continue
		pulsante.set_meta("nome", pulsante.text)
		_spoglia(pulsante)
		for quando: Signal in [pulsante.button_down, pulsante.button_up]:
			quando.connect(pulsante.queue_redraw)
	_tasto_fuoco.draw.connect(func() -> void:
		TastiVisiera.fuoco(_tasto_fuoco, _u, _carica, _quota_ricarica))
	# Si salta appena si tocca, come la schivata: al rilascio, il dito uscito dal bottone per girarsi si perdeva il salto.
	_tasto_salta.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	_tasto_salta.draw.connect(func() -> void:
		TastiVisiera.quieto(_tasto_salta, _u, "SALTA", _tasto_salta.button_pressed))
	_tasto_schivata = _si_mira_da(_tasto("SCHIVATA", func() -> void: _schivata = true, true))
	_tasto_schivata.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	_tasto_schivata.draw.connect(func() -> void:
		TastiVisiera.quieto(_tasto_schivata, _u, "SCHIVATA", _tasto_schivata.button_pressed, _quota_schivata))
	# La pausa: 44 punti in alto a sinistra, dove non passa nessun pollice. Il disegno è nel quadro.
	_bottone_pausa = _tasto("PAUSA", metti_in_pausa)
	_disponi_i_tasti()


## **Le schermate col casco si scaldano durante il conto alla rovescia**: le loro immagini vanno alla scheda e lo shader
## del riflesso si compila adesso, un pezzo per fotogramma, grandi due punti in un angolo. Se no il primo «FUORI!» sul
## telefono si pagherebbe tutto insieme.
func _scalda_le_schermate() -> void:
	# Di solito le ha già fatte la Home: qui si finisce quello che manca, sotto al conto e più in fretta.
	LettereVisiera.prepara(self, Arena.CONTO_INIZIALE)
	var mappa := _mappa()
	var angolo := Control.new()
	angolo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Le tacche del colpo a segno sono righe, e le righe hanno un loro programma: era l'unico che si compilava in partita, al primo colpo.
	angolo.draw.connect(func() -> void: angolo.draw_line(Vector2.ZERO, Vector2.ONE, Color(Visiera.GOMMA, 0.02), 1.0))
	add_child(angolo)
	move_child(angolo, 0)
	var casco := CascoVisiera.new()
	casco.unita(0.005)
	angolo.add_child(casco)
	var cose: Array[Callable] = [func() -> void: casco.mostra(mappa),
			func() -> void:
				var muro := TextureRect.new()
				muro.texture = Visiera.della_mappa("stanza", mappa)
				muro.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				muro.size = Vector2(2, 2)
				angolo.add_child(muro)]
	# Solo di chi è in campo, e a squadre solo degli avversari, che sono gli unici a buttarti fuori: ogni casco grande sono tre megabyte di immagine.
	var a_squadre_ := Mappe.a_squadre(Arena.mappa)
	for chi: String in Arena.nomi_per(Arena.mappa).filter(func(n: String) -> bool: return CascoVisiera.GRANDI.has(n) and not (a_squadre_ and Corpo.squadra_di(n) == 0)):
		cose.append(func() -> void: casco.mostra_di(chi, mappa))
	for come in cose:
		come.call()
		for fotogramma in 2:
			# Si può uscire dalla partita in mezzo: dopo ogni attesa si guarda se ci si è ancora.
			await get_tree().process_frame
			if not is_inside_tree() or not is_instance_valid(angolo):
				return
	angolo.queue_free()


## I potenziamenti che hai, sotto l'orologio. `voci`: `[{"testo", "colore"}]`, coi secondi che restano;
## vuoto, niente.
func potenziamenti(voci: Array) -> void:
	_quadro.effetti = voci


