class_name Corpo
extends Node3D

## Un concorrente con un corpo vero, che si muove (tappa 8, blocco D).
##
## Fino al 03/10/2026 in partita c'erano capsule che scivolavano: niente gambe, niente
## faccia, nessuna animazione. Dalla tappa 11 il corpo di tutti — tuo e dei cinque
## avversari — è **a cartone**: i Kenney Mini Characters, testa grossa quanto il busto e
## faccia dipinta. Gli umani di Quaternius della tappa 8 se ne sono andati con le varianti
## dell'aspetto (tappa 17, blocco 0).
##
## Cosa fa:
## - **corre con la velocità vera dei piedi**: fermo, corsetta e scatto si mescolano
##   secondo la velocità, e il passo accelera o rallenta con lei — niente piedi che
##   pattinano;
## - **il busto mira mentre le gambe corrono** (`Torsione`): si può correre di lato e
##   all'indietro continuando a puntare il blaster dove si guarda;
## - **salta e spara** con le animazioni del suo file;
## - porta **lo zaino** coi colori della squadra, il numero e il nome.
##
## Non tocca la fisica né le regole: chi lo porta resta una capsula per il motore,
## e il dardo continua a partire dalla canna di sempre. Cambia solo cosa si vede.
##
## Tutto il materiale è libero (`assets/LICENZE.md`): corpi, animazioni e blaster Kenney (CC0).

const BLASTER := "res://assets/models/kenney/blaster/blaster-a.glb"

## **Chi è chi.** I due colori della squadra: lo zaino, la targhetta, le particelle. Il
## contorno lime dice «avversario», il corpo (`FACCE`) dice **quale**. Le tute evitano i tre
## colori che parlano — l'arancio del dardo, il ciano delle sponde, il lime del contorno — e
## il viola dell'arena. *Scelte di lavorazione del 03/10/2026, rifacibili.*
const PERSONAGGI := {
	"TU": {"tuta": Color(0.13, 0.36, 0.95), "secondo": Color(0.95, 0.95, 0.97)},
	"BRACE": {"tuta": Color(0.84, 0.12, 0.20), "secondo": Color(0.12, 0.12, 0.14)},
	"QUARZO": {"tuta": Color(0.90, 0.91, 0.95), "secondo": Color(0.26, 0.30, 0.46)},
	"LAMPO": {"tuta": Color(0.98, 0.80, 0.12), "secondo": Color(0.12, 0.12, 0.14)},
	"NEBBIA": {"tuta": Color(0.90, 0.30, 0.64), "secondo": Color(0.96, 0.96, 0.98)},
	"TORO": {"tuta": Color(0.15, 0.15, 0.18), "secondo": Color(0.84, 0.12, 0.20)},
}

## L'altezza dei corpi del gioco (la capsula del giocatore e dell'avversario, che sono alte
## uguali); quella del modello nel suo file è `ALTEZZA_CARTONE`.
const ALTEZZA_CORPO := 1.8

## **I corpi a cartone** (tappa 11, blocco C2, 11/10/2026): i Kenney Mini Characters (CC0),
## testa grossa quanto il busto, faccia dipinta, sette ossa. Alti come la capsula, cioè 1,8
## metri, e larghi quasi il doppio di un corpo umano: a quindici metri si leggono come una
## sagoma, non come un bastone (Fable, `fable-c2.md`). Ognuno è scelto sui colori della sua
## tuta.
const CARTONE := "res://assets/models/kenney/mini/"
const ALTEZZA_CARTONE := 0.6713
## NEBBIA era `character-female-f`, che ha già uno zainetto suo sulla schiena: bucava
## quello col numero (tappa 14). Adesso è `female-a`, e le sei teste sono tutte diverse:
## berretto, pelato, capelli lunghi neri, codini, crocchia e occhiali, ciuffo.
const FACCE := {
	"TU": "character-male-c", "BRACE": "character-male-b", "QUARZO": "character-female-e",
	"LAMPO": "character-female-b", "NEBBIA": "character-female-a", "TORO": "character-male-d",
}
## **I numeri sulla schiena** (tappa 14): il 7 di TU l'ha scelto Ludovico il 14/11/2026,
## gli altri sono di lavorazione.
const NUMERI := {"TU": 7, "BRACE": 3, "QUARZO": 9, "LAMPO": 11, "NEBBIA": 5, "TORO": 8}
## Lo zaino, nelle unità del modello (alto 0,67): misura, quota del centro sopra l'osso
## del busto, e quanto sta dietro l'osso la schiena.
const ZAINO := Vector3(0.27, 0.215, 0.13)
const ZAINO_QUOTA := 0.045
const ZAINO_SCHIENA := 0.055
const ZAINO_PATTA := 0.03
const ZAINO_FASCIA := 0.054
const DARDO_ZAINO := Color(1.0, 0.45, 0.10)
const PUNTA_ZAINO := Color(0.10, 0.14, 0.34)
## I capelli sotto il berretto: il rosso del ciuffo che il modello ha davanti, in ombra. Lo
## stesso rosso pieno, da dietro, sembrava pelle; castani, di fianco erano due capigliature.
const NUCA := Color(0.60, 0.27, 0.14)

## La corsa del cartone: il passo della sua libreria si mescola a questa velocità (a occhio
## sugli scatti: è una prova).
const VELOCITA_PASSO_CARTONE := 3.0
## Il blaster in mano al cartone, nello spazio dell'osso del braccio: l'impugnatura in
## fondo al braccio, la canna lungo il braccio. A riposo il braccio del cartone sta in
## orizzontale verso l'esterno (−X dell'osso): «holding» lo gira di 60 gradi attorno alla
## verticale e lo porta quasi davanti. Lungo 0,8 nel suo file: a questa misura, settanta
## centimetri veri.
## **Una volta e mezza dal 22/12/2026** (tappa 16, blocco A: era 0,32): il giocattolo è il
## soggetto quanto chi lo porta, e da dietro non si vedeva in nessun fotogramma.
const PRESA_CARTONE := Vector3(-0.214, 0.084, 0.0)
const MISURA_BLASTER_CARTONE := 0.52
## Quanto il braccio sta in fuori dalla sagoma: dritto davanti (90) lo coprivano la testa e
## lo zaino. Il blaster in mano si gira indietro di altrettanto, e la canna resta sulla mira.
const APRE_IL_BRACCIO := deg_to_rad(46.0)
## Chi gioca vede il suo blaster solo se la canna non è girata dall'altra parte: quando non
## tira la tiene in su, e la abbassa sulla mira al colpo. Per quanto resta giù, e quanto in
## fretta scende e risale (parti di giro al secondo).
const TIENE_LA_MIRA := 0.55
const ABBASSA_LA_CANNA := 20.0
const ALZA_LA_CANNA := 5.0
## Le pose del braccio teso: girato di novanta gradi attorno alla verticale, dritto davanti,
## e poi alzato o abbassato di quanto si mira.
const BRACCIO_GIU := -50.0
const BRACCIO_DRITTO := 0.0
const BRACCIO_SU := 50.0

## Le velocità a cui corsetta e scatto **appoggiano i piedi senza scivolare**, misurate il
## 03/10/2026 sui corpi umani di allora (escursione del piede a terra diviso il tempo
## d'appoggio): la corsetta a 3,5 m/s, lo scatto a 6,3. Il gioco corre a 7,62: lo scatto si
## accelera di un quinto, e regge.
const VELOCITA_CORSETTA := 3.5
const VELOCITA_SCATTO := 6.3

## Oltre questo angolo fra dove si guarda e dove si va, non si gira più il bacino:
## si corre all'indietro, con il busto sulla mira.
const LIMITE_INDIETRO := deg_to_rad(110.0)
const GIRO_MASSIMO_GAMBE := deg_to_rad(80.0)

const DURATA_LAMPO_BOCCA := 0.06

## **Il ritmo delle animazioni** (04/10/2026). In Compatibility uno scheletro che si
## muove costa tre volte: l'albero delle animazioni lo calcola, lo scheletro rimanda
## le sue ossa al motore di disegno, e **ogni pezzo del corpo si deforma con un
## passaggio suo sulla scheda** (`mesh_storage.cpp` di 4.7.2). Con la torsione del
## busto lo scheletro si ricalcolava a ogni fotogramma, per tutti e sei. Nel browser
## del PC fermare gli scheletri vale quanto togliere i corpi: da 42-47 a 25 ms a
## fotogramma (`BancoScheda`, 04/10/2026). Adesso chi è vicino si anima a ogni
## fotogramma, chi è lontano uno sì e uno no o uno su tre, e chi sta fuori
## dall'inquadratura uno su quattro: a venti metri, su un telefono, trenta passi al
## secondo non si distinguono da sessanta. Misurato nello stesso browser alternando
## le due regole: 37 ms a fotogramma contro 42, in quattro coppie su quattro.
const RITMO_VICINO := 10.0   ## metri dalla camera: fin qui, ogni fotogramma
const RITMO_MEDIO := 25.0    ## fin qui uno su due; oltre, uno su tre
const OGNI_FUORI := 4        ## fuori dall'inquadratura: uno su quattro
const RAGGIO_INQUADRATO := 1.2  ## un corpo è inquadrato se ne entra anche solo un pezzo
## Tutti a ogni fotogramma, come prima del 04/10/2026: lo accende solo il banco della
## scheda video (`BancoScheda`), per misurare quanto vale il ritmo.
static var ritmo_pieno := false

## **Modelli e blaster, letti una volta per tutto il gioco**
## (tappa 9). Con `load` restavano in memoria solo finché qualcuno li usava: chiuso
## l'ingresso si buttavano, e il primo avversario in campo li rileggeva. E con loro se ne
## andavano i loro shader, da ricompilare.
static var _letti := {}


static func _leggi(percorso: String) -> Resource:
	if not _letti.has(percorso):
		_letti[percorso] = load(percorso)
	return _letti[percorso]

var chi := "BRACE"

var _modello: Node3D
var _scheletro: Skeleton3D
var _albero: AnimationTree
var _torsione: Torsione
var _blaster: Node3D
var _lampo_bocca: MeshInstance3D
var _vita_lampo_bocca := 0.0
var _angolo_gambe := 0.0
var _in_aria := 0.0
## Quanti fotogrammi sono passati dall'ultimo passo dell'animazione, e quanto tempo.
## Si parte «in ritardo», così il primo fotogramma in scena ha già la sua posa.
var _turno := 1 << 20
var _accumulato := 0.0
## Le passate in più di ogni pezzo di pelle: `{materiale del pezzo: [filo del contorno,
## sagoma del radar]}`, ognuna null finché non serve. Il filo si porta dietro il contorno
## acceso (`contorni`); la sagoma va in coda a tutto (`radar`).
var _passate := {}
var _contorno_acceso := false
var _radar_acceso := false
## Il corpo è coperto per chi guarda: la sagoma si disegna solo allora.
var _coperto := true
## Il FANTASMA: i materiali veri dei pezzi, messi da parte finché il corpo è un velo.
var _materiali_veri := {}
var _scritte_di_schiena: Array[Label3D] = []
## Il blaster di chi gioca: 0 sulla mira, 1 in su; e da quanto non tira.
var _canna_su := 0.0
var _da_quando_non_tira := INF
## Il modello è scalato di `_scala`, e le crescite dei materiali (contorno, sagoma) stanno
## nello spazio del modello: si dividono per lei.
var _scala := 1.0


static func crea(nome: String) -> Corpo:
	var corpo := Corpo.new()
	corpo.chi = nome if PERSONAGGI.has(nome) else "BRACE"
	corpo.name = "Corpo"
	corpo._costruisci()
	return corpo


## I colori della squadra di un concorrente: servono a chi disegna intorno a lui
## (la targhetta col nome, le particelle del colpo).
static func colore_di(nome: String) -> Color:
	var dati: Dictionary = PERSONAGGI.get(nome, PERSONAGGI["BRACE"])
	return dati["tuta"]


func _process(delta: float) -> void:
	_accumulato += delta
	_turno += 1
	if _turno >= _ogni():
		_albero.advance(_accumulato)
		_scheletro.advance(_accumulato)
		_accumulato = 0.0
		_turno = 0
	if _vita_lampo_bocca > 0.0:
		_vita_lampo_bocca -= delta
		var quota := clampf(_vita_lampo_bocca / DURATA_LAMPO_BOCCA, 0.0, 1.0)
		_lampo_bocca.visible = _vita_lampo_bocca > 0.0
		_lampo_bocca.scale = Vector3.ONE * (0.6 + 0.6 * (1.0 - quota))


## Ogni quanti fotogrammi questo corpo fa un passo d'animazione: dipende da dove sta
## rispetto alla camera che disegna.
func _ogni() -> int:
	if ritmo_pieno:
		return 1
	if not is_visible_in_tree():
		return OGNI_FUORI
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return 1
	var centro := global_position + Vector3(0.0, ALTEZZA_CORPO * 0.5, 0.0)
	for piano in camera.get_frustum():
		if piano.distance_to(centro) > RAGGIO_INQUADRATO:
			return OGNI_FUORI
	var distanza := camera.global_position.distance_to(centro)
	if distanza < RITMO_VICINO:
		return 1
	return 2 if distanza < RITMO_MEDIO else 3


# ------------------------------------------------------------------ comandi

## Il corpo segue chi lo porta: velocità nel mondo, piedi a terra o no, e la
## pendenza della mira (positiva in su, in radianti). Si chiama una volta per
## fotogramma.
func aggiorna(velocita: Vector3, a_terra: bool, pendenza: float, delta: float) -> void:
	if tiene_la_canna_in_su():
		_da_quando_non_tira += delta
		var su := 1.0 if _da_quando_non_tira > TIENE_LA_MIRA else 0.0
		if _canna_su != su:
			_punta_il_blaster(move_toward(_canna_su, su,
					delta * (ALZA_LA_CANNA if su > 0.5 else ABBASSA_LA_CANNA)))
	var base := global_transform.basis.orthonormalized()
	var locale := base.inverse() * velocita
	# x a destra, y in avanti: avanti per il corpo è −Z.
	var piano := Vector2(locale.x, -locale.z)
	var quanto := piano.length()

	var voluto := 0.0
	var indietro := false
	if quanto > 0.6:
		# Positivo verso sinistra, come le rotazioni attorno a +Y.
		voluto = atan2(-piano.x, piano.y)
		if absf(voluto) > LIMITE_INDIETRO:
			indietro = true
			voluto = wrapf(voluto - PI, -PI, PI)
		voluto = clampf(voluto, -GIRO_MASSIMO_GAMBE, GIRO_MASSIMO_GAMBE)
	_angolo_gambe = lerp_angle(_angolo_gambe, voluto, 1.0 - exp(-delta * 12.0))
	_modello.rotation.y = PI + _angolo_gambe
	_torsione.angolo = -_angolo_gambe

	_albero.set("parameters/corsa/blend_position", clampf(quanto, 0.0, VELOCITA_SCATTO))
	var naturale := VELOCITA_CORSETTA
	if quanto > VELOCITA_CORSETTA:
		naturale = lerpf(VELOCITA_CORSETTA, VELOCITA_SCATTO,
				clampf((quanto - VELOCITA_CORSETTA) / (VELOCITA_SCATTO - VELOCITA_CORSETTA), 0.0, 1.0))
	var ritmo := 1.0
	if quanto > 0.6:
		ritmo = clampf(quanto / naturale, 0.55, 1.45)
	_albero.set("parameters/passo/scale", -ritmo if indietro else ritmo)

	_in_aria = move_toward(_in_aria, 0.0 if a_terra else 1.0, delta * 7.0)
	_albero.set("parameters/aria/blend_amount", _in_aria)
	_albero.set("parameters/mira/blend_position", clampf(pendenza / deg_to_rad(55.0), -1.0, 1.0))


## Lo sparo: il busto rincula e alla bocca del blaster si accende un lampo.
func spara() -> void:
	if tiene_la_canna_in_su():
		_da_quando_non_tira = 0.0
		_punta_il_blaster(0.0)
	_albero.set("parameters/sparo/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	if _lampo_bocca != null:
		_lampo_bocca.global_position = bocca()
		_lampo_bocca.visible = true
		_vita_lampo_bocca = DURATA_LAMPO_BOCCA


## Scalda il lampo dello sparo: si disegna una volta, trasparente, davanti alla
## camera, così il primo colpo vero trova lo shader già pronto (`LEARNED.md` § 26).
func scalda(camera: Camera3D) -> void:
	if camera == null or _lampo_bocca == null:
		return
	var pelle := _lampo_bocca.material_override as StandardMaterial3D
	var colore := pelle.albedo_color
	pelle.albedo_color = Color(colore.r, colore.g, colore.b, 0.0)
	_lampo_bocca.global_position = camera.global_position - camera.global_transform.basis.z * 0.6
	_lampo_bocca.visible = true
	var chi := get_instance_id()
	get_tree().create_timer(0.2).timeout.connect(func() -> void:
		var io := instance_from_id(chi) as Corpo
		pelle.albedo_color = colore
		if io != null and is_instance_valid(io) and io._vita_lampo_bocca <= 0.0:
			io._lampo_bocca.visible = false)


## Il colpo incassato: sul petto scoppia la stella con due sbuffi (`Impatto`).
func colpito() -> void:
	Impatto.crea(self, global_position + Vector3(0.0, ALTEZZA_CORPO * 0.62, 0.0))


## Il lampeggio dell'immunità, acceso e spento da chi la conta: il corpo sparisce e ricompare.
func lampeggia(acceso: bool) -> void:
	if _modello != null:
		_modello.visible = not acceso


## Se il corpo in questo momento si vede: chi è appena ricomparso lampeggia, e quello che
## gli sta intorno (l'anello a terra, il nome) lampeggia con lui, o resta a terra un
## anello senza nessuno sopra (tappa 14).
func si_vede() -> bool:
	return _modello == null or _modello.visible


## Dove sta la bocca del blaster in questo momento. Serve al lampo e a disegnare la linea di
## mira, non al dardo — il dardo parte dalla canna del gioco, come sempre. Fino al 22/12/2026
## era lo spigolo più avanzato della scatola del modello: con la canna in su la linea
## partiva a mezz'aria, di fianco al blaster.
func bocca() -> Vector3:
	if _blaster == null:
		return global_position + Vector3(0, 1.4, 0)
	if _punta_canna == Vector3.INF:
		_punta_canna = _cerca_la_punta(_blaster)
	return _blaster.global_transform * _punta_canna


## La punta della canna nello spazio del blaster: il mezzo dei vertici più avanti (nel file
## la canna guarda verso +Z). Il file è uno per tutti: si cerca una volta sola.
static var _punta_canna := Vector3.INF

static func _cerca_la_punta(blaster: Node3D) -> Vector3:
	var in_casa := blaster.global_transform.affine_inverse()
	var punti := PackedVector3Array()
	var davanti := -INF
	for nodo in _tutti(blaster):
		if nodo is MeshInstance3D and (nodo as MeshInstance3D).mesh != null:
			var pezzo := nodo as MeshInstance3D
			for v in pezzo.mesh.get_faces():
				var p := in_casa * (pezzo.global_transform * v)
				punti.append(p)
				davanti = maxf(davanti, p.z)
	var scatola := AABB()
	var primo := true
	for p in punti:
		if p.z > davanti - 0.01:
			scatola = AABB(p, Vector3.ZERO) if primo else scatola.expand(p)
			primo = false
	return scatola.get_center()


## I due gusci del contorno, su ogni pezzo del corpo. `quota_filo` è lo spessore del filo
## scuro rispetto al contorno acceso (lo decide chi porta il corpo). Torna
## `{materiale, quota}`; si accendono e si spengono con `accendi_contorni`.
##
## **Sono due passate in più dello stesso pezzo, non due copie** (04/10/2026). Fino ad
## allora ogni guscio era una copia del corpo, e in Compatibility ogni copia di un
## corpo animato si deforma per conto suo: tre deformazioni del corpo intero per ogni
## avversario dentro i quindici metri. Una passata in più disegna di nuovo il corpo
## già deformato.
func contorni(scuro: Color, acceso: Color, quota_filo: float) -> Array:
	var fuori := []
	for pezzo in _pezzi_di_pelle():
		var filo := pelle_contorno(scuro)
		var esterno := pelle_contorno(acceso)
		filo.next_pass = esterno
		_passate_di(pezzo)[0] = filo
		fuori.append({"materiale": filo, "quota": quota_filo / _scala})
		fuori.append({"materiale": esterno, "quota": 1.0 / _scala})
	_contorno_acceso = false
	accendi_contorni(true)
	return fuori


## Il contorno acceso o spento. Spento non vuol dire trasparente: le passate se ne
## vanno, e la scheda non disegna niente in più.
func accendi_contorni(acceso: bool) -> void:
	if acceso == _contorno_acceso:
		return
	_contorno_acceso = acceso
	_ricomponi_le_passate()


func contorni_accesi() -> bool:
	return _contorno_acceso


## **La sagoma del RADAR** (tappa 11, blocco B): chi ha il radar vede questo corpo
## attraverso i muri, nel colore del radar. È una passata in coda alle altre che si
## disegna **solo dove il corpo è coperto** (profondità invertita: in Compatibility c'è,
## `rasterizer_scene_gles3.cpp` di 4.7.2), così il corpo che si vede resta com'è.
## È l'unico shader nuovo del blocco: l'ingresso lo scalda (`Ingresso._scalda_l_arena`).
func radar(acceso: bool, colore: Color) -> void:
	if acceso == _radar_acceso:
		return
	_radar_acceso = acceso
	if acceso:
		for pezzo in _pezzi_di_pelle():
			var passate := _passate_di(pezzo)
			if passate[1] == null:
				passate[1] = pelle_sagoma(colore)
	_ricomponi_le_passate()


func radar_acceso() -> bool:
	return _radar_acceso


## Quanto si gonfia la sagoma, in metri per metro di distanza dalla camera. Senza, in
## fondo all'arena un corpo è una figurina di dieci pixel e il radar non trova nessuno
## (visto negli scatti del 05/10/2026): così il bordo resta di qualche pixel a ogni
## distanza, come il contorno (`Avversario.SPESSORE_PER_METRO`). La sagoma si disegna
## solo dove il corpo è coperto, quindi il gonfiore non sporca mai un corpo che si vede.
const GONFIORE_SAGOMA := 0.015


## La sagoma segue la distanza e si mostra solo su chi è coperto: la chiama chi porta il
## corpo, a ogni fotogramma. Su un corpo in vista la profondità invertita la disegnerebbe
## dove il corpo copre sé stesso — una gamba dietro l'altra — e il corpo prendeva
## chiazze verdi (scatti del 05/10/2026).
func aggiorna_la_sagoma(distanza: float, coperto: bool) -> void:
	if not _radar_acceso:
		return
	var gonfiore := clampf(distanza * GONFIORE_SAGOMA, 0.03, 0.8) / _scala
	for materiale in _passate:
		var sagoma := _passate[materiale][1] as StandardMaterial3D
		if sagoma != null:
			sagoma.grow_amount = gonfiore
	if coperto != _coperto:
		_coperto = coperto
		_ricomponi_le_passate()


## **Il FANTASMA** (tappa 11, blocco B): il corpo diventa un velo. Ogni pezzo, blaster
## compreso, prende la pelle del contorno senza crescita e quasi trasparente: lo
## **stesso shader** del contorno, già scaldato, quindi sul telefono niente da compilare
## (in Compatibility la trasparenza di un oggetto intero non c'è: la documentazione di
## `GeometryInstance3D.transparency`, 4.7.2). Le passate restano appese ai materiali veri,
## e il velo non ne ha: il fantasma non ha contorno e non compare nemmeno col radar.
func fantasma(acceso: bool) -> void:
	if acceso == e_fantasma():
		return
	if acceso:
		# I pezzi di pelle col loro materiale proprio, prima di metterlo da parte: è a
		# quello che il radar appende la sagoma, anche mentre il corpo è un velo.
		_pezzi_di_pelle()
	for nodo in _tutti(_modello):
		if not (nodo is MeshInstance3D):
			continue
		var pezzo := nodo as MeshInstance3D
		if acceso:
			_materiali_veri[pezzo] = pezzo.material_override
			pezzo.material_override = velo()
		else:
			pezzo.material_override = _materiali_veri.get(pezzo)
	if not acceso:
		_materiali_veri.clear()
	# Numero e nome sulla schiena sono scritte, non pezzi: da fantasma spariscono.
	for scritta in _scritte_di_schiena:
		scritta.visible = not acceso


func e_fantasma() -> bool:
	return not _materiali_veri.is_empty()


static var _velo: StandardMaterial3D = null


static func velo() -> StandardMaterial3D:
	if _velo == null:
		_velo = pelle_contorno(Color(0.80, 0.88, 1.0, 0.16))
		_velo.grow_amount = 0.0
	return _velo


## I pezzi che si vedono da fuori: tutto meno il blaster, che è un'altra cosa. Il materiale
## di ognuno dev'essere solo suo, perché le passate gli si appendono dietro: chi non ne ha
## uno proprio prende una copia di quello del file.
func _pezzi_di_pelle() -> Array[MeshInstance3D]:
	var pezzi: Array[MeshInstance3D] = []
	for nodo in _tutti(_modello):
		if not (nodo is MeshInstance3D):
			continue
		var pezzo := nodo as MeshInstance3D
		if _e_blaster(pezzo):
			continue
		if pezzo.material_override == null:
			pezzo.material_override = pezzo.get_active_material(0).duplicate()
		pezzi.append(pezzo)
	return pezzi


func _passate_di(pezzo: MeshInstance3D) -> Array:
	# Da fantasma il materiale del pezzo è il velo: le passate sono di quello vero.
	var materiale: Material = _materiali_veri.get(pezzo, pezzo.material_override)
	if not _passate.has(materiale):
		_passate[materiale] = [null, null]
	return _passate[materiale]


## Il pezzo, poi il contorno se è acceso (filo e poi acceso), poi la sagoma se c'è il
## radar e il corpo è coperto.
func _ricomponi_le_passate() -> void:
	for materiale: Material in _passate:
		var filo: Material = _passate[materiale][0]
		var sagoma: Material = _passate[materiale][1]
		var coda := materiale
		if _contorno_acceso and filo != null:
			materiale.next_pass = filo
			coda = filo.next_pass
		coda.next_pass = sagoma if _radar_acceso and _coperto else null


func _e_blaster(pezzo: Node) -> bool:
	return _blaster != null and (pezzo == _blaster or _blaster.is_ancestor_of(pezzo))


# ------------------------------------------------------------------ costruzione

func _prepara_il_lampo_bocca() -> void:
	# Il lampo alla bocca: un disco caldo che si apre e sparisce in sei centesimi.
	# Resta **sotto la soglia del bagliore** — sopra ci va solo il dardo, che nasce
	# proprio lì e deve essere lui la cosa più luminosa.
	_lampo_bocca = MeshInstance3D.new()
	var disco := QuadMesh.new()
	# Più largo dalla tappa 14 (era 0,34): in terza persona il lampo deve vedersi da dietro
	# la spalla, e dura sempre sei centesimi.
	disco.size = Vector2(0.62, 0.62)
	_lampo_bocca.mesh = disco
	_lampo_bocca.material_override = _pelle_lampo_bocca()
	_lampo_bocca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lampo_bocca.top_level = true
	_lampo_bocca.visible = false
	add_child(_lampo_bocca)


static var _pelle_bocca: StandardMaterial3D = null


static func _pelle_lampo_bocca() -> StandardMaterial3D:
	if _pelle_bocca != null:
		return _pelle_bocca
	var sfumatura := Gradient.new()
	sfumatura.set_color(0, Color(1.0, 0.95, 0.80, 1.0))
	sfumatura.set_color(1, Color(1.0, 0.80, 0.45, 0.0))
	var disco := GradientTexture2D.new()
	disco.width = 64
	disco.height = 64
	disco.fill = GradientTexture2D.FILL_RADIAL
	disco.fill_from = Vector2(0.5, 0.5)
	disco.fill_to = Vector2(1.0, 0.5)
	disco.gradient = sfumatura
	_pelle_bocca = StandardMaterial3D.new()
	_pelle_bocca.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_pelle_bocca.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_pelle_bocca.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_pelle_bocca.albedo_texture = disco
	_pelle_bocca.albedo_color = Color(0.98, 0.94, 0.86, 1.0)
	_pelle_bocca.disable_receive_shadows = true
	return _pelle_bocca


## Solo chi gioca: gli altri si guardano da davanti, e lì la canna puntata è la minaccia.
func tiene_la_canna_in_su() -> bool:
	return chi == "TU"


## `quanto` va da 0 (canna sulla mira) a 1 (canna in su, col fianco del giocattolo girato
## verso chi guarda da dietro: di punta si vedeva solo un bastoncino).
func _punta_il_blaster(quanto: float) -> void:
	_canna_su = quanto
	# La canna del blaster (+Z nel suo file) va dove guarda il corpo, e il suo sopra resta
	# il sopra dell'osso.
	var mira := Quaternion(Vector3.UP, -APRE_IL_BRACCIO)
	var canna := Vector3(-0.27, 0.93, 0.25).normalized()
	var fianco := Vector3(0.93, 0.27, 0.0).cross(canna).normalized()
	var su := mira * Quaternion(Basis(fianco, canna.cross(fianco), canna).orthonormalized())
	_blaster.transform = Transform3D(Basis(mira.slerp(su, smoothstep(0.0, 1.0, quanto))).scaled(
			Vector3.ONE * MISURA_BLASTER_CARTONE), PRESA_CARTONE)


func _costruisci() -> void:
	var file: String = FACCE.get(chi, FACCE["BRACE"])
	_modello = (_leggi(CARTONE + file + ".glb") as PackedScene).instantiate()
	# Nel file guarda verso +Z; da noi avanti è −Z.
	_modello.rotation.y = PI
	_scala = ALTEZZA_CORPO / ALTEZZA_CARTONE
	_modello.scale = Vector3.ONE * _scala
	add_child(_modello)
	_scheletro = _modello.find_child("Skeleton3D", true, false) as Skeleton3D

	var attacco := BoneAttachment3D.new()
	attacco.bone_name = "arm-right"
	attacco.name = "Mano"
	_scheletro.add_child(attacco)
	_blaster = (_leggi(BLASTER) as PackedScene).instantiate()
	_punta_il_blaster(1.0 if tiene_la_canna_in_su() else 0.0)
	attacco.add_child(_blaster)
	_prepara_il_lampo_bocca()
	_zaino_sulla_schiena()

	var lettore := _modello.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var libreria := lettore.get_animation_library(&"")
	var radice_del_file := String(_scheletro.get_parent().name)
	# Nel file corsa e riposo non girano in tondo: si fermerebbero al primo passo.
	for nome in ["idle", "walk", "sprint"]:
		libreria.get_animation(nome).loop_mode = Animation.LOOP_LINEAR
	for posa in [["braccio-giu", BRACCIO_GIU], ["braccio-dritto", BRACCIO_DRITTO],
			["braccio-su", BRACCIO_SU]]:
		if not libreria.has_animation(posa[0]):
			libreria.add_animation(posa[0], _posa_del_braccio(radice_del_file, float(posa[1])))
	_animazioni(libreria, radice_del_file)

	_torsione = Torsione.new()
	_torsione.name = "Torsione"
	_scheletro.add_child(_torsione)
	# Albero e scheletro vanno avanti solo quando lo dice il ritmo (`_process`).
	_scheletro.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL


## **Lo zaino porta-dardi, col numero e il nome** (tappa 14, blocco A). La schiena è
## quello che chi gioca guarda per tutta la partita, ed era un blocco liscio: adesso porta
## uno zaino nei colori della squadra con tre dardi che spuntano, il numero grande e il
## nome sopra — la maglia numerata di chi gioca a punti. Lo zaino è una mesh sola nel
## getto di `Giocattolo` (colori sui vertici, il materiale dei moduli); numero e nome sono
## due scritte senza luce. Tutto appeso all'osso del busto: si piega con la mira.
func _zaino_sulla_schiena() -> void:
	var dati: Dictionary = PERSONAGGI.get(chi, PERSONAGGI["BRACE"])
	var attacco := BoneAttachment3D.new()
	attacco.bone_name = "torso"
	attacco.name = "Schiena"
	_scheletro.add_child(attacco)

	var tinta: Color = dati["tuta"]
	var secondo: Color = dati["secondo"]
	var getto := Giocattolo.Getto.new()
	var centro := Vector3(0.0, ZAINO_QUOTA, -(ZAINO_SCHIENA + ZAINO.z * 0.5))
	var cima := centro.y + ZAINO.y * 0.5
	# Il sacco, la patta di sopra che sporge, la tasca bassa e le due cinghie ai lati.
	getto.scatola(ZAINO, 0.028, tinta, Transform3D(Basis(), centro), 2, 0.3)
	getto.scatola(Vector3(ZAINO.x + 0.016, ZAINO_PATTA, ZAINO.z + 0.016), 0.014, PUNTA_ZAINO,
			Transform3D(Basis(), Vector3(0.0, cima - ZAINO_PATTA * 0.5 + 0.004, centro.z)), 2)
	# La fascia del nome, in basso: il numero sta sopra, dove lo schermo non lo taglia.
	getto.scatola(Vector3(ZAINO.x + 0.012, ZAINO_FASCIA, ZAINO.z + 0.012), 0.014, PUNTA_ZAINO,
			Transform3D(Basis(), Vector3(0.0, centro.y - ZAINO.y * 0.5 + ZAINO_FASCIA * 0.5 - 0.004, centro.z)), 2)
	for lato in [-1.0, 1.0]:
		getto.scatola(Vector3(0.026, ZAINO.y * 0.78, ZAINO.z * 0.7), 0.01, secondo,
				Transform3D(Basis(), Vector3(lato * (ZAINO.x * 0.5 + 0.004), centro.y - 0.012, centro.z)), 1)
	# I tre dardi, gambo blu e punta arancio come quelli veri: escono dallo spigolo sinistro
	# dello zaino, a ventaglio e fuori dalla testa (tappa 16). Davanti alla nuca sembravano
	# chiodi piantati nel collo.
	for k in 3:
		var piega := Basis(Vector3.RIGHT, deg_to_rad(-14.0)) \
				* Basis(Vector3.FORWARD, deg_to_rad(30.0 + 21.0 * float(k)))
		var piede := Vector3(0.098 + 0.012 * float(k), cima - 0.018 - 0.020 * float(k),
				centro.z + 0.030 - 0.03 * float(k))
		getto.tondo(0.025, 0.150, 0.006, Giocattolo.BLU, Transform3D(piega, piede), 10)
		getto.tondo(0.030, 0.052, 0.018, DARDO_ZAINO,
				Transform3D(piega, piede + piega * Vector3(0.0, 0.135, 0.0)), 10)
	_nuca()
	var sacco := MeshInstance3D.new()
	sacco.name = "Zaino"
	sacco.mesh = getto.mesh()
	# Una pelle per corpo, non una per tutti: contorno, radar e fantasma appendono le loro
	# passate al materiale, e con una pelle sola il contorno di un avversario finiva
	# sullo zaino di tutti. Lo shader è lo stesso dei moduli dell'arena.
	sacco.material_override = Giocattolo._materiale_dei_moduli()
	sacco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	attacco.add_child(sacco)

	var faccia := centro.z - ZAINO.z * 0.5 - 0.003
	var chiaro := Color(0.97, 0.97, 1.0)
	var numero := _scritta_di_schiena(str(int(NUMERI.get(chi, 0))), 0.125,
			chiaro if tinta.get_luminance() < 0.6 else Color(0.06, 0.09, 0.22),
			Color(0.04, 0.06, 0.16) if tinta.get_luminance() < 0.6 else chiaro)
	numero.name = "Numero"
	numero.position = Vector3(0.0, centro.y + (ZAINO_FASCIA - ZAINO_PATTA) * 0.5, faccia)
	attacco.add_child(numero)
	var nome := _scritta_di_schiena(chi, 0.042, chiaro, Color(0.04, 0.06, 0.16))
	nome.name = "Nome"
	nome.position = Vector3(0.0, centro.y - ZAINO.y * 0.5 + ZAINO_FASCIA * 0.5 - 0.004, faccia - 0.007)
	attacco.add_child(nome)


## **I capelli sulla nuca** di chi porta il berretto (tappa 16): senza, da dietro la testa è
## un mattone di pelle liscia nel centro dello schermo per tutta la partita.
func _nuca() -> void:
	if String(FACCE.get(chi, "")) != "character-male-c":
		return
	var attacco := BoneAttachment3D.new()
	attacco.bone_name = "head"
	attacco.name = "Nuca"
	_scheletro.add_child(attacco)
	var tinta := NUCA
	var getto := Giocattolo.Getto.new()
	getto.scatola(Vector3(0.392, 0.150, 0.150), 0.045, tinta,
			Transform3D(Basis(), Vector3(0.0, 0.150, -0.118)), 2, 0.25)
	for k in 5:
		getto.scatola(Vector3(0.082, 0.120 + (0.022 if k % 2 == 0 else 0.0), 0.07), 0.030,
				tinta.darkened(0.10 if k % 2 == 0 else 0.0),
				Transform3D(Basis(), Vector3(-0.140 + 0.070 * float(k), 0.085, -0.150)), 2, 0.3)
	var ciuffo := MeshInstance3D.new()
	ciuffo.name = "Capelli"
	ciuffo.mesh = getto.mesh()
	# Una pelle sua, come lo zaino: contorno e fantasma ci appendono le loro passate.
	ciuffo.material_override = Giocattolo._materiale_dei_moduli()
	ciuffo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	attacco.add_child(ciuffo)


## Una scritta sulla schiena, alta `alta` unità del modello: guarda all'indietro, senza
## luce, col contorno scuro, una faccia sola (da davanti la copre il corpo).
func _scritta_di_schiena(testo: String, alta: float, colore: Color, bordo: Color) -> Label3D:
	var scritta := Label3D.new()
	scritta.text = testo
	scritta.font = Comandi.carattere_titolo()
	scritta.font_size = 96
	scritta.pixel_size = alta / 96.0
	scritta.outline_size = 14
	scritta.modulate = colore
	scritta.outline_modulate = bordo
	scritta.shaded = false
	scritta.double_sided = false
	scritta.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	scritta.rotation.y = PI
	_scritte_di_schiena.append(scritta)
	return scritta


## **L'anello a terra** (tappa 14): un cerchio piatto sotto i piedi, lime sotto ogni
## avversario e bianco sotto chi gioca. Da lontano un avversario era una figurina contro
## le rocce: l'anello dice «qui c'è qualcuno» prima che si legga il corpo. Senza luce e
## senza ombra, lo stesso tipo di pelle degli anelli del rimbalzo: niente da compilare.
static func anello_a_terra(colore: Color) -> MeshInstance3D:
	if _forma_anello == null:
		_forma_anello = TorusMesh.new()
		_forma_anello.inner_radius = 0.66
		_forma_anello.outer_radius = 0.86
		_forma_anello.rings = 28
		_forma_anello.ring_segments = 4
	var pelle := StandardMaterial3D.new()
	pelle.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pelle.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pelle.albedo_color = Color(colore.r, colore.g, colore.b, 0.92)
	pelle.disable_receive_shadows = true
	var anello := MeshInstance3D.new()
	anello.name = "AnelloATerra"
	anello.mesh = _forma_anello
	anello.material_override = pelle
	anello.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	anello.scale = Vector3(1.0, 0.12, 1.0)
	anello.position = Vector3(0.0, 0.035, 0.0)
	return anello


static var _forma_anello: TorusMesh = null


## L'albero delle animazioni, costruito qui e non in una scena: è lo stesso per tutti e sei, e
## scritto in codice si legge in un posto solo.
##
##     corsa (riposo · passo · scatto, secondo la velocità)
##       └ passo (il ritmo dei piedi, negativo all'indietro)
##           └ aria (si mescola al salto quando i piedi lasciano terra)
##               └ busto (il braccio teso col blaster, che segue la mira)
##                   └ sparo (colpo, solo la testa)
func _animazioni(libreria: AnimationLibrary, radice_del_file: String) -> void:
	_albero = AnimationTree.new()
	_albero.name = "Animazioni"
	_albero.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_albero.add_animation_library(&"", libreria)
	_modello.add_child(_albero)

	var radice := AnimationNodeBlendTree.new()
	var corsa := AnimationNodeBlendSpace1D.new()
	corsa.min_space = 0.0
	corsa.max_space = VELOCITA_SCATTO
	corsa.add_blend_point(_animazione("idle"), 0.0, -1, &"fermo")
	corsa.add_blend_point(_animazione("walk"), VELOCITA_PASSO_CARTONE, -1, &"corsetta")
	corsa.add_blend_point(_animazione("sprint"), VELOCITA_SCATTO, -1, &"scatto")
	radice.add_node(&"corsa", corsa, Vector2(0, 0))
	radice.add_node(&"passo", AnimationNodeTimeScale.new(), Vector2(200, 0))
	radice.connect_node(&"passo", 0, &"corsa")
	radice.add_node(&"in_volo", _animazione("jump"), Vector2(200, 160))
	radice.add_node(&"aria", AnimationNodeBlend2.new(), Vector2(400, 0))
	radice.connect_node(&"aria", 0, &"passo")
	radice.connect_node(&"aria", 1, &"in_volo")

	var braccio := NodePath(radice_del_file + "/Skeleton3D:arm-right")
	var busto := AnimationNodeBlend2.new()
	busto.filter_enabled = true
	busto.set_filter_path(braccio, true)
	var mira := AnimationNodeBlendSpace1D.new()
	mira.min_space = -1.0
	mira.max_space = 1.0
	mira.add_blend_point(_animazione("braccio-giu"), -1.0, -1, &"giu")
	mira.add_blend_point(_animazione("braccio-dritto"), 0.0, -1, &"dritto")
	mira.add_blend_point(_animazione("braccio-su"), 1.0, -1, &"su")
	radice.add_node(&"mira", mira, Vector2(400, 160))
	radice.add_node(&"busto", busto, Vector2(600, 0))
	radice.connect_node(&"busto", 0, &"aria")
	radice.connect_node(&"busto", 1, &"mira")

	# Lo sparo del cartone è il cenno della testa del suo «holding-right-shoot»: il
	# braccio resta dove mira, e il colpo lo dice il lampo alla bocca.
	var sparo := AnimationNodeOneShot.new()
	sparo.fadein_time = 0.02
	sparo.fadeout_time = 0.08
	sparo.filter_enabled = true
	sparo.set_filter_path(NodePath(radice_del_file + "/Skeleton3D:head"), true)
	radice.add_node(&"sparo", sparo, Vector2(800, 0))
	radice.add_node(&"colpo_di_blaster", _animazione("holding-right-shoot"), Vector2(800, 160))
	radice.connect_node(&"sparo", 0, &"busto")
	radice.connect_node(&"sparo", 1, &"colpo_di_blaster")

	radice.connect_node(&"output", 0, &"sparo")
	_albero.tree_root = radice
	_albero.active = true
	_albero.set("parameters/busto/blend_amount", 1.0)


## Una posa ferma del braccio destro: girato davanti e un po' in fuori, poi alzato di `gradi`
## (negativi in giù) attorno all'asse delle spalle.
static func _posa_del_braccio(radice_del_file: String, gradi: float) -> Animation:
	var posa := Animation.new()
	posa.length = 0.1
	posa.loop_mode = Animation.LOOP_LINEAR
	var traccia := posa.add_track(Animation.TYPE_ROTATION_3D)
	posa.track_set_path(traccia, NodePath(radice_del_file + "/Skeleton3D:arm-right"))
	posa.rotation_track_insert_key(traccia, 0.0,
			Quaternion(Vector3.RIGHT, -deg_to_rad(gradi)) * Quaternion(Vector3.UP, APRE_IL_BRACCIO))
	return posa


func _animazione(nome: String) -> AnimationNodeAnimation:
	var nodo := AnimationNodeAnimation.new()
	nodo.animation = StringName(nome)
	return nodo


## La pelle del contorno: la forma vista **da dentro** e cresciuta di poco, senza
## luci di scena addosso — così il contorno è identico in ogni angolo dell'arena,
## esattamente come il dardo. Resta **sotto la soglia del bagliore**.
static func pelle_contorno(colore: Color) -> StandardMaterial3D:
	var materiale := StandardMaterial3D.new()
	materiale.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiale.albedo_color = colore
	materiale.cull_mode = BaseMaterial3D.CULL_FRONT
	materiale.grow = true
	materiale.grow_amount = 0.055
	materiale.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiale.disable_receive_shadows = true
	return materiale


## La pelle della sagoma del radar: senza luci, quasi piena, gonfiabile, e disegnata
## solo dietro le cose (`radar`).
static func pelle_sagoma(colore: Color) -> StandardMaterial3D:
	var materiale := StandardMaterial3D.new()
	materiale.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiale.albedo_color = Color(colore.r, colore.g, colore.b, 0.8)
	materiale.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiale.depth_test = BaseMaterial3D.DEPTH_TEST_INVERTED
	materiale.grow = true
	materiale.grow_amount = 0.03
	materiale.disable_receive_shadows = true
	return materiale


static func _tutti(nodo: Node) -> Array:
	var elenco := []
	for figlio in nodo.get_children():
		elenco.append(figlio)
		elenco.append_array(_tutti(figlio))
	return elenco
