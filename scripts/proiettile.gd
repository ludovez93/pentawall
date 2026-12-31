class_name Proiettile
extends Node3D

## Il dardo. Si muove **a mano** a ogni fotogramma, con un raggio che copre tutto
## lo spostamento: a 19 m/s un corpo fisico attraverserebbe i muri sottili.
## Il moto è la stessa `Balistica.traiettoria` della linea di mira, chiamata con
## la portata di un fotogramma invece che con quella della mira.
##
## La resa segue DECISIONI.md § B, punto per punto: nucleo bianco, guscio nel
## colore riservato, filo scuro, senza luci di scena addosso, dimensione minima
## a schermo, scia corta, lampo secco a ogni rimbalzo.

signal colpito(corpo: Object, punto: Vector3, normale: Vector3, muri: int)
signal rimbalzato(punto: Vector3, normale: Vector3, muri: int)
signal spento(punto: Vector3, muri: int)

## 1000 u/s del Sidewinder del 1999 = 19 m/s (RICERCA-ORIGINALE.md § 5).
## Dal blocco B della tappa 7 c'è una seconda velocità, 24 m/s: «lento» era uno dei
## tre verdetti dell'11/09, e il dardo era uno dei tre candidati. La domanda «19 o
## 24?» è rimasta aperta un mese; **dal 03/10/2026 si parte a 24** (tappa 8, scelta
## di lavorazione dentro la delega «hai libera scelta»). Il pulsante resta nei banchi
## di prova. Sopra i 24 il rimbalzo a cinque muri non si vede più.
const VELOCITA_BASE := 19.0
const VELOCITA_VELOCE := 24.0
static var velocita := VELOCITA_VELOCE
## **Il dardo di chi gioca corre di più** (tappa 15, A3): 34 m/s contro i 24 degli avversari,
## che così si vedono arrivare. Misurato con `prova_mira`: a 24, anche con l'anticipo
## perfetto, un avversario «facile» fra 12 e 20 metri ne schivava quattro su cinque.
const VANTAGGIO_DI_CHI_GIOCA := 34.0 / 24.0
const VITA_MASSIMA := 6.0      ## secondi, rete di sicurezza se non colpisce mai niente
const RAGGIO := 0.1            ## metri: un dardo grosso, si deve vedere
const SCIA_MASSIMA := 2.4      ## metri di scia dietro al dardo: corta e chiara (tappa 14; era 3,4)
const LARGO := 1.3             ## metri: quanto è grande al massimo quello che brilla di lui, uno scoppio
const FRAZIONE_MINIMA := 0.009 ## quota minima di altezza schermo occupata (~0,9%)
const INGRANDIMENTO_MASSIMO := 5.0

## Il gruppo dei dardi in volo: chi deve schivare li cerca qui.
const GRUPPO := &"dardi"
## Entro quanti metri il dardo che si vede uscire dal blaster rientra sulla sua strada.
const RIENTRA_IN := 4.0

## Il colore riservato al proiettile. Nessuna superficie d'arena può usarlo a
## piena saturazione: è la regola che discende da DECISIONI.md § B.
## Si conferma qui sul poligono, sulla scena vera — per questo è cambiabile a caldo.
static var colore_riservato := Color(1.0, 0.62, 0.24)

## Chi l'ha sparato. Serve a chi guarda i dardi in volo per sapere se sono suoi:
## un avversario non deve schivare i propri colpi.
var tiratore: Object = null

var _vantaggio := 1.0
var _verso := Vector3.FORWARD
var _muri := 0
var _vita := 0.0
var _spegnimento := false
var _esclusi: Array[RID] = []
var _coda := Vector3.ZERO       ## da dove parte la scia
var _lampo_acceso := 0.0
## Quanto la bocca del blaster che si vede sta lontana da dove il dardo parte davvero, e
## quanta strada ha già fatto.
var _dalla_bocca := Vector3.ZERO
var _strada := 0.0

var _corpo: Node3D
var _nucleo: MeshInstance3D
var _guscio: MeshInstance3D
var _filo: MeshInstance3D
var _scia: MeshInstance3D
var _lampo: MeshInstance3D


## **I dardi si riusano** (tappa 26, la raffica): in partita non ne nasce e non ne muore nessuno. Quelli fermi stanno sotto la scena, spenti e
## fuori dal gruppo; chi spara ne prende uno, e a fine corsa torna lì. L'arena ne prepara `PRONTI` mentre si costruisce; finiti quelli ne nasce
## uno nuovo, che resta. Ogni volo ha il suo `numero`: chi deve ricordarsi di un dardo si tiene quello, perché l'oggetto dopo è un altro dardo.
const PRONTI := 48
static var _fermi: Array[Proiettile] = []
static var _voli := {}           ## numero del volo → il dardo che lo sta facendo
static var _ultimo_volo := 0
var numero := 0                  ## zero: è fermo


## Quelli che serviranno, fatti prima. Rende quanti ne ha dovuti fare.
static func prepara(genitore: Node, quanti := PRONTI) -> int:
	var gia := _fermi.filter(func(d: Proiettile) -> bool: return d.get_parent() == genitore).size()
	for i in range(gia, quanti):
		var dardo := Proiettile.new()
		genitore.add_child(dardo)
		_fermi.append(dardo)
	return maxi(quanti - gia, 0)


## Il dardo che sta facendo quel volo, o niente se è finito.
static func del_volo(quale: int) -> Proiettile:
	return _voli.get(quale)


static func _uno_fermo(genitore: Node) -> Proiettile:
	for i in range(_fermi.size() - 1, -1, -1):
		var dardo := _fermi[i]
		if dardo.get_parent() == genitore and not dardo.is_queued_for_deletion():
			_fermi.remove_at(i)
			return dardo
	var nuovo := Proiettile.new()
	genitore.add_child(nuovo)
	return nuovo


## Si lancia così: Proiettile.lancia(scena, canna, verso, esclusi, chi spara). Se la scena vuole saperlo ha un `dardo_partito(dardo)`.
static func lancia(genitore: Node, origine: Vector3, verso: Vector3,
		esclusi: Array[RID] = [], chi_spara: Object = null, vantaggio := 1.0) -> Proiettile:
	var dardo := _uno_fermo(genitore)
	dardo._vantaggio = vantaggio
	dardo._verso = verso.normalized()
	dardo._esclusi = esclusi
	dardo.tiratore = chi_spara
	dardo._parti(origine)
	if genitore.has_method("dardo_partito"):
		genitore.call("dardo_partito", dardo)
	return dardo


func _ready() -> void:
	if _corpo != null:               # l'arena passa dalla vetrina allo schermo coi suoi dardi: sono già fatti
		return
	set_as_top_level(true)
	_costruisci()
	visible = false
	set_process(false)


func _parti(origine: Vector3) -> void:
	_ultimo_volo += 1
	numero = _ultimo_volo
	_voli[numero] = self
	_muri = 0
	_vita = 0.0
	_strada = 0.0
	_rimandato = 0.0
	di_raffica = false
	_lampo_acceso = 0.0
	_spegnimento = false
	_dalla_bocca = Vector3.ZERO
	global_position = origine
	_coda = origine
	_corpo.position = Vector3.ZERO
	_corpo.visible = true
	_scia.visible = false
	_lampo.visible = false
	visible = true
	set_process(true)
	# Chi deve schivare guarda qui: nessuno ha bisogno di annunciare un colpo,
	# basta che il dardo esista (MIGLIORIE.md § 1, «ogni colpo avvisa»).
	add_to_group(GRUPPO)


## A fine corsa: spento, fuori dal gruppo, e nessuno che l'ascolti più.
func _riposa() -> void:
	if numero == 0:
		return
	_voli.erase(numero)
	numero = 0
	remove_from_group(GRUPPO)
	visible = false
	set_process(false)
	tiratore = null
	_esclusi = []
	for quale: Signal in [colpito, rimbalzato, spento]:
		for filo: Dictionary in quale.get_connections():
			quale.disconnect(filo["callable"])
	_fermi.append(self)


func _notification(cosa: int) -> void:
	if cosa == NOTIFICATION_PREDELETE:
		_voli.erase(numero)
		_fermi.erase(self)


## **Il dardo si vede uscire dal blaster** (tappa 16, blocco A): parte sempre dalla canna del
## gioco, accanto alla testa, e lì urta e colpisce; ma da quando il blaster si vede in mano
## sembrava sbucare dall'orecchio. Cambia solo il disegno, nei primi `RIENTRA_IN` metri.
func si_vede_da(bocca: Vector3) -> void:
	_dalla_bocca = bocca - global_position
	_coda = bocca
	_metti_il_corpo()


func _metti_il_corpo() -> void:
	var resta := 0.0 if _muri > 0 else 1.0 - smoothstep(0.0, RIENTRA_IN, _strada)
	_corpo.global_position = global_position + _dalla_bocca * resta


## Quanto corre questo dardo: quelli di chi gioca più degli altri. Chi deve schivarlo
## chiede a lui, non alla velocità di tutti.
func corsa() -> float:
	return velocita * _vantaggio


## Dove sta andando adesso: dopo un rimbalzo non è più la direzione di partenza.
func verso() -> Vector3:
	return _verso


## Quanti muri gli restano. Chi ne prevede la strada deve chiederlo a lui: il
## conto dei cinque attraversa i fotogrammi, e da fuori non si indovina.
func muri_restanti() -> int:
	return maxi(Balistica.MURI_MASSIMI - _muri, 0)


## I corpi che questo dardo attraversa: chi l'ha sparato. Chi ne ricalcola la
## traiettoria deve escluderli anche lui, o prevede un urto che non avverrà.
func esclusi() -> Array[RID]:
	return _esclusi


## Se in questa inquadratura c'è qualcosa di suo che brilla: lui, o lo scoppio che ha lasciato sull'ultimo muro.
func brilla_in(piani: Array[Plane]) -> bool:
	return (not _spegnimento and _dentro(global_position, piani)) or (_lampo_acceso > 0.0 and _dentro(_lampo.global_position, piani))


## Gli aloni da accendergli attorno dove il bagliore è spento (`AloneDeiDardi`): il suo, e quello dello scoppio che si consuma.
func aloni() -> Array[Dictionary]:
	var tutti: Array[Dictionary] = []
	if not _spegnimento:
		tutti.append({"dove": _corpo.global_position, "largo": minf(AloneDeiDardi.LARGO_DARDO * _corpo.scale.x, _alone_al_massimo()), "luce": colore_riservato})
	if _lampo_acceso > 0.0:
		var resta := _lampo_acceso / DURATA_LAMPO
		tutti.append({"dove": _lampo.global_position, "largo": AloneDeiDardi.LARGO_SCOPPIO, "luce": colore_riservato.lerp(Color.WHITE, 0.35) * resta})
	return tutti


## **I dardi della raffica non abbagliano** (tappa 26): appena fuori dalla canna, a un passo dagli occhi, l'alone di uno copriva mezzo schermo, e cinque al
## secondo erano un lampeggiante davanti a chi si mira. Vicino a chi guarda si vede grande al massimo così.
const ALONE_DA_VICINO := 0.10    ## metri per ogni metro dalla camera
## E nemmeno lui: a un metro dagli occhi era una palla gialla grande un sesto dello schermo, proprio sopra a chi si mira.
const FRAZIONE_DA_VICINO := 0.045
var di_raffica := false

func _alone_al_massimo() -> float:
	var camera := get_viewport().get_camera_3d() if di_raffica else null
	return INF if camera == null else camera.global_position.distance_to(_corpo.global_position) * ALONE_DA_VICINO


static func _dentro(qui: Vector3, piani: Array[Plane]) -> bool:
	return piani.all(func(piano: Plane) -> bool: return piano.distance_to(qui) < LARGO)


## Un dardo che sta morendo non fa più male a nessuno.
func in_volo() -> bool:
	return not _spegnimento


func _process(delta: float) -> void:
	_vita += delta
	if _vita > VITA_MASSIMA and not _spegnimento:
		_spegni()

	if not _spegnimento:
		_avanza(delta)
	if _dalla_bocca != Vector3.ZERO:
		_metti_il_corpo()

	_aggiorna_scia()
	_aggiorna_dimensione()

	if _lampo_acceso > 0.0:
		_lampo_acceso -= delta
		var quota := clampf(_lampo_acceso / DURATA_LAMPO, 0.0, 1.0)
		_lampo.visible = true
		_lampo.scale = Vector3.ONE * (0.6 + (1.0 - quota) * 2.0)
		var materiale: StandardMaterial3D = _lampo.material_override
		materiale.albedo_color = Color(2.4, 2.4, 2.4, Disegno.velo(Color(1, 1, 1, quota)).a)
	else:
		_lampo.visible = false

	if _spegnimento and _lampo_acceso <= 0.0:
		_riposa()


## Un fotogramma di volo. La distanza da coprire è velocità × tempo, e la
## traiettoria la risolve la stessa funzione della mira: i muri già consumati si
## scalano da quelli disponibili, così il conto dei cinque attraversa i fotogrammi
## senza perdersi.
## Per quanti secondi vola ancora un dardo rimandato indietro da chi è protetto.
const RIMANDATO := 0.45
var _rimandato := 0.0


func _avanza(delta: float) -> void:
	if _rimandato > 0.0:
		_rimandato -= delta
		if _rimandato <= 0.0:
			_spegni()
			return
	var spazio := get_world_3d().direct_space_state
	var passo := corsa() * delta
	_strada += passo
	var tratti := Balistica.traiettoria(spazio, global_position, _verso, passo,
			Balistica.MURI_MASSIMI - _muri, _esclusi)
	if tratti.is_empty():
		global_position += _verso * passo
		return

	for tratto in tratti:
		global_position = tratto.a
		if tratto.bersaglio and _rimandato > 0.0:        # già tornato indietro: non prende più nessuno
			_accendi_lampo(tratto.a)
			_spegni()
			return
		if tratto.bersaglio:
			# Si chiede prima se è al riparo: incassare il colpo ce lo mette.
			var incassa: bool = tratto.corpo != null and tratto.corpo.has_method("incassa")
			var al_riparo: bool = incassa and tratto.corpo.has_method("immune") and tratto.corpo.call("immune")
			colpito.emit(tratto.corpo, tratto.a, tratto.normale, _muri)
			if al_riparo and tratto.corpo.has_method("rimanda_i_dardi") and tratto.corpo.call("rimanda_i_dardi"):
				# Chi gioca è appena tornato in campo: il dardo gli rimbalza addosso e se ne va, senza prendere più nessuno (29/12/2026).
				_rimandato = RIMANDATO
				_esclusi = _esclusi.duplicate()
				_esclusi.append((tratto.corpo as CollisionObject3D).get_rid())
				_verso = _verso.bounce(tratto.normale).normalized()
				_coda = tratto.a
				_accendi_lampo(tratto.a, Scintille.SCOPPIO_DI_SPONDA)
				Suoni.rimbalzo(tratto.a, 1)
				Scintille.rimbalzo(tratto.a, tratto.normale)
				return
			if incassa and not al_riparo:
				# Chi ha tirato può non esserci più quando il dardo arriva: senza di lui lo scoppio è quello del dardo.
				Scintille.preso(tratto.corpo, tratto.a, tiratore if is_instance_valid(tiratore) else null)
			else:
				_accendi_lampo(tratto.a)
				# Su chi è al riparo il dardo si spegne e basta; da un muro ne schizza un pezzo.
				if incassa:
					Scintille.spento(tratto.a, tratto.normale)
				else:
					Scintille.fermato(tratto.corpo, tratto.a, tratto.normale)
			_spegni()
			return
		if tratto.muro:
			if tratto.esaurito:
				# Sesto muro: il dardo muore qui. È il limite che dà il nome al gioco.
				_accendi_lampo(tratto.a)
				Scintille.fermato(tratto.corpo, tratto.a, tratto.normale)
				_spegni()
				return
			_muri += 1
			_verso = _verso.bounce(tratto.normale).normalized()
			_coda = tratto.a
			_accendi_lampo(tratto.a, Scintille.SCOPPIO_DI_SPONDA)
			# Il suono sta qui e non nella scena: così ogni posto in cui si spara
			# — poligono, angolo, arena — conta i muri allo stesso modo.
			Suoni.rimbalzo(tratto.a, _muri, di_raffica)
			Scintille.rimbalzo(tratto.a, tratto.normale)
			rimbalzato.emit(tratto.a, tratto.normale, _muri)
	# L'ultimo tratto può finire nel vuoto: la posizione è già quella giusta.


func _spegni() -> void:
	if _spegnimento:
		return
	_spegnimento = true
	_corpo.visible = false
	_scia.visible = false
	spento.emit(global_position, _muri)


## Il lampo al rimbalzo: più lungo e più largo di prima (era 0,09 s e 0,55 m),
## perché è uno dei segnali di velocità del blocco B — un urto che si vede.
const DURATA_LAMPO := 0.12


func _accendi_lampo(punto: Vector3, casella := Scintille.SCOPPIO_DEL_DARDO) -> void:
	_lampo_acceso = DURATA_LAMPO
	_lampo.global_position = punto
	(_lampo.material_override as StandardMaterial3D).uv1_offset = _casella(casella)


## La scia: un segmento corto dietro al dardo, che si accorcia da sola dopo un
## rimbalzo perché la coda resta attaccata al punto d'urto.
func _aggiorna_scia() -> void:
	if _spegnimento:
		return
	var testa := _corpo.global_position
	var indietro := testa - _coda
	var lunghezza := indietro.length()
	if lunghezza > SCIA_MASSIMA:
		_coda = testa - indietro.normalized() * SCIA_MASSIMA
		lunghezza = SCIA_MASSIMA
	if lunghezza < 0.05:
		_scia.visible = false
		return
	_scia.visible = true
	_scia.global_position = (testa + _coda) * 0.5
	_scia.look_at(testa, Vector3.UP, true)
	_scia.scale = Vector3(1.0, 1.0, lunghezza)


## Dimensione minima a schermo: da lontano il dardo non deve diventare un puntino
## su un telefono. Si ragiona in angolo apparente, non in pixel, così il conto non
## dipende dalla risoluzione dello schermo.
func _aggiorna_dimensione() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var distanza := maxf(camera.global_position.distance_to(global_position), 0.05)
	var apparente := 2.0 * atan(RAGGIO / distanza)
	var campo := deg_to_rad(camera.fov)
	var frazione := apparente / campo
	var fattore := 1.0
	if frazione < FRAZIONE_MINIMA:
		fattore = minf(FRAZIONE_MINIMA / maxf(frazione, 0.00001), INGRANDIMENTO_MASSIMO)
	elif di_raffica and frazione > FRAZIONE_DA_VICINO:
		fattore = FRAZIONE_DA_VICINO / frazione
	_corpo.scale = Vector3.ONE * fattore
	_scia.scale.x = minf(fattore, 1.0)
	_scia.scale.y = _scia.scale.x


## Le forme e i materiali del dardo, fatti **una volta sola** e prestati a tutti.
##
## Prima nascevano da zero a ogni colpo: nove fra mesh e materiali, e ognuno vuole
## la sua fetta di memoria sulla scheda video. Misurato il 26/08/2026, dopo che il
## difetto era arrivato dal telefono — *«se faccio fuoco tante volte mentre mi
## muovo c'è qualche scatto»*: **sedici fotogrammi lenti su milleduecento, e tutti
## e sedici erano quello subito dopo lo sparo**. Non era il volo, non erano i
## rimbalzi: era la nascita.
static var _forma_guscio: SphereMesh = null
static var _forma_nucleo: SphereMesh = null
static var _forma_scia: BoxMesh = null
static var _forma_lampo: QuadMesh = null
static var _pelle_filo: StandardMaterial3D = null
static var _pelle_guscio: StandardMaterial3D = null
static var _pelle_nucleo: StandardMaterial3D = null
static var _pelle_scia: StandardMaterial3D = null
## **Uno di casa, che non muore mai.** Godot butta uno shader insieme all'ultimo materiale che lo usa: ogni dardo ha il suo lampo, e quando
## in volo non ce n'era nessuno il colpo dopo lo ricompilava (cinque programmi ogni volta, 27/12/2026: fino ad allora lo teneva vivo per caso il punto della mira).
static var _lampo_di_casa: StandardMaterial3D = null


## Prepara il corredo condiviso, se non c'è già, e gli rimette il colore riservato
## del momento. Le tre assegnazioni di colore costano nulla e tolgono di mezzo il
## problema di tenere sincronizzato un materiale statico con un pulsante che lo
## cambia a caldo: chi nasce adesso nasce già del colore giusto.
static func _corredo() -> void:
	if _forma_guscio == null:
		_forma_guscio = _sfera(RAGGIO)
		_forma_nucleo = _sfera(RAGGIO * 0.34)
		_forma_scia = BoxMesh.new()
		_forma_scia.size = Vector3(0.05, 0.05, 1.0)
		_forma_lampo = QuadMesh.new()
		_forma_lampo.size = Vector2(0.7, 0.7)

		# Filo scuro: la stessa sfera vista da dentro, un filo più grande. Serve a
		# staccare il dardo dai fondi chiari, come il nucleo lo stacca dagli scuri.
		_pelle_filo = _materiale_piatto(Color(0.02, 0.02, 0.05))
		_pelle_filo.cull_mode = BaseMaterial3D.CULL_FRONT
		_pelle_filo.grow = true
		# Sottile: a dieci pixel di distanza un filo grosso si mangia il guscio
		# colorato e il dardo diventa una palla nera. Verificato guardandolo.
		_pelle_filo.grow_amount = 0.012

		_pelle_guscio = _materiale_piatto(colore_riservato * 1.9)
		# Nucleo bianco puro: è lui che sfonda il bianco e prende il bagliore.
		# Piccolo, perché serve a staccare il dardo dai fondi scuri, non a essere
		# tutto il dardo: se cresce, i colori riservati diventano indistinguibili.
		_pelle_nucleo = _materiale_piatto(Color(3.4, 3.4, 3.4))
		_pelle_scia = _materiale_piatto(colore_riservato * 1.25)
		_pelle_scia.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_pelle_guscio.albedo_color = colore_riservato * 1.9
	# La scia è chiara (tappa 14): il dardo arancione si perdeva sui pannelli arancioni,
	# e adesso lo stacca la scia, non il colore.
	var scia := Color(1.0, 0.97, 0.88, 0.78)
	_pelle_scia.albedo_color = Disegno.velo(scia)


## Scalda le pelli del dardo, e va chiamata quando la scena si apre.
##
## Il motore compila lo shader di un materiale la prima volta che lo **disegna**,
## non quando lo si costruisce: per questo, anche con le pelli condivise, il primo
## colpo di ogni partita costava un fotogramma da 27 millisecondi. Qui il dardo
## viene disegnato subito — grande quattro millesimi e appiccicato davanti alla
## camera, cioe' meno di un pixel — e quando parte il primo colpo vero il motore
## ha gia' tutto pronto.
static func scalda(genitore: Node, camera: Camera3D) -> void:
	if camera == null:
		return
	_corredo()
	if _lampo_di_casa == null:
		_lampo_di_casa = _pelle_lampo()
	var finto := Node3D.new()
	genitore.add_child(finto)
	finto.global_position = camera.global_position - camera.global_transform.basis.z * 0.4
	finto.scale = Vector3.ONE * 0.0016

	# **Le pelli vere, e devono brillare.** Un primo tentativo le scaldava con dei
	# gemelli dal colore spento, per essere sicuri che non arrivasse niente allo
	# schermo: il fotogramma lento al primo colpo e' tornato subito, misurato. Il
	# motivo e' che quello che costa non e' lo shader del dardo, e' **quello del
	# bagliore**, e il bagliore il motore lo prepara solo quando c'e' davvero
	# qualcosa che sfonda la soglia. Un dardo spento non lo sveglia.
	for pezzo in [
		{"mesh": _forma_guscio, "pelle": _pelle_filo},
		{"mesh": _forma_guscio, "pelle": _pelle_guscio},
		{"mesh": _forma_nucleo, "pelle": _pelle_nucleo},
		{"mesh": _forma_scia, "pelle": _pelle_scia},
		{"mesh": _forma_lampo, "pelle": _lampo_di_casa},
	]:
		var parte := MeshInstance3D.new()
		parte.mesh = pezzo["mesh"]
		parte.material_override = pezzo["pelle"]
		parte.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		finto.add_child(parte)

	# Si porta l'identificativo, non l'oggetto: fra un quarto di secondo il nodo
	# potrebbe non esserci piu' (LEARNED.md, nota di lavorazione).
	var chi := finto.get_instance_id()
	genitore.get_tree().create_timer(0.25).timeout.connect(func() -> void:
		var nodo := instance_from_id(chi)
		if nodo != null and is_instance_valid(nodo):
			(nodo as Node).queue_free())


## Il materiale del lampo: resta suo per ogni dardo, perche' si accende e si
## spegne per conto proprio e condividerlo li farebbe lampeggiare tutti insieme.
static func _pelle_lampo() -> StandardMaterial3D:
	var materiale := _materiale_piatto(Color(2.4, 2.4, 2.4))
	materiale.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiale.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	# Uno scoppio a punte del foglio dei colpi (tappa 18): fino ad allora era un quadrato bianco.
	materiale.albedo_texture = load(Scintille.FOGLIO)
	materiale.uv1_scale = Vector3.ONE / float(Scintille.CASELLE)
	materiale.uv1_offset = _casella(Scintille.SCOPPIO_DEL_DARDO)
	return materiale


static func _casella(quale: int) -> Vector3:
	return Vector3(quale % Scintille.CASELLE, quale / Scintille.CASELLE, 0.0) / float(Scintille.CASELLE)


func _costruisci() -> void:
	_corredo()
	_corpo = Node3D.new()
	add_child(_corpo)

	_filo = MeshInstance3D.new()
	_senza_ombra(_filo)
	_filo.mesh = _forma_guscio
	_filo.material_override = _pelle_filo
	_corpo.add_child(_filo)

	_guscio = MeshInstance3D.new()
	_senza_ombra(_guscio)
	_guscio.mesh = _forma_guscio
	_guscio.material_override = _pelle_guscio
	_corpo.add_child(_guscio)

	_nucleo = MeshInstance3D.new()
	_senza_ombra(_nucleo)
	_nucleo.mesh = _forma_nucleo
	_nucleo.material_override = _pelle_nucleo
	_corpo.add_child(_nucleo)

	_scia = MeshInstance3D.new()
	_senza_ombra(_scia)
	_scia.set_as_top_level(true)
	_scia.mesh = _forma_scia
	_scia.material_override = _pelle_scia
	add_child(_scia)

	_lampo = MeshInstance3D.new()
	_senza_ombra(_lampo)
	_lampo.set_as_top_level(true)
	_lampo.mesh = _forma_lampo
	# Il lampo è l'unico materiale che resta suo: si accende e si spegne per conto
	# proprio, e condividerlo farebbe lampeggiare insieme tutti i dardi in volo.
	# Nove allocazioni a colpo sono diventate una.
	_lampo.material_override = _pelle_lampo()
	_lampo.visible = false
	add_child(_lampo)


## Il dardo non fa ombra: e' un oggetto senza luci di scena addosso, e un'ombra
## nera che gli corre dietro lo smentirebbe. Costa anche meno.
func _senza_ombra(pezzo: GeometryInstance3D) -> GeometryInstance3D:
	pezzo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return pezzo


static func _sfera(raggio: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = raggio
	mesh.height = raggio * 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	return mesh


## Senza luci di scena addosso: il dardo è identico nella grotta verde, nel tempio
## rosso e nel nero dello spazio. In un materiale non illuminato il colore finale
## è l'albedo, e per questo l'albedo può superare 1: è così che prende il bagliore.
static func _materiale_piatto(colore: Color) -> StandardMaterial3D:
	var materiale := StandardMaterial3D.new()
	materiale.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiale.albedo_color = colore
	materiale.disable_receive_shadows = true
	return materiale
