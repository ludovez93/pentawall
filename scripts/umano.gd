class_name Umano
extends Corpo

## **Un concorrente umano** (tappa 19): un atleta con casco e tuta, dietro la porta di `Corpo`.
##
## I sei corpi stanno **sullo stesso scheletro**: 22 ossa che si muovono, le stesse giunture (cambia solo la larghezza
## delle spalle) e una scala sola a testa, `STATURA`. Perciò i movimenti sono un file per tutti (`umano-movimenti.glb`),
## il lanciadardi pure (`lanciadardi.glb`), e ogni corpo è una mesh con la sua fotografia. Li fanno gli attrezzi di
## `ricerca-grezza/stato-2026-12-25/tappa19/attrezzi-s3`.
##
## **Il passo va con la strada fatta, non col tempo.** Ogni andatura è lunga un giro di passi, e il gioco porta avanti il
## giro di quanti metri il corpo ha fatto davvero (`_strada_del_giro`): il piede a terra scorre indietro esattamente
## quanto il corpo va avanti. Quello che resta — partenze, frenate, curve, giri sul posto — lo aggiusta `Assetto`,
## che tiene fermo il piede dove ha toccato.

const UMANI := "res://assets/models/umani/"
## Chi è chi: il file del corpo e della sua fotografia.
const CHI := {"TU": "umano-tu", "BRACE": "umano-brace", "QUARZO": "umano-quarzo", "LAMPO": "umano-lampo",
	"NEBBIA": "umano-nebbia", "TORO": "umano-toro",
	"CORVO": "umano-corvo", "GELO": "umano-gelo", "DUNA": "umano-duna", "MOSTO": "umano-mosto"}
## I quattro in più del castello grande stanno a parte: la forma, e la fotografia che è già quella consumata di lì. Dal 2/01/2027 nella pagina ci sono da subito,
## perché si possono scegliere in ogni mappa.
const DIVISE := "res://assets/castello24/divise/"
## Quanto è alto ognuno rispetto a TU (1,79 m senza casco), come nella tavola: `pose_sei.py`.
const STATURA := {"TU": 1.0, "BRACE": 0.95, "QUARZO": 0.985, "LAMPO": 1.05, "NEBBIA": 0.92, "TORO": 1.04,
	"CORVO": 1.04, "GELO": 0.985, "DUNA": 1.05, "MOSTO": 0.92}

## Le tre andature cotte: a che velocità sono state disegnate (m/s) e quanti metri fa un giro di passi, in avanti
## e all'indietro (`passi.py`: se cambiano là, cambiano qui).
const VELOCI := [2.0, 4.4, 7.62]
const GIRO_AVANTI := [1.8, 2.728, 3.9624]
const GIRO_INDIETRO := [1.6, 2.376, 3.3528]
const NOMI := ["passo", "corsetta", "corsa"]
## Dove sta ogni direzione nel piano della marcia (x a sinistra, y avanti).
const DIREZIONI_AVANTI := {"a0": 0.0, "asx45": 45.0, "asx90": 90.0, "adx45": -45.0, "adx90": -90.0}
const DIREZIONI_INDIETRO := {"i180": 180.0, "isx135": 135.0, "isx90": 90.0, "idx135": -135.0, "idx90": -90.0}

## Oltre questo angolo dalla mira si corre all'indietro; sotto il secondo si torna a correre in avanti.
const SI_VOLTA := deg_to_rad(118.0)
const TORNA := deg_to_rad(98.0)
## Fermo, il busto gira da solo fin qui; poi si spostano anche i piedi.
const GIRA_COI_PIEDI := deg_to_rad(40.0)
const GIRO_SUL_POSTO := 0.34     ## secondi
const BALZO := 0.34              ## secondi
## Un avversario si disegna tre volte (corpo, filo, contorno): cinque interi a sei metri sono duecentomila triangoli. Passano
## subito a quella da settemila e fra i cinque e i sei metri a quella da quattromila, che prima arrivava a dieci (misurato a 1748
## punti di larghezza; a schermo pieno del telefono succede una volta e mezza più in là): nella stessa posa lo scambio non si vede.
const VERSIONE_LEGGERA := 0.15
## L'altezza della canna di chi gioca: in guardia quando non tira (`TIENE_LA_MIRA`), in mira al colpo.
const VA_IN_MIRA := 22.0         ## 1/s: tre fotogrammi
const TORNA_IN_GUARDIA := 4.5

var _assetto: Assetto
var _giro := 0.0                 ## a che punto è il giro dei passi, 0-1
var _muove := 0.0                ## 0 fermo, 1 in marcia
var _indietro := false
var _posto_marcia := Vector2(0, 2)   ## la marcia che si vede: quella vera, lisciata
var _verso_marcia := 0.0         ## 0 avanti, 1 all'indietro, lisciato
var _ritardo := 0.0              ## di quanto le gambe sono girate rispetto alla mira (radianti, + a sinistra)
var _mira_di_prima := INF
var _passo_giro := -1.0
var _ritardo_iniziale := 0.0
var _vel_di_prima := Vector3.ZERO
var _spinta := Vector3.ZERO
var _balzo := -1.0
var _verso_balzo := Vector2.ZERO
var _in_balzo := 0.0
var _caduta := 0.0
var _tonfo := 0.0                ## quanto forte si è atterrati, 0-1
var _da_terra := 10.0            ## secondi dall'atterraggio
var _gesto := &""
var _eta_gesto := 0.0
var _in_gesto := 0.0
var _esulta_da := 0.0            ## da dove ricomincia l'esultanza, dopo il salto (secondi)
var _nodo_gesto: AnimationNodeAnimation
var _in_mira := 1.0


## La pelle di un umano: una sola fotografia, coi colori e, nell'alfa, quanto è opaco ogni punto (casco e visiera
## lucidi, stoffa no). Una per personaggio, per tutto il gioco; `rada` è la stessa a puntini.
static var _pelli := {}

## Nel castello di prova la pelle prende il sole e l'ombra delle mura (`AltoLivello`): qui stanno i due shader di là, vuoti altrove.
static var _altre := [null, null]


static func cambia_pelle(piena: Shader, rada: Shader) -> void:
	_altre = [piena, rada]
	for chiave: String in _pelli:
		var e_rada := chiave.ends_with("_rada")
		var sua: Shader = _altre[int(e_rada)]
		(_pelli[chiave] as ShaderMaterial).shader = sua if sua != null else _leggi(UMANI + ("umano_rado.gdshader" if e_rada else "umano.gdshader"))
		if sua == null:
			(_pelli[chiave] as ShaderMaterial).set_shader_parameter(&"pelle", _leggi(_fotografia(chiave.trim_suffix("_rada"))))


static func pelli() -> Array:
	return _pelli.values()


static func _fotografia(nome: String) -> String:
	return DIVISE + "corpo-%s.png" % nome.to_lower() if Corpo.FATTI_SU.has(nome) else UMANI + String(CHI[nome]) + ".png"


static func pelle_di(nome: String, rada := false) -> ShaderMaterial:
	var chiave := nome + ("_rada" if rada else "")
	if not _pelli.has(chiave):
		var m := ShaderMaterial.new()
		m.shader = _leggi(UMANI + ("umano_rado.gdshader" if rada else "umano.gdshader"))
		m.set_shader_parameter(&"pelle", _leggi(_fotografia(nome)))
		m.set_shader_parameter(&"cielo", _leggi(UMANI + "riflesso.png"))
		if _altre[int(rada)] != null:
			m.shader = _altre[int(rada)]
		_pelli[chiave] = m
	return _pelli[chiave]


## **In memoria restano solo questi** (2/01/2027): degli altri se ne vanno forma, fotografia, pelli e braccia. Lo chiede l'ingresso prima di preparare
## un'arena e quando si chiude la vetrina dei personaggi: guardarli tutti non deve pesare sulla partita. Chi serve di nuovo si rilegge.
static func tieni_solo(quali: Array) -> void:
	for nome: String in CHI:
		if nome in quali:
			continue
		_pelli.erase(nome)
		_pelli.erase(nome + "_rada")
		_letti.erase(_fotografia(nome))
		_letti.erase((DIVISE if Corpo.FATTI_SU.has(nome) else UMANI) + String(CHI[nome]) + ".glb")
		Braccia._forme.erase(nome)


## I movimenti di tutti, coi dati della presa scritti da chi li ha cotti (`corpi_nudi.py`).
static var _movimenti: AnimationLibrary = null
static var _presa := {}

static func _leggi_i_movimenti() -> void:
	if _movimenti != null:
		return
	var file := (_leggi(UMANI + "umano-movimenti.glb") as PackedScene).instantiate()
	for nodo in _tutti(file):
		if nodo.has_meta(&"extras") and (nodo.get_meta(&"extras") as Dictionary).has("impugna_l"):
			_presa = nodo.get_meta(&"extras")
	_movimenti = (file.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).get_animation_library(&"")
	for nome in _movimenti.get_animation_list():
		# Girano in tondo il fermo e le andature; salti, balzi e gesti si fanno una volta.
		if nome == &"fermo" or String(nome).get_slice("_", 0) in NOMI:
			_movimenti.get_animation(nome).loop_mode = Animation.LOOP_LINEAR
	if _presa.is_empty():
		push_error("umano-movimenti: mancano i dati della presa")
	file.free()


## Il lanciadardi, uno per tutti: la forma del suo file con la fotografia di TU, che in campo c'è sempre.
static func lanciadardi() -> MeshInstance3D:
	var file := (_leggi(UMANI + "lanciadardi.glb") as PackedScene).instantiate()
	var pezzo := MeshInstance3D.new()
	pezzo.name = "Lanciadardi"
	for nodo in _tutti(file):
		if nodo is MeshInstance3D:
			pezzo.mesh = (nodo as MeshInstance3D).mesh
	pezzo.set_surface_override_material(0, pelle_di("TU"))
	file.free()
	return pezzo


# ------------------------------------------------------------------ costruzione

func _costruisci() -> void:
	_leggi_i_movimenti()
	_modello = (_leggi((DIVISE if Corpo.FATTI_SU.has(chi) else UMANI) + String(CHI[chi]) + ".glb") as PackedScene).instantiate()
	# Nel file guarda verso +Z; da noi avanti è −Z.
	_modello.rotation.y = PI
	_scala = STATURA[chi]
	_modello.scale = Vector3.ONE * _scala
	_perno = Node3D.new()
	_perno.name = "Perno"
	add_child(_perno)
	_perno.add_child(_modello)
	_scheletro = _modello.find_children("*", "Skeleton3D", true, false)[0]
	for nodo in _modello.find_children("*", "MeshInstance3D", true, false):
		(nodo as MeshInstance3D).set_surface_override_material(0, pelle_di(chi))
		if not tiene_la_canna_in_su():
			(nodo as MeshInstance3D).lod_bias = VERSIONE_LEGGERA
	var mano := BoneAttachment3D.new()
	mano.name = "Mano"
	mano.bone_name = "hand_r"
	_scheletro.add_child(mano)
	var q: Array = _presa["arma_giro"]
	var p: Array = _presa["arma_posto"]
	_blaster = lanciadardi()
	_blaster.transform = Transform3D(Basis(Quaternion(q[0], q[1], q[2], q[3]).normalized()), Vector3(p[0], p[1], p[2]))
	mano.add_child(_blaster)
	_albero_degli_umani(_movimenti)

	_assetto = Assetto.new()
	_assetto.name = "Assetto"
	_scheletro.add_child(_assetto)
	_torsione = _assetto
	_assetto.prepara(_scheletro, _presa)
	_esulta_da = float(_presa.get("esulta_da", 0.0))
	# Albero e scheletro vanno avanti solo quando lo dice il ritmo (`_process`).
	_scheletro.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	_in_mira = 0.0 if tiene_la_canna_in_su() else 1.0


## L'albero delle animazioni:
##
##     marcia avanti ┐
##     marcia indietro ┴ verso ─ giro (la strada fatta) ┐
##     fermo ──────────────────────────────────────────┴ muove ┐
##     volo (su · apice · giù, da fermo o in corsa) ────────────┴ aria ┐
##     balzo (quattro versi) ─────────────────────────────────────────┴ schivata ┐
##     gesto (esultanza, eliminazione) ───────────────────────────────────────────┴ gesto
func _albero_degli_umani(libreria: AnimationLibrary) -> void:
	_albero = AnimationTree.new()
	_albero.name = "Animazioni"
	_albero.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_albero.add_animation_library(&"", libreria)
	_modello.add_child(_albero)
	var r := AnimationNodeBlendTree.new()
	r.add_node(&"avanti", _marcia(DIREZIONI_AVANTI))
	r.add_node(&"indietro", _marcia(DIREZIONI_INDIETRO))
	r.add_node(&"verso", AnimationNodeBlend2.new())
	r.connect_node(&"verso", 0, &"avanti")
	r.connect_node(&"verso", 1, &"indietro")
	r.add_node(&"giro", AnimationNodeTimeSeek.new())
	r.connect_node(&"giro", 0, &"verso")
	r.add_node(&"fermo", _animazione("fermo"))
	r.add_node(&"muove", AnimationNodeBlend2.new())
	r.connect_node(&"muove", 0, &"fermo")
	r.connect_node(&"muove", 1, &"giro")

	var volo := AnimationNodeBlendSpace2D.new()
	volo.min_space = Vector2(-1, 0)
	volo.max_space = Vector2(1, 1)
	for k in 2:
		for q in [["su", 1.0], ["apice", 0.0], ["giu", -1.0]]:
			volo.add_blend_point(_animazione("aria_%s_%s" % [["fermo", "corsa"][k], q[0]]), Vector2(q[1], k), -1,
					StringName("%s%d" % [q[0], k]))
	r.add_node(&"volo", volo)
	r.add_node(&"aria", AnimationNodeBlend2.new())
	r.connect_node(&"aria", 0, &"muove")
	r.connect_node(&"aria", 1, &"volo")

	var balzo := AnimationNodeBlendSpace2D.new()
	for q in [["avanti", Vector2(0, 1)], ["sx", Vector2(1, 0)], ["dx", Vector2(-1, 0)], ["indietro", Vector2(0, -1)]]:
		balzo.add_blend_point(_animazione("schivata_" + q[0]), q[1], -1, StringName(q[0]))
	r.add_node(&"balzo", balzo)
	r.add_node(&"tempo_balzo", AnimationNodeTimeSeek.new())
	r.connect_node(&"tempo_balzo", 0, &"balzo")
	r.add_node(&"schivata", AnimationNodeBlend2.new())
	r.connect_node(&"schivata", 0, &"aria")
	r.connect_node(&"schivata", 1, &"tempo_balzo")

	_nodo_gesto = _animazione("esulta")
	r.add_node(&"quale_gesto", _nodo_gesto)
	r.add_node(&"tempo_gesto", AnimationNodeTimeSeek.new())
	r.connect_node(&"tempo_gesto", 0, &"quale_gesto")
	r.add_node(&"gesto", AnimationNodeBlend2.new())
	r.connect_node(&"gesto", 0, &"schivata")
	r.connect_node(&"gesto", 1, &"tempo_gesto")
	r.connect_node(&"output", 0, &"gesto")
	_albero.tree_root = r
	_albero.active = true


func _marcia(direzioni: Dictionary) -> AnimationNodeBlendSpace2D:
	var spazio := AnimationNodeBlendSpace2D.new()
	spazio.min_space = Vector2(-8, -8)
	spazio.max_space = Vector2(8, 8)
	for k in 3:
		for d: String in direzioni:
			var a := deg_to_rad(float(direzioni[d]))
			spazio.add_blend_point(_animazione("%s_%s" % [NOMI[k], d]), Vector2(sin(a), cos(a)) * float(VELOCI[k]), -1,
					StringName("%s_%s" % [NOMI[k], d]))
	return spazio


# ------------------------------------------------------------------ comandi

func aggiorna(velocita: Vector3, a_terra: bool, pendenza: float, delta: float) -> void:
	if delta <= 0.0:
		return
	if a_terra and _in_volo_da > VOLO_DA_TONFO:
		Scintille.tonfo(global_position)
	if a_terra and _in_volo_da > 0.12:
		_tonfo = clampf(_caduta / 6.5, 0.25, 1.0)
		_da_terra = 0.0
	_in_volo_da = 0.0 if a_terra else _in_volo_da + delta
	_caduta = 0.0 if a_terra else maxf(_caduta, -velocita.y)
	_da_terra += delta
	_da_quando_non_tira += delta
	var base := global_transform.basis.orthonormalized()
	var piano := Vector3(velocita.x, 0.0, velocita.z)
	var quanto := piano.length()

	_gira_le_gambe(base, piano, quanto, a_terra, delta)
	_modello.rotation.y = PI + _ritardo
	# Dallo spazio delle gambe: x a sinistra, y avanti.
	var gambe := base * Basis(Vector3.UP, _ritardo)
	var qui := gambe.inverse() * piano
	var marcia := Vector2(-qui.x, -qui.z)
	_marcia_avanti(marcia, quanto, a_terra, delta)
	_volo(velocita, marcia, quanto, a_terra, delta)
	_salta_di_lato(delta)
	_gesticola(delta)

	# L'accelerazione, lisciata: è lei che fa inclinare il corpo in partenza, in frenata e in curva.
	var acc := (piano - _vel_di_prima) / delta
	_vel_di_prima = piano
	if not a_terra or acc.length() > 90.0:
		acc = Vector3.ZERO
	_spinta = _spinta.lerp(acc, 1.0 - exp(-delta * 11.0))

	var a := _assetto
	var nel_corpo := gambe.inverse() * _spinta
	a.spinta = Vector3(-nel_corpo.x, 0.0, -nel_corpo.z)
	a.angolo = -_ritardo
	a.mira_su = pendenza
	var vuole := 1.0 if not tiene_la_canna_in_su() or _da_quando_non_tira < TIENE_LA_MIRA else 0.0
	_in_mira = move_toward(_in_mira, vuole, delta * (VA_IN_MIRA if vuole > _in_mira else TORNA_IN_GUARDIA))
	a.mira = smoothstep(0.0, 1.0, _in_mira)
	a.calcio = _rinculo * _rinculo
	a.fase = _giro
	a.corre = _muove * clampf(quanto / _scala / float(VELOCI[2]), 0.0, 1.0) * (-1.0 if _indietro else 1.0) * (1.0 - _in_aria)
	# Finito il balzo o il gesto i piedi si piantano subito dove si vedono, e tornano in guardia a passetti.
	# E chi tocca terra si pianta nello stesso fotogramma: a undici metri al secondo, un fotogramma sono venti centimetri.
	a.piedi = a_terra and (_balzo < 0.0 or _in_balzo < 0.3) and _gesto == &""
	a.fermo = _muove <= 0.0 and quanto < 0.1
	a.braccia = 1.0 - _in_gesto
	a.passo_giro = _passo_giro
	a.resta_da_girare = -_ritardo
	_accusa(a, base)
	_cerca_il_suolo(a, a_terra)


## Dove guardano le gambe. In marcia guardano la mira (le direzioni le fanno le animazioni); da fermo restano dove sono
## finché il busto ci arriva, poi girano con due passi. **Prima il busto, poi i piedi.**
func _gira_le_gambe(base: Basis, piano: Vector3, quanto: float, a_terra: bool, delta: float) -> void:
	var mira := base.get_euler().y
	if _mira_di_prima == INF:
		_mira_di_prima = mira
	var girato := wrapf(mira - _mira_di_prima, -PI, PI)
	_mira_di_prima = mira
	_ritardo = wrapf(_ritardo - girato, -PI, PI)
	if quanto > 0.6 or not a_terra or _in_gesto > 0.0:
		_passo_giro = -1.0
		# Fra il lato e l'indietro le gambe girano oltre, invece di mescolare una corsa avanti con una all'indietro.
		var qui := base.inverse() * piano
		var dove := atan2(-qui.x, -qui.z) if quanto > 0.6 else 0.0
		if a_terra:
			_indietro = absf(dove) > (TORNA if _indietro else SI_VOLTA)
		var oltre := 0.0
		if not _indietro and absf(dove) > PI * 0.5:
			oltre = dove - signf(dove) * PI * 0.5
		_ritardo = lerp_angle(_ritardo, oltre, 1.0 - exp(-delta * 13.0))
		return
	if _passo_giro < 0.0:
		if absf(_ritardo) > GIRA_COI_PIEDI or (absf(_ritardo) > 0.20 and absf(girato) < 0.002 and _muove < 0.05):
			_passo_giro = 0.0
			_ritardo_iniziale = _ritardo
		return
	_passo_giro += delta / GIRO_SUL_POSTO
	# Il bacino arriva a due terzi del passo; se intanto la mira continua a girare, le va dietro.
	_ritardo = lerp_angle(_ritardo, 0.0, 1.0 - exp(-delta * lerpf(4.0, 16.0, clampf(_passo_giro, 0.0, 1.0))))
	if _passo_giro >= 1.0:
		_passo_giro = -1.0


## Il giro dei passi avanza dei metri fatti, misurati sulle gambe di chi corre: chi è più piccolo ne fa di più.
func _marcia_avanti(marcia_vera: Vector2, quanto_vero: float, a_terra: bool, delta: float) -> void:
	var marcia := marcia_vera / _scala
	var quanto := quanto_vero / _scala
	var vuole := clampf(quanto / float(VELOCI[0]), 0.0, 1.0) if a_terra else _muove
	# Il passo parte e si ferma in fretta, ma mai di colpo: il resto lo tengono i piedi fermi.
	_muove = move_toward(_muove, vuole, delta * 9.0)
	_verso_marcia = move_toward(_verso_marcia, 1.0 if _indietro else 0.0, delta * 8.0)
	_albero.set("parameters/verso/blend_amount", smoothstep(0.0, 1.0, _verso_marcia))
	_albero.set("parameters/muove/blend_amount", smoothstep(0.0, 1.0, _muove))
	if quanto > 0.05:
		var verso := marcia / quanto
		# Fra due direzioni a 45 gradi la mescolanza va un po' più piano di tutte e due: la corda sta dentro l'arco.
		var spicchio := fposmod(verso.angle(), PI / 4.0) - PI / 8.0
		var corda := cos(PI / 8.0) / cos(spicchio)
		var va := clampf(quanto, float(VELOCI[0]), float(VELOCI[2]))
		var posto := verso * va * corda
		if posto.length() < float(VELOCI[0]) * corda:
			posto = verso * float(VELOCI[0]) * corda
		if _muove <= 0.05 and a_terra:
			# Si riparte: il sinistro è già davanti, è lui che regge mentre l'altro parte.
			_posto_marcia = posto
			_giro = 0.06 if not _indietro else 0.56
		# Chi inverte la corsa non cambia gamba in un fotogramma.
		_posto_marcia = _posto_marcia.lerp(posto, 1.0 - exp(-delta * 15.0))
		_albero.set("parameters/avanti/blend_position", _posto_marcia)
		_albero.set("parameters/indietro/blend_position", _posto_marcia)
		var strada := lerpf(_strada_del_giro(GIRO_AVANTI, va), _strada_del_giro(GIRO_INDIETRO, va), _verso_marcia) * corda
		if a_terra:
			_giro = fposmod(_giro + quanto * delta / strada * (1.0 - 0.75 * clampf(_forza_del_colpo(), 0.0, 1.0)), 1.0)
	_albero.set("parameters/giro/seek_request", _giro)


## Quanti metri fa un giro di passi a questa velocità.
static func _strada_del_giro(strade: Array, va: float) -> float:
	if va < float(VELOCI[1]):
		return lerpf(strade[0], strade[1], (va - VELOCI[0]) / (VELOCI[1] - VELOCI[0]))
	return lerpf(strade[1], strade[2], (va - VELOCI[1]) / (VELOCI[2] - VELOCI[1]))


func _volo(velocita: Vector3, marcia: Vector2, quanto: float, a_terra: bool, delta: float) -> void:
	_in_aria = move_toward(_in_aria, 0.0 if a_terra else 1.0, delta * (11.0 if a_terra else 9.0))
	_albero.set("parameters/aria/blend_amount", smoothstep(0.0, 1.0, _in_aria))
	if _in_aria > 0.0:
		var corre := clampf(marcia.y / 5.0, 0.0, 1.0) if quanto > 0.5 else 0.0
		_albero.set("parameters/volo/blend_position", Vector2(clampf(velocita.y / 5.0, -1.0, 1.0), corre))


## Il balzo della schivata: quattro versi mescolati, e i tempi sono i suoi (`Giocatore.DURATA_SCHIVATA`).
func schiva(verso: Vector3) -> void:
	_balzo = 0.0
	var qui := (global_transform.basis.orthonormalized() * Basis(Vector3.UP, _ritardo)).inverse() * verso
	_verso_balzo = Vector2(-qui.x, -qui.z).normalized()


func _salta_di_lato(delta: float) -> void:
	if _balzo >= 0.0:
		_balzo += delta
		_in_balzo = move_toward(_in_balzo, 1.0, delta * 14.0)
		if _balzo >= BALZO:
			_balzo = -1.0
			_tonfo = 0.45
			_da_terra = 0.0
	else:
		_in_balzo = move_toward(_in_balzo, 0.0, delta * 8.0)
	_albero.set("parameters/schivata/blend_amount", smoothstep(0.0, 1.0, _in_balzo))
	if _in_balzo > 0.0:
		_albero.set("parameters/balzo/blend_position", _verso_balzo)
		_albero.set("parameters/tempo_balzo/seek_request", _balzo if _balzo >= 0.0 else BALZO)


## Il pavimento sotto ognuno dei due piedi: sulle scale e sui pendii il corpo sta su una quota sola, i piedi no. Solo per
## chi è vicino a chi guarda (`RITMO_VICINO`): due domande alla fisica a fotogramma, e di lontano non si distingue.
const CERCA_SU := 0.50
const CERCA_GIU := 0.55

func _cerca_il_suolo(a: Assetto, a_terra: bool) -> void:
	var attivo := a_terra and a.piedi and is_inside_tree() and _da_vicino
	# Un piede in aria guarda anche un palmo più avanti: sale prima del gradino, non dentro.
	var davanti := _vel_di_prima.limit_length(1.0) * 0.26
	for lato in 2:
		var punta: Vector3 = a.punte[lato]
		if not attivo or punta == Vector3.INF:
			a.suolo[lato] = INF
			continue
		var gradino := GradiniVisti.quota(Arena.mappa, Vector3(punta.x, global_position.y, punta.z))
		if gradino != INF:
			if not a.piede_fermo(lato):
				var poi := GradiniVisti.quota(Arena.mappa, Vector3(punta.x, global_position.y, punta.z) + davanti)
				gradino = maxf(gradino, poi) if poi != INF else gradino
			a.suolo[lato] = gradino
			a.pendio[lato] = Vector3.UP
			continue
		var da := Vector3(punta.x, global_position.y + CERCA_SU, punta.z)
		_domanda.from = da
		_domanda.to = da - Vector3(0.0, CERCA_SU + CERCA_GIU, 0.0)
		var sotto := get_world_3d().direct_space_state.intersect_ray(_domanda)
		if sotto.is_empty() or (sotto["normal"] as Vector3).y < 0.6:
			# Il piede sporge nel vuoto o contro un fianco: resta alla quota del corpo.
			a.suolo[lato] = global_position.y
			a.pendio[lato] = Vector3.UP
		else:
			a.suolo[lato] = (sotto["position"] as Vector3).y
			a.pendio[lato] = sotto["normal"]


## Di quanto i piedi stanno sotto al piano su cui si cammina: sulle scale il gradino che si vede è più in basso, e l'anello
## a terra deve starci sopra anche lui.
func sotto_il_piano() -> float:
	return _assetto.abbassato() * _scala


## Vicino a chi guarda, deciso dal ritmo dell'animazione (`_ogni`).
var _da_vicino := true
static var _domanda := _la_domanda()

static func _la_domanda() -> PhysicsRayQueryParameters3D:
	var d := PhysicsRayQueryParameters3D.new()
	d.collision_mask = Strati.SOLIDO
	return d


func _ogni() -> int:
	var quanti := super._ogni()
	_da_vicino = quanti == 1
	# L'assetto (piedi, busto, braccia) vale mezzo costo di un umano: chi non è inquadrato ne fa a meno. Quando rientra i
	# piedi si ripiantano da dove li mette l'animazione.
	var serve := quanti < OGNI_FUORI
	if serve != _assetto.active:
		_assetto.active = serve
		_assetto.azzera_i_piedi()
	return quanti


## Le molle: l'atterraggio che piega le ginocchia e il colpo che piega il busto.
func _accusa(a: Assetto, base: Basis) -> void:
	var t := _da_terra / 0.085
	var giu := 0.17 * _tonfo * t * exp(1.0 - t) if _da_terra < 0.8 else 0.0
	var k := _forza_del_colpo()
	# In corsa il colpo rompe il passo: il bacino cede di più, la gamba si ferma mezzo passo (`_marcia_avanti`).
	giu += lerpf(0.06, 0.13, _muove) * maxf(k, 0.0)
	a.di_spalla = _di_spalla
	a.botta = k
	a.molla = giu
	var via := Basis(Vector3.UP, -_ritardo) * _verso_scossa
	a.verso_botta = Vector3(-via.x, 0.0, -via.z).normalized()


const SCOSSA_UMANA := 0.60
var _di_spalla := 1.0


## Quanto il corpo è via per il colpo: al colmo dopo tre centesimi, tornato dopo tre decimi, un filo oltre e poi fermo.
func _forza_del_colpo() -> float:
	if _scossa <= 0.0:
		return 0.0
	var e := SCOSSA_UMANA - _scossa
	return (1.0 - exp(-e / 0.018)) * exp(-e / 0.15) * cos(TAU * e / 0.66) / 0.62


func spara(con_lo_sbuffo := true, quanto := 0.0) -> void:
	_da_quando_non_tira = 0.0
	_rinculo = 1.0
	if con_lo_sbuffo:
		Scintille.sparo(bocca(), _assetto.bocca_in_mira(Vector3.ZERO)[1], quanto)


func colpito(da: Object = null) -> void:
	super.colpito(da)
	_scossa = SCOSSA_UMANA
	# La spalla che va indietro è quella dalla parte di chi ha tirato; da davanti e da dietro, una volta l'una e una l'altra.
	_di_spalla = -signf(_verso_scossa.x) if absf(_verso_scossa.x) > 0.35 else -_di_spalla


## Non si schiaccia e non si allunga: è una persona. Le molle le fa `Assetto`; qui scorre solo il tempo.
func _molleggia(delta: float) -> void:
	_scossa = maxf(_scossa - delta, 0.0)
	_rinculo = maxf(_rinculo - delta / RINCULO, 0.0)


const PARAMETRI := ["avanti/blend_position", "indietro/blend_position", "verso/blend_amount", "muove/blend_amount",
	"volo/blend_position", "aria/blend_amount", "giro/seek_request"]


## La posa di un altro corpo uguale, e da lì la caduta (`Caduto`).
func prendi_la_posa_di(vivo: Umano, avanti := false) -> void:
	for nome in ["_giro", "_muove", "_indietro", "_verso_marcia", "_posto_marcia", "_ritardo", "_in_aria", "_in_mira",
			"_scossa", "_verso_scossa", "_di_spalla", "_da_quando_non_tira"]:
		set(nome, vivo.get(nome))
	for q in PARAMETRI:
		_albero.set("parameters/" + q, vivo._albero.get("parameters/" + q))
	_mira_di_prima = INF
	_vel_di_prima = Vector3.ZERO
	_spinta = Vector3.ZERO
	_balzo = -1.0
	_in_balzo = 0.0
	_in_gesto = 0.0
	_gesto = &""
	_turno = 1 << 20
	_assetto.azzera_i_piedi()
	gesto(&"eliminazione_avanti" if avanti else &"eliminazione")


## Il mezzo del corpo com'è adesso, anche disteso: lì scoppia chi è caduto.
func mezzo() -> Vector3:
	return _scheletro.global_transform * _scheletro.get_bone_global_pose(_scheletro.find_bone("spine_02")).origin


## Un gesto a corpo intero: `esulta` (salta, poi agita il lanciadardi finché dura la festa) o `eliminazione`. Vuoto per
## tornare a giocare.
func gesto(nome: StringName) -> void:
	if nome != &"" and _gesto != nome:
		_nodo_gesto.animation = nome
		_eta_gesto = 0.0
	_gesto = nome


func _gesticola(delta: float) -> void:
	_in_gesto = move_toward(_in_gesto, 0.0 if _gesto == &"" else 1.0, delta * (10.0 if String(_gesto).begins_with("eliminazione") else 6.0))
	_albero.set("parameters/gesto/blend_amount", smoothstep(0.0, 1.0, _in_gesto))
	if _in_gesto <= 0.0:
		return
	if _gesto == &"esulta" and _eta_gesto < _esulta_da and _eta_gesto + delta >= _esulta_da:
		# Ricade dal salto della festa: le ginocchia cedono anche qui.
		_tonfo = 0.6
		_da_terra = 0.0
	_eta_gesto += delta
	var lunga := _albero.get_animation_library(&"").get_animation(_nodo_gesto.animation).length
	if _nodo_gesto.animation == &"esulta" and _eta_gesto >= lunga:
		# Il salto si fa una volta sola: da lì in poi gira il pezzo che si chiude.
		_eta_gesto -= lunga - _esulta_da
	_albero.set("parameters/tempo_gesto/seek_request", minf(_eta_gesto, lunga))


# ------------------------------------------------------------------ la bocca del lanciadardi

## La punta, nello spazio del lanciadardi: è uno per tutti, si cerca una volta sola.
static var _punta_umana := Vector3.INF

func bocca() -> Vector3:
	if _blaster == null:
		return global_position + Vector3(0, 1.4, 0)
	if _punta_umana == Vector3.INF:
		_punta_umana = _blaster.transform.affine_inverse() * _cerca_la_punta(_blaster.get_parent())
	# Appena sparato dalla guardia la canna sta ancora scendendo: si risponde da dove sarà.
	if _da_quando_non_tira < TIENE_LA_MIRA and _in_mira < 0.95 and _in_gesto <= 0.0 and is_inside_tree():
		return _assetto.bocca_in_mira(_punta_umana)[0]
	return _blaster.global_transform * _punta_umana


## Dove stanno le due suole adesso, nel mondo (l'ombra al piede del castello).
func piedi() -> PackedVector3Array:
	var dove := PackedVector3Array()
	for osso in ["foot_l", "foot_r"]:
		var giunto := _scheletro.global_transform * _scheletro.get_bone_global_pose(_scheletro.find_bone(osso))
		dove.append(giunto.origin + Vector3.DOWN * 0.08)
	return dove
