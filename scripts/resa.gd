class_name Resa
extends Node

## La resa 3D sul telefono (tappa 7, blocco 0; adattiva dalla tappa 9).
##
## L'iPhone dà al gioco 874 × 402 punti a **tre pixel per punto**: il disegno 3D
## esce a 2622 × 1206, tre milioni di pixel, con l'antialias a due campioni e il
## bagliore che è una passata a schermo intero. La prima partita misurata dal
## telefono (12/09/2026) è andata a 30 fotogrammi al secondo, mai uno sopra.
## Il primo rimedio del piano è questo: la scena si disegna più piccola e lo
## schermo la stira, l'interfaccia resta nitida perché non passa di qui.
## Solo sul telefono: sul PC la misura resta quella di sempre.
##
## **Si parte da uno** (26/12/2026): con la luce cotta l'iPhone tiene 58-60 fotogrammi a nitidezza piena,
## tre minuti filati sull'ALTA (sonda, `?scala=1`). Se una mappa pesa di piu' si scende da soli, come sotto.
## **Una mappa può partire da una nitidezza sua** (`Mappe`, «nitidezza», 27/12/2026): il castello costa alla scheda 1,4 volte il paese, che
## sull'iPhone ne tiene 52. E al secondo gradino perso calano anche i suoi dettagli (`AltoLivello.alleggerisci`).
## Prima si partiva da 0,65 (04/10/2026): a tre quarti, con i materiali veri della
## tappa 8, il telefono faceva 21-27 fotogrammi nei tratti pesanti, a 0,65 28-33.
##
## **E si scende guardando il lavoro** (tappa 9, terza parte, 04/10/2026). Ogni due
## secondi si guarda il fotogramma: se sta sotto i 50 al secondo e il gioco ne ha
## lavorato meno di metà, il resto è attesa della scheda video, e meno pixel servono
## sempre: si scende di un gradino, fino a metà. Se invece il gioco lavora quasi
## tutto il fotogramma, il limite è il calcolo e una scena sfocata non serve: non si
## tocca niente. Non si risale mai: la scena che pesa torna appena ci si gira, e una
## risoluzione che va su e giù si vede.
## Le due regole di prima confrontavano i fotogrammi di due momenti diversi — prima
## e dopo la discesa — e nella partita del 04/10 hanno riportato la scena a tre
## quarti perché nel frattempo il giocatore guardava un posto più pesante
## (`LEARNED.md` § 53). Lavoro e fotogramma invece sono misurati nello stesso momento.

const SCALA_TELEFONO := 1.0
const SCALA_MINIMA := 0.5
## La qualità «leggera» delle impostazioni: la misura da cui si partiva fino al 26/12/2026.
const SCALA_LEGGERA := 0.65
const GRADINO := 0.1
## Sotto questi fotogrammi al secondo si guarda dov'è il limite.
const SOGLIA := 50.0
## Se il gioco lavora meno di questa parte del fotogramma, il resto è attesa della
## scheda video. Sul telefono il 04/10 era fra un decimo e un quarto (3-11 ms su
## 37-47); nel browser del PC, dove il limite è il calcolo, fra due terzi e nove
## decimi.
const QUOTA_LAVORO := 0.5
## Un fotogramma più lungo di così non è la scena che pesa: è la pagina ferma o un
## blocco. La finestra che lo contiene non si giudica.
const PAUSA_MS := 250.0
## **Un fermo isolato non è la scena che pesa** (26/12/2026): la prima volta di una scritta o di un suono ferma un
## fotogramma, e meno pixel non lo accorciano. È un fermo quello che dura più di due volte e mezzo il fotogramma di
## mezzo del giro, ed è isolato se nel giro ce n'è al massimo uno ogni venti: quelli si tolgono dal conto, il resto si
## giudica come sempre. Se sono di più è la scena che va a strappi, e si contano tutti.
const VOLTE_UN_FERMO := 2.5
const FERMI_UNO_OGNI := 20
const GIRO := 2.0
## I primi secondi della partita non contano: entrano i corpi, parte il fischio.
const ATTESA := 3.0

var _attesa := ATTESA
var _ferma := false
## Quanti gradini si sono persi in questa partita, e quando si tocca il resto.
var _scesi := 0
const GRADINI_PRIMA_DEI_DETTAGLI := 2
## **Il gradino aspetta che lo schermo sia coperto** (stesso giorno): anche coi programmi pronti le cornici della scena si rifanno, e un cambio di nitidezza
## mentre si corre si vede. Nel castello grande si scende sotto a «FUORI!», in pausa o a partita finita; dopo tanti secondi, comunque.
const ASPETTA_COPERTO := 45.0
var _da_scendere := 0.0
var _giro_preferenze := -1
var _qualita := ""
var _ultimo := 0
var _tempo_ms := 0.0
var _tempi := PackedFloat32Array()
## Il lavoro, come nella sonda: dal primo script del fotogramma all'ultima chiamata
## di disegno.
var _inizio_giro := 0
var _giro_aperto := false
var _lavoro_ms := 0.0
var _lavori := 0


## **La scala chiesta dall'indirizzo** (`?scala=0.8`, tappa 14, blocco B): la prova della
## risoluzione sul telefono senza ricompilare. Zero vuol dire «nessuna richiesta», e
## allora vale `SCALA_TELEFONO` come sempre. La discesa automatica resta accesa: se il
## telefono non regge la scala chiesta, la sonda lo dice col suo campo `scala`.
static var scala_chiesta := 0.0


static func regola(viewport: Viewport) -> void:
	if not Giocatore.a_pollice():
		return
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	viewport.scaling_3d_scale = scala_di_partenza()


## La scala da cui parte la scena: quella chiesta dall'indirizzo, fra la minima e uno, quella scelta
## nelle impostazioni («leggera»), o quella del telefono. Mai più di quella della mappa: vale anche per chi ha scelto «alta».
static func scala_di_partenza() -> float:
	if scala_chiesta > 0.0:
		return clampf(scala_chiesta, SCALA_MINIMA, 1.0)
	return minf(SCALA_LEGGERA if String(Preferenze.leggi("qualita")) == "leggera" else SCALA_TELEFONO,
			float(Mappe.dati(Arena.mappa).get("nitidezza", SCALA_TELEFONO)))


## **Le nitidezze da scaldare prima di giocare** (tappa 24, dal telefono di Ludovico, 29/12/2026: un fermo da 1.013 millesimi al primo gradino). A nitidezza
## piena e senza bagliore la scena va dritta nello schermo e i colori li finisce ogni shader; sotto l'uno c'è un passaggio in mezzo e li finisce lui: per la
## scheda sono altri programmi, tutti, e si compilavano nel fotogramma in cui si scendeva. Capita solo nel castello grande: le altre mappe hanno sempre il bagliore.
static func da_scaldare(telefono := Giocatore.a_pollice()) -> Array[float]:
	var fuori: Array[float] = [1.0]
	if AltoLivello.nuovo != AltoLivello.GRANDE or not telefono:
		return fuori
	fuori[0] = scala_di_partenza()
	if fuori[0] > 0.99 and scende():
		fuori.append(1.0 - GRADINO)
	return fuori


## La scala in uso, per la riga della sonda.
static func scala(viewport: Viewport) -> float:
	return viewport.scaling_3d_scale


func _ready() -> void:
	# Gira per primo, come la sonda: il lavoro si conta dal primo script.
	process_priority = -1000000
	process_physics_priority = -1000000
	Disegno.ascolta(get_viewport())
	RenderingServer.frame_post_draw.connect(_fine_del_giro)


func _exit_tree() -> void:
	if RenderingServer.frame_post_draw.is_connected(_fine_del_giro):
		RenderingServer.frame_post_draw.disconnect(_fine_del_giro)


func _apri_il_giro() -> void:
	if not _giro_aperto:
		_giro_aperto = true
		_inizio_giro = Time.get_ticks_usec()


func _fine_del_giro() -> void:
	if _giro_aperto:
		_lavoro_ms += Disegno.lavoro(_inizio_giro, get_viewport())
		_lavori += 1
	_giro_aperto = false


func _physics_process(_delta: float) -> void:
	_apri_il_giro()


## **Quello che nella vetrina non c'era** — i corpi vestiti di qui, i contorni, la camera del sole — si scalda sotto al conto alla rovescia: cinque fotogrammi
## alla nitidezza del primo gradino, in una vista grande come un francobollo che guarda la stessa scena, una volta per pagina. Senza, in partita se ne
## compilavano ancora dodici. Cambiando invece la vista vera, le cornici grandi per un momento erano due: venti megabyte.
const FOTOGRAMMI_DI_PROVA := 5
static var _scaldata := false
var _francobollo: SubViewport = null
var _di_prova := 0


func _scalda_il_gradino() -> void:
	var vera := get_viewport().get_camera_3d()
	if _francobollo == null:
		var arena := get_parent() as Arena
		if arena == null or vera == null or da_scaldare().size() < 2 or not (arena.get("_in_arrivo") as Array).is_empty() \
				or arena.conto_alla_rovescia() <= 0.0 or arena.conto_alla_rovescia() > 2.4:
			return
		_francobollo = SubViewport.new()
		_francobollo.size = Vector2i(128, 60)
		_francobollo.msaa_3d = get_viewport().msaa_3d
		_francobollo.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		_francobollo.scaling_3d_scale = 1.0 - GRADINO
		_francobollo.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var camera := Camera3D.new()
		_francobollo.add_child(camera)
		add_child(_francobollo)
		_di_prova = FOTOGRAMMI_DI_PROVA
	var occhio := _francobollo.get_child(0) as Camera3D
	occhio.cull_mask = vera.cull_mask
	occhio.fov = vera.fov
	occhio.near = vera.near
	occhio.far = vera.far
	occhio.global_transform = vera.global_transform
	occhio.make_current()
	_di_prova -= 1
	if _di_prova < 0:
		_francobollo.queue_free()
		_francobollo = null
		_scaldata = true


func _process(delta: float) -> void:
	_apri_il_giro()
	if not _scaldata:
		_scalda_il_gradino()
	_segui_la_scelta()
	if _ferma or not Giocatore.a_pollice() or not scende():
		return
	# Nell'esportazione di prova la scala chiesta resta quella: è una misura.
	if scala_chiesta > 0.0 and OS.has_feature("banco"):
		return
	var adesso := Time.get_ticks_usec()
	var ms := float(adesso - _ultimo) / 1000.0
	_ultimo = adesso
	if _attesa > 0.0:
		_attesa -= delta
		_azzera()
		return
	if _da_scendere > 0.0:
		_aspetta_di_scendere(delta)
		return
	_segna(ms)


func _aspetta_di_scendere(delta: float) -> void:
	_da_scendere -= delta
	if _da_scendere <= 0.0 or _coperto():
		_da_scendere = 0.0
		_scendi()
		_attesa = ATTESA
	_azzera()


## Lo schermo è coperto da una schermata: «FUORI!» o la classifica della fine. In pausa qui non si passa.
func _coperto() -> bool:
	var arena := get_parent() as Arena
	return arena != null and (float(arena.get("_fuori")) > 0.0 or bool(arena.get("_finita")))


## Scende da sola solo in «automatica»: chi ha scelto la qualità se la tiene. **Nel castello scende anche con «Alta»**: la partita del
## 27/12/2026 è rimasta a 0,80 e a 26-34 fotogrammi per un minuto e mezzo, perché la qualità era scelta a mano.
static func scende() -> bool:
	var scelta := String(Preferenze.leggi("qualita"))
	return scelta == "automatica" or (scelta == "alta" and AltoLivello.acceso() >= 0)


## Un fotogramma in più nel giro; a giro finito si decide. Il collaudo le dà i tempi, senza telefono.
func _segna(ms: float) -> void:
	_tempo_ms += ms
	_tempi.append(ms)
	if _tempo_ms < GIRO * 1000.0:
		return
	_tempi.sort()
	_decidi(_al_secondo(_tempi), _lavoro_ms / float(maxi(_lavori, 1)), _tempi[-1])
	_azzera()


## I fotogrammi al secondo di un giro, senza i fermi isolati. `tempi` dal più corto al più lungo.
static func _al_secondo(tempi: PackedFloat32Array) -> float:
	var restano := tempi.bsearch(tempi[tempi.size() / 2] * VOLTE_UN_FERMO, false)
	if (tempi.size() - restano) * FERMI_UNO_OGNI > tempi.size():
		restano = tempi.size()
	var somma := 0.0
	for i in restano:
		somma += tempi[i]
	return restano * 1000.0 / somma


## La qualità cambiata dalla pausa vale appena si torna in campo: la scena riparte dalla misura della scelta nuova.
func _segui_la_scelta() -> void:
	if _giro_preferenze == Preferenze.giro:
		return
	_giro_preferenze = Preferenze.giro
	var adesso := String(Preferenze.leggi("qualita"))
	if _qualita != "" and adesso != _qualita:
		regola(get_viewport())
		_ferma = false
		_attesa = ATTESA
	_qualita = adesso


## Una decisione per giro. Il collaudo la chiama direttamente, senza telefono.
func _decidi(al_secondo: float, lavoro_ms: float, peggiore_ms := 0.0) -> void:
	if peggiore_ms > PAUSA_MS or al_secondo >= SOGLIA:
		return
	if lavoro_ms >= 1000.0 / al_secondo * QUOTA_LAVORO:
		return
	if AltoLivello.nuovo == AltoLivello.GRANDE and get_parent() is Arena and not _coperto():
		_da_scendere = ASPETTA_COPERTO
		return
	_scendi()


func _scendi() -> void:
	var viewport := get_viewport()
	viewport.scaling_3d_scale = maxf(viewport.scaling_3d_scale - GRADINO, SCALA_MINIMA)
	_ferma = viewport.scaling_3d_scale <= SCALA_MINIMA + 0.001
	_scesi += 1
	# Chi ha scelto «Alta» perde un filo di nitidezza, non i dettagli.
	if _scesi == GRADINI_PRIMA_DEI_DETTAGLI and String(Preferenze.leggi("qualita")) != "alta":
		AltoLivello.alleggerisci()


## Se è arrivata in fondo: serve al collaudo.
func ferma() -> bool:
	return _ferma


func _azzera() -> void:
	_tempo_ms = 0.0
	_tempi.clear()
	_lavoro_ms = 0.0
	_lavori = 0
