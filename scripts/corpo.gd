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
## - porta **la divisa della lega dei caschi** (tappa 18): casco, tuta, salvagente, zaino col
##   numero e il nome. È tutto nella mesh del corpo, con una texture sola per tutti e sei.
##
## Non tocca la fisica né le regole: chi lo porta resta una capsula per il motore,
## e il dardo continua a partire dalla canna di sempre. Cambia solo cosa si vede.
##
## Tutto il materiale è libero (`assets/LICENZE.md`): corpi e animazioni Kenney (CC0), caschi,
## divise e blaster nostri (`ricerca-grezza/stato-2026-12-25/tappa18/passo4/attrezzi`).

const BLASTER := "res://assets/models/caschi/blaster.glb"

## **Chi è chi.** I due colori della squadra: lo zaino, la targhetta, le particelle. Il
## contorno lime dice «avversario», il corpo (`FACCE`) dice **quale**. Le tute evitano i tre
## colori che parlano — l'arancio del dardo, il ciano delle sponde, il lime del contorno — e
## il viola dell'arena. *Scelte di lavorazione del 03/10/2026, rifacibili.*
const PERSONAGGI := {
	"TU": {"tuta": Color("1f55f2"), "secondo": Color("ffd23a")},
	"BRACE": {"tuta": Color("d3182e"), "secondo": Color("1e1b24")},
	"QUARZO": {"tuta": Color("0b8a58"), "secondo": Color("bdf2d5")},
	"LAMPO": {"tuta": Color("ffc81c"), "secondo": Color("201d26")},
	"NEBBIA": {"tuta": Color("f25fae"), "secondo": Color("ffd6ea")},
	"TORO": {"tuta": Color("2a2733"), "secondo": Color("eedbaf")},
}

## L'altezza dei corpi del gioco (la capsula del giocatore e dell'avversario, che sono alte
## uguali); quella del modello nel suo file è `ALTEZZA_CARTONE`.
const ALTEZZA_CORPO := 1.8

## **I corpi a cartone** (tappa 11, blocco C2, 11/10/2026): i Kenney Mini Characters (CC0),
## testa grossa quanto il busto, faccia dipinta, sette ossa. Alti come la capsula, cioè 1,8
## metri, e larghi quasi il doppio di un corpo umano: a quindici metri si leggono come una
## sagoma, non come un bastone (Fable, `fable-c2.md`). Ognuno è scelto sui colori della sua
## tuta.
const CARTONE := "res://assets/models/caschi/"
const ALTEZZA_CARTONE := 0.6713
const SCALA := ALTEZZA_CORPO / ALTEZZA_CARTONE
## Dalla tappa 18 ognuno ha il casco che disegna il suo nome: stella, fiamma, saetta,
## cristallo, nuvola, corna. Sotto ci sono gli stessi corpi Kenney, con le stesse ossa.
const FACCE := {
	"TU": "casco-tu", "BRACE": "casco-brace", "QUARZO": "casco-quarzo",
	"LAMPO": "casco-lampo", "NEBBIA": "casco-nebbia", "TORO": "casco-toro",
}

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

## **Il colpo sul corpo e il rinculo** (tappa 18, passo 5): secondi e radianti.
const SCOSSA := 0.38
const PIEGA_COLPO := 0.45
const RINCULO := 0.20
const PIEGA_SPARO := 0.10
## Da quanto si vola prima che toccare terra sia un tonfo (secondi): un gradino non lo è.
const VOLO_DA_TONFO := 0.30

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

## La mesh di un concorrente, casco e zaino compresi. Senza le ossa sta com'è nel file, a braccia larghe:
## è il gonfiabile che scoppia quando si esce (`Scintille`).
static func mesh_di(nome: String) -> Mesh:
	var modello := (_leggi(CARTONE + String(FACCE[nome]) + ".glb") as PackedScene).instantiate()
	var mesh := (modello.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	modello.free()
	return mesh


var chi := "BRACE"

var _modello: Node3D
var _scheletro: Skeleton3D
var _albero: AnimationTree
var _torsione: Torsione
var _blaster: Node3D
## Fra chi porta il corpo e il modello: è lui che si piega e si schiaccia.
var _perno: Node3D
var _scossa := 0.0
var _verso_scossa := Vector3.BACK
var _rinculo := 0.0
var _in_volo_da := 0.0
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
## Le copie a puntini dei materiali, e quelli messi da parte mentre si usano (`dirada`).
var _radi := {}
var _pieni := {}
## Il FANTASMA: i materiali veri dei pezzi, messi da parte finché il corpo è un velo.
var _materiali_veri := {}
## Il blaster di chi gioca: 0 sulla mira, 1 in su; e da quanto non tira.
var _canna_su := 0.0
var _da_quando_non_tira := INF
## Il modello è scalato di `_scala`, e le crescite dei materiali (contorno, sagoma) stanno
## nello spazio del modello: si dividono per lei.
var _scala := 1.0


static func crea(nome: String) -> Corpo:
	# Chi è già umano (tappa 19) entra dalla stessa porta.
	var corpo: Corpo = Umano.new() if Umano.CHI.has(nome) else Corpo.new()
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
	if _scossa > 0.0 or _rinculo > 0.0:
		_molleggia(delta)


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
	if a_terra and _in_volo_da > VOLO_DA_TONFO:
		Scintille.tonfo(global_position)
	_in_volo_da = 0.0 if a_terra else _in_volo_da + delta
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


## Lo sparo: il blaster scalcia, il busto va indietro con lui e dalla bocca esce uno sbuffo d'aria.
func spara() -> void:
	if tiene_la_canna_in_su():
		_da_quando_non_tira = 0.0
		_punta_il_blaster(0.0)
	_albero.set("parameters/sparo/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	Scintille.sparo(bocca(), _blaster.global_transform.basis.z.normalized())
	_rinculo = 1.0


## Parte un balzo da quella parte (nel mondo). Il pupazzo si piega e basta, e lo piega chi lo porta; l'umano (`Umano`)
## ha le sue mosse.
func schiva(_verso: Vector3) -> void:
	pass


## Di quanto i piedi stanno sotto al piano su cui si cammina (`Umano`, sulle scale). I pupazzi stanno sul piano.
func sotto_il_piano() -> float:
	return 0.0


## Il colpo incassato: il corpo si schiaccia, si piega dalla parte opposta a chi ha tirato e torna
## molleggiando, come un gonfiabile preso a pugni. Schizzo e scoppio li mette il dardo (`Scintille`).
func colpito(da: Object = null) -> void:
	_scossa = SCOSSA
	_verso_scossa = Vector3.BACK
	if da is Node3D:
		var via := global_position - (da as Node3D).global_position
		via.y = 0.0
		if via.length_squared() > 0.001:
			_verso_scossa = (global_transform.basis.orthonormalized().inverse() * via).normalized()


## La molla del colpo e il contraccolpo dello sparo, sul perno ai piedi: non toccano la mira, che il
## gioco misura dalla canna sua, né la capsula.
func _molleggia(delta: float) -> void:
	_scossa = maxf(_scossa - delta, 0.0)
	_rinculo = maxf(_rinculo - delta / RINCULO, 0.0)
	var t := 1.0 - _scossa / SCOSSA
	var forza := exp(-3.6 * t) if _scossa > 0.0 else 0.0
	var schiaccia := forza * cos(t * TAU * 1.6)
	var piega := forza * cos(t * TAU * 0.9) * PIEGA_COLPO
	var alto := 1.0 - 0.27 * schiaccia
	if tiene_la_canna_in_su():
		# Chi gioca si ha davanti: allungato o piegato indietro, il suo casco finiva sopra il mirino.
		alto = minf(alto, 1.0)
		piega *= 0.4
	var asse := Vector3.UP.cross(_verso_scossa).normalized()
	var busto := Basis(asse, piega) * Basis(Vector3.RIGHT, PIEGA_SPARO * _rinculo * _rinculo)
	_perno.basis = busto * Basis.from_scale(Vector3(1.0 + 0.22 * schiaccia, alto, 1.0 + 0.22 * schiaccia))
	_punta_il_blaster(_canna_su)


## Il lampeggio dell'immunità, acceso e spento da chi la conta: il corpo sparisce e ricompare. Mentre
## accusa il colpo no: partiva dal corpo spento, e la botta non si vedeva.
func lampeggia(acceso: bool) -> void:
	if _modello != null:
		_modello.visible = not acceso or _scossa > 0.0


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
		# Il filo sopra il contorno acceso, sempre: a pari distanza l'ordine lo decideva il caso.
		filo.render_priority = 1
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
	dirada(0.0)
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


## **Il corpo a puntini** (tappa 18, passo 7): quando la camera di chi gioca gli finisce addosso, il corpo si
## consuma da vicino a lontano invece di sparire di colpo. 0 è pieno; con 1 sparisce quello che sta a meno di
## 2,2 m dalla camera, e mezzo metro oltre è pieno. È lo stesso puntinato dei muri (`Arena._sfuma_da_vicino`),
## su una copia dei suoi materiali: chi non ci si trova mai tiene i suoi, che non scartano pixel. La copia non
## ha contorno.
func dirada(quanto: float) -> void:
	if e_fantasma() or _modello == null:
		return
	if quanto <= 0.0:
		for pezzo: MeshInstance3D in _pieni:
			pezzo.material_override = _pieni[pezzo]
		_pieni.clear()
		return
	for pezzo: MeshInstance3D in _radi:
		var rado := _radi[pezzo] as BaseMaterial3D
		rado.distance_fade_min_distance = 2.2 * quanto
		rado.distance_fade_max_distance = 2.2 * quanto + 0.5
		if not _pieni.has(pezzo):
			_pieni[pezzo] = pezzo.material_override
			pezzo.material_override = rado


## Le copie a puntini. Quelle del corpo di chi gioca hanno un gemello spento, così l'ingresso ne scalda lo
## shader con tutto il resto; gli avversari usano lo stesso, e non ne hanno bisogno.
func prepara_a_diradarsi(coi_gemelli := false) -> void:
	for nodo in _tutti(_modello):
		var pezzo := nodo as MeshInstance3D
		if pezzo == null or not (pezzo.get_active_material(0) is BaseMaterial3D):
			continue
		var rado := pezzo.get_active_material(0).duplicate() as BaseMaterial3D
		rado.next_pass = null
		rado.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
		_radi[pezzo] = rado
	for pezzo: MeshInstance3D in _radi if coi_gemelli else {}:
		var gemello := MeshInstance3D.new()
		gemello.mesh = pezzo.mesh
		gemello.material_override = _radi[pezzo]
		gemello.visible = false
		add_child(gemello)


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
	# Da fantasma il materiale del pezzo è il velo, e a puntini è la copia: le passate sono di quello vero.
	var materiale: Material = _materiali_veri.get(pezzo, _pieni.get(pezzo, pezzo.material_override))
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
	# Il calcio dello sparo: indietro lungo la canna, muso in su, e si accorcia come una cosa di gomma.
	var calcio := _rinculo * _rinculo
	var dritto := Basis(mira.slerp(su, smoothstep(0.0, 1.0, quanto)))
	_blaster.transform = Transform3D(dritto * Basis(Vector3.RIGHT, -0.62 * calcio) * Basis.from_scale(
			Vector3(1.0 + 0.22 * calcio, 1.0 + 0.22 * calcio, 1.0 - 0.26 * calcio) * MISURA_BLASTER_CARTONE),
			PRESA_CARTONE - dritto.z * 0.11 * calcio)


func _costruisci() -> void:
	var file: String = FACCE.get(chi, FACCE["BRACE"])
	_modello = (_leggi(CARTONE + file + ".glb") as PackedScene).instantiate()
	# Nel file guarda verso +Z; da noi avanti è −Z.
	_modello.rotation.y = PI
	_scala = SCALA
	_modello.scale = Vector3.ONE * _scala
	_perno = Node3D.new()
	_perno.name = "Perno"
	add_child(_perno)
	_perno.add_child(_modello)
	_scheletro = _modello.find_child("Skeleton3D", true, false) as Skeleton3D

	var attacco := BoneAttachment3D.new()
	attacco.bone_name = "arm-right"
	attacco.name = "Mano"
	_scheletro.add_child(attacco)
	_blaster = (_leggi(BLASTER) as PackedScene).instantiate()
	_punta_il_blaster(1.0 if tiene_la_canna_in_su() else 0.0)
	attacco.add_child(_blaster)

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
