class_name Corpo
extends Node3D

## La porta dei concorrenti: il corpo tuo e dei cinque avversari, visto da chi lo usa (tappa 8, blocco D).
##
## Qui c'è quello che vale per un corpo qualunque: chi è chi, il ritmo delle animazioni, il contorno, il radar, il
## fantasma, i puntini, l'anello a terra. **Il corpo e come si muove stanno in `Umano`** (tappa 19). Prima ci sono stati
## gli umani di Quaternius (tappa 8), i Kenney a cartone (tappa 11) e i pupazzi coi caschi (tappa 18): usciti tutti.
##
## Non tocca la fisica né le regole: chi lo porta resta una capsula per il motore, e il dardo continua a partire dalla
## canna di sempre. Cambia solo cosa si vede.

## **Chi è chi.** I due colori della squadra: lo zaino, la targhetta, le particelle. Il
## contorno lime dice «avversario», il corpo dice **quale**. Le tute evitano i tre
## colori che parlano — l'arancio del dardo, il ciano delle sponde, il lime del contorno — e
## il viola dell'arena. *Scelte di lavorazione del 03/10/2026, rifacibili.*
const PERSONAGGI := {
	"TU": {"tuta": Color("1f55f2"), "secondo": Color("ffd23a")},
	"BRACE": {"tuta": Color("d3182e"), "secondo": Color("1e1b24")},
	"QUARZO": {"tuta": Color("0b8a58"), "secondo": Color("bdf2d5")},
	"LAMPO": {"tuta": Color("ffc81c"), "secondo": Color("201d26")},
	"NEBBIA": {"tuta": Color("f25fae"), "secondo": Color("ffd6ea")},
	"TORO": {"tuta": Color("2a2733"), "secondo": Color("eedbaf")},
	"CORVO": {"tuta": Color("6a35e0"), "secondo": Color("17131f")},
	"GELO": {"tuta": Color("e6eff8"), "secondo": Color("2f86e0")},
	"DUNA": {"tuta": Color("f2dca8"), "secondo": Color("fffaf0")},
	"MOSTO": {"tuta": Color("a88ae6"), "secondo": Color("56102f")},
}

## **I quattro in più del castello grande** (tappa 24, 29/12/2026) hanno casco e colori loro (`umano-<nome>.glb` e `corpo-<nome>.png` in
## `assets/castello24/divise`, li fa `divise.py`), fatti sul corpo di un altro: la trama della stoffa e lo scoppio sono ancora i suoi. Il casco grande di «FUORI!» è il loro (`caschi_grandi.py`).
const FATTI_SU := {"CORVO": "TORO", "GELO": "QUARZO", "DUNA": "LAMPO", "MOSTO": "NEBBIA"}

## **Le due squadre della prova in dodici** (tappa 26, pezzo 1): blu e arancio, sei e sei, con chi gioca fra i blu. Le divise sono quelle di sempre,
## tinte dallo shader del castello (`SQUADRE`, `umano_castello.gdshader`): nessuna immagine in più. `DIVISA`: di che squadra è ognuno, e quanto è
## chiara la sua stoffa colorata, così chi ha la tuta nera e chi ce l'ha bianca escono dello stesso colore. TU ha già il suo blu.
const SQUADRE: Array[Color] = [Color("2a62ff"), Color("f24a14")]
const DIVISA := {"QUARZO": [0, 0.14], "NEBBIA": [0, 0.30], "CORVO": [0, 0.25], "GELO": [0, 0.65],
	"BRACE": [1, 0.17], "LAMPO": [1, 0.24], "TORO": [1, 0.16], "DUNA": [1, 0.95], "MOSTO": [1, 0.48]}
## I due che entrano in più, e di chi hanno corpo, casco e scoppio; e **STELLA**, che ha la divisa di sempre di chi gioca: entra al posto di chi
## gli si è scelto (`scelto`, `Arena.nomi_per`), così lo stesso personaggio non è mai in campo due volte e di pelli non ce n'è una in più.
const STELLA := "STELLA"
const PRESTATI := {"ONDA": "QUARZO", "RAME": "LAMPO", STELLA: "TU"}
## **I colori dei segni A SQUADRE** (tappa 26, pezzo 4): contorno, anello, nome, barra, punteggio. Gli stessi due della divisa, più chiari, perché stanno sopra
## alla pietra e non al sole. Il lime degli avversari qui non c'è: chi è arancio è contro di te.
const SEGNI: Array[Color] = [Color("4da0ff"), Color("ff5a26")]

## L'altezza della capsula del giocatore e dell'avversario, che è quella dei colpi: 1,8 metri per tutti. I corpi vanno da
## 1,65 a 1,88 (`Umano.STATURA`), e casco e ornamenti stanno fuori apposta.
const ALTEZZA_CORPO := 1.8

## Chi gioca vede il suo blaster solo se la canna non è girata dall'altra parte: quando non
## tira la tiene in su, e la abbassa sulla mira al colpo. Per quanto resta giù (secondi).
const TIENE_LA_MIRA := 0.55

## Il rinculo dello sparo (secondi).
const RINCULO := 0.20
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
## Chi gioca dagli occhi del suo corpo vede solo l'ombra per terra (tappa 25): si anima un fotogramma sì e uno no, come chi è a venti metri.
var solo_ombra := false

## **Modelli e blaster, letti una volta per tutto il gioco**
## (tappa 9). Con `load` restavano in memoria solo finché qualcuno li usava: chiuso
## l'ingresso si buttavano, e il primo avversario in campo li rileggeva. E con loro se ne
## andavano i loro shader, da ricompilare.
static var _letti := {}


static func _leggi(percorso: String) -> Resource:
	if not _letti.has(percorso):
		_letti[percorso] = load(percorso)
	return _letti[percorso]


## Di chi è il corpo che si vede, e come si chiama in partita chi lo porta: chi gioca è sempre «TU», qualunque corpo abbia scelto.
var chi := "BRACE"
var concorrente := "BRACE"
## È il corpo di chi gioca: tiene la canna in su, e da vicino si disegna intero.
var tuo := false

var _modello: Node3D
var _scheletro: Skeleton3D
var _albero: AnimationTree
## Quello che le animazioni non sanno: piedi fermi, busto che mira, mani sul lanciadardi.
var _torsione: Assetto
var _blaster: Node3D
## Fra chi porta il corpo e il modello: è lui che si piega e si schiaccia.
var _perno: Node3D
var _scossa := 0.0
var _verso_scossa := Vector3.BACK
var _rinculo := 0.0
var _in_volo_da := 0.0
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
## Le copie di una pelle comune (`Umano.pelle_di`) che ha solo questo corpo, e di quale: chi cambia quella (`AltoLivello`: il sole, le ombre,
## lo shader) deve cambiare anche loro, o restano com'erano il giorno della copia. `_copie_piene` sono quelle non a puntini.
var _copie := {}
var _copie_piene := {}
## Il FANTASMA: i materiali veri dei pezzi, messi da parte finché il corpo è un velo.
var _materiali_veri := {}
## Da quanto non tira.
var _da_quando_non_tira := INF
## Il modello è scalato di `_scala`, e le crescite dei materiali (contorno, sagoma) stanno
## nello spazio del modello: si dividono per lei.
var _scala := 1.0


static func crea(nome: String, in_vetrina := false) -> Corpo:
	var corpo := Umano.new()
	corpo.concorrente = nome
	corpo.chi = corpo_di(nome)
	corpo.tuo = nome == "TU" or in_vetrina
	corpo.name = "Corpo"
	corpo._costruisci()
	return corpo


## Di chi è il corpo che porta quel nome: il suo, se ce l'ha. Chi gioca, «TU», ha quello che ha scelto.
static func corpo_di(nome: String) -> String:
	if nome == "TU":
		return scelto(Arena.mappa)
	nome = PRESTATI.get(nome, nome)
	return nome if PERSONAGGI.has(nome) else "BRACE"


## **Il personaggio di chi gioca** in quella mappa (2/01/2027): quello scelto nei Personaggi. Con le divise di squadra è sempre «TU», che è blu.
## È solo quello che si vede: misura, velocità e bersaglio restano della capsula (`Giocatore`), uguale per tutti.
static func scelto(mappa: String) -> String:
	return "TU" if Mappe.in_divisa(mappa) else Preferenze.personaggio()


## I colori della squadra di un concorrente: servono a chi disegna intorno a lui
## (la targhetta col nome, le particelle del colpo).
static func colore_di(nome: String) -> Color:
	if DIVISA.has(corpo_di(nome)) and Mappe.in_divisa(Arena.mappa):
		return SQUADRE[squadra_di(nome)]
	return PERSONAGGI[corpo_di(nome)]["tuta"]


## Di che squadra è chi porta quel nome: 0 blu, come chi gioca, 1 arancio.
static func squadra_di(nome: String) -> int:
	var suo := corpo_di(nome)
	return int(DIVISA[suo][0]) if DIVISA.has(suo) else 0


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
		return 2 if solo_ombra else 1
	return 2 if distanza < RITMO_MEDIO else 3


# ------------------------------------------------------------------ comandi

## Il corpo segue chi lo porta: velocità nel mondo, piedi a terra o no, e la
## pendenza della mira (positiva in su, in radianti). Si chiama una volta per
## fotogramma.
func aggiorna(_velocita: Vector3, _a_terra: bool, _pendenza: float, _delta: float) -> void:
	pass


## Lo sparo: il blaster scalcia, il busto va indietro con lui e dalla bocca esce uno sbuffo d'aria (non per chi gioca dagli occhi: lo
## sbuffo è alla bocca delle sue `Braccia`).
func spara(_con_lo_sbuffo := true, _quanto := 0.0) -> void:
	pass


## Parte un balzo da quella parte (nel mondo).
func schiva(_verso: Vector3) -> void:
	pass


## Di quanto i piedi stanno sotto al piano su cui si cammina, sulle scale.
func sotto_il_piano() -> float:
	return 0.0


## Il colpo incassato: qui si segna da che parte arriva. Schizzo e scoppio li mette il dardo (`Scintille`).
func colpito(da: Object = null) -> void:
	_verso_scossa = Vector3.BACK
	if da is Node3D:
		var via := global_position - (da as Node3D).global_position
		via.y = 0.0
		if via.length_squared() > 0.001:
			_verso_scossa = (global_transform.basis.orthonormalized().inverse() * via).normalized()


func _molleggia(_delta: float) -> void:
	pass


## Chi è protetto si schiarisce di tanto, da zero a uno (`Giocatore._mostra_la_protezione`).
func al_riparo(quanto: float) -> void:
	for coda in ["", "_rada"]:
		var pelle: ShaderMaterial = Umano._pelli.get(chi + coda)
		if pelle != null:
			pelle.set_shader_parameter(&"chiaro", quanto)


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
	return global_position + Vector3(0, 1.4, 0)


## La punta della canna nello spazio del blaster: il mezzo dei vertici più avanti (nel file
## la canna guarda verso +Z).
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
## 2,2 m dalla camera (`SPARISCE`), e mezzo metro oltre è pieno. È lo stesso puntinato dei muri (`Arena._sfuma_da_vicino`),
## su una copia dei suoi materiali: chi non ci si trova mai tiene i suoi, che non scartano pixel. La copia non
## ha contorno.
const SPARISCE := 2.2

func dirada(quanto: float) -> void:
	if e_fantasma() or _modello == null:
		return
	if quanto <= 0.0:
		for pezzo: MeshInstance3D in _pieni:
			pezzo.material_override = _pieni[pezzo]
		_pieni.clear()
		return
	for pezzo: MeshInstance3D in _radi:
		(_radi[pezzo] as ShaderMaterial).set_shader_parameter(&"sparisce", SPARISCE * quanto)
		if not _pieni.has(pezzo):
			_pieni[pezzo] = pezzo.material_override
			pezzo.material_override = _radi[pezzo]


## Le copie a puntini. Quelle del corpo di chi gioca hanno un gemello spento, così l'ingresso ne scalda lo
## shader con tutto il resto; gli avversari usano lo stesso, e non ne hanno bisogno.
func prepara_a_diradarsi(coi_gemelli := false) -> void:
	for nodo in _tutti(_modello):
		var pezzo := nodo as MeshInstance3D
		if pezzo != null:
			# Solo di questo corpo: quanto è rado lo decide la camera che ha addosso lui.
			_radi[pezzo] = _una_copia(Umano.pelle_di("TU" if _e_blaster(pezzo) else chi, true), true)
	for pezzo: MeshInstance3D in _radi if coi_gemelli else {}:
		var gemello := MeshInstance3D.new()
		gemello.mesh = pezzo.mesh
		gemello.material_override = _radi[pezzo]
		gemello.visible = false
		add_child(gemello)


func _una_copia(pelle: Material, rada := false) -> Material:
	var sua := pelle.duplicate() as Material
	_copie[sua] = pelle
	if not rada:
		_copie_piene[sua] = pelle
	return sua


## Le sue copie, ognuna con la pelle da cui viene; con `addosso` solo quelle che servono adesso.
func copie(addosso := false) -> Dictionary:
	return _copie_piene if addosso and _pieni.is_empty() else _copie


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
			pezzo.material_override = _una_copia(pezzo.get_active_material(0))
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
	return tuo


func _costruisci() -> void:
	pass


## **L'anello a terra** (tappa 14): un cerchio piatto sotto i piedi, lime sotto ogni
## avversario e bianco sotto chi gioca. Da lontano un avversario era una figurina contro
## le rocce: l'anello dice «qui c'è qualcuno» prima che si legga il corpo. Senza luce e
## senza ombra, lo stesso tipo di pelle degli anelli del rimbalzo: niente da compilare.
##
## `a_pezzi`: quattro archi invece di un cerchio intero. A SQUADRE lo portano gli avversari, così si distinguono dai compagni anche senza il colore.
static func anello_a_terra(colore: Color, a_pezzi := false) -> MeshInstance3D:
	if _forma_anello == null:
		_forma_anello = TorusMesh.new()
		_forma_anello.inner_radius = 0.66
		_forma_anello.outer_radius = 0.86
		_forma_anello.rings = 28
		_forma_anello.ring_segments = 4
	var pelle := StandardMaterial3D.new()
	pelle.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pelle.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pelle.albedo_color = Disegno.velo(Color(colore.r, colore.g, colore.b, 0.92))
	pelle.disable_receive_shadows = true
	var anello := MeshInstance3D.new()
	anello.name = "AnelloATerra"
	anello.mesh = _anello_a_pezzi() if a_pezzi else _forma_anello
	anello.material_override = pelle
	anello.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	anello.scale = Vector3(1.0, 0.12, 1.0)
	anello.position = Vector3(0.0, 0.035, 0.0)
	return anello


static var _forma_anello: TorusMesh = null
static var _forma_a_pezzi: ArrayMesh = null


## I triangoli dell'anello intero, senza quelli di quattro fette; un poco più largo, perché è vuoto a metà.
static func _anello_a_pezzi() -> ArrayMesh:
	if _forma_a_pezzi != null:
		return _forma_a_pezzi
	var intero := _forma_anello.get_mesh_arrays()
	var punti: PackedVector3Array = intero[Mesh.ARRAY_VERTEX]
	var facce: PackedInt32Array = intero[Mesh.ARRAY_INDEX]
	var tenute := PackedInt32Array()
	for i in range(0, facce.size(), 3):
		var mezzo := (punti[facce[i]] + punti[facce[i + 1]] + punti[facce[i + 2]]) / 3.0
		if fposmod(atan2(mezzo.z, mezzo.x), TAU / 4.0) < TAU / 4.0 * 0.66:
			tenute.append_array(facce.slice(i, i + 3))
	for i in punti.size():
		punti[i] *= Vector3(1.08, 1.0, 1.08)
	intero[Mesh.ARRAY_VERTEX] = punti
	intero[Mesh.ARRAY_INDEX] = tenute
	_forma_a_pezzi = ArrayMesh.new()
	_forma_a_pezzi.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, intero)
	return _forma_a_pezzi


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
	materiale.albedo_color = Disegno.velo(colore)
	materiale.cull_mode = BaseMaterial3D.CULL_FRONT
	materiale.grow = true
	materiale.grow_amount = 0.055
	# A uno non fa niente: lo usa il contorno degli avversari (`dietro_di`), e così lo shader resta uno per tutti.
	materiale.use_z_clip_scale = true
	materiale.z_clip_scale = 1.0
	materiale.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiale.disable_receive_shadows = true
	return materiale


## **Il contorno gira attorno al corpo, non dentro.** Un umano ha tante protezioni staccate, e attorno a ognuna usciva un
## filo lime. Il contorno si disegna trenta centimetri più lontano di dov'è, senza muoversi sullo schermo: il corpo gli
## sta davanti dappertutto, e resta solo quello che esce dalla sagoma. Va detto a ogni fotogramma, dipende dalla distanza.
## Provato anche con lo stencil (26/12/2026), più preciso: ma in Compatibility accende la passata di profondità per tutta
## la scena, 80 disegni e 9 shader in più.
const DIETRO := 0.30

static func dietro_di(camera: Camera3D, distanza: float) -> float:
	var n := camera.near
	var f := camera.far
	var d := maxf(distanza, n * 2.0)
	var qui := n * (f - d) / (d * (f - n))
	var la := n * (f - d - DIETRO) / ((d + DIETRO) * (f - n))
	return (1.0 - la) / (1.0 - qui)


## La pelle della sagoma del radar: senza luci, quasi piena, gonfiabile, e disegnata
## solo dietro le cose (`radar`).
static func pelle_sagoma(colore: Color) -> StandardMaterial3D:
	var materiale := StandardMaterial3D.new()
	materiale.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiale.albedo_color = Disegno.velo(Color(colore.r, colore.g, colore.b, 0.8))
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
