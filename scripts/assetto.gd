class_name Assetto
extends SkeletonModifier3D

## **L'assetto di un corpo umano** (tappa 19, passo S2): quello che un'animazione già scritta non può sapere.
##
## Le animazioni sanno correre in dieci direzioni guardando avanti. Qui, a ogni fotogramma, sopra di loro:
## - **i piedi stanno fermi dove hanno toccato**: finché un piede è a terra il suo posto nel mondo non cambia, e la
##   gamba si adatta. È quello che toglie il pattinamento in partenza, in frenata, in curva e girandosi sul posto;
## - **il busto mira**: gira e si piega verso la mira, in tre passi lungo la schiena; il bacino lo segue di un terzo;
## - **le due mani stanno sul lanciadardi**: il lanciadardi va dove si mira, le braccia si calcolano fin lì;
## - il corpo accusa: si inclina quando accelera e frena, si abbassa quando atterra, scalcia quando spara, si piega
##   quando lo prendono.
##
## Tutto si fa nello spazio dello scheletro: +Z davanti, +X la sua sinistra, +Y in su. A riposo ogni osso ha gli
## assi del mondo, quindi la posa di un osso è la sua rotazione e basta (lo prepara `componi.py`).

const OSSA := ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "head",
	"clavicle_l", "upperarm_l", "lowerarm_l", "hand_l", "clavicle_r", "upperarm_r", "lowerarm_r", "hand_r",
	"thigh_l", "calf_l", "foot_l", "ball_l", "thigh_r", "calf_r", "foot_r", "ball_r"]

## Un piede è a terra quando il suo punto più basso sta sotto questa quota (metri), e si stacca sopra la seconda.
const APPOGGIA := 0.022
const STACCA := 0.040
## Se il posto dove è inchiodato si allontana più di così da dove lo vuole l'animazione, il piede si lascia andare.
const TIRA_FINO_A := 0.34
## Più di così fra un fotogramma e l'altro (metri) non si corre: anche a uno su quattro il balzo ne fa meno.
const SPOSTATO := 1.6
## Allora fa un passetto: si alza, torna dove lo vuole l'animazione e si riappoggia (secondi; il secondo da fermo).
const PASSETTO := 0.13
const PASSETTO_FERMO := 0.22
const TALLONE := 0.088
const SUOLA := 0.027

## Il lanciadardi rispetto al mezzo delle spalle: in guardia (canna in su, davanti al petto) e in mira.
const POSTO_PORTA := Vector3(-0.215, -0.185, 0.235)
const POSTO_MIRA := Vector3(-0.172, 0.034, 0.300)

# --------------------------------------------- quello che dice il corpo, a ogni fotogramma

var angolo := 0.0           ## di quanto il petto è girato rispetto alle gambe (positivo a sinistra, come attorno a +Y)
var mira_su := 0.0          ## la pendenza della mira, radianti, positiva in su
var mira := 1.0             ## 0 in guardia, 1 in mira
var braccia := 1.0          ## quanto le braccia le comanda il lanciadardi (0 nei gesti: esultanza, eliminazione)
var piedi := true           ## se gli appoggi valgono (no in volo, nel balzo e nei gesti)
var fermo := false          ## chi sta fermo rimette i piedi in guardia, uno alla volta
var spinta := Vector3.ZERO  ## l'accelerazione lisciata, m/s², nello spazio dello scheletro
var calcio := 0.0           ## il contraccolpo dello sparo, 0-1
var botta := 0.0            ## la piega del colpo incassato, con segno (molleggia)
var verso_botta := Vector3.BACK
var molla := 0.0            ## di quanto si abbassa il bacino (atterraggio, colpo), metri
var fase := 0.0             ## a che punto è il giro dei passi (0-1): le spalle e il lanciadardi vanno con lui
var corre := 0.0            ## quanto si corre, 0-1, negativo all'indietro
var di_spalla := 1.0        ## il colpo incassato: quale spalla porta via (1 la destra, -1 la sinistra)
## Il pavimento vero sotto i due piedi, quota nel mondo (lo cerca `Umano`), o `INF` se non si sa: scale e pendenze.
var suolo := [INF, INF]
var pendio := [Vector3.UP, Vector3.UP]
var passo_giro := -1.0      ## girandosi sul posto: a che punto è il passo (0-1), o -1
var resta_da_girare := 0.0  ## quanto manca al bacino per tornare sotto le spalle, radianti
## Quanto si è spostato l'ultimo appoggio rispetto all'animazione: lo legge il banco.
var correzione := [0.0, 0.0]

var _i := PackedInt32Array()
var _o := PackedVector3Array()      ## il posto di ogni osso rispetto al padre, a riposo
var _pronto := false
var _alta_caviglia := 0.092
var _braccio_r := []                ## per lato: [riposo del braccio, riposo dell'avambraccio, lunghezze]
var _impugna := []
var _polso := []
var _inchiodato := [false, false]
var _posto := [Vector3.ZERO, Vector3.ZERO]   ## dove, nel mondo
var _verso := [0.0, 0.0]                     ## verso dove guardava il piede quando ha toccato, nel mondo
var _scarto := [Vector3.ZERO, Vector3.ZERO]
var _giro_piede := [0.0, 0.0]
var _passetto := [-1.0, -1.0]                ## a che punto è il passetto di recupero (0-1), o -1
var _passetto_dura := [PASSETTO, PASSETTO]
var _da_dove := [Vector3.ZERO, Vector3.ZERO]
var _da_giro := [0.0, 0.0]
var _quota := [0.0, 0.0]            ## di quanto ogni piede sta sopra o sotto il piano del corpo
var _pende := [Quaternion.IDENTITY, Quaternion.IDENTITY]
var _alto := [0.0, 0.0]             ## la stessa cosa nel mondo, per chi è piantato
var _giu_bacino := 0.0
## Dove stanno le due punte adesso, nel mondo: è lì che si cerca il pavimento.
var punte := [Vector3.INF, Vector3.INF]
var _spalle_calme := Vector3.INF
var _mezzo_spalle := Vector3(0.0, 1.40, 0.0)


## I dati della presa, scritti nel file del corpo da chi lo ha cotto.
func prepara(s: Skeleton3D, dati: Dictionary) -> void:
	for nome in OSSA:
		var k := s.find_bone(nome)
		_i.append(k)
		_o.append(s.get_bone_rest(k).origin)
	for lato in ["l", "r"]:
		var q: Array = dati["impugna_" + lato]
		_impugna.append(Quaternion(q[0], q[1], q[2], q[3]).normalized())
		var p: Array = dati["polso_" + lato]
		_polso.append(Vector3(p[0], p[1], p[2]))
	for k in [7, 11]:
		var su: Vector3 = _o[k + 1]
		var giu: Vector3 = _o[k + 2]
		var tutto := (su + giu).normalized()
		var cerniera := tutto.cross(su - tutto * tutto.dot(su)).normalized()
		_braccio_r.append([_telaio(su.normalized(), cerniera).transposed(), _telaio(giu.normalized(), cerniera).transposed(),
				su.length(), giu.length()])
	_alta_caviglia = s.get_bone_global_rest(_i[16]).origin.y
	_pronto = true


var _dov_ero := Vector3.INF

func azzera_i_piedi() -> void:
	_inchiodato = [false, false]
	_scarto = [Vector3.ZERO, Vector3.ZERO]
	_giro_piede = [0.0, 0.0]
	_quota = [0.0, 0.0]
	_giu_bacino = 0.0
	punte = [Vector3.INF, Vector3.INF]
	_spalle_calme = Vector3.INF


## Dove sta la bocca, e dove guarda, **con la canna già in mira**: chi spara dalla guardia ci mette tre fotogrammi ad
## abbassarla, e il dardo non può partire da sopra la spalla. `punta` è la bocca nello spazio del lanciadardi.
func bocca_in_mira(punta: Vector3) -> Array:
	var gira := Quaternion(Vector3.UP, angolo)
	var canna := gira * Quaternion(Vector3.RIGHT, -mira_su)
	var dove := _mezzo_spalle + gira * Quaternion(Vector3.RIGHT, -mira_su * 0.75) * POSTO_MIRA + canna * punta
	var mondo := get_skeleton().global_transform
	return [mondo * dove, (mondo.basis * (canna * Vector3.BACK)).normalized()]


## Quanto il più basso dei due piedi sta sotto al piano del corpo (metri, negativo).
func abbassato() -> float:
	return _giu_bacino if active else 0.0


func piede_fermo(lato: int) -> bool:
	return _inchiodato[lato]


static func _telaio(d: Vector3, n: Vector3) -> Basis:
	n = (n - d * n.dot(d)).normalized()
	return Basis(d, n, d.cross(n))


func _process_modification_with_delta(delta: float) -> void:
	if _pronto:
		_componi(delta)


func _process_modification() -> void:
	if _pronto:
		_componi(get_process_delta_time())


func _componi(delta: float) -> void:
	var s := get_skeleton()
	# ------------------------------------------------ la posa dell'animazione
	var bacino := s.get_bone_pose_position(_i[0])
	var dp := s.get_bone_pose_rotation(_i[0])
	var d1 := dp * s.get_bone_pose_rotation(_i[1])
	var d2 := d1 * s.get_bone_pose_rotation(_i[2])
	var d3 := d2 * s.get_bone_pose_rotation(_i[3])
	var dn := d3 * s.get_bone_pose_rotation(_i[4])
	var dh := dn * s.get_bone_pose_rotation(_i[5])

	# ------------------------------------------------ dove devono andare le caviglie
	var mondo := s.global_transform
	var in_casa := mondo.affine_inverse()
	var alto := mondo.basis.y.length()          # la statura: le quote del mondo, viste da dentro il corpo
	# Chi è stato spostato di peso (ricomparsa, podio) riparte coi piedi sotto di sé: inchiodati dov'erano, le gambe gli
	# si aprivano verso il posto di prima.
	if mondo.origin.distance_to(_dov_ero) > SPOSTATO:
		azzera_i_piedi()
	_dov_ero = mondo.origin
	var giro_mondo := mondo.basis.get_euler().y
	var caviglie := [Vector3.ZERO, Vector3.ZERO]
	var gambe := []
	for lato in 2:
		var k := 14 + lato * 4
		var dt := dp * s.get_bone_pose_rotation(_i[k])
		var dc := dt * s.get_bone_pose_rotation(_i[k + 1])
		var df := dc * s.get_bone_pose_rotation(_i[k + 2])
		var anca := bacino + dp * _o[k]
		var ginocchio := anca + dt * _o[k + 1]
		var caviglia := ginocchio + dc * _o[k + 2]
		var avampiede := caviglia + df * _o[k + 3]
		var tallone := caviglia + df * Vector3(0.0, -_alta_caviglia, -TALLONE)
		var basso := minf(avampiede.y - SUOLA, tallone.y)
		# Dove guarda il piede, nel mondo: è fermo anche quello, o il tallone spazza il pavimento attorno alla punta.
		var guarda_li := df * Vector3.BACK
		_appoggia(lato, basso, avampiede, mondo, in_casa, giro_mondo + atan2(guarda_li.x, guarda_li.z), delta)
		var gira := Quaternion(Vector3.UP, _giro_piede[lato])
		# Il piede gira attorno all'avampiede, che è quello che resta fermo.
		caviglia = avampiede + gira * (caviglia - avampiede) + _scarto[lato]
		# Mescolando due pose la gamba può finire sotto il pavimento: il piede ci si appoggia sopra.
		if piedi and basso < 0.0:
			caviglia.y -= basso
		# Scale e pendenze: ogni piede va alla quota del pavimento che ha sotto. Chi è piantato ci arriva subito e ci
		# resta; chi è in aria ci si prepara strada facendo.
		var voluta := 0.0
		var verso_pendio := Quaternion.IDENTITY
		if piedi and float(suolo[lato]) != INF:
			voluta = clampf((float(suolo[lato]) - mondo.origin.y) / alto, -0.60, 0.45)
			verso_pendio = Quaternion(Vector3.UP, (in_casa.basis * (pendio[lato] as Vector3)).normalized())
		var presto := 1.0 - exp(-delta * (60.0 if _inchiodato[lato] else 16.0))
		if _inchiodato[lato] and float(suolo[lato]) != INF:
			# Piantato: la sua quota è nel mondo, non nel corpo che intanto sale. Appena tocca finisce di arrivarci.
			_alto[lato] = lerpf(_alto[lato], float(suolo[lato]), presto)
			_quota[lato] = clampf((float(_alto[lato]) - mondo.origin.y) / alto, -0.75, 0.60)
		else:
			_quota[lato] = lerpf(_quota[lato], voluta, presto)
			_alto[lato] = mondo.origin.y + float(_quota[lato]) * alto
		_pende[lato] = (_pende[lato] as Quaternion).slerp(verso_pendio, presto)
		caviglia = avampiede + _scarto[lato] + (_pende[lato] as Quaternion) * (caviglia - avampiede - _scarto[lato])
		caviglia.y += _quota[lato]
		gira = (_pende[lato] as Quaternion) * gira
		punte[lato] = mondo * (avampiede + _scarto[lato])
		caviglie[lato] = caviglia
		gambe.append([dt, dc, gira * df, ginocchio - anca, anca])

	# ------------------------------------------------ il bacino
	var gira_mira := Quaternion(Vector3.UP, -_giro_del_busto())
	var acc := spinta
	acc.y = 0.0
	var forte := acc.length()
	var inclina := Quaternion.IDENTITY
	if forte > 0.5:
		var quanto := minf(forte * 0.0165, 0.24)
		inclina = Quaternion(Vector3.UP.cross(acc / forte), quanto)
		bacino += acc / forte * quanto * 0.30
	bacino.y -= molla
	# Il bacino scende quanto serve al piede più basso.
	_giu_bacino = lerpf(_giu_bacino, minf(minf(_quota[0], _quota[1]) + 0.015, 0.0), 1.0 - exp(-delta * 16.0))
	bacino.y += _giu_bacino
	var via := verso_botta * botta
	bacino += via * 0.075
	dp = Quaternion(Vector3.UP, -_giro_del_busto() * 0.24) * inclina * dp

	# ------------------------------------------------ le gambe
	for lato in 2:
		var k := 14 + lato * 4
		var g: Array = gambe[lato]
		var dt: Quaternion = g[0]
		var dc: Quaternion = g[1]
		var df: Quaternion = g[2]
		var anca := bacino + dp * _o[k]
		var linea: Vector3 = caviglie[lato] - anca
		var l1 := _o[k + 1].length()
		var l2 := _o[k + 2].length()
		var lungo := clampf(linea.length(), absf(l1 - l2) + 0.03, (l1 + l2) * 0.998)
		var d := linea.normalized()
		# Il ginocchio resta dalla parte in cui lo piega l'animazione.
		var vecchia: Vector3 = (g[3] as Vector3)
		var vecchia_linea: Vector3 = (vecchia + dc * _o[k + 2]).normalized()
		var fuori := vecchia - vecchia_linea * vecchia.dot(vecchia_linea)
		# E un po' in fuori, come il piede: girandosi sul posto il ginocchio dietro cadeva dentro l'altro.
		var avanti := df * Vector3(0.16 if lato == 0 else -0.16, 0.25, 1.0)
		fuori = fuori.normalized() * minf(fuori.length() * 12.0, 1.0) + avanti * (0.35 if not fermo else 0.8)
		fuori = (fuori - d * fuori.dot(d)).normalized()
		var c := clampf((l1 * l1 + lungo * lungo - l2 * l2) / (2.0 * l1 * lungo), -1.0, 1.0)
		var ginocchio := d * (l1 * c) + fuori * (l1 * sqrt(1.0 - c * c))
		var nt := Quaternion((dt * _o[k + 1]).normalized(), ginocchio / l1) * dt
		var nc := Quaternion((dc * _o[k + 2]).normalized(), (d * lungo - ginocchio).normalized()) * dc
		s.set_bone_pose_rotation(_i[k], dp.inverse() * nt)
		s.set_bone_pose_rotation(_i[k + 1], nt.inverse() * nc)
		s.set_bone_pose_rotation(_i[k + 2], nc.inverse() * df)

	# ------------------------------------------------ la schiena e la testa
	var colpo := Quaternion.IDENTITY
	if absf(botta) > 0.004:
		# Il busto va via dalla parte opposta a chi ha tirato, e la spalla presa resta indietro: è la spalla che, vista
		# da dietro, dice da dove è arrivato.
		colpo = Quaternion(Vector3.UP, -di_spalla * botta * 0.46) \
				* Quaternion(Vector3.UP.cross(verso_botta).normalized(), botta * 0.60) \
				* Quaternion(Vector3.BACK, di_spalla * botta * 0.20 * absf(verso_botta.z))
	# In corsa le spalle girano al contrario del bacino e un po' cadono dalla parte del piede che spinge. È corsa
	# sciolta solo finché le mani sono libere: chi spara, o mira in su o in giù, tiene il busto fermo.
	var sciolto := (1.0 - mira) * (1.0 - clampf(absf(mira_su) / 0.40, 0.0, 1.0))
	var onda := cos(TAU * (fase - 0.04)) * corre
	var doppia := cos(TAU * 2.0 * (fase - 0.10)) * absf(corre)
	var spalle := Quaternion(Vector3.UP, onda * lerpf(0.06, 0.34, sciolto)) \
			* Quaternion(Vector3.BACK, onda * 0.085 * sciolto) * Quaternion(Vector3.RIGHT, doppia * 0.035 * sciolto)
	var alza := mira_su * lerpf(0.30, 0.52, mira)
	var petto := colpo * gira_mira * spalle * Quaternion(Vector3.RIGHT, -alza - calcio * 0.085)
	var schiena := inclina.slerp(Quaternion.IDENTITY, 0.28)
	d1 = Quaternion.IDENTITY.slerp(petto, 0.45) * inclina * d1
	d2 = Quaternion.IDENTITY.slerp(petto, 0.75) * schiena * d2
	d3 = petto * schiena * d3
	var guarda := gira_mira * Quaternion(Vector3.RIGHT, -mira_su * 0.88 + 0.05)
	# La guancia verso il calcio del lanciadardi, e la testa che accusa il colpo dopo il petto.
	guarda = Quaternion.IDENTITY.slerp(colpo, 0.75) * guarda * Quaternion(Vector3.BACK, 0.04 * mira * braccia)
	guarda = guarda * Quaternion(Vector3.UP, -onda * 0.05 * sciolto) * Quaternion(Vector3.BACK, onda * 0.035 * sciolto)
	var testa := (guarda * dh).slerp(petto * dh, 1.0 - braccia) if braccia < 1.0 else guarda * dh
	var collo := (petto * dn).slerp(testa, 0.55)
	var p1 := bacino + dp * _o[1]
	var p2 := p1 + d1 * _o[2]
	var p3 := p2 + d2 * _o[3]
	s.set_bone_pose_position(_i[0], bacino)
	s.set_bone_pose_rotation(_i[0], dp)
	s.set_bone_pose_rotation(_i[1], dp.inverse() * d1)
	s.set_bone_pose_rotation(_i[2], d1.inverse() * d2)
	s.set_bone_pose_rotation(_i[3], d2.inverse() * d3)
	s.set_bone_pose_rotation(_i[4], d3.inverse() * collo)
	s.set_bone_pose_rotation(_i[5], collo.inverse() * testa)

	# ------------------------------------------------ il lanciadardi e le braccia
	if braccia <= 0.0:
		return
	# Le clavicole vanno avanti con le braccia; la destra si porta anche il contraccolpo.
	var cl := d3 * Quaternion(Vector3.UP, deg_to_rad(lerpf(-8.0, -12.0, mira)))
	var cr := d3 * Quaternion(Vector3.UP, deg_to_rad(lerpf(6.0, 11.0, mira) - 10.0 * calcio))
	var sl := p3 + d3 * _o[6] + cl * _o[7]
	var sr := p3 + d3 * _o[10] + cr * _o[11]
	var mezzo := (sl + sr) * 0.5
	# Il lanciadardi molleggia meno delle spalle che lo portano: chi mira lo tiene fermo.
	if _spalle_calme == Vector3.INF or _spalle_calme.distance_to(mezzo) > 0.35:
		_spalle_calme = mezzo
	_spalle_calme = _spalle_calme.lerp(mezzo, 1.0 - exp(-delta * 7.0))
	mezzo = mezzo.lerp(_spalle_calme, lerpf(0.30, 0.55, mira))
	_mezzo_spalle = mezzo
	var canna := gira_mira * Quaternion(Vector3.RIGHT, -mira_su)
	var pende := gira_mira * Quaternion(Vector3.RIGHT, -mira_su * 0.75)
	var arma := (canna * _guardia()).slerp(canna, mira)
	# In guardia il lanciadardi va dietro alla corsa: gira con le spalle e dondola.
	arma = Quaternion(Vector3.UP, onda * 0.20 * sciolto) * Quaternion(Vector3.BACK, onda * 0.17 * sciolto) \
			* Quaternion(Vector3.RIGHT, doppia * 0.07 * sciolto) * arma
	arma = Quaternion.IDENTITY.slerp(colpo, 0.8) * arma * Quaternion(Vector3.RIGHT, -0.21 * calcio)
	var dove := mezzo + pende * POSTO_PORTA.lerp(POSTO_MIRA, mira)
	dove += arma * Vector3(0.0, 0.0, -0.078 * calcio) \
			+ Vector3(onda * 0.035, -doppia * 0.022, 0.0) * sciolto
	var bs := Basis(d3)
	_braccio(s, 0, 7, bs, cl, sl, arma * _polso[0] + dove, arma * _impugna[0], bs * Vector3(0.55, -1.0, 0.10), d3)
	_braccio(s, 1, 11, bs, cr, sr, arma * _polso[1] + dove, arma * _impugna[1],
			bs * Vector3(-0.62, lerpf(-1.0, -0.72, mira), -0.25), d3)


## In guardia la canna sta in su, sopra la spalla destra: dietro la schiena chi gioca non la vedeva mai (26/12/2026).
static var _q_guardia := Quaternion.IDENTITY
static var _guardia_fatta := false

static func _guardia() -> Quaternion:
	if not _guardia_fatta:
		var z := Vector3(-0.24, 0.84, 0.49).normalized()
		var x := Vector3(0.45, 0.40, -0.80).cross(z).normalized()
		_q_guardia = Basis(x, z.cross(x), z).get_rotation_quaternion()
		_guardia_fatta = true
	return _q_guardia


func _giro_del_busto() -> float:
	return -angolo


## Un braccio dalla spalla al polso, col gomito dalla parte di `polo`.
func _braccio(s: Skeleton3D, lato: int, k: int, _petto: Basis, clavicola: Quaternion, spalla: Vector3, polso: Vector3,
		mano: Quaternion, polo: Vector3, d3: Quaternion) -> void:
	var r: Array = _braccio_r[lato]
	var l1: float = r[2]
	var l2: float = r[3]
	var linea := polso - spalla
	var lungo := clampf(linea.length(), 0.10, (l1 + l2) * 0.996)
	var d := linea.normalized()
	polo = (polo - d * polo.dot(d)).normalized()
	var c := clampf((l1 * l1 + lungo * lungo - l2 * l2) / (2.0 * l1 * lungo), -1.0, 1.0)
	var gomito := d * (l1 * c) + polo * (l1 * sqrt(1.0 - c * c))
	var cerniera := d.cross(polo).normalized()
	var su := (_telaio(gomito / l1, cerniera) * (r[0] as Basis)).get_rotation_quaternion()
	var giu := (_telaio((d * lungo - gomito).normalized(), cerniera) * (r[1] as Basis)).get_rotation_quaternion()
	var qs := [d3.inverse() * clavicola, clavicola.inverse() * su, su.inverse() * giu, giu.inverse() * mano]
	for j in 4:
		var osso := _i[k - 1 + j]
		var q: Quaternion = qs[j]
		if braccia < 1.0:
			q = s.get_bone_pose_rotation(osso).slerp(q, braccia)
		s.set_bone_pose_rotation(osso, q)


## Decide se il piede è a terra e di quanto va spostato perché resti dov'era.
func _appoggia(lato: int, basso: float, avampiede: Vector3, mondo: Transform3D, in_casa: Transform3D, giro_piede: float,
		delta: float) -> void:
	if not piedi:
		_inchiodato[lato] = false
		_passetto[lato] = -1.0
		_scarto[lato] *= exp(-delta * 20.0)
		_giro_piede[lato] *= exp(-delta * 20.0)
		return
	if passo_giro >= 0.0:
		_passetto[lato] = -1.0
		_passo_sul_posto(lato, avampiede, mondo, in_casa, giro_piede)
		return
	if float(_passetto[lato]) >= 0.0:
		_fai_il_passetto(lato, delta)
		# Finito il passetto ci si pianta subito, in questo stesso fotogramma.
		if float(_passetto[lato]) >= 0.0:
			return
	if not _inchiodato[lato]:
		if basso < APPOGGIA:
			_inchiodato[lato] = true
			# Si parte da dove il piede si vede adesso, scarto compreso: niente salti.
			_posto[lato] = mondo * (avampiede + _scarto[lato])
			_verso[lato] = giro_piede + _giro_piede[lato]
		else:
			var cala := exp(-delta * 13.0)
			_scarto[lato] *= cala
			_giro_piede[lato] *= cala
			return
	elif basso > STACCA:
		_inchiodato[lato] = false
		return
	var di_quanto := in_casa * (_posto[lato] as Vector3) - avampiede
	di_quanto.y = 0.0
	var gira := wrapf(float(_verso[lato]) - giro_piede, -PI, PI)
	var lontano := di_quanto.length()
	_scarto[lato] = di_quanto
	_giro_piede[lato] = gira
	correzione[lato] = lontano
	var altro_a_posto: bool = float(_passetto[1 - lato]) < 0.0 and _inchiodato[1 - lato]
	if lontano > TIRA_FINO_A or absf(gira) > 1.0:
		_parti_col_passetto(lato, PASSETTO)
	elif fermo and altro_a_posto and (lontano > 0.05 or absf(gira) > 0.16):
		_parti_col_passetto(lato, PASSETTO_FERMO)


func _parti_col_passetto(lato: int, dura: float) -> void:
	_inchiodato[lato] = false
	_passetto[lato] = 0.0
	_passetto_dura[lato] = dura
	_da_dove[lato] = _scarto[lato]
	_da_giro[lato] = _giro_piede[lato]


func _fai_il_passetto(lato: int, delta: float) -> void:
	var u := float(_passetto[lato]) + delta / float(_passetto_dura[lato])
	var da: Vector3 = _da_dove[lato]
	# Arriva sul posto prima di posarsi: chi si posa mentre ancora si sposta, striscia.
	var resta := 1.0 - smoothstep(0.0, 0.82, u)
	_scarto[lato] = Vector3(da.x * resta, clampf(da.length() * 0.35, 0.03, 0.08) * pow(maxf(sin(PI * minf(u, 1.0)), 0.0), 0.6), da.z * resta)
	_giro_piede[lato] = float(_da_giro[lato]) * resta
	_passetto[lato] = u if u < 1.0 else -1.0


## Girandosi sul posto i piedi si muovono uno alla volta: ognuno si alza, va dove starà a giro finito, e si riappoggia.
func _passo_sul_posto(lato: int, avampiede: Vector3, mondo: Transform3D, in_casa: Transform3D, giro_piede: float) -> void:
	var primo := 0 if resta_da_girare > 0.0 else 1
	var u := clampf(passo_giro / 0.55 if lato == primo else (passo_giro - 0.42) / 0.55, 0.0, 1.0)
	if passo_giro < 0.02 or not _inchiodato[lato]:
		if not _inchiodato[lato]:
			_posto[lato] = mondo * (avampiede + _scarto[lato])
			_verso[lato] = giro_piede + _giro_piede[lato]
			_inchiodato[lato] = true
		_da_dove[lato] = _posto[lato]
		_da_giro[lato] = _verso[lato]
	var gira := Quaternion(Vector3.UP, resta_da_girare)
	var arrivo := mondo * (gira * avampiede)
	# Arrivato, resta lì: se la mira continua a girare ci penserà il prossimo passo.
	if u < 1.0:
		var t := smoothstep(0.0, 0.88, u)
		_posto[lato] = (_da_dove[lato] as Vector3).lerp(arrivo, t)
		_verso[lato] = lerp_angle(_da_giro[lato], giro_piede + resta_da_girare, t)
	var di_quanto := in_casa * (_posto[lato] as Vector3) - avampiede
	di_quanto.y = 0.075 * pow(maxf(sin(PI * u), 0.0), 0.6)
	_scarto[lato] = di_quanto
	_giro_piede[lato] = wrapf(float(_verso[lato]) - giro_piede, -PI, PI)
