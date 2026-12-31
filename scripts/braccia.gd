class_name Braccia
extends Node3D

## **Le braccia di chi gioca, viste dai suoi occhi** (tappa 25, 29/12/2026): avambracci, guanti e lanciadardi in prima persona.
##
## **Non sono un modello in più**: sono i triangoli delle braccia del corpo di chi gioca (`Umano`), con la sua stessa immagine, e il suo
## stesso lanciadardi. Le mani stanno sulla presa come nel corpo intero (gli stessi dati, `Umano._presa`); qui si decidono solo dove sta il
## lanciadardi davanti agli occhi e da che parte arrivano i gomiti. Il corpo intero non si disegna: queste costano meno di lui.
##
## **Si disegnano piccole e vicine** (`VICINO`): tutto è rimpicciolito attorno agli occhi. Sullo schermo è identico — è la stessa
## prospettiva — ma il lanciadardi finisce a ventisei centimetri invece che a novanta, e chi gioca sta sempre ad almeno trentaquattro da un
## muro: **non lo può trapassare**, e non serve uno shader. Allo stesso modo si allargano di fianco quanto basta perché sembrino viste col loro
## campo (`CAMPO`): col campo largo della partita, vicino al bordo, un avambraccio si stirava. Godot ha per questo due voci nei materiali
## (`use_z_clip_scale`, `use_fov_override`), che in Compatibility vogliono uno shader in più: qui non si compila niente.
##
## **Chi spara con la sinistra le vede a sinistra** (`Preferenze.mancino`): sono le stesse, allo specchio, e quello che viene di lato si legge allo specchio.
##
## Lo spazio è quello del corpo: +Z davanti, +X la sinistra, +Y in su, con lo zero negli occhi. In metri veri, prima di rimpicciolire.

const VICINO := 0.28
## Il campo in verticale con cui si vedono le braccia, in gradi, qualunque sia quello della partita.
const CAMPO := 55.0

const OSSA := ["upperarm_l", "lowerarm_l", "hand_l", "upperarm_r", "lowerarm_r", "hand_r"]
## Le ossa sopra il braccio: quel poco di spalla che ne segue ancora una sta col braccio.
const SPALLA := ["clavicle_l", "clavicle_r"]

## Dove sta il lanciadardi (la sua origine è appena davanti all'impugnatura) e com'è girato, in gradi: su, a sinistra, coricato.
const POSTO := Vector3(-0.195, -0.212, 0.485)
const GIRO := Vector3(1.5, 3.0, -5.0)
## In corsa, quando non si spara da un po': più basso, raccolto, la canna in su e verso il mezzo.
const POSTO_CORSA := Vector3(-0.180, -0.238, 0.470)
const GIRO_CORSA := Vector3(5.0, 9.0, -13.0)
## **In mira** (tappa 26): il lanciadardi va in mezzo e sale verso l'occhio, dritto, con la canna subito sotto al mirino, che resta libero.
const POSTO_MIRA := Vector3(0.0, -0.205, 0.450)
const GIRO_MIRA := Vector3(1.2, 0.0, 0.0)
## Quanto resta, in mira, del dondolio del passo e del respiro, e del contraccolpo: la canna non deve passare davanti al mirino.
const DONDOLA_IN_MIRA := 0.35
## Le spalle (sinistra, destra) e da che parte cade il gomito.
const SPALLE := [Vector3(0.20, -0.36, 0.12), Vector3(-0.30, -0.32, 0.0)]
const GOMITI := [Vector3(0.90, -0.80, -0.10), Vector3(-0.90, -0.50, -0.10)]

## **La palla in mano** (PALLA): la sinistra lascia il lanciadardi e la tiene da sotto, a sinistra del mirino. Dove sta il suo mezzo, di quanto il polso
## è più in basso, e come si gira la mano perché il palmo guardi in su.
const POSTO_PALLA := Vector3(0.215, -0.182, 0.560)
const POLSO_PALLA := Vector3(0.045, -0.135, -0.080)
const MANO_PALLA := Vector3(-20.0, 10.0, -90.0)
const PALLA_GRANDE := 0.235      ## quanto è rimpicciolita: sulla schiena `Palla.SCALA_PORTATA`, ma da qui è a mezzo metro dagli occhi
const PRENDE_IN := 0.22          ## secondi per portarci la mano
const LANCIO := 0.30             ## secondi: la mano accompagna la palla in avanti, poi torna sul lanciadardi

## Da quanto non si spara prima di tornare a correre sciolti, e quanto ci si mette (1/s).
const TIENE_LA_MIRA := 0.8
const TORNA_SCIOLTO := 3.2
const VA_IN_MIRA := 14.0

## Le molle: quanto sono svelte (rad/s) e quanto si smorzano (1 = nessun rimbalzo).
const MOLLA_POSTO := Vector2(15.0, 0.72)
const MOLLA_GIRO := Vector2(13.0, 0.70)
const PASSO_MOLLA := 1.0 / 120.0

static var _forme := {}          ## per personaggio: [la forma, la pelle dello scheletro]
static var _punta := Vector3.INF

var chi := "TU"
var _scheletro: Skeleton3D
var _pezzo: MeshInstance3D
var _lancia: MeshInstance3D
var _materiali: Array[ShaderMaterial] = []
var _polso := []
var _impugna := []
var _braccio := []               ## per lato: [riposo del braccio, riposo dell'avambraccio, lunghezze]

var _via := Vector3.ZERO         ## di quanto il lanciadardi è fuori posto, e a che velocità
var _via_v := Vector3.ZERO
var _gira := Vector3.ZERO        ## di quanto è girato (su, a sinistra, coricato), radianti
var _gira_v := Vector3.ZERO
var _tempo := 0.0
var _fase := 0.0                 ## il giro dei passi, 0-1: due passi
var _corre := 0.0
var _sciolto := 0.0
var _da_sparo := 10.0
var _lato_calcio := 1.0
var _nasce := 0.0                ## 0 sotto lo schermo, 1 al suo posto
var _girava := 0.0
var _pendeva := 0.0
var _velocita := Vector3.ZERO
var _specchio := 1.0             ## -1 per chi spara con la sinistra
var _giro_scelte := -1
var _arma := Transform3D.IDENTITY
var _palla: MeshInstance3D
var _palla_di: Palla = null
var _lancio := 0.0
var _in_mano := 0.0              ## 0 la sinistra sta sul lanciadardi, 1 tiene la palla


static func di(nome: String, corpo: Corpo) -> Braccia:
	var b := Braccia.new()
	b.name = "Braccia"
	b.chi = nome
	b._costruisci(corpo)
	return b


# ------------------------------------------------------------------ costruzione

func _costruisci(corpo: Corpo) -> void:
	Umano._leggi_i_movimenti()
	var forma: Array = forma_di(chi)
	_scheletro = Skeleton3D.new()
	_scheletro.name = "Ossa"
	for nome: String in OSSA:
		_scheletro.add_bone(nome)
	add_child(_scheletro)
	_pezzo = MeshInstance3D.new()
	_pezzo.name = "Pelle"
	_pezzo.mesh = forma[0]
	_pezzo.skin = forma[1]
	_scheletro.add_child(_pezzo)
	_pezzo.skeleton = NodePath("..")
	_lancia = Umano.lanciadardi()
	add_child(_lancia)
	# Copie sue: nel castello il corpo intero, che da qui non si vede, fa ombra per terra, e la farebbe anche sulle mani (`_senza_la_mia_ombra`).
	for q: Array in [[_pezzo, chi], [_lancia, "TU"]]:
		var pelle := corpo._una_copia(Umano.pelle_di(q[1]), true) as ShaderMaterial
		(q[0] as MeshInstance3D).set_surface_override_material(0, pelle)
		_materiali.append(pelle)
	for p: MeshInstance3D in [_pezzo, _lancia]:
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.custom_aabb = AABB(Vector3.ONE * -2.0, Vector3.ONE * 4.0)      # è sempre inquadrato: non si chiede ogni volta
	_palla = MeshInstance3D.new()
	_palla.name = "Palla"
	_palla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_palla.visible = false
	add_child(_palla)
	for lato in ["l", "r"]:
		var q: Array = Umano._presa["impugna_" + lato]
		_impugna.append(Quaternion(q[0], q[1], q[2], q[3]).normalized())
		var p: Array = Umano._presa["polso_" + lato]
		_polso.append(Vector3(p[0], p[1], p[2]))
	for lato in 2:
		var su: Vector3 = forma[2][lato][0]
		var giu: Vector3 = forma[2][lato][1]
		var tutto := (su + giu).normalized()
		var cerniera := tutto.cross(su - tutto * tutto.dot(su)).normalized()
		_braccio.append([Assetto._telaio(su.normalized(), cerniera).transposed(), Assetto._telaio(giu.normalized(), cerniera).transposed(),
				su.length(), giu.length()])
	if _punta == Vector3.INF:
		_punta = _cerca_la_punta(_lancia.mesh)
	_metti(Vector3.ZERO, Vector3.ZERO)


## La punta della canna, nello spazio del lanciadardi: il mezzo dei vertici più avanti.
static func _cerca_la_punta(mesh: Mesh) -> Vector3:
	var punti: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var davanti := -INF
	for p in punti:
		davanti = maxf(davanti, p.z)
	var scatola := AABB(Vector3.INF, Vector3.ZERO)
	for p in punti:
		if p.z > davanti - 0.01:
			scatola = AABB(p, Vector3.ZERO) if scatola.position == Vector3.INF else scatola.expand(p)
	return scatola.get_center()


## Le braccia di un personaggio, ricavate dal suo corpo: `[forma, pelle, [[braccio, avambraccio] a riposo, per lato]]`. Una volta sola.
static func forma_di(nome: String) -> Array:
	if _forme.has(nome):
		return _forme[nome]
	var file: Node = (Umano._leggi((Umano.DIVISE if Corpo.FATTI_SU.has(nome) else Umano.UMANI) + String(Umano.CHI[nome]) + ".glb") as PackedScene).instantiate()
	var s: Skeleton3D = file.find_children("*", "Skeleton3D", true, false)[0]
	var intero: MeshInstance3D = file.find_children("*", "MeshInstance3D", true, false)[0]
	# Di quale osso nostro è ogni osso del corpo: -1 chi non è braccio.
	var nostro := PackedInt32Array()
	var pelle := Skin.new()
	for nome_osso: String in OSSA:
		pelle.add_named_bind(nome_osso, Transform3D(Basis.IDENTITY, -s.get_bone_global_rest(s.find_bone(nome_osso)).origin))
	for b in intero.skin.get_bind_count():
		var osso := String(intero.skin.get_bind_name(b))
		nostro.append(OSSA.find(osso) if osso in OSSA else (3 * SPALLA.find(osso) if osso in SPALLA else -1))
	var a := intero.mesh.surface_get_arrays(0)
	var ossa: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var pesi: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var punti: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var normali: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var tangenti: Variant = a[Mesh.ARRAY_TANGENT]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var facce: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var per := ossa.size() / punti.size()
	# Un vertice è del braccio se ci sta per più di metà; quello che gli resta di petto passa alla spalla.
	var nuovo := PackedInt32Array()
	nuovo.resize(punti.size())
	var fuori := []
	fuori.resize(Mesh.ARRAY_MAX)
	var f_punti := PackedVector3Array()
	var f_normali := PackedVector3Array()
	var f_tangenti := PackedFloat32Array()
	var f_uv := PackedVector2Array()
	var f_ossa := PackedInt32Array()
	var f_pesi := PackedFloat32Array()
	for v in punti.size():
		var suo := 0.0
		var lato := 0
		for j in per:
			var o := nostro[ossa[v * per + j]]
			if o >= 0 and pesi[v * per + j] > 0.0:
				suo += pesi[v * per + j]
				lato = 3 if o >= 3 else 0
		if suo <= 0.5:
			nuovo[v] = -1
			continue
		nuovo[v] = f_punti.size()
		f_punti.append(punti[v])
		f_normali.append(normali[v])
		f_uv.append(uv[v])
		if tangenti != null:
			f_tangenti.append_array((tangenti as PackedFloat32Array).slice(v * 4, v * 4 + 4))
		for j in per:
			var o := nostro[ossa[v * per + j]]
			f_ossa.append(o if o >= 0 else lato)
			f_pesi.append(pesi[v * per + j])
	var f_facce := PackedInt32Array()
	for t in range(0, facce.size(), 3):
		var v0 := nuovo[facce[t]]
		var v1 := nuovo[facce[t + 1]]
		var v2 := nuovo[facce[t + 2]]
		if v0 >= 0 and v1 >= 0 and v2 >= 0:
			f_facce.append(v0)
			f_facce.append(v1)
			f_facce.append(v2)
	fuori[Mesh.ARRAY_VERTEX] = f_punti
	fuori[Mesh.ARRAY_NORMAL] = f_normali
	if tangenti != null:
		fuori[Mesh.ARRAY_TANGENT] = f_tangenti
	fuori[Mesh.ARRAY_TEX_UV] = f_uv
	fuori[Mesh.ARRAY_BONES] = f_ossa
	fuori[Mesh.ARRAY_WEIGHTS] = f_pesi
	fuori[Mesh.ARRAY_INDEX] = f_facce
	var forma := ArrayMesh.new()
	forma.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, fuori, [], {},
			Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
	var riposo := []
	for lato in ["l", "r"]:
		var qui := func(osso: String) -> Vector3: return s.get_bone_global_rest(s.find_bone(osso + "_" + lato)).origin
		riposo.append([qui.call("lowerarm") - qui.call("upperarm"), qui.call("hand") - qui.call("lowerarm")])
	file.free()
	_forme[nome] = [forma, pelle, riposo]
	return _forme[nome]


# ------------------------------------------------------------------ a ogni fotogramma

## `velocita`: quella di chi gioca, vista da lui (x a destra, y su, z indietro). `giro` e `pendenza`: dove guarda. `campo`: quello della camera.
func aggiorna(delta: float, velocita: Vector3, a_terra: bool, corsa: float, giro: float, pendenza: float, campo: float, scarto: Vector2,
		pronto: bool, mira := 0.0) -> void:
	if _giro_scelte != Preferenze.giro:
		_giro_scelte = Preferenze.giro
		_specchio = -1.0 if Preferenze.mancino() else 1.0
	velocita.x *= _specchio
	giro *= _specchio
	_tempo += delta
	_da_sparo += delta
	_nasce = minf(_nasce + delta / 0.34, 1.0)
	_lancio = maxf(_lancio - delta / LANCIO, 0.0)
	_in_mano = move_toward(_in_mano, 1.0 if _palla_di != null or _lancio > 0.4 else 0.0, delta / PRENDE_IN)
	if delta > 0.0:
		_segui(delta, velocita, a_terra, corsa, angle_difference(_girava, giro) / delta, (pendenza - _pendeva) / delta, pronto)
	_girava = giro
	_pendeva = pendenza

	# Il passo: di lato una volta ogni due, in su e in giù a ogni piede. Con questo la canna fa un otto coricato, come in corsa.
	var due := TAU * _fase
	var passo := Vector3(sin(due) * 0.0085, cos(due * 2.0) * 0.0060, cos(due * 2.0 + 0.7) * 0.004) * _corre * lerpf(1.0, 1.7, _sciolto)
	var passo_giro := Vector3(cos(due * 2.0 + 0.9) * 0.006, sin(due + 0.35) * 0.014, sin(due) * 0.022) * _corre * lerpf(1.0, 1.8, _sciolto)
	# Il respiro, da fermi: quattro secondi a giro, e un tremolio lento di lato che non torna mai uguale.
	var calmo := 1.0 - _corre
	var respiro := Vector3(sin(_tempo * 0.83) * 0.0016, sin(_tempo * 1.55) * 0.0034, 0.0) * calmo
	var respiro_giro := Vector3(sin(_tempo * 1.55 - 0.6) * 0.0050, sin(_tempo * 0.71) * 0.0045, sin(_tempo * 0.97) * 0.004) * calmo
	# Il contraccolpo: indietro e in su in due fotogrammi, e torna in due decimi passando un filo oltre.
	var t := _da_sparo / 0.030
	var calcio := t * exp(1.0 - t) if _da_sparo < 0.5 else 0.0
	var coda := sin(_da_sparo * 17.0) * exp(-_da_sparo * 11.0) if _da_sparo < 0.6 else 0.0
	var spinta := Vector3(0.0, 0.010 * calcio, -0.058 * calcio - 0.010 * coda)
	var alza := Vector3(0.115 * calcio + 0.030 * coda, 0.010 * _lato_calcio * calcio, 0.035 * _lato_calcio * calcio)
	# In mira viene indietro verso l'occhio, e in su quasi niente.
	spinta = spinta.lerp(Vector3(0.0, -0.004 * calcio, -0.050 * calcio), mira)
	alza = alza.lerp(Vector3(0.012 * calcio, 0.004 * _lato_calcio * calcio, 0.020 * _lato_calcio * calcio), mira)
	# Appena si torna in campo salgono da sotto.
	var sotto := pow(1.0 - _nasce, 3.0)
	var dondola := lerpf(1.0, DONDOLA_IN_MIRA, mira)
	var posto := POSTO.lerp(POSTO_CORSA, _sciolto).lerp(POSTO_MIRA, mira) + (passo + respiro + _via) * dondola + spinta + Vector3(0.0, -0.30 * sotto, -0.05 * sotto)
	var girato := (GIRO.lerp(GIRO_CORSA, _sciolto).lerp(GIRO_MIRA, mira) * (PI / 180.0)) + (passo_giro + respiro_giro + _gira) * dondola + alza + Vector3(-0.75 * sotto, 0.0, 0.25 * sotto)
	_metti(posto, girato)

	var largo := tan(deg_to_rad(campo) * 0.5) / tan(deg_to_rad(CAMPO) * 0.5)
	transform = Transform3D(Basis.from_scale(Vector3(largo * _specchio, largo, 1.0) * VICINO) * Basis(Vector3.UP, PI), Vector3(scarto.x, scarto.y, 0.0))
	for m in _materiali:
		_senza_la_mia_ombra(m)


## Le molle: il lanciadardi resta indietro quando ci si gira, quando si parte e quando si salta, e arriva dopo.
func _segui(delta: float, velocita: Vector3, a_terra: bool, corsa: float, gira_al_secondo: float, pende_al_secondo: float, pronto: bool) -> void:
	_corre = move_toward(_corre, corsa if a_terra else 0.0, delta * 6.0)
	var scioglie := 1.0 if a_terra and corsa > 0.55 and not pronto and _da_sparo > TIENE_LA_MIRA else 0.0
	_sciolto = move_toward(_sciolto, scioglie, delta * (TORNA_SCIOLTO if scioglie > 0.0 else VA_IN_MIRA))
	var spinta := (velocita - _velocita) / delta
	_velocita = velocita
	# Chi è spostato di peso (ricomparsa, un colpo) non dà uno strattone lungo un metro.
	spinta = spinta.limit_length(60.0)
	var verso := Vector3(
			clampf(gira_al_secondo * -0.0045, -0.024, 0.024) + clampf(velocita.x * 0.0012, -0.012, 0.012),
			clampf(pende_al_secondo * -0.0040, -0.020, 0.020) + clampf(velocita.y * -0.0055, -0.034, 0.030) * float(not a_terra),
			clampf(velocita.z * 0.0010, -0.010, 0.010))
	var girato := Vector3(
			clampf(pende_al_secondo * -0.022, -0.085, 0.085) + clampf(velocita.y * -0.010, -0.06, 0.06) * float(not a_terra),
			clampf(gira_al_secondo * -0.026, -0.110, 0.110),
			clampf(gira_al_secondo * -0.016, -0.080, 0.080) + clampf(velocita.x * 0.0065, -0.060, 0.060))
	var resta := delta
	while resta > 0.0:
		var h := minf(resta, PASSO_MOLLA)
		resta -= h
		_via_v += ((verso - _via) * MOLLA_POSTO.x * MOLLA_POSTO.x - _via_v * 2.0 * MOLLA_POSTO.y * MOLLA_POSTO.x
				+ Vector3(spinta.x, 0.0, spinta.z) * 0.012) * h
		_via += _via_v * h
		_gira_v += ((girato - _gira) * MOLLA_GIRO.x * MOLLA_GIRO.x - _gira_v * 2.0 * MOLLA_GIRO.y * MOLLA_GIRO.x) * h
		_gira += _gira_v * h
	_via = _via.limit_length(0.085)
	_gira = _gira.limit_length(0.42)


## Il lanciadardi in un posto, e le braccia che ci arrivano.
func _metti(posto: Vector3, girato: Vector3) -> void:
	var canna := Quaternion(Vector3.UP, girato.y) * Quaternion(Vector3.RIGHT, -girato.x) * Quaternion(Vector3.BACK, girato.z)
	_arma = Transform3D(Basis(canna), posto)
	_lancia.transform = _arma
	for lato in 2:
		# La spalla va dietro al lanciadardi per un terzo: il gomito resta giù, e il polso non si spezza.
		var spalla: Vector3 = SPALLE[lato] + (posto - POSTO) * 0.35
		var polso := _arma * (_polso[lato] as Vector3)
		var mano := canna * (_impugna[lato] as Quaternion)
		if lato == 0 and _in_mano > 0.0:
			# La palla va dietro alla visuale come il lanciadardi, un po' meno.
			var quanto := smoothstep(0.0, 1.0, _in_mano)
			var dove := POSTO_PALLA + (posto - POSTO) * 0.8
			var gira_palla := Quaternion(Vector3.UP, girato.y * 0.6) * Quaternion(Vector3.RIGHT, -girato.x * 0.6)
			var spinge := sin(PI * _lancio)
			polso = polso.lerp(dove + gira_palla * POLSO_PALLA + Vector3(-0.05, 0.10, 0.20) * spinge, quanto)
			mano = mano.slerp(gira_palla * Quaternion.from_euler(MANO_PALLA * (PI / 180.0)) * (_impugna[0] as Quaternion), quanto)
			# Sale da sotto lo schermo, e la mano la trova lì.
			_palla.transform = Transform3D(Basis(gira_palla * Quaternion(Vector3.UP, 0.6)).scaled(Vector3.ONE * PALLA_GRANDE),
					dove + Vector3(0.0, -0.30 * (1.0 - quanto), 0.0))
		_un_braccio(lato, spalla, polso, mano, GOMITI[lato])


## Un braccio dalla spalla al polso, come in `Assetto._braccio`; qui le ossa non hanno padre, e la posa di ognuna è già quella giusta.
func _un_braccio(lato: int, spalla: Vector3, polso: Vector3, mano: Quaternion, polo: Vector3) -> void:
	var r: Array = _braccio[lato]
	var l1: float = r[2]
	var l2: float = r[3]
	var linea := polso - spalla
	var lungo := clampf(linea.length(), 0.10, (l1 + l2) * 0.996)
	var d := linea.normalized()
	# Se il braccio non basta è la spalla a venire avanti: è fuori dallo schermo, la mano no.
	spalla = polso - d * lungo
	polo = (polo - d * polo.dot(d)).normalized()
	var c := clampf((l1 * l1 + lungo * lungo - l2 * l2) / (2.0 * l1 * lungo), -1.0, 1.0)
	var gomito := d * (l1 * c) + polo * (l1 * sqrt(1.0 - c * c))
	var cerniera := d.cross(polo).normalized()
	var su := (Assetto._telaio(gomito / l1, cerniera) * (r[0] as Basis)).get_rotation_quaternion()
	var giu := (Assetto._telaio((d * lungo - gomito).normalized(), cerniera) * (r[1] as Basis)).get_rotation_quaternion()
	for q: Array in [[0, su, spalla], [1, giu, spalla + gomito], [2, mano, polso]]:
		_scheletro.set_bone_pose_rotation(lato * 3 + int(q[0]), q[1])
		_scheletro.set_bone_pose_position(lato * 3 + int(q[0]), q[2])


## Nel castello chi corre si fa ombra addosso, letta da una foto presa dal sole: da dentro la propria testa le mani sarebbero sempre al buio. Alle
## braccia si dà un quadro lontanissimo, e la foto non c'entra più; il sole e l'ombra delle mura restano.
static func _senza_la_mia_ombra(m: ShaderMaterial) -> void:
	m.set_shader_parameter(&"quadro_vivo", Vector4(1.0e6, 1.0e6, 1.0, 1.0))


# ------------------------------------------------------------------ quello che succede

## La strada fatta, in passi: a corsa piena uno ogni `Giocatore.PASSO` secondi.
func cammina(passi: float) -> void:
	_fase = fposmod(_fase + passi * 0.5, 1.0)


## Un piede ha toccato terra, e si è sentito: il giro ci si accosta, così la canna è in basso quando suona il passo.
func passo() -> void:
	var vicino := roundf(_fase * 2.0) * 0.5
	_fase = fposmod(lerpf(_fase, vicino, 0.35), 1.0)


func spara() -> void:
	_da_sparo = 0.0
	_lato_calcio = -_lato_calcio


func atterra(quanto: float) -> void:
	_via_v += Vector3(0.0, -0.55, 0.0) * quanto
	_gira_v += Vector3(-1.1, 0.0, 0.0) * quanto


## `verso`: da che parte viene, sullo schermo (destra positiva, giù è dietro). Le mani vanno dall'altra.
func colpite(verso: Vector2) -> void:
	verso.x *= _specchio
	_via_v += Vector3(verso.x * 1.10, -0.55, verso.y * 0.80)
	_gira_v += Vector3(2.2, verso.x * 3.0, verso.x * 4.0)


## Dove salta, visto da chi gioca (x a destra, y indietro).
func schiva(verso: Vector2) -> void:
	verso.x *= _specchio
	_via_v += Vector3(verso.x * 0.55, 0.12, verso.y * 0.40)
	_gira_v += Vector3(0.0, verso.x * 0.8, verso.x * 2.2)


## Da capo: come se fossero appena comparse. Con `da_sotto` salgono, se no sono già al loro posto.
func ricomincia(da_sotto := true) -> void:
	_via = Vector3.ZERO
	_via_v = Vector3.ZERO
	_gira = Vector3.ZERO
	_gira_v = Vector3.ZERO
	_velocita = Vector3.ZERO
	_da_sparo = 10.0
	_nasce = 0.0 if da_sotto else 1.0


## Chi è protetto si schiarisce, come il corpo (`Corpo.al_riparo`).
func al_riparo(quanto: float) -> void:
	for m in _materiali:
		m.set_shader_parameter(&"chiaro", quanto)


func fantasma(acceso: bool) -> void:
	_pezzo.material_override = Corpo.velo() if acceso else null
	_lancia.material_override = Corpo.velo() if acceso else null


## La palla che si tiene, o niente. La forma e la materia sono quelle della palla vera, che intanto sta sulla schiena.
func porta(palla: Palla) -> void:
	if palla == _palla_di:
		return
	if palla == null and visible:
		_lancio = 1.0
	_palla_di = palla
	_palla.visible = palla != null
	if palla == null:
		return
	_palla.mesh = palla._globo.mesh
	_palla.material_override = palla._globo.material_override
	if _palla.material_override is ShaderMaterial:         # nel castello prende il sole, e la mia ombra no (`_senza_la_mia_ombra`)
		_palla.material_override = _palla.material_override.duplicate()
		_senza_la_mia_ombra(_palla.material_override)


## Dove si vede la bocca, nel mondo: alla sua distanza vera, non a quella rimpicciolita (sullo schermo è lo stesso punto).
func bocca() -> Vector3:
	var qui := transform * (_arma * _punta)
	return (get_parent() as Node3D).global_transform * (Vector3(position.x, position.y, 0.0) + (qui - position) / VICINO)


## Quanti triangoli si disegnano (lo legge il collaudo).
func triangoli() -> int:
	return (_pezzo.mesh as ArrayMesh).surface_get_array_index_len(0) / 3 + _lancia.mesh.surface_get_array_index_len(0) / 3
