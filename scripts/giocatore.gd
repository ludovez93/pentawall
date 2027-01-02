class_name Giocatore
extends CharacterBody3D

## Chi gioca: movimento, le due camere, la mira e il colpo.
##
## I numeri vengono dal 1999, convertiti (400 u/s = 7,62 m/s), perché quella
## taratura reggeva già allora — RICERCA-ORIGINALE.md § 6. Sono un punto di
## partenza da tarare col pollice, non valori sacri.
##
## Le camere sono due ma il codice della mira è **uno solo**: si tira un raggio
## dal centro della camera, si trova il punto inquadrato, e il dardo parte dalla
## canna verso quel punto. Cambiare visuale sposta solo la camera (DECISIONI.md 1).

signal sparato(muri_previsti: int)
## L'hanno preso: `punti` sono quelli che vanno a chi ha sparato.
signal incassato(punti: int, muri: int)
## Lo stesso colpo, ma dicendo **da chi**. Nel duello non serviva — chi sparava
## era per forza l'altro — ma in una partita a sei chi tiene il punteggio deve
## sapere a chi accreditarlo, e chi ricompare deve sapere da chi tenersi lontano.
signal preso_da(chi: Object, punti: int, muri: int)
## È partita una schivata: la conta l'arena, per la sonda.
signal schivato
signal saltato

const VELOCITA := 7.62          ## 400 u/s del 1999
const ACCELERAZIONE := 39.0     ## 2048 u/s²
const GRAVITA := 18.1           ## 950 u/s²
const SPINTA_SALTO := 6.19      ## 325 u/s, cioè un salto di 1,06 m
const CONTROLLO_ARIA := 0.35    ## sette volte quello di UT99, ed era voluto
const ATTRITO := 12.0

const ALTEZZA_OCCHI := 1.62
const ALTEZZA_DEL_PETTO := 0.95
const RAGGIO_CORPO := 0.42
const ALTEZZA_CORPO := 1.8

## **La camera dietro a una persona** (tappa 19, 26/12/2026): prima stava a 3,9 metri e 62 centimetri sopra gli occhi, le
## misure di un pupazzo col testone largo un metro. Provate tre camere negli stessi nove momenti
## (`tools/scatti_camera_umano.gd`): così il corpo è alto il 42% dello schermo da fermo e il 38% in corsa, i piedi si
## vedono, e il casco sta sotto e a sinistra del mirino.
const BRACCIO_TERZA := 3.75
const SPALLA_TERZA := 0.82
## Di quanto la camera sta sopra gli occhi in terza persona.
const SOPRA_TERZA := 0.42
## Quanto la camera resta lontana da muri e soffitti. Gli angoli del piano vicino
## stanno a 11 cm dal suo centro (5 cm avanti, schermo del telefono a 2,17 di formato,
## campo in corsa di 81 gradi), e non devono mai entrare in un muro; facendo scorrere
## la sfera il motore si concede 3-4 cm (misurato da `prova_vivo`, 04/10/2026). Più di
## 20 no: a salto pieno la testa arriva a 2,68 m e sotto le terrazze il soffitto sta a
## 2,90.
const RAGGIO_CAMERA := 0.2
const PIANO_VICINO := 0.05
## Quanto la spalla resta più lontana dagli ostacoli del raggio della camera (`_spalla_libera`).
const MARGINE_SPALLA := 0.05
var _sfera_spalla := SphereShape3D.new()
## Dove finisce il braccio prima del muro, nell'ultimo posto guardato: oltre, la camera è dentro una casa.
var _fino_al_muro := BRACCIO_TERZA
var _comincia_da := PIANO_VICINO
var _corsa_libera := PhysicsShapeQueryParameters3D.new()

## **Con le spalle al muro il personaggio si vede lo stesso** (tappa 18, passo 7, 25/12/2026). Fino a
## qui, sotto i 2,2 m di braccio il corpo spariva di colpo: dai 2 agli 8 secondi su 60 nelle partite del
## pilota, e all'apertura della PIANA, che cominciava con la gradinata alle spalle. Adesso il corpo resta,
## e quando dal posto di sempre esce dall'inquadratura la camera ne cerca un altro: **più alto**, se dietro
## c'è una cosa bassa da scavalcare; **sopra la testa o sull'altra spalla**, se il muro è di fianco. Mai più
## in basso: accostata alla nuca, la camera vedeva il casco coprire mezzo schermo (scatti del 25/12/2026).
## La camera guarda sempre dove guarda la testa: il verso non cambia. Il punto mirato sì: da una spalla
## all'altra il mirino si sposta di un metro e settanta a pollice fermo, ed esce da un avversario. Correndo di
## lato accanto a uno stipite succedeva fino a sedici volte in quattro secondi (revisione del 25/12/2026). Per
## questo **l'altra spalla parte svantaggiata, e una volta passati ci si resta due secondi** (`_cerca`).
## Sono posti della spalla (destra, su) rispetto agli occhi; il primo è quello di sempre.
const SPALLE: Array[Vector2] = [Vector2(SPALLA_TERZA, SOPRA_TERZA),
	Vector2(0.82, 1.0), Vector2(0.45, 1.0), Vector2(0.0, 1.0),
	Vector2(0.45, 0.42), Vector2(0.0, 0.72), Vector2(-0.45, 0.42), Vector2(-0.82, 0.42)]
## Il casco visto dalla camera: a che altezza sta il suo centro, e quanto è grande (misurati sul modello dell'umano: un casco
## vero, largo trentadue centimetri, in guardia con le ginocchia piegate).
const ALTEZZA_CASCO := 1.63
const RAGGIO_CASCO := 0.17
## Più vicina di così al centro del casco, la camera avrebbe addosso solo quello: il corpo si dirada. E dentro questo raggio
## sparisce: ci sono anche le spalle, che sono larghe il doppio.
const CASCO_ADDOSSO := 0.52
const CASCO_DENTRO := 0.34
const BRACCIO_LARGO := 2.2      ## metri: con tanto braccio il posto di sempre va bene, e non si cerca
const SPOSTA_SPALLA := 14.0     ## quanto in fretta la spalla va al posto nuovo (1/s)
const ALLUNGA_BRACCIO := 14.0   ## m/s
const FRA_POCO := 0.12          ## secondi
## **La camera si muove prima del muro, e piano** (1/01/2027: accanto a uno stipite veniva avanti di due metri in un fotogramma). Si guarda dove starà nei prossimi `GUARDA_AVANTI` secondi, in otto
## momenti, e ci si accorcia un poco a ogni passo: quando il muro arriva è già a posto. Quello che non si può prevedere — un dito che gira di colpo accanto a uno spigolo — la porta avanti
## subito, come prima: dietro a un muro non ci sta mai.
## **Pali, aste e ringhiere non la spostano** (`Arena.sottili`): le passano davanti, e quelli che le stanno addosso non si disegnano.
const GUARDA_AVANTI := 0.36     ## secondi
const MOMENTI: Array[float] = [0.03, 0.07, 0.17, 0.22, 0.27, 0.32]   ## gli altri due sono `FRA_POCO` e `GUARDA_AVANTI`
const SPALLA_AL_SECONDO := 9.0  ## m/s, al massimo
const UN_DITO := 0.06           ## metri
const CEDE := 0.08              ## metri di braccio: la spalla non va dove costa di più
## Chi corre lungo un muro e gira un poco ha il muro di traverso a metà braccio: invece di accorciarsi di due metri, la camera si scosta di una spanna. Di quanto, al minimo che basta, e
## fin dove: più in mezzo di così il casco sta sul mirino.
const SCOSTA: Array[float] = [0.1, 0.2, 0.32, 0.46, 0.62]
const IN_MEZZO_AL_CASCO := 0.1
const ALTRA_SPALLA := 0.3       ## quanto dev'essere migliore un posto dall'altra parte, oltre al resto
const ATTESA_SPALLA := 2.2      ## secondi: in quattro, al più due cambi
## Fra le case i muri sono da tutte e due le parti: si passa di là solo se di qua il personaggio non si vede, e ci si resta.
const ATTESA_SE_NASCOSTO := 0.3
const NASCOSTO_DAVVERO := 0.2
const ATTESA_FRA_LE_CASE := 4.0
## **In un paese vero la camera entra nelle case** (tappa 19): col muro alle spalle non c'era un posto da cui vedere una persona
## intera, e il corpo spariva fino a un secondo e mezzo di fila. Le case sono disegnate solo da fuori: da dentro il muro non si
## vede, e la camera resta a questa distanza. Ci entra solo se tutta l'inquadratura esce dallo stesso muro da cui è entrata.
const DENTRO_CASA := 2.4
const DENTRO_LIBERA := 0.3       ## dagli altri muri della casa
const ESCE_DA_CASA := 20.0       ## m/s
const OLTRE_LA_SPONDA := 1.5     ## metri dietro a una sponda (si dirada fino a 1,8)
## I posti in più dove il muro è di traverso: bassi e di fianco. Il casco di una persona non riempie lo schermo.
const SPALLE_BASSE: Array[Vector2] = [Vector2(-0.6, 0.15), Vector2(0.6, 0.15), Vector2(-1.2, 0.42), Vector2(0.4, 0.3)]
## **Con un muro a mezzo metro dalla schiena** (1/01/2027: nel castello grande due secondi al minuto senza il casco, nel bosco sette) da tutti i posti di `SPALLE` il casco esce dal basso: qui la camera
## scende e si stringe, e lo tiene in un angolo. Più vicino di trentacinque centimetri non c'è posto da cui si veda, e il corpo si dirada.
const SPALLE_AL_MURO: Array[Vector2] = [Vector2(0.6, 0.15), Vector2(-0.6, 0.15), Vector2(0.4, 0.2), Vector2(-0.4, 0.2)]
## Dal mezzo della testa della capsula agli occhi: da lì ogni solido sta ad almeno `RAGGIO_CORPO`.
const COLLO := ALTEZZA_OCCHI - ALTEZZA_CORPO + RAGGIO_CORPO
## Il campo in terza persona (tappa 11, blocco C2): con 75 gradi un corpo a quindici metri
## era un tredicesimo dello schermo, con 60 è un nono (Fable, `fable-c2.md`).
const CAMPO_TERZA := 60.0
## Dagli occhi (tappa 25): in gradi in verticale, come `CAMPO_TERZA`. Su un iPhone sono 112 in orizzontale: scelto fra 62, 68 e 74 sulle foto.
const CAMPO_PRIMA := 68.0
## **La velocità è la stessa delle due visuali** (29/12/2026, `DECISIONI.md` § 1): dagli occhi si gioca la partita intera, e chi li sceglie non deve
## correre più piano degli altri. Fino ad allora era 0,82, quando la prima persona era un mirino.
const LENTEZZA_PRIMA := 1.0
const TEMPO_CAMBIO := 0.16

const SCATTO_CAMPO := 2.5       ## gradi di campo in meno al colpo a segno
const CADENZA := 0.42           ## «un colpo alla volta»: quanto passa fra un dardo e l'altro
## **Lo sparo a raffica** (tappa 26, 29/12/2026: «ci vuole un sistema di puntamento come cod, che spari senza mirare e se tieni premuto con le armi
## automatiche si mira e spara allo stesso tempo»). Il dito scende: un dardo subito, dall'anca, un po' largo. Se resta giù `ATTESA_MIRA`
## secondi si entra in mira — campo stretto, camera sulla spalla o lanciadardi all'occhio, passo più lento — e i dardi vanno dritti nel mirino
## finché si tiene. Si alza, e si è di nuovo larghi.
const CADENZA_RAFFICA := 0.2    ## secondi: cinque dardi al secondo
const ATTESA_MIRA := 0.2
const ENTRA_IN_MIRA := 0.15
const ESCE_DALLA_MIRA := 0.10
const APERTURA_ANCA := 2.5      ## gradi: a dieci metri sta tutto in un corpo, a venticinque ne esce metà
const INGRANDISCE := 1.4        ## quante volte più grande si vede, in mira, quello che si ha davanti
const BRACCIO_MIRA := 2.5       ## metri: la camera da dietro, in mira
const PASSO_IN_MIRA := 0.8
const RINCULO_VISTA := 0.6      ## gradi di campo a ogni dardo della raffica: il centro dello schermo resta dov'è
const DURATA_RINCULO := 0.12
const LINEA_A_RAFFICA := 0.35   ## quanto si accende la linea di mira, a raffica
const PENDENZA_MASSIMA := 1.4   ## radianti di inclinazione della testa (~80°)

## Quando si viene colpiti: 25 punti a chi ha sparato, 50 se di sponda, come per i
## bersagli e per gli avversari — il conto del gioco è uno solo (`Balistica`).
const IMMUNITA := 0.8           ## secondi di pace dopo un colpo incassato; nello SCONTRO non c'è (`pace`)
const CONTRACCOLPO := 3.4       ## m/s di spinta all'indietro

## **I segnali di velocità e del colpo** (tappa 7, blocco B). La corsa a 7,62 m/s
## era giusta nel 1999 e lo è ancora: le mancava il contorno. Una capsula che
## scivola con la camera ferma e nessun passo sembra lenta a qualunque velocità.
const CAMPO_CORSA := 6.0        ## gradi in più di campo visivo a piena corsa
const PASSO := 0.38             ## secondi fra un passo e l'altro a piena corsa (~2,9 m)
const SCOSSA := 0.1             ## secondi di tremito della camera al colpo a segno
const AMPIEZZA_SCOSSA := 0.05   ## metri di scarto della camera nel tremito
const ROLLIO_COLPO := 0.06      ## radianti di rollio della camera al colpo incassato

## **Il corpo accusa** (tappa 8, blocco G): la vibrazione in mano, e la camera che
## si abbassa un attimo quando si atterra da un salto o da una caduta.
const VIBRA_COLPO := 22         ## millisecondi, colpo dato
const VIBRA_INCASSATO := 65     ## millisecondi, colpo incassato
const ATTERRAGGIO := 0.13       ## metri di discesa della camera all'atterraggio pieno
const CADUTA_SENTITA := 3.0     ## m/s di caduta sotto i quali l'atterraggio non si sente

## **L'aiuto alla mira** (tappa 15, blocco A, 22/12/2026). Un avversario corre a 7,62 m/s e
## il dardo ci mette mezzo secondo: tirando dritto addosso a chi si muove andavano a segno 4
## colpi su 237. Il gioco adesso dice dove tirare — il segno, davanti a chi corre — e il
## mirino ci frena sopra. Quando sparare resta del pollice (`DECISIONI.md` § 6).
const SEGNO_DA := 3.0           ## metri: più vicino, l'anticipo sta dentro il corpo
const SEGNO_FINO_A := 28.0
const CONO_DEL_SEGNO := 0.30    ## radianti dal mirino entro cui si cerca (~17°)
const CONO_DEL_FRENO := 0.105   ## radianti dal segno entro cui il mirino frena (~6°)
const FRENO := 0.45             ## quanto resta della sensibilità sopra il segno
const TIRATA := 0.35            ## quota del trascinamento che va verso il segno
const PRESA := 0.028            ## radianti (~1,6°): qui il dardo va sul segno
const FEDELTA := 0.12           ## radianti: di tanto un altro dev'essere più vicino al mirino per prendersi il segno
var _aiuto := 1.0               ## quanto se ne vuole, da 0 a 1 (`Preferenze.aiuto`): a uno i numeri qui sopra, a zero niente

## **La schivata** (tappa 15, blocco B, 22/12/2026). Gli avversari schivavano, chi gioca no.
## È il balzo del 1999 — 600 u/s, cioè 11,4 m/s, e un balzetto — su un tasto, perché il
## doppio colpetto su una leva di vetro non si fa (`MIGLIORIE.md` § 2). Dura quanto quella
## degli avversari. Non rende immuni: sposta, e basta.
const VELOCITA_SCHIVATA := 11.4
const DURATA_SCHIVATA := 0.34
const RICARICA_SCHIVATA := 1.5  ## secondi da un balzo al seguente
## Il balzetto: quello che serve a ricadere a terra quando il balzo finisce (26 cm).
const SPINTA_SCHIVATA := GRAVITA * DURATA_SCHIVATA * 0.5
const FRENATA_SCHIVATA := 2.5   ## m/s che restano alla fine, a leva ferma
const PIEGA_SCHIVATA := 0.24    ## radianti di cui il corpo si piega dove salta

var comandi: Node = null        ## i comandi per il pollice, se ci sono

## Dove tirare per prendere `_segno_di`, o `Vector3.INF` se non c'è nessuno da anticipare.
var _segno := Vector3.INF
var _segno_di: Node3D = null
## Se fra la canna e il segno non c'è niente: la camera vede sopra gli spigoli, il dardo no.
var _segno_libero := false

## **I potenziamenti** (tappa 8, blocco H): il turbo moltiplica la velocità, i punti
## doppi i punti del colpo. Li accende e li spegne chi li gestisce (`Potenziamenti`).
var spinta := 1.0
var moltiplicatore_punti := 1

var _pendenza := 0.0
var _mescola := 0.0             ## 0 = terza persona, 1 = prima
var _sfumatura := -1.0
var _in_prima := false
## La visuale scelta nelle Impostazioni, com'era l'ultima volta che si è guardato (`_segui_la_scelta`).
var _scelta_prima := false
var _giro_scelte := -1
## Il campo che avrebbe la visuale da dietro in questo momento: da qui la mira prende la sua velocità, **in tutte e due le visuali**. Lo stesso gesto
## gira degli stessi gradi, qualunque sia il campo con cui si guarda.
var _campo_della_mira := CAMPO_TERZA
var _ricarica := 0.0
## La raffica: se è scelta; da quanto si tiene il fuoco (−1: non si tiene); un tocco che aspetta la ricarica, e per quanto; se si è in mira, e
## a che punto è il passaggio, 0-1; il rinculo della vista che si sta spegnendo; il mouse del PC, e un suo clic non ancora letto.
var _a_raffica := true
var _tiene_da := -1.0
var _in_canna := 0.0
var _in_mira := false
var _stretta := 0.0
var _rinculo := 0.0
var _topo_giu := false
var _topo_ha_cliccato := false
var _schivata := 0.0            ## secondi che mancano alla fine del balzo
var _ricarica_schivata := 0.0
var _verso_schivata := Vector3.ZERO
var _anello_a_terra: MeshInstance3D
var _su_dell_anello := Vector3.UP
var _immunita := 0.0
## Quanta pace si ha dopo un colpo, e quanto vale un colpo dritto. Li cambia l'arena: nello SCONTRO ogni dardo conta, e vale meno (`Arena._mostra_la_vita`).
var pace := IMMUNITA
var vale := Balistica.PUNTI_DIRETTO
## I punti in più del colpo appena dato, se ha fatto uscire qualcuno: li mette l'arena, e si leggono nel numero che sale.
var premio := 0
var _sensibilita_mouse := 0.0022
var _corsa := 0.0               ## 0 fermo, 1 a piena velocità, lisciato
var _prossimo_passo := 0.0
var _scossa := 0.0
var _rollio := 0.0
var _rollio_voluto := 0.0

var _testa: Node3D
var _braccio: SpringArm3D
## Dove starà la camera rispetto agli occhi, nei prossimi momenti: `[fra quanto, dove, con la testa dove]`.
var _arriva: Array[Array] = []
var _voluta := Vector3.ZERO     ## dove porta la leva, in m/s
## Quello che alla camera non importa: chi gioca, e i solidi sottili. E le domande di sempre, già pronte: nel PAESE sono duecentosessanta, e rifare l'elenco ogni volta costava.
var _non_la_ferma: Array[RID] = []
var _in_mezzo := PhysicsRayQueryParameters3D.new()
var _dietro := PhysicsRayQueryParameters3D.new()
var _corsa_che_scavalca := PhysicsShapeQueryParameters3D.new()
var _camera: Camera3D
var _spalla := SPALLE[0]        ## dove sta la spalla della camera adesso
var _spalla_voluta := SPALLE[0]
## La ricerca in corso: quanti posti si sono già guardati (sotto zero, i passi di riposo), e il migliore
## fin qui.
var _cercate := 0
var _migliore := SPALLE[0]
var _voto_migliore := 0.0
var _dal_cambio := ATTESA_SPALLA   ## da quanto si sta da questa parte
var _nascosto_da := 0.0           ## da quanto, dal posto di adesso, il personaggio non si vede
var _rado := 0.0
var _si_dirada := false
var _giro_di_prima := 0.0
var _giro_al_secondo := 0.0
## Chi compare in un posto nuovo ha la camera già a posto: lì non c'è un prima da cui scorrere. Vale finché
## non tocca terra, o per questi secondi: si compare quaranta centimetri sopra il pavimento.
const COMPARSA := 0.4
var _camera_nuova := COMPARSA
var _aspetto: Node3D
var _corpo_visibile: Node3D
## Il corpo vero (tappa 8): corre, salta, spara e accusa i colpi. In prima persona
## non si vede e restano le braccia col lanciadardi (`Braccia`, tappa 25).
var _corpo: Corpo
var _braccia: Braccia
var _canna: Node3D
var _linea: LineaMira
## Il corpo fa solo ombra: si guarda dai suoi occhi (`_il_corpo_fa_solo_ombra`).
var _solo_ombra := false
## L'atterraggio: 1 appena toccato terra da una caduta piena, torna a zero.
var _atterraggio := 0.0
var _caduta := 0.0
## Il gradino appena salito che la vista non ha ancora raggiunto, in metri
## (`Gradino`): il corpo sale in un fotogramma, gli occhi e le gambe in un decimo.
var _scalino := 0.0


## Si gioca col pollice? Sul telefono, e anche **nel browser del telefono** — dove
## il tag «mobile» non esiste e i tocchi arrivano accompagnati da eventi del mouse
## finti: senza questo controllo, un tocco solo farebbe partire due colpi.
static func a_pollice() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_ios") or OS.has_feature("web_android")


func _ready() -> void:
	collision_layer = Strati.COMBATTENTI
	collision_mask = Strati.SOLIDO
	_segui_la_scelta()
	_mescola = 1.0 if _in_prima else 0.0
	_costruisci()
	# Il mouse si cattura al primo clic, non all'avvio: così gli attrezzi di
	# lavorazione possono aprire la scena per uno scatto senza rubare il
	# puntatore a chi sta lavorando.


func _unhandled_input(evento: InputEvent) -> void:
	# Ogni tocco genera anche un finto evento del mouse: se non lo si scarta, un colpo solo ne fa partire due. **Lo dice
	# l'evento, non il telefono**: un iPad si presenta come un Mac, e un portatile può avere lo schermo che si tocca. Lì
	# `a_pollice` è falso, e il pollice della leva girava la visuale di mezzo giro (il finto mouse porta lo scarto sbagliato del
	# browser, vedi `Comandi`) e ogni dito appoggiato era un colpo (27/12/2026).
	if evento is InputEventMouse and (evento.device == InputEvent.DEVICE_ID_EMULATION or a_pollice()):
		return

	if evento is InputEventMouseMotion and _col_mouse_preso():
		var scala := _campo_della_mira / CAMPO_TERZA
		gira(-evento.relative.x * _sensibilita_mouse * scala,
				-evento.relative.y * _sensibilita_mouse * scala)
	elif evento is InputEventKey and evento.pressed and not evento.echo:
		match evento.physical_keycode:
			KEY_V:
				cambia_camera()
			KEY_ESCAPE:
				Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	elif evento is InputEventMouseButton and evento.pressed:
		if not _col_mouse_preso():
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		elif evento.button_index == MOUSE_BUTTON_LEFT:
			if _a_raffica:
				_topo_giu = true
				_topo_ha_cliccato = true
			else:
				spara()
	elif evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT:
		_topo_giu = false


## Il primo clic prende il mouse, da lì in poi il mouse mira e spara. Senza schermo non si prende mai: il collaudo lo dice lui.
func _col_mouse_preso() -> bool:
	return Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	_leggi_comandi(delta)
	_muovi(delta)


func _process(delta: float) -> void:
	_segui_la_scelta()
	# Sotto zero di un fotogramma al massimo: il resto va al dardo dopo, e la raffica tiene i cinque al secondo.
	_ricarica = maxf(_ricarica - delta, -delta if _in_mira else 0.0)
	_immunita = maxf(_immunita - delta, 0.0)
	# L'anello della ricarica attorno al tasto rosso (tappa 14). A raffica no: si richiuderebbe cinque volte al secondo.
	if comandi != null and comandi.has_method("ricarica"):
		comandi.call("ricarica", 0.0 if _a_raffica else _ricarica / CADENZA)
	_ricarica_schivata = maxf(_ricarica_schivata - delta, 0.0)
	if comandi != null and comandi.has_method("ricarica_schivata"):
		comandi.call("ricarica_schivata", _ricarica_schivata / RICARICA_SCHIVATA)
	_aggiorna_camera(delta)
	_cerca_il_segno()
	_aggiorna_linea()
	if _corpo != null:
		_corpo.aggiorna(velocity, is_on_floor(), _pendenza, delta)
		_mostra_la_protezione()
		_piega_il_corpo()
		if _anello_a_terra != null:
			_anello_a_terra.visible = _corpo.si_vede()
			# Sulle scale e in salita l'anello si stende sulla pendenza: piatto, tagliava le gambe a mezz'aria.
			var su := (global_transform.basis.inverse() * get_floor_normal()).normalized() if is_on_floor() else Vector3.UP
			_su_dell_anello = _su_dell_anello.lerp(su, 1.0 - exp(-delta * 12.0)).normalized()
			_anello_a_terra.basis = Basis(Quaternion(Vector3.UP, _su_dell_anello)) * Basis.from_scale(Vector3(_largo_anello, 0.12, _largo_anello))
			_anello_a_terra.position.y = 0.035 + _corpo.sotto_il_piano() * 0.35


## La mira, da qualunque parte arrivi: mouse o pollice.
func gira(orizzontale: float, verticale: float) -> void:
	rotate_y(orizzontale)
	_pendenza = clampf(_pendenza + verticale, -PENDENZA_MASSIMA, PENDENZA_MASSIMA)
	_testa.rotation.x = _pendenza


## Mira assoluta, in gradi. `gira` somma, questa mette: serve a chi deve
## piazzare il giocatore in un punto preciso — gli attrezzi degli scatti oggi,
## le partenze in arena domani.
func punta(giro_gradi: float, pendenza_gradi: float) -> void:
	rotation.y = deg_to_rad(giro_gradi)
	_pendenza = clampf(deg_to_rad(pendenza_gradi), -PENDENZA_MASSIMA, PENDENZA_MASSIMA)
	_testa.rotation.x = _pendenza
	_camera_nuova = COMPARSA
	if not is_inside_tree():
		return
	# Subito, non al prossimo passo: un dardo che colpisce sposta chi gioca dopo che il suo passo è già fatto, e
	# per un fotogramma la camera stava dal posto nuovo col braccio di quello vecchio, anche dentro un muro.
	_cerca_la_spalla(1.0 / Engine.physics_ticks_per_second)
	_metti_la_spalla()
	_camera.position.z = _braccio.spring_length
	_camera_nuova = COMPARSA


func cambia_camera() -> void:
	_in_prima = not _in_prima


## **La visuale la sceglie chi gioca nelle Impostazioni o dalla pausa** (`Preferenze`, tappa 25), e vale appena cambia. Il tasto V del PC la cambia
## per la partita e basta: qui si guarda solo se è cambiata la scelta.
func _segui_la_scelta() -> void:
	if _giro_scelte == Preferenze.giro:
		return
	_giro_scelte = Preferenze.giro
	if Preferenze.a_raffica() != _a_raffica:
		_a_raffica = not _a_raffica
		_smetti_di_sparare()
	if Preferenze.in_prima_persona() != _scelta_prima:
		_scelta_prima = not _scelta_prima
		_in_prima = _scelta_prima
	_aiuto = Preferenze.aiuto()


## La visuale scelta, subito e senza il passaggio: all'ingresso in campo, e a gioco fermo, dove i fotogrammi del giocatore non vanno avanti.
func visuale_subito() -> void:
	_segui_la_scelta()
	if not is_processing():          # è fuori, o alla festa: la ritrova quando torna
		return
	_mescola = 1.0 if _in_prima else 0.0
	_smetti_di_sparare()
	_braccia.ricomincia(false)
	_rimetti_la_camera()


## La camera al posto che le tocca adesso, senza aspettare la fisica.
func _rimetti_la_camera() -> void:
	punta(rad_to_deg(rotation.y), rad_to_deg(_pendenza))
	_aggiorna_camera(0.0)


## Il colore riservato si prova sulla scena vera: quando cambia, la linea di mira
## deve seguirlo, altrimenti promette un dardo di un altro colore.
func aggiorna_colore() -> void:
	_linea.imposta_colore(Proiettile.colore_riservato)


## **Fino al VIA si sta fermi** (Ludovico, 29/12/2026: «al via il personaggio si muove prima che parte il tempo»): si gira la visuale e basta. La leva già premuta
## vale dall'istante del VIA. Lo accende e lo spegne l'arena.
var alla_partenza := false


func in_prima_persona() -> bool:
	return _in_prima


## Che strada farebbe il colpo se partisse adesso: gli stessi tratti che disegna
## la linea di mira. Serve al collaudo, e domani all'avversario che deve capire
## se un dardo sta per arrivargli addosso.
func previsione() -> Array:
	var tiro := _soluzione_di_tiro()
	return Balistica.traiettoria(get_world_3d().direct_space_state, tiro[0], tiro[1],
			Balistica.PORTATA_MIRA, Balistica.MURI_MASSIMI, _non_prende())


## **I compagni** (tappa 26, A SQUADRE): i corpi, per la fisica, che i dardi di chi gioca attraversano. Li mette l'arena; vuoto, si gioca tutti contro tutti.
var amici: Array[RID] = []


func _non_prende() -> Array[RID]:
	if amici.is_empty():
		return [get_rid()]
	return amici


## Il fuoco, a ogni passo della fisica, dopo la mira: il dardo va dove si sta mirando adesso.
func _leggi_il_fuoco(delta: float) -> void:
	var tocco: bool = comandi != null and comandi.has_method("fuoco_richiesto") and comandi.call("fuoco_richiesto")
	if not _a_raffica:
		if tocco:
			spara()
		return
	tocco = tocco or _topo_ha_cliccato
	_topo_ha_cliccato = false
	if alla_partenza:
		# Il dito già giù al VIA comincia da lì, come se fosse sceso in quel momento.
		_tiene_da = -1.0
		_in_canna = 0.0
		return
	if _topo_giu or (comandi != null and comandi.has_method("fuoco_tenuto") and comandi.call("fuoco_tenuto")):
		tocco = tocco or _tiene_da < 0.0
		_tiene_da = maxf(_tiene_da, 0.0) + delta
	else:
		_tiene_da = -1.0
	# Chi tocca prima che sia pronto non perde il colpo: parte appena può, mai più in fretta della raffica.
	_in_canna = CADENZA_RAFFICA if tocco else maxf(_in_canna - delta, 0.0)
	_in_mira = _tiene_da > ATTESA_MIRA
	if _ricarica <= 0.0 and (_in_canna > 0.0 or _in_mira):
		_in_canna = 0.0
		_tira(CADENZA_RAFFICA + minf(_ricarica, 0.0), 0.0 if _in_mira else APERTURA_ANCA)
		_rinculo = 1.0


## In mira o no, e quanto: 0 larghi, 1 in mira. Il collaudo e chi disegna.
func in_mira() -> float:
	return smoothstep(0.0, 1.0, _stretta)


## Chi esce di campo, si ferma o è alla festa non spara e non mira più: per ricominciare il dito si riappoggia.
func _smetti_di_sparare() -> void:
	_tiene_da = -1.0
	_in_canna = 0.0
	_in_mira = false
	_stretta = 0.0
	_rinculo = 0.0
	_topo_giu = false
	_topo_ha_cliccato = false
	_ricarica = maxf(_ricarica, 0.0)


## Un colpo, dritto dove si guarda, se è pronto.
func spara() -> bool:
	if _ricarica > 0.0 or alla_partenza:
		return false
	_tira(CADENZA, 0.0)
	return true


## Il colpo. Due righe, ed è tutto il sistema di mira del gioco:
## dove guardo (camera) → da dove parte (canna) → in che verso va. `apertura`: di quanti gradi può scartare, dall'anca.
func _tira(attesa: float, apertura: float) -> void:
	_ricarica = attesa
	var tiro := _soluzione_di_tiro()
	var partenza: Vector3 = tiro[0]
	var verso: Vector3 = tiro[1]
	if apertura > 0.0:
		var di_lato := verso.cross(Vector3.UP if absf(verso.y) < 0.99 else Vector3.RIGHT).normalized()
		verso = verso.rotated(di_lato, deg_to_rad(apertura) * sqrt(randf())).rotated(verso, randf() * TAU)
	var dardo := Proiettile.lancia(get_parent(), partenza, verso, _non_prende(), self,
			Proiettile.VANTAGGIO_DI_CHI_GIOCA)
	dardo.colpito.connect(_su_colpo)
	dardo.di_raffica = _a_raffica
	Suoni.sparo(partenza, true, _a_raffica)
	if _corpo != null:
		_corpo.spara(not dagli_occhi(), SBUFFO_A_RAFFICA if _a_raffica else 0.0)
		if _si_vede_una_bocca():
			dardo.si_vede_da(_bocca_che_si_vede())
	if dagli_occhi():
		Scintille.sparo(_bocca_che_si_vede(), verso, lerpf(SBUFFO_DAGLI_OCCHI, SBUFFO_IN_MIRA, in_mira()))
		_braccia.spara()
	# Chi spara si fa sentire: gli avversari che stanno cercando hanno una
	# notizia (tappa 7, blocco C). Si passa dal gruppo e non dalla classe, così
	# il giocatore non nomina l'avversario — che nomina già lui, e in GDScript
	# due classi che si nominano a vicenda sono un ciclo.
	for chi in get_tree().get_nodes_in_group(&"avversari"):
		chi.call("senti_sparo", partenza, self)
	if comandi != null and comandi.has_method("si_combatte"):
		comandi.call("si_combatte")
	sparato.emit(0)


func salta() -> void:
	if is_on_floor() and not alla_partenza:
		velocity.y = SPINTA_SALTO
		Suoni.salto()
		saltato.emit()


## **Il balzo**, dove spinge la leva; a leva ferma di lato, dalla parte con più spazio: chi
## sta fermo e vede arrivare un dardo vuole togliersi, non andargli incontro. Vale anche in
## aria, senza il balzetto. Falso se è ancora in ricarica.
func schiva() -> bool:
	if _ricarica_schivata > 0.0 or alla_partenza:
		return false
	var richiesta := _direzione_richiesta()
	var verso := global_transform.basis.x * richiesta.x + global_transform.basis.z * richiesta.y
	verso.y = 0.0
	if richiesta.length() < 0.2 or verso.length_squared() < 0.0001:
		var lato := global_transform.basis.x
		lato.y = 0.0
		lato = lato.normalized()
		verso = lato if _spazio_verso(lato) >= _spazio_verso(-lato) else -lato
	_verso_schivata = verso.normalized()
	_schivata = DURATA_SCHIVATA
	_ricarica_schivata = RICARICA_SCHIVATA
	if is_on_floor():
		velocity.y = SPINTA_SCHIVATA
		Scintille.spento(global_position + Vector3(0, 0.2, 0), Vector3.UP)
	if _corpo != null:
		_corpo.schiva(_verso_schivata)
	var qui := global_transform.basis.inverse() * _verso_schivata
	_braccia.schiva(Vector2(qui.x, qui.z))
	Suoni.schivata()
	schivato.emit()
	return true


func in_schivata() -> bool:
	return _schivata > 0.0


## Quanto è libero da quella parte, fin dove arriva il balzo.
func _spazio_verso(verso: Vector3) -> float:
	var da := global_position + Vector3(0, ALTEZZA_DEL_PETTO, 0)
	var portata := VELOCITA_SCHIVATA * DURATA_SCHIVATA + RAGGIO_CORPO
	var esito := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(da, da + verso * portata, Strati.SOLIDO, [get_rid()]))
	return portata if esito.is_empty() else da.distance_to(esito["position"])


## Fermo dov'è: lo chiama chi lo sposta di colpo (partenza, ricomparsa). Un balzo
## cominciato di là non finisce di qua.
func ferma() -> void:
	velocity = Vector3.ZERO
	_schivata = 0.0
	_smetti_di_sparare()


## Il corpo si piega dove salta, e si raddrizza prima di toccare terra.
func _piega_il_corpo() -> void:
	if _schivata <= 0.0:
		_corpo.rotation = Vector3.ZERO
		return
	var quanto := PIEGA_SCHIVATA * sin(PI * (1.0 - _schivata / DURATA_SCHIVATA))
	var qui := global_transform.basis.inverse() * _verso_schivata
	_corpo.rotation = Vector3(qui.z * quanto, 0.0, -qui.x * quanto)


func punto_di_partenza() -> Vector3:
	return _canna.global_position


func camera() -> Camera3D:
	return _camera


## Il corpo vero di chi gioca: serve a chi lo deve scaldare o fotografare.
func corpo() -> Corpo:
	return _corpo


## Il FANTASMA (tappa 11, blocco B): il corpo diventa un velo. Lo accende `Potenziamenti`.
func fantasma(acceso: bool) -> void:
	if _corpo != null:
		_corpo.fantasma(acceso)
		_braccia.fantasma(acceso)


## La palla che lancerebbe adesso, o niente: chi gioca dagli occhi la tiene nella sinistra. Da dietro si vede sulla schiena, con le altre.
func palla_in_mano(palla: Palla) -> void:
	_braccia.porta(palla)


## **La festa del podio** (tappa 14, blocco F): a partita finita chi gioca non si pilota
## più e si guarda da un'altra camera. Si fermano la fisica e il giro di ogni fotogramma
## (il corpo lo muove l'arena, con `festeggia`); il corpo si vede comunque, anche se la
## partita è finita in prima persona o con le spalle al muro; e i muri diradati davanti
## alla camera di chi gioca tornano pieni, perché da lì non guarda più nessuno. Spenta,
## torna tutto com'era, e i tocchi arrivati nel frattempo non diventano un colpo.
func in_festa(accesa: bool) -> void:
	set_physics_process(not accesa)
	set_process(not accesa)
	ferma()
	# Dove la partita mostra il personaggio — fuori, la festa, l'arrivo — si guarda da dietro anche se si gioca dagli occhi.
	if _in_prima:
		_mescola = 0.0 if accesa else 1.0
		_braccia.ricomincia()
		_rimetti_la_camera()
	if accesa:
		Arena.sfuma(0.0)
		Arena.avvicina(global_position)
		_rado = 0.0
		_corpo.dirada(0.0)
		_dirada_chi_copre(1.0, false)
		_corpo_visibile.visible = true
		_linea.nascondi()
		if _corpo != null:
			_corpo.al_riparo(0.0)
			_corpo.rotation = Vector3.ZERO
		if comandi != null and comandi.has_method("ricarica"):
			comandi.call("ricarica", 0.0)
		return
	# La sfumatura si rifà da capo al primo fotogramma: l'arena l'ha azzerata.
	_sfumatura = -1.0
	if comandi != null and comandi.has_method("mira_consumata"):
		comandi.call("mira_consumata")
		comandi.call("fuoco_richiesto")
		comandi.call("salto_richiesto")
		if comandi.has_method("schivata_richiesta"):
			comandi.call("schivata_richiesta")


## L'hanno preso. Stesso conto di tutti: 25 punti, 50 se di sponda.
## Restituisce falso se era immune, così chi ha sparato sa se ha fatto punti.
func incassa(muri: int, da: Object = null) -> bool:
	if _immunita > 0.0:
		return false
	_immunita = pace
	_protetto_per = 0.0
	if _corpo != null:
		_corpo.colpito(da)
	var valgono := Balistica.punti_del_colpo(muri, vale)
	incassato.emit(valgono, muri)
	preso_da.emit(da, valgono, muri)
	# Il colpo incassato si **sente** (sordo) e si **vede dal lato da cui arriva**:
	# la vignetta sul bordo dello schermo è l'avviso periferico di MIGLIORIE.md
	# § 4, e il contraccolpo — che c'era già — adesso inclina la camera.
	Suoni.colpo_incassato()
	Preferenze.vibra(VIBRA_INCASSATO)
	var verso_schermo := Vector2(0, 1)
	if da is Node3D:
		var indietro := global_position - (da as Node3D).global_position
		indietro.y = 0.0
		if indietro.length_squared() > 0.001:
			velocity += indietro.normalized() * CONTRACCOLPO
		verso_schermo = _verso_sullo_schermo((da as Node3D).global_position)
	_rollio_voluto = ROLLIO_COLPO * (-1.0 if verso_schermo.x >= 0.0 else 1.0)
	if dagli_occhi():
		_braccia.colpite(verso_schermo)
		# Da dietro il corpo che si piega dice da che parte è arrivato; da dentro lo dice un segno sul bordo, se chi ha tirato non è in vista.
		if da is Node3D and comandi != null and comandi.has_method("segna_chi_colpisce"):
			comandi.call("segna_chi_colpisce", (da as Node3D).global_position + Vector3(0, ALTEZZA_DEL_PETTO, 0))
	if comandi != null and comandi.has_method("colpo_incassato_da"):
		comandi.call("colpo_incassato_da", verso_schermo)
	return true


## Da che parte dello schermo sta un punto del mondo, visto dalla camera: destra
## positiva, **giù positivo** — come lo schermo. Davanti è in alto, dietro in basso.
func _verso_sullo_schermo(punto: Vector3) -> Vector2:
	var scarto := punto - global_position
	scarto.y = 0.0
	if scarto.length_squared() < 0.001:
		return Vector2(0, 1)
	var base := _camera.global_transform.basis
	var destra := Vector3(base.x.x, 0.0, base.x.z).normalized()
	var avanti := Vector3(-base.z.x, 0.0, -base.z.z).normalized()
	return Vector2(scarto.dot(destra), -scarto.dot(avanti)).normalized()


## Da quanto è al riparo: serve a chi disegna, per far vedere che il colpo è
## arrivato.
func immune() -> bool:
	return _immunita > 0.0


## Chi è appena rinato non si può colpire per qualche secondo (tappa 11, blocco A), e i dardi gli rimbalzano addosso: `Arena.PROTEZIONE_TUA`.
func proteggi(secondi: float) -> void:
	if secondi > _immunita:
		_immunita = secondi
		_protetto_per = secondi


## Quanto dura la protezione in corso; zero se è solo la pace dopo un colpo.
var _protetto_per := 0.0
var _largo_anello := 1.0
## Quanto si allarga l'anello a terra appena protetti: si stringe col tempo che resta, e quando torna com'era è finita.
const ANELLO_PROTETTO := 0.7
## Pulsazioni al secondo, piano; nell'ultimo pezzo in fretta.
const PULSA := 1.4
const PULSA_ALLA_FINE := 5.0
const FINE_PROTEZIONE := 0.6


func rimanda_i_dardi() -> bool:
	return _immunita > 0.0 and _protetto_per > 0.0 and visible


## **La protezione si vede e si capisce quando finisce** (Ludovico, 29/12/2026: «quando ricompaio dovrei avere due o tre secondi di invulnerabilità»). Il corpo
## si schiarisce e torna, piano, e in fretta nell'ultimo mezzo secondo; l'anello a terra parte largo e si stringe. Prima il corpo spariva e ricompariva dodici
## volte al secondo, e chi gioca si perdeva di vista proprio quando doveva scappare. È un numero nello shader che c'è già: non si compila niente.
func _mostra_la_protezione() -> void:
	if _immunita <= 0.0:
		_protetto_per = 0.0
	var quanto := 0.0
	if _immunita > 0.0 and _protetto_per < 10.0:        # gli attrezzi delle foto proteggono per mille secondi
		var passo := PULSA * _immunita if _immunita > FINE_PROTEZIONE else PULSA * FINE_PROTEZIONE - PULSA_ALLA_FINE * (FINE_PROTEZIONE - _immunita)
		quanto = (0.35 + 0.65 * (0.5 + 0.5 * cos(TAU * passo))) * minf(_immunita / 0.1, 1.0)
	_corpo.al_riparo(quanto)
	_braccia.al_riparo(quanto)
	_largo_anello = 1.0 + (ANELLO_PROTETTO * clampf(_immunita / _protetto_per, 0.0, 1.0) if _protetto_per > 0.0 and _protetto_per < 10.0 else 0.0)


## Tutto ciò che si può colpire sa incassare, e risponde se il colpo è valso
## punti: chi spara non ha bisogno di sapere cosa ha colpito.
func _su_colpo(corpo: Object, punto: Vector3, _normale: Vector3, muri: int) -> void:
	if corpo == null or corpo == self or not corpo.has_method("incassa"):
		return
	premio = 0
	var valido: bool = corpo.call("incassa", muri, self)
	if not valido:
		return
	# **Il colpo a segno si vede dove succede** (blocco B): il numero che sale dal
	# punto d'impatto, il marcatore sul mirino, un decimo di tremito della camera e
	# il suono pieno. Il conto dei punti è quello di tutti: 25, 50 se di sponda.
	Suoni.colpo_a_segno(muri)
	_scossa = SCOSSA
	# Il colpo si sente anche in mano: un tocco breve. Sull'app nativa del telefono
	# lo fa il motore della vibrazione; nel browser di iOS non c'è, e non succede
	# niente (tappa 8, blocco G).
	Preferenze.vibra(VIBRA_COLPO)
	if comandi != null and comandi.has_method("punti_dal_mondo"):
		comandi.call("segna_il_colpo")
		# Un bersaglio bonus vale il suo numero, dritto o di sponda (tappa 11, blocco F).
		if corpo is BersaglioBonus:
			comandi.call("punti_dal_mondo", punto,
					(corpo as BersaglioBonus).valore * moltiplicatore_punti, muri, true)
		else:
			var dritto: Variant = corpo.get("vale")
			comandi.call("punti_dal_mondo", punto,
					(Balistica.punti_del_colpo(muri, int(dritto) if dritto != null else Balistica.PUNTI_DIRETTO) + premio) * moltiplicatore_punti,
					muri, false, corpo if premio > 0 or float(corpo.get("pace") if dritto != null else 1.0) <= 0.0 else null, premio > 0)


func _leggi_comandi(delta: float) -> void:
	if comandi != null and comandi.has_method("mira_consumata"):
		var mira: Vector2 = comandi.mira_consumata()
		if mira != Vector2.ZERO:
			var scala := _campo_della_mira / CAMPO_TERZA
			var giro := _accompagna(Vector2(-mira.x * scala, -mira.y * scala))
			gira(giro.x, giro.y)
	_leggi_il_fuoco(delta)
	if comandi != null and comandi.has_method("mira_consumata"):
		if comandi.call("salto_richiesto"):
			salta()
		if comandi.has_method("schivata_richiesta") and comandi.call("schivata_richiesta"):
			schiva()
	if Input.is_physical_key_pressed(KEY_SPACE):
		salta()
	if Input.is_physical_key_pressed(KEY_SHIFT):
		schiva()
	if not a_pollice():
		# La mira con le frecce serve quando il mouse è libero, cioè quando si
		# guarda la scena da fermi durante la lavorazione.
		var frecce := Vector2(
			Input.get_axis(&"ui_right", &"ui_left"),
			Input.get_axis(&"ui_down", &"ui_up"))
		if frecce != Vector2.ZERO and Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			gira(frecce.x * 1.6 * delta, frecce.y * 1.6 * delta)


func _direzione_richiesta() -> Vector2:
	var richiesta := Vector2.ZERO
	if alla_partenza:
		return richiesta
	if comandi != null and comandi.has_method("movimento"):
		richiesta = comandi.call("movimento")
	if richiesta.length_squared() < 0.01:
		var tastiera := Vector2(
			(1.0 if Input.is_physical_key_pressed(KEY_D) else 0.0) - (1.0 if Input.is_physical_key_pressed(KEY_A) else 0.0),
			(1.0 if Input.is_physical_key_pressed(KEY_S) else 0.0) - (1.0 if Input.is_physical_key_pressed(KEY_W) else 0.0))
		richiesta = tastiera.limit_length(1.0)
	return richiesta


func _muovi(delta: float) -> void:
	var richiesta := _direzione_richiesta()
	var avanti := -global_transform.basis.z
	var lato := global_transform.basis.x
	var verso := (lato * richiesta.x + avanti * -richiesta.y)
	verso.y = 0.0
	if verso.length_squared() > 1.0:
		verso = verso.normalized()

	var massima := VELOCITA * (LENTEZZA_PRIMA if _in_prima else 1.0) * lerpf(1.0, PASSO_IN_MIRA, in_mira()) * spinta
	var voluta := verso * massima
	var presa := 1.0 if is_on_floor() else CONTROLLO_ARIA
	var piano := Vector3(velocity.x, 0.0, velocity.z)

	if _schivata > 0.0:
		# Il balzo parte pieno, come nel 1999: accelerando alla corsa di sempre, chi correva
		# dall'altra parte avrebbe finito il balzo prima di aver cambiato verso. Il TURBO non
		# lo allunga, il FULMINE lo accorcia, come agli avversari.
		_schivata -= delta
		piano = _verso_schivata * VELOCITA_SCHIVATA * minf(spinta, 1.0)
		if _schivata <= 0.0:
			piano = piano.limit_length(massima if verso.length_squared() > 0.001 else FRENATA_SCHIVATA)
	elif verso.length_squared() > 0.001:
		piano = piano.move_toward(voluta, ACCELERAZIONE * presa * delta)
	elif is_on_floor():
		piano = piano.move_toward(Vector3.ZERO, ATTRITO * delta)

	_voluta = voluta if _schivata <= 0.0 else piano
	velocity.x = piano.x
	velocity.z = piano.z
	var era_in_aria := not is_on_floor()
	if not is_on_floor():
		velocity.y -= GRAVITA * delta
		_caduta = maxf(_caduta, -velocity.y)
	elif velocity.y < 0.0:
		velocity.y = -0.1
	_scalino = minf(_scalino + Gradino.sali(self, delta), Gradino.ALTEZZA)
	move_and_slide()
	# Prima che il braccio della camera cerchi i muri, in questo stesso giro di fisica: con la spalla
	# di un giro fa, chi scarta verso un muro la aveva già dentro, e un braccio che parte da dentro un
	# solido non lo sente. La camera restava nel muro fino a un quarto di secondo (pilota, 25/12/2026).
	_cerca_la_spalla(delta)
	_metti_la_spalla()
	if era_in_aria and is_on_floor():
		if _caduta > CADUTA_SENTITA:
			_atterraggio = clampf((_caduta - CADUTA_SENTITA) / 6.0, 0.35, 1.0)
			_braccia.atterra(_atterraggio)
			Suoni.atterraggio(_atterraggio)
		_caduta = 0.0
	_segna_la_corsa(delta)


## Quanto si sta correndo, e i passi. La quota di corsa allarga il campo visivo;
## il passo suona a ritmo della velocità vera, e solo coi piedi a terra.
func _segna_la_corsa(delta: float) -> void:
	var a_terra := Vector3(velocity.x, 0.0, velocity.z).length()
	var quota := clampf(a_terra / VELOCITA, 0.0, 1.0)
	_corsa = move_toward(_corsa, quota, delta * 5.0)
	_braccia.cammina(quota * delta / PASSO)
	if is_on_floor() and a_terra > 2.0:
		_prossimo_passo -= delta * quota
		if _prossimo_passo <= 0.0:
			_prossimo_passo = PASSO
			_braccia.passo()
			Suoni.passo()
	else:
		# Il primo passo arriva presto, appena si riparte.
		_prossimo_passo = minf(_prossimo_passo, PASSO * 0.4)


func _aggiorna_camera(delta: float) -> void:
	var bersaglio := 1.0 if _in_prima else 0.0
	if not is_equal_approx(_mescola, bersaglio):
		_mescola = move_toward(_mescola, bersaglio, delta / TEMPO_CAMBIO)
	var quota := smoothstep(0.0, 1.0, _mescola)
	_stretta = move_toward(_stretta, 1.0 if _in_mira else 0.0, delta / (ENTRA_IN_MIRA if _in_mira else ESCE_DALLA_MIRA))
	var stretta := in_mira()
	# In mira la camera viene avanti lungo il suo braccio: la linea di vista resta la stessa, quindi il mirino non si sposta di un punto, e un
	# posto più vicino sulla stessa strada non può stare in un muro. Chi ha già il braccio corto resta dov'è.
	var avanti := 0.0
	if stretta > 0.0:
		var braccio := _braccio.get_hit_length()
		avanti = (braccio - minf(braccio, BRACCIO_MIRA)) * stretta
		_camera.position.z = braccio - avanti
	# I muri a ridosso della camera si diradano solo in terza persona (`Arena.sfuma`), solo
	# quando si guarda da questa camera (non da quella di un attrezzo), e mai fin dove arriva
	# il pavimento che si vede: 35 cm prima, perché sul pavimento c'è roba (il tappeto di
	# palline del gonfiabile sta 24 cm sopra il fondo).
	var sfuma := 0.0
	if quota < 1.0 and _camera.current:
		sfuma = (1.0 - quota) * clampf((_pavimento_in_vista() - 0.35) / Arena.SFUMA_A, 0.0, 1.0)
	if absf(sfuma - _sfumatura) > 0.01 or (sfuma != _sfumatura and (sfuma == 0.0 or sfuma == 1.0)):
		_sfumatura = sfuma
		Arena.sfuma(sfuma)
	if _camera.current:
		Arena.avvicina(_camera.global_position)
	_metti_la_spalla()
	# Quello che la camera ha scavalcato — un davanzale, il telaio di una sponda — non si disegna: comincia dal filo del muro.
	_camera.near = maxf(_comincia_da - avanti, PIANO_VICINO) if quota == 0.0 else PIANO_VICINO
	if quota == 0.0 and Arena.salta_fino_a > 0.0 and _camera.current:
		_camera.near = _salta_quello_addosso(delta)
	# Il campo si allarga di qualche grado in corsa e torna fermo da fermi: è il
	# segnale di velocità che costa meno di tutti.
	_camera.fov = lerpf(CAMPO_TERZA, CAMPO_PRIMA, quota) + CAMPO_CORSA * _corsa
	_campo_della_mira = CAMPO_TERZA + CAMPO_CORSA * _corsa

	# Il tremito del colpo a segno: un decimo di secondo, che si smorza.
	if _scossa > 0.0:
		_scossa = maxf(_scossa - delta, 0.0)
		var forza := AMPIEZZA_SCOSSA * (_scossa / SCOSSA)
		_camera.h_offset = randf_range(-forza, forza)
		_camera.v_offset = randf_range(-forza, forza)
		# E lo scatto (tappa 14): il campo si stringe di due gradi e mezzo e torna, nello
		# stesso decimo di secondo. Il centro dello schermo resta dov'è, quindi la mira,
		# che parte dal mirino, non si sposta.
		_camera.fov -= SCATTO_CAMPO * (_scossa / SCOSSA)
		_campo_della_mira -= SCATTO_CAMPO * (_scossa / SCOSSA)
	else:
		_camera.h_offset = 0.0
		_camera.v_offset = 0.0
	if stretta > 0.0:
		# Il pollice gira meno solo per quanto si stringe il campo: lo stesso trascinamento porta il mirino alla stessa distanza sullo schermo.
		var largo := tan(deg_to_rad(_camera.fov) * 0.5)
		var in_fondo := tan(deg_to_rad(lerpf(CAMPO_TERZA, CAMPO_PRIMA, quota)) * 0.5) / INGRANDISCE
		var adesso := lerpf(largo, minf(in_fondo, largo), stretta)
		_camera.fov = rad_to_deg(2.0 * atan(adesso))
		_campo_della_mira *= adesso / largo
	# Il rinculo della raffica: la vista si allarga di un filo e torna. Il centro non si muove, e il mirino nemmeno.
	if _rinculo > 0.0:
		_rinculo = maxf(_rinculo - delta / DURATA_RINCULO, 0.0)
		_camera.fov += RINCULO_VISTA * _rinculo * _rinculo
	# L'atterraggio: giù di colpo, su in un quinto di secondo.
	if _atterraggio > 0.0:
		_atterraggio = maxf(_atterraggio - delta / 0.22, 0.0)
		_camera.v_offset -= ATTERRAGGIO * sin(_atterraggio * PI * 0.5)
	# Il gradino: il corpo è già sopra, la vista e le gambe lo raggiungono.
	_scalino = move_toward(_scalino, 0.0, delta * Gradino.VISTA)
	_testa.position.y = ALTEZZA_OCCHI - _scalino
	_aspetto.position.y = -_scalino
	# Il rollio del colpo incassato: va di colpo da un lato e torna piano.
	_rollio = move_toward(_rollio, _rollio_voluto, delta * 1.2)
	_rollio_voluto = move_toward(_rollio_voluto, 0.0, delta * 0.25)
	_camera.rotation.z = _rollio
	# In prima persona il proprio corpo si vedrebbe da dentro: restano le braccia. In terza, chi è stretto in un angolo ha la camera
	# addosso al casco: il corpo si dirada, e sparisce solo quando gli si finirebbe dentro.
	var da_dentro := quota >= 0.7
	if _camera.current:
		Arena.oltre_i_pali = _oltre_i_pali() if quota < 1.0 and not Arena.sottili.is_empty() else 0.0
	var dal_casco := _camera.global_position.distance_to(_casco())
	# O pieno o niente, con un passaggio di un decimo e mezzo: fermi in un angolo non si resta a metà.
	_si_dirada = not da_dentro and dal_casco < CASCO_ADDOSSO + (0.08 if _si_dirada else 0.0)
	_rado = move_toward(_rado, 1.0 if _si_dirada else 0.0, delta / 0.15)
	if da_dentro:
		_rado = 0.0
	elif dal_casco < CASCO_DENTRO:
		_rado = 1.0
	_il_corpo_fa_solo_ombra(da_dentro)
	# Dove c'è un sole che lo fotografa (`AltoLivello`) il corpo resta in scena, e a terra c'è la sua ombra; altrove non si calcola nemmeno.
	_corpo_visibile.visible = AltoLivello.acceso() >= 0 if da_dentro else _rado < 1.0
	_corpo.dirada(_rado)
	if da_dentro and _camera.current:
		_consuma_chi_e_addosso(delta)
	else:
		_dirada_chi_copre(delta, not da_dentro and _camera.current)
	_canna.position = Vector3(0.38, -0.24, -0.85).lerp(Vector3(0.30, -0.26, -1.05), quota)
	if da_dentro != _braccia.visible:
		_braccia.visible = da_dentro
		Scintille.dagli_occhi = da_dentro
		if da_dentro and delta > 0.0:
			_braccia.ricomincia()
	if da_dentro:
		var carica := float(comandi.call("carica_del_fuoco")) if comandi != null and comandi.has_method("carica_del_fuoco") else 0.0
		_braccia.aggiorna(delta, global_transform.basis.inverse() * velocity, is_on_floor(), _corsa, rotation.y, _pendenza, _camera.fov,
				Vector2(_camera.h_offset, _camera.v_offset), carica > 0.0, stretta)


## Si guarda dagli occhi: le braccia si vedono, il corpo no.
func dagli_occhi() -> bool:
	return _braccia != null and _braccia.visible


## Quanto è grande lo sbuffo dello sparo visto dagli occhi: è a novanta centimetri, non a quattro metri.
const SBUFFO_DAGLI_OCCHI := 0.32
## In mira la bocca sta sotto al mirino, e ne escono cinque al secondo. Da dietro, a raffica, uno più piccolo: due di fila facevano una nuvola.
const SBUFFO_IN_MIRA := 0.16
const SBUFFO_A_RAFFICA := 0.6

func _si_vede_una_bocca() -> bool:
	return dagli_occhi() or (_corpo != null and _corpo.is_visible_in_tree())


## La bocca del lanciadardi che si vede: quella in mano al corpo, o quella davanti agli occhi. Contro un muro la seconda sarebbe di là: si
## accorcia lungo la stessa linea di vista, e sullo schermo resta nello stesso punto.
func _bocca_che_si_vede() -> Vector3:
	if not dagli_occhi():
		return _corpo.bocca()
	var occhio := _camera.global_position
	var bocca := _braccia.bocca()
	var urto := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(occhio, bocca, Strati.SOLIDO, [get_rid()]))
	return bocca if urto.is_empty() else occhio.lerp(urto["position"], 0.8)


## Il corpo sparisce dalla camera di chi gioca e resta in quella che fa le ombre (`AltoLivello.STRATO_OMBRA`), con l'anello a terra.
func _il_corpo_fa_solo_ombra(si: bool) -> void:
	if si == _solo_ombra:
		return
	_solo_ombra = si
	_corpo.solo_ombra = si
	# La camera di chi gioca vedeva anche lo strato delle ombre: non c'è niente che ci stia da solo, tranne questo corpo.
	_camera.set_cull_mask_value(AltoLivello.STRATO_OMBRA, not si)
	for p: VisualInstance3D in _corpo_visibile.find_children("*", "VisualInstance3D", true, false):
		p.layers = p.layers & ~1 if si else p.layers | 1


## **Chi copre si dirada** (tappa 18, passo 8): gli avversari a meno di tre metri dalla camera, ma solo chi sta
## **dietro** a chi gioca. Uno davanti è un bersaglio, e resta com'è anche a un passo: quando il braccio è corto,
## davanti può voler dire a due metri dalla camera. Chi è già diradato ha trenta centimetri di vantaggio, o sul
## confine il contorno si accenderebbe e spegnerebbe.
const COPRE_FINO_A := 3.0

func _dirada_chi_copre(delta: float, attivo: bool) -> void:
	var occhio := _camera.global_position
	var avanti := -_camera.global_transform.basis.z
	var mio := (_casco() - occhio).dot(avanti)
	for chi: Node3D in get_tree().get_nodes_in_group(&"avversari"):
		var suo := chi.global_position + Vector3(0, ALTEZZA_CORPO * 0.5, 0) - occhio
		var largo := 0.3 if chi.call("diradato") else 0.0
		chi.call("dirada", attivo and suo.length() < COPRE_FINO_A + largo
				and suo.dot(avanti) < mio - 0.6 + largo, delta)


## **Dagli occhi, un corpo addosso** (tappa 26, la critica: la camera entrava in un compagno e si vedevano le schegge del suo contorno, in Corvo e lo schermo era nero).
## Fino a `ADDOSSO` metri, in piano, è intero: un avversario a un passo è un bersaglio. Da lì si consuma da vicino a lontano, e già a ottanta centimetri non ne resta
## niente davanti agli occhi: prima di riempire lo schermo. Conta solo dov'è, non il tempo: chi arriva correndo fa un quarto di metro a fotogramma. È lo stesso
## puntinato di chi sta fra la camera e chi gioca, già compilato.
const ADDOSSO := 1.0
const DENTRO := 0.6
const CONSUMA := Vector2(0.15, 2.4)  ## metri dalla camera entro cui i suoi punti non si disegnano: ad `ADDOSSO`, e a `DENTRO`
## **Un compagno davanti alla canna si fa trasparente**: chi sta nel mirino entro tanti metri, e si vede chi c'è dietro. `A_META`: di quanto davanti al suo mezzo comincia
## a vedersi. Di schiena e casco resta un puntino su quattro; le gambe, che dagli occhi sono più lontane, si vedono, e si capisce che c'è.
const COPRE_LA_CANNA := 3.4
const LARGO_COMPAGNO := 0.75
const A_META := 0.1

func _consuma_chi_e_addosso(delta: float) -> void:
	var occhio := _camera.global_position
	var avanti := -_camera.global_transform.basis.z
	for chi: Node3D in get_tree().get_nodes_in_group(&"avversari"):
		var suo := chi.global_position - occhio
		if absf(suo.y + ALTEZZA_CORPO * 0.5) > ALTEZZA_CORPO * 0.5 + 0.9:
			chi.call("consuma", 0.0, false, delta)
			continue
		var lontano := Vector2(suo.x, suo.z).length()
		var metri := 0.0
		if lontano < ADDOSSO:
			metri = lerpf(CONSUMA.y, CONSUMA.x, clampf((lontano - DENTRO) / (ADDOSSO - DENTRO), 0.0, 1.0))
		var copre := false
		if chi.get("con_te") and lontano < COPRE_LA_CANNA:
			var petto := suo + Vector3(0, ALTEZZA_DEL_PETTO + 0.3, 0)
			var lungo := petto.dot(avanti)
			copre = lungo > 0.0 and (petto - avanti * lungo).length() < LARGO_COMPAGNO
		chi.call("consuma", metri, copre, delta, lontano - A_META)


## **Il pavimento non si dirada** (tappa 13, blocco A). Di solito il pavimento più vicino
## che si vede sta in basso nell'inquadratura a 2,7 m dalla camera; ma guardando in alto
## la camera scende verso terra, e lì il pavimento sarebbe a ridosso: si diraderebbe e si
## vedrebbe il vuoto sotto l'arena. Qui si cerca il pavimento più vicino lungo il bordo
## basso dello schermo (a sinistra, in mezzo, a destra), passando oltre i muri diradati.
func _pavimento_in_vista() -> float:
	if Arena.SFUMA_A <= 0.0 or not is_inside_tree():
		return INF
	var spazio := get_world_3d().direct_space_state
	var vista := get_viewport().get_visible_rect().size
	var occhio := _camera.global_position
	var minimo := INF
	for x in [0.02, 0.5, 0.98]:
		var verso := _camera.project_ray_normal(Vector2(x * vista.x, vista.y - 1.0))
		var partenza := occhio
		for tentativo in 3:
			var domanda := PhysicsRayQueryParameters3D.create(partenza, occhio + verso * (Arena.SFUMA_A + 0.5),
					Strati.SOLIDO, [get_rid()])
			var urto := spazio.intersect_ray(domanda)
			if urto.is_empty():
				break
			if (urto["normal"] as Vector3).y > 0.7:
				minimo = minf(minimo, occhio.distance_to(urto["position"]))
				break
			partenza = (urto["position"] as Vector3) + verso * 0.02
	return minimo


## Fin dove arrivano, sulla riga del mirino, i pali fra la camera e chi gioca.
func _oltre_i_pali() -> float:
	var occhio := _camera.global_position
	var avanti := -_camera.global_basis.z
	var fino_a_me := (_casco() - occhio).dot(avanti)
	var fin_qui := 0.0
	for k in 3:
		if fin_qui >= fino_a_me:
			break
		var urto := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(occhio + avanti * fin_qui, occhio + avanti * fino_a_me,
				Strati.SOLIDO, [get_rid()]))
		if urto.is_empty() or not Arena.sottili.has(urto["rid"]):
			break
		# Un dito dentro: un raggio che nasce in un solido quello non lo sente.
		fin_qui = occhio.distance_to(urto["position"]) + 0.02
	return fin_qui


## **Quello che sta addosso alla camera si salta** (27/12/2026). Nel castello tende, bandierine, catene, bracieri e travi non sono solidi, e il
## braccio ci passa in mezzo: la camera finiva dentro, e in un caso su trenta non si vedeva più niente. Nelle altre mappe si diradano; qui
## si comincia a disegnare più in là, che alla scheda non costa niente. **Mai oltre un solido che si vede** (o un bersaglio): un muro
## tagliato mostrerebbe che dentro è vuoto. Si guarda con una piramide, la parte di mondo che sta nell'inquadratura fino a lì: di solito è
## libera, ed è una domanda sola. Se no si prova una più corta. Ci si ritira subito, e ci si allarga scorrendo.
const SALTA_PRIMA := 0.35        ## metri: le pietre sporgono dal loro solido
const SALTA_PASSI := 6
const SALTA_AL_SECONDO := 4.0    ## m/s
var _saltato := PIANO_VICINO
var _piramidi: Array[ConvexPolygonShape3D] = []
var _forma_vista := 0.0
var _nella_piramide := PhysicsShapeQueryParameters3D.new()

func _salta_quello_addosso(delta: float) -> float:
	var vista := get_viewport().get_visible_rect().size
	if not is_equal_approx(_forma_vista, vista.x / vista.y):
		_forma_vista = vista.x / vista.y
		_piramidi.clear()
		var alto := tan(deg_to_rad(CAMPO_TERZA + CAMPO_CORSA) * 0.5)
		for k in SALTA_PASSI:
			var lungo := lerpf(SALTA_PRIMA, Arena.salta_fino_a + SALTA_PRIMA, (k + 1.0) / SALTA_PASSI)
			var forma := ConvexPolygonShape3D.new()
			forma.points = [Vector3.ZERO, Vector3(-_forma_vista * alto, -alto, -1) * lungo, Vector3(_forma_vista * alto, -alto, -1) * lungo,
					Vector3(_forma_vista * alto, alto, -1) * lungo, Vector3(-_forma_vista * alto, alto, -1) * lungo]
			_piramidi.append(forma)
		_nella_piramide.collision_mask = Strati.SOLIDO | Strati.BERSAGLIO
		_nella_piramide.exclude = _non_la_ferma
	_nella_piramide.transform = Transform3D(_camera.global_basis.orthonormalized(), _camera.global_position)
	var fino_a := PIANO_VICINO
	for k in range(SALTA_PASSI - 1, -1, -1):
		_nella_piramide.shape = _piramidi[k]
		if get_world_3d().direct_space_state.intersect_shape(_nella_piramide, 1).is_empty():
			fino_a = Arena.salta_fino_a * (k + 1.0) / SALTA_PASSI
			break
	# Mai fin dove si vede il personaggio.
	fino_a = maxf(minf(fino_a, (_camera.global_position - _casco()).dot(_camera.global_basis.z) - CASCO_ADDOSSO - 0.1), PIANO_VICINO)
	_saltato = minf(fino_a, _saltato + SALTA_AL_SECONDO * delta) if _camera_nuova <= 0.0 else fino_a
	return _saltato


## La spalla da cui parte il braccio della camera, in terza o in prima persona. Si rimette dopo ogni
## passo del corpo e a ogni fotogramma.
func _metti_la_spalla() -> void:
	var quota := smoothstep(0.0, 1.0, _mescola)
	_braccio.position = _spalla_libera(_testa.global_transform, _spalla * (1.0 - quota))
	# Chi striscia lungo un muro ha la spalla rientrata: finito il muro la riporta fuori scorrendo, non
	# in un colpo solo dietro lo spigolo. Mai sotto gli occhi: lì ci porta solo il soffitto, a ogni giro da capo.
	if quota == 0.0:
		_spalla = Vector2(_braccio.position.x, maxf(_braccio.position.y, 0.0))


## Dove sta la spalla della camera, e quanto può essere lungo il braccio: a ogni passo della fisica,
## prima che il braccio cerchi i muri. **Si guarda anche dove si sarà fra un attimo** (`FRA_POCO`, dal
## passo e dal giro di adesso): così il braccio comincia ad accorciarsi prima di toccare, e la spalla ha
## il tempo di spostarsi. Senza, contro uno spigolo la camera saltava avanti di tre metri in un colpo.
func _cerca_la_spalla(delta: float) -> void:
	var lungo := BRACCIO_TERZA * (1.0 - smoothstep(0.0, 1.0, _mescola))
	_giro_al_secondo = lerpf(_giro_al_secondo, angle_difference(_giro_di_prima, rotation.y) / delta, 0.5)
	_giro_di_prima = rotation.y
	if _camera_nuova > 0.0:
		_giro_al_secondo = 0.0
	_dal_cambio += delta
	_nascosto_da += delta
	var fra_poco := _testa_fra(FRA_POCO)
	var adesso := minf(_braccio.spring_length, _braccio.get_hit_length())
	var vicino := _posto_che_vede(fra_poco, _spalla)
	var poi := vicino.z
	# Il posto di sempre, col braccio largo, non fa cercare niente: è quasi tutta la partita. Chi cerca
	# guarda metà dei posti a passo: tutti insieme erano un millesimo di secondo.
	if _camera_nuova > 0.0:
		_spalla_voluta = SPALLE[0]
		_dal_cambio = ATTESA_SPALLA
		_cercate = 0
		_cerca([fra_poco, fra_poco])
		while _cercate > 0:
			_cerca([fra_poco, fra_poco])
	elif not _in_prima and (_cercate != 0 or _spalla_voluta != SPALLE[0]
			or minf(adesso, poi) < minf(BRACCIO_LARGO, lungo - 0.1)
			or _qualcosa_in_mezzo(_camera.global_position, _casco())):
		_cerca([fra_poco, _testa_fra(FRA_POCO * 2.5)])
	else:
		_nascosto_da = 0.0
	if _camera_nuova > 0.0:
		_camera_nuova = 0.0 if is_on_floor() else _camera_nuova - delta
		_spalla = _spalla_voluta
		_braccio.spring_length = minf(lungo, _posto_che_vede(_testa.global_transform, _spalla).z)
		if not Arena.case_vuote.is_empty():
			_ferma_il_braccio(delta)
		return
	# Dagli occhi non c'è nessun braccio, e niente da guardare.
	if lungo < 0.01:
		_braccio.spring_length = lungo
		return
	var svelta := 1.0 if Arena.case_vuote.is_empty() or adesso > 0.6 else 1.8
	var passo_di_spalla := _spalla.move_toward(_spalla.lerp(_spalla_voluta, 1.0 - exp(-SPOSTA_SPALLA * svelta * delta)), SPALLA_AL_SECONDO * svelta * delta)
	# Quello che sta per arrivare: la spalla rientra e il braccio si accorcia di quanto basta a esserci in tempo, un po' a ogni passo.
	_guarda_avanti(fra_poco, vicino, delta)
	var scosta := _di_quanto_si_scosta(adesso)
	if scosta > 0.0:
		passo_di_spalla.x = _spalla.x - signf(_spalla.x) * scosta
	var fin_qui := lungo
	var in_meno := 0.0
	for voce in _arriva:
		var quando: float = voce[0]
		var la: Vector3 = voce[1]
		fin_qui = minf(fin_qui, la.z)
		in_meno = maxf(in_meno, (adesso - la.z) / quando)
		for asse in 2:
			var ora := absf(_spalla[asse])
			if absf(la[asse]) < ora - 0.02 and passo_di_spalla[asse] * _spalla[asse] > 0.0:
				passo_di_spalla[asse] = signf(_spalla[asse]) * minf(absf(passo_di_spalla[asse]), ora - (ora - absf(la[asse])) * minf(delta / quando, 1.0))
	# Se per strada c'è uno spigolo che chiude il braccio, adesso o fra poco, la spalla aspetta dove sta.
	# In fuori ci va solo se ci starebbe anche un dito più in là: se no striscia sul muro, e al primo passo storto il muro le taglia il braccio.
	if not passo_di_spalla.is_equal_approx(_spalla):
		var la := passo_di_spalla
		for asse in 2:
			if absf(la[asse]) > absf(_spalla[asse]) + 0.001:
				la[asse] += signf(la[asse]) * UN_DITO
		if _posto_della_camera(_testa.global_transform, la).z > adesso - CEDE and _posto_della_camera(fra_poco, la).z > poi - CEDE:
			_spalla = passo_di_spalla
	_braccio.spring_length = minf(lungo, adesso - in_meno * delta) if in_meno > 0.0 else minf(fin_qui, adesso + ALLUNGA_BRACCIO * delta)
	if not Arena.case_vuote.is_empty():
		_ferma_il_braccio(delta)


## Dove ci sono case vuote i muri li guarda chi gioca e non il braccio, che si fermerebbe al primo: la camera sta dove può
## stare adesso, fuori o dentro una casa.
func _ferma_il_braccio(delta: float) -> void:
	_braccio.collision_mask = 0
	var adesso := _posto_della_camera(_testa.global_transform, _spalla)
	# Chi è già dentro una casa ne esce scorrendo; chi è fuori si ferma sul muro, come sempre.
	if _braccio.spring_length > adesso.z:
		_braccio.spring_length = maxf(adesso.z, _braccio.spring_length - ESCE_DA_CASA * delta) if Arena.camera_dentro > 0.05 else adesso.z
	Arena.camera_dentro = maxf(_braccio.spring_length - _fino_al_muro, 0.0) if _camera.current else 0.0
	# Da dove si comincia a disegnare: dal filo del muro, ma mai oltre un muro che sta di fianco.
	_comincia_da = PIANO_VICINO
	if Arena.camera_dentro > 0.05:
		_comincia_da = clampf(Arena.camera_dentro - RAGGIO_CAMERA + 0.16, PIANO_VICINO, maxf(_braccio.spring_length - 0.25, PIANO_VICINO))
		var qui := _testa.global_transform * Vector3(_spalla.x, _spalla.y, _braccio.spring_length)
		var vista := get_viewport().get_visible_rect().size
		var alto := tan(deg_to_rad(CAMPO_TERZA + CAMPO_CORSA) * 0.5)
		for angolo: Vector2 in [Vector2(-1, -0.6), Vector2(1, -0.6), Vector2(1, 0.8), Vector2(-1, 0.8), Vector2(-0.6, 0.0), Vector2(0.6, 0.0)]:
			var verso := _testa.global_transform.basis * Vector3(angolo.x * alto * vista.x / vista.y, angolo.y * alto, -1.0)
			var urto := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(qui, qui + verso * _comincia_da,
					Strati.SOLIDO, _non_la_ferma + Arena.camera_passa))
			if not urto.is_empty():
				_comincia_da = maxf((urto["position"] as Vector3).distance_to(qui) / verso.length() - 0.05, PIANO_VICINO)


## Di quanto si sposta di lato la camera, in questo passo, perché il muro che arriva non le accorci il braccio. Zero se non arriva niente, o se non basta.
func _di_quanto_si_scosta(adesso: float) -> float:
	var stretti := _arriva.filter(func(v: Array) -> bool: return (v[1] as Vector3).z < adesso - CEDE)
	if stretti.is_empty():
		return 0.0
	var prima := GUARDA_AVANTI
	for voce: Array in stretti:
		prima = minf(prima, voce[0])
	var lato := signf(_spalla.x)
	for quanto in SCOSTA:
		if absf(_spalla.x) - quanto < IN_MEZZO_AL_CASCO:
			break
		var la: Array[Vector3] = []
		for voce: Array in stretti:
			var posto: Vector3 = voce[1]
			la.append(_dietro_la_spalla(voce[2], Vector3(posto.x - lato * quanto if absf(posto.x) > quanto else 0.0, posto.y, 0.0)))
			if la[-1].z < adesso * 0.85:
				break
		if la.size() == stretti.size() and la[-1].z >= adesso * 0.85:
			for i in la.size():
				stretti[i][1] = Vector3(stretti[i][1].x, stretti[i][1].y, la[i].z)
			return quanto * minf(1.0 / (prima * Engine.physics_ticks_per_second), 1.0)
	return 0.0


## Dove starà la camera adesso e nei prossimi momenti, con la spalla dove sta. Se niente la stringe, né fra poco né in fondo, in mezzo basta guardare il braccio.
func _guarda_avanti(fra_poco: Transform3D, vicino: Vector3, delta: float) -> void:
	var in_fondo := _testa_fra(GUARDA_AVANTI)
	var lontano := _posto_che_vede(in_fondo, _spalla)
	var fin_dove := in_fondo.origin.distance_to(_testa.global_position)
	var larga := fin_dove > _passo_fra(GUARDA_AVANTI).length() - 0.02 and Vector2(vicino.x, vicino.y).distance_to(_spalla) < 0.02 \
			and Vector2(lontano.x, lontano.y).distance_to(_spalla) < 0.02
	_arriva = [[delta, _posto_della_camera(_testa.global_transform, _spalla), _testa.global_transform], [FRA_POCO, vicino, fra_poco], [GUARDA_AVANTI, lontano, in_fondo]]
	for quando in MOMENTI:
		var testa := Transform3D(Basis(Vector3.UP, rotation.y + _giro_al_secondo * quando) * _testa.transform.basis,
				_testa.global_position + _passo_fra(quando).limit_length(fin_dove))
		var posto := _dietro_la_spalla(testa, Vector3(_spalla.x, _spalla.y, 0.0)) if larga else _posto_della_camera(testa, _spalla)
		# Chi nasce già dentro a un muro non dice niente: la spalla vera lì non ci va.
		if posto.z > 0.1:
			_arriva.append([quando, posto, testa])


## Quanta strada si fa in tanti secondi, senza guardare i muri: fin dove porta la leva, accelerando o frenando come si farà, lungo il pavimento o cadendo.
func _passo_fra(secondi: float) -> Vector3:
	var piano := Vector3(velocity.x, 0.0, velocity.z)
	# Chi striscia contro un muro va dove il muro lo lascia andare.
	var voluta := _voluta
	if is_on_wall() and voluta.dot(get_wall_normal()) < 0.0:
		voluta = voluta.slide(get_wall_normal()) * Vector3(1, 0, 1)
	var cambia := voluta - piano
	var ci_mette := cambia.length() / (ACCELERAZIONE if voluta.length_squared() > 0.001 else ATTRITO)
	var passo := piano * secondi + cambia * (secondi - ci_mette * 0.5 if secondi >= ci_mette else secondi * secondi * 0.5 / ci_mette)
	# Chi gira la visuale mentre corre fa una curva.
	passo = passo.rotated(Vector3.UP, _giro_al_secondo * secondi * 0.5)
	if not is_on_floor():
		passo.y = velocity.y * secondi - GRAVITA * secondi * secondi * 0.5
	elif get_floor_normal().y > 0.5:
		passo.y = -(get_floor_normal().x * passo.x + get_floor_normal().z * passo.z) / get_floor_normal().y
	return passo


## La testa fra tanti secondi, se si continua a correre e a girare come adesso. Senza attraversare i muri.
func _testa_fra(secondi: float) -> Transform3D:
	var dove := Transform3D(Basis(Vector3.UP, rotation.y + _giro_al_secondo * secondi), Vector3.ZERO) * _testa.transform
	var passo := _passo_fra(secondi)
	dove.origin = _testa.global_position + passo * _corre(_testa.global_position + Vector3.DOWN * COLLO, passo, _sfera_spalla)
	return dove


func _cerca(teste: Array[Transform3D]) -> void:
	if _cercate < 0:
		_cercate += 1
		return
	if _cercate == 0:
		if (_spalla_voluta.x >= 0.0 or _dal_cambio >= (ATTESA_SPALLA if Arena.case_vuote.is_empty() else ATTESA_FRA_LE_CASE)) and _voto_della_spalla(SPALLE[0], teste) >= 1.0:
			_nascosto_da = 0.0
			_vai_alla_spalla(SPALLE[0])
			return
		# Chi c'è già ha un vantaggio, e uno lontano è svantaggiato: fra due posti che si equivalgono la camera
		# non va avanti e indietro.
		_migliore = _spalla_voluta
		_voto_migliore = _voto_della_spalla(_migliore, teste) + 0.2
		if _voto_migliore > 0.4:
			_nascosto_da = 0.0
	var spalle := SPALLE + SPALLE_AL_MURO if Arena.case_vuote.is_empty() else SPALLE + SPALLE_BASSE + SPALLE_AL_MURO
	var attesa := ATTESA_SPALLA
	if not Arena.case_vuote.is_empty():
		attesa = ATTESA_FRA_LE_CASE if _nascosto_da < NASCOSTO_DAVVERO else ATTESA_SE_NASCOSTO
	for posto: Vector2 in spalle.slice(_cercate, _cercate + 4):
		var di_la := (posto.x < 0.0) != (_spalla_voluta.x < 0.0)
		# Dall'altra parte non ci si va passando in basso: a metà strada il casco starebbe sul mirino.
		if di_la and (_dal_cambio < attesa or SPALLE_AL_MURO.has(posto)):
			continue
		var svantaggio := 0.25 * posto.distance_to(_spalla) + (ALTRA_SPALLA if di_la else 0.0)
		var suo := _voto_della_spalla(posto, teste, _voto_migliore + svantaggio) - svantaggio
		if suo > _voto_migliore:
			_voto_migliore = suo
			_migliore = posto
	_cercate += 4
	if _cercate >= spalle.size():
		# Due passi di riposo, poi si ricomincia: un posto nuovo quindici volte al secondo basta.
		_cercate = -2
		_vai_alla_spalla(_migliore)


func _vai_alla_spalla(posto: Vector2) -> void:
	if (posto.x < 0.0) != (_spalla_voluta.x < 0.0):
		_dal_cambio = 0.0
	_spalla_voluta = posto


## Dove finisce la camera con la spalla lì, rispetto agli occhi: la spalla fin dove arriva, e il braccio
## dietro fin dove arriva.
func _posto_della_camera(testa: Transform3D, spalla: Vector2) -> Vector3:
	return _dietro_la_spalla(testa, _spalla_libera(testa, spalla))


func _dietro_la_spalla(testa: Transform3D, posto: Vector3) -> Vector3:
	var da := testa * posto
	posto.z = BRACCIO_TERZA * _corre(da, testa.basis.z * BRACCIO_TERZA, _braccio.shape)
	_fino_al_muro = posto.z
	if posto.z < DENTRO_CASA and not Arena.case_vuote.is_empty():
		# Una sponda o un muro di cinta si scavalcano, se si hanno proprio dietro e finché restano a ridosso della camera.
		var fino_a := DENTRO_CASA
		if _alle_spalle(da, testa.basis.z):
			fino_a = posto.z + OLTRE_LA_SPONDA
			posto.z = minf(BRACCIO_TERZA * _corre(da, testa.basis.z * BRACCIO_TERZA, _braccio.shape, true), fino_a)
		if posto.z < fino_a - 0.05:
			posto.z = maxf(posto.z, minf(_dentro_una_casa(testa, posto), fino_a))
	return posto


## Se quello che ferma il braccio si può scavalcare, ed è girato verso chi gioca: di sbieco la camera ne vedrebbe la costa.
func _alle_spalle(da: Vector3, indietro: Vector3) -> bool:
	_dietro.from = da
	_dietro.to = da + indietro * DENTRO_CASA
	var urto := get_world_3d().direct_space_state.intersect_ray(_dietro)
	if urto.is_empty() or not Arena.camera_passa.has(urto["rid"]):
		return false
	# Una sponda è sottile: anche di traverso la camera ci passa dietro. Un muro di cinta no.
	var sottile := (urto["collider"] as Node).is_in_group(Muratura.GRUPPO_SPONDE)
	return absf((urto["normal"] as Vector3).dot(indietro)) > (0.45 if sottile else 0.84)


## Quanto può restare indietro la camera entrando nella casa che ha alle spalle: quello che c'è, se non può. Conta l'inquadratura
## intera: dagli angoli dello schermo si deve uscire dalle case in un punto che si vede anche da dove la camera starebbe di
## solito. Uscendo dal fianco o dal tetto si vedrebbe il retro delle case, che nessuno ha disegnato.
func _dentro_una_casa(testa: Transform3D, posto: Vector3) -> float:
	var indietro := testa.basis.z
	var prima := testa * posto
	if _casa_di(testa * Vector3(posto.x, posto.y, posto.z + RAGGIO_CAMERA + 0.15), 0.0) == null \
			and _casa_di(testa * Vector3(posto.x, posto.y, DENTRO_CASA), 0.0) == null:
		return posto.z
	var vista := get_viewport().get_visible_rect().size
	var alto := tan(deg_to_rad(CAMPO_TERZA + CAMPO_CORSA) * 0.5)
	var largo := alto * vista.x / vista.y
	for lungo: float in [DENTRO_CASA, 2.0, 1.6, 1.25]:
		if lungo < posto.z + 0.1:
			break
		var dove := testa * Vector3(posto.x, posto.y, lungo)
		if _casa_di(dove, DENTRO_LIBERA) == null or _qualcosa_in_mezzo(dove, testa.origin + Vector3(0.0, ALTEZZA_CASCO - ALTEZZA_OCCHI, 0.0)):
			continue
		var passa := true
		for angolo: Vector2 in [Vector2.ZERO, Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var verso := -indietro + testa.basis.x * angolo.x * largo + testa.basis.y * angolo.y * alto
			var fuori := _esce_dalle_case(dove, verso)
			if fuori == Vector3.INF or (angolo != Vector2.ZERO and _qualcosa_in_mezzo(fuori, prima)):
				passa = false
				break
		if passa:
			return lungo
	return posto.z


## La casa in cui sta un punto, ad almeno `margine` da ogni suo muro che non tocchi un'altra casa.
func _casa_di(punto: Vector3, margine: float) -> Variant:
	for casa in Arena.case_vuote:
		if casa.has_point(punto):
			if margine > 0.0:
				for verso: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
					if _casa_di(punto + verso * margine, 0.0) == null:
						return null
			return casa
	return null


## Il punto, un dito fuori, in cui andando da `da` verso `verso` si esce dalle case, passando da una all'altra se si toccano.
func _esce_dalle_case(da: Vector3, verso: Vector3) -> Vector3:
	var dove := da
	for passo in 4:
		var casa: Variant = _casa_di(dove, 0.0)
		if casa == null:
			return dove
		var quanto := INF
		for asse in 3:
			if absf(verso[asse]) > 0.00001:
				quanto = minf(quanto, (((casa as AABB).end[asse] if verso[asse] > 0.0 else (casa as AABB).position[asse]) - dove[asse]) / verso[asse])
		dove += verso * quanto + verso.normalized() * 0.03
	return Vector3.INF


## Lo stesso, ma dai posti di ripiego il braccio si ferma prima di quello che coprirebbe il personaggio:
## passato uno stipite, la camera restava a quattro metri con lo stipite davanti a mezzo schermo.
func _posto_che_vede(testa: Transform3D, spalla: Vector2) -> Vector3:
	var posto := _posto_della_camera(testa, spalla)
	if spalla.distance_to(SPALLE[0]) > 0.05 and posto.z <= _fino_al_muro:
		var casco := testa.origin + Vector3(0.0, ALTEZZA_CASCO - ALTEZZA_OCCHI, 0.0)
		posto.z *= _corre(casco, testa * posto - casco, _braccio.shape)
	return posto


## Quanta strada fa una sfera prima di toccare un solido: da 0 a 1. Si ferma **un centimetro prima**: da lì ne parte
## un'altra, e una sfera che nasce a contatto il motore la fa passare. La domanda è sempre la stessa, che si riempie:
## se ne fanno una decina a ogni passo.
func _corre(da: Vector3, quanto: Vector3, sfera: Shape3D, scavalca := false) -> float:
	var corsa := _corsa_che_scavalca if scavalca else _corsa_libera
	corsa.shape = sfera
	corsa.transform = Transform3D(Basis.IDENTITY, da)
	corsa.motion = quanto
	var libera := get_world_3d().direct_space_state.cast_motion(corsa)[0]
	return libera if libera >= 1.0 else maxf(libera - 0.01 / maxf(quanto.length(), 0.01), 0.0)


func _casco() -> Vector3:
	return _testa.global_position + Vector3(0.0, ALTEZZA_CASCO - ALTEZZA_OCCHI, 0.0)


func _qualcosa_in_mezzo(da: Vector3, a: Vector3) -> bool:
	_in_mezzo.from = da
	_in_mezzo.to = a
	return not get_world_3d().direct_space_state.intersect_ray(_in_mezzo).is_empty()


## Quanto è buono un posto della spalla: il personaggio si vede (mezzo casco basta), da lontano, senza
## coprire il campo, e niente gli sta davanti. Zero se il casco copre il mirino o la camera gli finisce
## addosso. Il peggiore fra i due momenti che si guardano; il secondo non si guarda se il primo già non
## basta.
func _voto_della_spalla(spalla: Vector2, teste: Array[Transform3D], basta := -INF) -> float:
	var primo := _voto_da(spalla, teste[0])
	return primo if primo <= basta else minf(primo, _voto_da(spalla, teste[1]))


func _voto_da(spalla: Vector2, testa: Transform3D) -> float:
	var posto := _posto_che_vede(testa, spalla)
	var casco := testa.origin + Vector3(0.0, ALTEZZA_CASCO - ALTEZZA_OCCHI, 0.0)
	var qui := testa.affine_inverse() * casco
	var lontano := posto.z - qui.z
	if lontano < 0.1 or posto.distance_to(qui) < CASCO_ADDOSSO + 0.05:
		return 0.0
	# Tutto sul piano dell'inquadratura a un metro: mezzo schermo in su è la tangente di mezzo campo. **Quello di chi mira**, che è più stretto (1/01/2027): col campo largo un posto a mezzo metro
	# dal muro pareva buono, si cominciava a sparare e il casco usciva dal basso. E scegliere il posto quando si preme il fuoco sposterebbe il mirino da sotto il pollice.
	var mezzo := tan(deg_to_rad(CAMPO_TERZA * 0.5)) / INGRANDISCE
	var vista := get_viewport().get_visible_rect().size
	var largo := mezzo * vista.x / vista.y
	var dove := Vector2(qui.x - posto.x, qui.y - posto.y) / lontano
	var grande := RAGGIO_CASCO / lontano
	if dove.length() < grande + 0.06:
		return 0.0
	var alto_in_vista := clampf(minf(dove.y + grande, mezzo) + mezzo, 0.0, 2.0 * grande)
	var largo_in_vista := clampf(largo + grande - absf(dove.x), 0.0, 2.0 * grande)
	var copre := alto_in_vista * largo_in_vista / (4.0 * mezzo * largo)
	var voto := minf(alto_in_vista / grande, 1.0) * minf(largo_in_vista / grande, 1.0) \
			+ 0.3 * minf(lontano / BRACCIO_LARGO, 1.0) - 0.1 * spalla.distance_to(SPALLE[0]) \
			- 6.0 * maxf(copre - 0.08, 0.0)
	# Il casco, e i due fianchi: un pilastro che ne taglia metà vale meno di un posto più vicino.
	for lato: float in [0.0, -RAGGIO_CASCO, RAGGIO_CASCO]:
		if _qualcosa_in_mezzo(testa * posto, casco + testa.basis.x * lato):
			voto -= 1.0 if lato == 0.0 else 0.4
	return voto


## **La spalla non attraversa i muri.** Dal telefono, il 04/10/2026: *«se sono
## attaccato ai bordi dell'arena e giro la visuale vedo il nero fuori dell'arena»*.
## La camera in terza persona è appesa a una spalla 85 cm a destra della testa, e il
## corpo è largo 42: col muro a destra, la spalla finiva dentro il muro. Il braccio
## cerca gli ostacoli **partendo dalla spalla**, e il motore ignora l'ostacolo in cui
## si parte — così la camera usciva dall'arena, fino a 2,8 m (`tools/scatti_bordo.gd`).
## Adesso la spalla si cerca dalla testa, che sta sempre dentro il corpo, facendo
## scorrere una sfera: dove la sfera si ferma, si ferma la spalla. **Un dito più grande
## di quella del braccio** (`MARGINE_SPALLA`, 06/10/2026): della stessa misura, la spalla
## restava a contatto dell'ostacolo, la sfera del braccio ci nasceva dentro e il motore la
## ignorava — addossati a una sponda la camera finiva dietro la sponda (collaudo `vivo`).
##
## Prima in su, poi di lato (tappa 18): in diagonale, contro un muro di fianco la spalla perdeva anche
## l'altezza, e il casco finiva sul mirino.
##
## **E si parte dal collo, non dagli occhi** (tappa 18, passo 8): chi cammina sotto una rampa finché lo ferma ha gli
## occhi a venti centimetri dal soffitto, la sfera ci nasceva dentro, il motore ignorava la rampa e la camera
## passava di sopra: schermo pieno di rampa, e nessun personaggio (`tools/prova_camera.gd`).
func _spalla_libera(testa: Transform3D, spalla: Vector2) -> Vector3:
	var su := Vector3.UP * COLLO
	var da := testa.origin - su
	su = su * _corre(da, su, _sfera_spalla) - su
	da = testa.origin + su
	var alza := testa.basis.y * spalla.y
	alza *= _corre(da, alza, _sfera_spalla)
	su += alza
	var lato := testa.basis.x * spalla.x
	lato *= _corre(da + alza, lato, _sfera_spalla)
	return Vector3(lato.dot(testa.basis.x), su.dot(testa.basis.y), 0.0)


## Il tiro, in un posto solo: da dove parte e dove va. Lo usano sia il colpo vero
## sia la linea di mira, e devono usare **questo**, non ognuno il suo — se i due
## conti divergessero, la linea prometterebbe una traiettoria e il dardo ne
## farebbe un'altra.
func _soluzione_di_tiro() -> Array:
	var spazio := get_world_3d().direct_space_state
	var mirato := Balistica.punto_mirato(spazio, _camera, Balistica.PORTATA_MIRA, _non_prende())
	var partenza := _bocca(spazio)
	# **La mira converge alla distanza del segno**, non sul muro dietro: la canna sta di
	# fianco alla camera, e mirando a un muro lontano il dardo passava fino a mezzo metro
	# di lato al punto che il mirino copriva. Proprio sopra il segno, va sul segno.
	if _segno != Vector3.INF:
		var occhio := _camera.global_position
		var avanti := -_camera.global_transform.basis.z
		var scarto := avanti.angle_to(_segno - occhio)
		if scarto < PRESA * _aiuto:
			mirato = _segno
		elif scarto < CONO_DEL_FRENO:
			var quanto := (_segno - occhio).dot(avanti)
			if quanto < occhio.distance_to(mirato):
				mirato = occhio + avanti * quanto
	var verso := Balistica.direzione_del_colpo(partenza, mirato, -_camera.global_transform.basis.z)
	return [partenza, verso]


## **Il segno d'anticipo**: l'avversario in vista più vicino al mirino, e il punto in cui il
## dardo lo incontrerebbe se tirassi adesso. Si vedono tutti e due, o niente segno: dietro
## uno spigolo il dardo prenderebbe lo spigolo.
func _cerca_il_segno() -> void:
	var di_prima := _segno_di
	_segno = Vector3.INF
	_segno_di = null
	if _aiuto > 0.0 and _camera.current:
		var occhio := _camera.global_position
		var avanti := -_camera.global_transform.basis.z
		var bocca := _canna.global_position
		var trovati := []
		for chi: Node3D in get_tree().get_nodes_in_group(&"avversari"):
			if not chi.call("si_anticipa"):
				continue
			var petto := chi.global_position + Vector3(0, ALTEZZA_DEL_PETTO, 0)
			var lontano := petto.distance_to(global_position + Vector3(0, ALTEZZA_DEL_PETTO, 0))
			if lontano < SEGNO_DA or lontano > SEGNO_FINO_A:
				continue
			var dove := Balistica.punto_d_incontro(bocca, petto, (chi as CharacterBody3D).velocity,
					Proiettile.velocita * Proiettile.VANTAGGIO_DI_CHI_GIOCA)
			var scarto := minf(avanti.angle_to(dove - occhio), avanti.angle_to(petto - occhio))
			if scarto < CONO_DEL_SEGNO:
				trovati.append([scarto - (FEDELTA if chi == di_prima else 0.0), chi, petto, dove])
		trovati.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for uno: Array in trovati:
			if _libero(occhio, uno[2]) and _libero(occhio, uno[3]):
				_segno_di = uno[1]
				_segno = uno[3]
				var domanda := PhysicsRayQueryParameters3D.create(
						_bocca(get_world_3d().direct_space_state), _segno, Strati.SOLIDO, [get_rid()])
				_segno_libero = get_world_3d().direct_space_state.intersect_ray(domanda).is_empty()
				break
	if comandi != null and comandi.has_method("segno_d_anticipo"):
		comandi.call("segno_d_anticipo", _segno, _segno_di, sul_segno())


func _libero(da: Vector3, a: Vector3) -> bool:
	var verso := (a - da).normalized()
	var domanda := PhysicsRayQueryParameters3D.create(da + verso * Arena.sfumato_fino(), a,
			Strati.SOLIDO, [get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(domanda).is_empty()


## Il mirino è sul segno e la canna ha la strada libera: adesso il colpo andrebbe dove
## passa lui.
func sul_segno() -> bool:
	return _segno != Vector3.INF and _segno_libero and _manca_al_segno().length() < PRESA * _aiuto


func segno() -> Vector3:
	return _segno


## Quanto manca al segno, in radianti, nei versi di `gira`: x a sinistra, y in su.
func _manca_al_segno() -> Vector2:
	var avanti := -_camera.global_transform.basis.z
	var la := (_segno - _camera.global_position).normalized()
	return Vector2(wrapf(atan2(-la.x, -la.z) - atan2(-avanti.x, -avanti.z), -PI, PI),
			asin(clampf(la.y, -1.0, 1.0)) - asin(clampf(avanti.y, -1.0, 1.0)))


## **Il mirino frena sul segno e ci si lascia tirare**, solo mentre il pollice trascina: a
## pollice fermo la visuale non si muove mai da sola. Chi se ne va dal segno va libero.
func _accompagna(giro: Vector2) -> Vector2:
	if _segno == Vector3.INF or giro == Vector2.ZERO:
		return giro
	var manca := _manca_al_segno()
	var quanto := manca.length()
	if quanto > CONO_DEL_FRENO or (quanto > PRESA * _aiuto and giro.dot(manca) < 0.0):
		return giro
	var vicino := 1.0 - quanto / CONO_DEL_FRENO
	return giro * lerpf(1.0, FRENO, vicino * _aiuto) + manca.limit_length(giro.length() * TIRATA * _aiuto)


## Dove sta davvero la bocca dell'arma. La canna sporge in avanti, e appoggiandosi
## a una parete si ritrova dall'altra parte del muro: sparare da lì vorrebbe dire
## attraversarlo. Se fra la testa e la canna c'è qualcosa, il colpo parte da lì.
func _bocca(spazio: PhysicsDirectSpaceState3D) -> Vector3:
	var testa := _testa.global_position
	var bocca := _canna.global_position
	var domanda := PhysicsRayQueryParameters3D.create(testa, bocca, Strati.SOLIDO, [get_rid()])
	var esito := spazio.intersect_ray(domanda)
	if esito.is_empty():
		return bocca
	return (esito["position"] as Vector3) + (esito["normal"] as Vector3) * 0.08


## La linea di mira si ricalcola ogni fotogramma con la stessa funzione che
## userà il dardo: se le due divergessero, il gioco mentirebbe.
func _aggiorna_linea() -> void:
	_linea.mostra(in_mira() if _a_raffica else 1.0)
	var tiro := _soluzione_di_tiro()
	var tratti := Balistica.traiettoria(get_world_3d().direct_space_state, tiro[0], tiro[1],
			Balistica.PORTATA_MIRA, Balistica.MURI_MASSIMI, _non_prende())
	if comandi != null and comandi.has_method("carica_del_fuoco"):
		# A raffica resta sottile: i dardi le corrono dentro, e piena coprirebbe chi si mira.
		_linea.accendi(float(comandi.call("carica_del_fuoco")) * (LINEA_A_RAFFICA if _a_raffica else 1.0))
	_linea.aggiorna(tratti, _bocca_che_si_vede() if _si_vede_una_bocca() else Vector3.INF, _camera.global_position if dagli_occhi() else Vector3.INF)


func _metti_il_corpo() -> void:
	_corpo = Corpo.crea("TU")
	_corpo_visibile.add_child(_corpo)
	_corpo.prepara_a_diradarsi(true)


## Le braccia di chi si gioca, per la visuale dagli occhi: ci sono sempre, spente, così si scaldano con tutto il resto.
func _metti_le_braccia() -> void:
	_braccia = Braccia.di(_corpo.chi, _corpo)
	_braccia.visible = false
	_camera.add_child(_braccia)


## **Scelto un altro personaggio, nell'arena già pronta cambiano il corpo e le braccia** (2/01/2027, n. 19): tutto il resto è lo stesso, e rifare l'arena
## fermava la Home per mezzo secondo.
func cambia_personaggio() -> void:
	_braccia.free()
	_corpo.free()
	_metti_il_corpo()
	_metti_le_braccia()


func _costruisci() -> void:
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = RAGGIO_CORPO
	capsula.height = ALTEZZA_CORPO
	forma.shape = capsula
	forma.position = Vector3(0, ALTEZZA_CORPO * 0.5, 0)
	add_child(forma)

	_aspetto = Node3D.new()
	add_child(_aspetto)
	# L'ombra di contatto (tappa 10): sul corpo, non sulla parte visibile, così resta sul
	# pavimento anche mentre la vista sale un gradino.
	Aspetto.ombra(self)

	_corpo_visibile = Node3D.new()
	_aspetto.add_child(_corpo_visibile)

	# **Il corpo vero** (tappa 8): fino al 03/10/2026 qui c'erano una capsula blu e
	# una sfera gialla per casco. Per il motore resta la capsula di sopra.
	_metti_il_corpo()
	# L'anello bianco a terra di chi gioca (tappa 14).
	_anello_a_terra = Corpo.anello_a_terra(Color(0.97, 0.97, 1.0))
	_corpo_visibile.add_child(_anello_a_terra)

	_testa = Node3D.new()
	_testa.position = Vector3(0, ALTEZZA_OCCHI, 0)
	add_child(_testa)

	# La canna sta **sotto la testa**, non sotto il corpo: deve seguire
	# l'inclinazione della mira.
	_canna = Node3D.new()
	_testa.add_child(_canna)

	_braccio = SpringArm3D.new()
	_braccio.spring_length = BRACCIO_TERZA
	# Sopra la spalla e un po' più in alto della testa: con la camera all'altezza
	# degli occhi, in terza persona il proprio corpo si mangia il centro dello
	# schermo, che è esattamente dove si mira.
	_braccio.position = Vector3(SPALLA_TERZA, SOPRA_TERZA, 0)
	_braccio.collision_mask = Strati.SOLIDO | Strati.VISUALE
	# **Una sfera, non la camera.** Senza forma, il braccio fa scorrere la piramide
	# della camera e la lascia **toccare** il muro: il margine vale solo per il raggio
	# di un braccio senza camera (sorgente di 4.7.2, `spring_arm_3d.cpp`). In diagonale
	# un angolo del piano vicino entrava nel muro di tre centimetri, e da lì si vede
	# fuori. Con la sfera la camera resta sempre lontana da tutto quanto il suo raggio.
	var sfera := SphereShape3D.new()
	sfera.radius = RAGGIO_CAMERA
	_sfera_spalla.radius = RAGGIO_CAMERA + MARGINE_SPALLA
	_non_la_ferma.assign([get_rid()] + Arena.sottili)
	for sottile in Arena.sottili:
		_braccio.add_excluded_object(sottile)
	_corsa_libera.collision_mask = Strati.SOLIDO | Strati.VISUALE
	_corsa_libera.exclude = _non_la_ferma
	_in_mezzo.collision_mask = Strati.SOLIDO | Strati.VISUALE
	_in_mezzo.exclude = _non_la_ferma + Arena.camera_passa
	_corsa_che_scavalca.collision_mask = Strati.SOLIDO | Strati.VISUALE
	_corsa_che_scavalca.exclude = _in_mezzo.exclude
	_dietro.collision_mask = Strati.SOLIDO
	_dietro.exclude = _non_la_ferma
	_braccio.shape = sfera
	_testa.add_child(_braccio)

	_camera = Camera3D.new()
	_camera.fov = CAMPO_TERZA
	_camera.near = PIANO_VICINO
	# 270 dal 06/10/2026: con l'arena a 80 metri il secondo anello del canyon arriva
	# a 250 dall'angolo opposto, e oltre 220 spariva a pezzi.
	_camera.far = 270.0
	_camera.current = true
	_braccio.add_child(_camera)
	_metti_le_braccia()
	Scintille.dagli_occhi = false

	# Prima in scena, poi il colore: i materiali della linea nascono nel suo
	# `_ready`, e prima di allora non c'è niente da colorare.
	_linea = LineaMira.new()
	add_child(_linea)
	_linea.imposta_colore(Proiettile.colore_riservato)
