class_name AltoLivelloPrato
extends Node

## **Erba e ciottoli del castello: da vicino interi, da lontano semplici, senza uno scatto** (tappa 23, E9, 28/12/2026).
##
## Un ciuffo ha 75 triangoli e un ciottolo 80, e fin qui li avevano uguali fino a 32 metri: i gruppi sono larghi dodici metri, il motore misura
## la distanza dal gruppo e non passa mai alla forma semplice. Qui ogni gruppo è diviso in celle da tre metri: le vicine si disegnano intere, le
## altre semplici (15 triangoli il ciuffo, 20 il ciottolo).
##
## **Non cambia niente mentre si cammina.** Prima di arrivare alla distanza del cambio la forma intera scivola piano dentro quella semplice (lo fa
## lo shader, con `CUSTOM0`), e quando si scambiano sono già la stessa. Le celle hanno mezzo metro di margine per questo.

const CELLA := 3.0
const SCARTO := 0.5         ## metri: ogni quanto si rifà il conto, e il margine delle celle
## A quanti metri si finisce di scivolare: gli stessi numeri sono in `prato.gdshader` e in `castello.gdshader`. La paglia resta com'è.
const FINE := {"erba": 10.0, "sassi": 10.0}
## Nel castello grande (`rado`): fin dove sono interi, e fin dove ci sono. Prima di sparire si ritirano piano nella terra (lo fanno gli shader: `prato24`,
## e `castello` con `SASSI_VICINI`), quindi non c'è un punto in cui compaiono. Ciottoli e paglia hanno solo la forma intera.
const FINE_RADO := {"erba": 6.0, "sassi": 7.0, "paglia": 12.0}
const OLTRE_RADO := {"erba": 20.0, "sassi": 7.0, "paglia": 12.0}
const GRANDE := 0.5         ## metri: quanto sporge al massimo un ciuffo da dove è piantato
const PIU_LARGO := 1.45     ## la base del filo semplice: così copre quanto quello intero
## **Il castello grande** (tappa 24): oltre i dieci metri resta un filo sì e uno no, più largo; quelli che mancano si sono già stretti fino a sparire
## prima del cambio. E del ciottolo lontano non si disegna la pancia.
static var rado := false
const _TRE := Mesh.ARRAY_CUSTOM_RGB_FLOAT
## Come sono scritti i due canali di chi scivola: serve anche a chi rifà una di queste forme (`Schegge`).
const FORMATO := _TRE << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | _TRE << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT


## Un gruppo di cose sparse: i due nodi (`lontano` manca a chi non ha la forma semplice), e le sue celle.
class Quadro:
	var vicino: MultiMeshInstance3D
	var lontano: MultiMeshInstance3D
	var fine := 0.0
	var oltre := INF                       ## più in là non c'è niente (`rado`)
	var tutto := 0                         ## i numeri del suo blocco, che resta sempre della stessa misura
	var centro := Vector3.ZERO
	var mezza := Vector3.ZERO
	var dati: Array[PackedFloat32Array] = []
	var poche := PackedInt32Array()        ## di ogni cella, quanti numeri restano coi dettagli «pochi»
	var centri := PackedVector3Array()
	var mezze := PackedVector3Array()
	var stato := PackedByteArray()         ## uno: la cella è intera

	func distanza(da: Vector3, k: int) -> float:
		return ((da - centri[k]).abs() - mezze[k]).max(Vector3.ZERO).length()

	func distanza_da_tutto(da: Vector3) -> float:
		return ((da - centro).abs() - mezza).max(Vector3.ZERO).length()


var _quadri: Array[Quadro] = []
var _qui := Vector3.INF
var _tutta := true
var _spento := false


## Le due forme di ogni seme: [intera, semplice]. Chi non ne ha una semplice ne ha una sola; un ciottolo ne ha anche una terza, intera e che
## resta com'è a ogni distanza: da lì nascono le schegge.
static func forme(semi: Dictionary) -> Dictionary:
	var fuori := {}
	for s: String in semi:
		if s.begins_with("erba"):
			fuori[s] = _ciuffo(semi[s])
		elif s.begins_with("sassi"):
			fuori[s] = _sasso(semi[s])
		else:
			fuori[s] = [_ferma((semi[s] as Mesh).surface_get_arrays(0))]
	return fuori


## `sparse` sono i gruppi come li scrive la cottura, e `vicini` i nodi che li disegnano, nello stesso ordine. Torna i nodi di quelli lontani,
## sempre nello stesso ordine: niente dove non servono.
func prepara(sparse: Array[Dictionary], vicini: Array[MultiMeshInstance3D], due_forme: Dictionary) -> Array[MultiMeshInstance3D]:
	# Dopo la camera, e dopo `AltoLivelloVista`.
	process_priority = 900001
	var lontani: Array[MultiMeshInstance3D] = []
	for i in vicini.size():
		var tipo: String = sparse[i]["tipo"]
		lontani.append(null)
		if not (FINE_RADO if rado else FINE).has(tipo):
			continue
		var q := Quadro.new()
		q.vicino = vicini[i]
		q.fine = float((FINE_RADO if rado else FINE)[tipo]) + SCARTO
		if rado:
			q.oltre = float(OLTRE_RADO[tipo]) + SCARTO
		var scatola := q.vicino.multimesh.get_aabb()
		_a_celle(q, sparse[i]["dati"], int(sparse[i]["pochi"]))
		q.lontano = MultiMeshInstance3D.new()
		q.lontano.multimesh = tante((due_forme[sparse[i]["seme"]] as Array)[mini(1, (due_forme[sparse[i]["seme"]] as Array).size() - 1)], sparse[i]["dati"])
		q.lontano.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.lontano.material_override = q.vicino.material_override
		# La scatola è quella del gruppo intero, scritta a mano: se no il motore la riconta a ogni cambio, e la distanza del gruppo si sposta. Chi è
		# vicino ne porta una sua, delle sole celle accese (`_metti`): quelle alle spalle non si disegnano.
		q.lontano.multimesh.custom_aabb = scatola
		q.vicino.multimesh.custom_aabb = scatola
		q.vicino.get_parent().add_child(q.lontano)
		lontani[i] = q.lontano
		_quadri.append(q)
	return lontani


static func tante(m: Mesh, dati: PackedFloat32Array) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	# Il colore serve anche se è bianco: nella pagina chi non ce l'ha moltiplica la tinta per quello che trova.
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = m
	mm.instance_count = dati.size() / 20
	mm.buffer = dati
	return mm


func _a_celle(q: Quadro, dati: PackedFloat32Array, pochi: int) -> void:
	q.tutto = dati.size()
	var quale := {}
	var bassi := PackedVector3Array()
	var alti := PackedVector3Array()
	for k in dati.size() / 20:
		var p := Vector3(dati[20 * k + 3], dati[20 * k + 7], dati[20 * k + 11])
		var c := Vector2i(floori(p.x / CELLA), floori(p.z / CELLA))
		if not quale.has(c):
			quale[c] = q.dati.size()
			q.dati.append(PackedFloat32Array())
			q.poche.append(0)
			bassi.append(p)
			alti.append(p)
		var n: int = quale[c]
		var suoi := q.dati[n]
		suoi.append_array(dati.slice(20 * k, 20 * k + 20))
		q.dati[n] = suoi
		# I primi `pochi` di tutto il gruppo vengono prima anche in ogni cella.
		if k < pochi:
			q.poche[n] = suoi.size()
		bassi[n] = bassi[n].min(p)
		alti[n] = alti[n].max(p)
	var basso := Vector3.INF
	var alto := -Vector3.INF
	for n in q.dati.size():
		q.centri.append((bassi[n] + alti[n]) * 0.5)
		q.mezze.append((alti[n] - bassi[n]) * 0.5)
		basso = basso.min(bassi[n])
		alto = alto.max(alti[n])
	q.centro = (basso + alto) * 0.5
	q.mezza = (alto - basso) * 0.5


## Tutta o poca, coi dettagli scelti (`AltoLivello._quantita`).
func quantita(tutta: bool) -> void:
	_tutta = tutta
	for q in _quadri:
		if q.oltre < INF:
			q.vicino.visibility_range_end = 0.0
			q.lontano.visibility_range_end = 0.0
		elif q.vicino.visibility_range_end > 0.0:
			q.lontano.visibility_range_end = q.vicino.visibility_range_end
			q.vicino.visibility_range_end = 0.0
	_rifai()


## Per il banco della scheda: via tutto, o di nuovo com'era.
func togli(via: bool) -> void:
	_spento = via
	_rifai()


func _rifai() -> void:
	_qui = Vector3.INF
	for q in _quadri:
		q.stato = PackedByteArray()
		if _spento:
			q.vicino.visible = false
			q.lontano.visible = false


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null and not _spento:
		aggiorna(camera.global_position)


func aggiorna(occhio: Vector3) -> void:
	if occhio.distance_squared_to(_qui) <= SCARTO * SCARTO:
		return
	_qui = occhio
	for q in _quadri:
		# Quasi tutti i gruppi stanno lontani, e ci restano: non si guarda cella per cella.
		var addosso := q.distanza_da_tutto(occhio) < (q.fine if q.oltre == INF else q.oltre)
		if not addosso and not q.stato.is_empty() and not q.stato.has(1) and (q.oltre == INF or not q.stato.has(0)):
			continue
		var stato := PackedByteArray()
		stato.resize(q.dati.size())
		if q.oltre < INF:
			stato.fill(2)
		if addosso:
			for k in stato.size():
				var d := q.distanza(occhio, k)
				stato[k] = 1 if d < q.fine else (0 if d < q.oltre else 2)
		if stato != q.stato:
			q.stato = stato
			_metti(q.vicino, q, 1)
			_metti(q.lontano, q, 0)


func _metti(n: MultiMeshInstance3D, q: Quadro, quali: int) -> void:
	var queste := PackedFloat32Array()
	for k in q.stato.size():
		if q.stato[k] == quali:
			queste.append_array(q.dati[k] if _tutta else q.dati[k].slice(0, q.poche[k]))
	n.visible = not queste.is_empty()
	if n.visible:
		if quali == 1 or q.oltre < INF:
			var scatola := AABB(q.centri[q.stato.find(quali)], Vector3.ZERO)
			for k in q.stato.size():
				if q.stato[k] == quali:
					scatola = scatola.merge(AABB(q.centri[k] - q.mezze[k], q.mezze[k] * 2.0))
			n.custom_aabb = scatola.grow(GRANDE)
		var quante := queste.size() / 20
		# Il blocco resta della stessa misura, e se ne disegna solo la prima parte.
		queste.resize(q.tutto)
		n.multimesh.buffer = queste
		n.multimesh.visible_instance_count = quante


## Il ciuffo: quindici fili di sette punti. Ogni punto sa di quanto spostarsi per stare sul triangolo solo del filo semplice.
static func _ciuffo(seme: Mesh) -> Array[Mesh]:
	var a := seme.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var t: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var sposta := PackedFloat32Array()
	var tinge := PackedFloat32Array()
	var punte := PackedVector2Array() # dove sta la punta del filo: da lontano il vento lo muove tutto insieme
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	var bv := PackedVector3Array()
	var bn := PackedVector3Array()
	var bc := PackedColorArray()
	var bu := PackedVector2Array()
	var bt := PackedVector2Array()
	var indici := PackedInt32Array()
	for f in v.size() / 7:
		var o := 7 * f
		var mezzo := (v[o] + v[o + 1]) * 0.5
		var punta := v[o + 6]
		var resta := not rado or f % 2 == 0
		var largo := (PIU_LARGO * 1.6 if rado else PIU_LARGO) if resta else 0.0
		var base := [mezzo + (v[o] - mezzo) * largo, mezzo + (v[o + 1] - mezzo) * largo]
		for k in 7:
			var su := t[o + k].x
			var dove: Vector3 = (base[k % 2] as Vector3).lerp(punta, su) - v[o + k]
			var di := c[o].lerp(c[o + 6], su)
			sposta.append_array([dove.x, dove.y, dove.z])
			punte.append(Vector2(punta.x, punta.z))
			tinge.append_array([di.r - c[o + k].r, di.g - c[o + k].g, di.b - c[o + k].b])
		if not resta:
			continue
		for k: int in [0, 1, 6]:
			bv.append(base[k] if k < 2 else punta)
			bn.append(a[Mesh.ARRAY_NORMAL][o + k])
			bc.append(c[o + k])
			bu.append(Vector2(punta.x, punta.z))
			bt.append(t[o + k])
			indici.append(indici.size())
	a[Mesh.ARRAY_TEX_UV] = punte
	b[Mesh.ARRAY_VERTEX] = bv
	b[Mesh.ARRAY_NORMAL] = bn
	b[Mesh.ARRAY_COLOR] = bc
	b[Mesh.ARRAY_TEX_UV] = bu
	b[Mesh.ARRAY_TEX_UV2] = bt
	b[Mesh.ARRAY_INDEX] = indici
	return [_scivola(a, sposta, tinge), _ferma(b)]


## Il ciottolo: i dodici punti che toccano cinque triangoli restano, gli altri trenta scivolano a metà fra i due che hanno accanto.
static func _sasso(seme: Mesh) -> Array[Mesh]:
	var a := seme.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var accanto: Array[Dictionary] = []
	for k in v.size():
		accanto.append({})
	for k in ix.size() / 3:
		for j in 3:
			accanto[ix[3 * k + j]][ix[3 * k + (j + 1) % 3]] = true
			accanto[ix[3 * k + (j + 1) % 3]][ix[3 * k + j]] = true
	var sposta := PackedFloat32Array()
	var gira := PackedFloat32Array()
	var foto := PackedVector2Array()
	var fra := {}
	for k in v.size():
		var due: Array = accanto[k].keys().filter(func(x: int) -> bool: return accanto[x].size() == 5)
		var dv := Vector3.ZERO
		var dn := Vector3.ZERO
		var du := Vector2.ZERO
		if accanto[k].size() != 5 and due.size() == 2:
			fra[k] = due
			dv = (v[due[0]] + v[due[1]]) * 0.5 - v[k]
			dn = (n[due[0]] + n[due[1]]) * 0.5 - n[k]
			du = (u[due[0]] + u[due[1]]) * 0.5 - u[k]
		sposta.append_array([dv.x, dv.y, dv.z])
		gira.append_array([dn.x, dn.y, dn.z])
		foto.append(du)
	var pochi := PackedInt32Array()
	for k in ix.size() / 3:
		# Dei quattro triangoli in cui ne era diviso uno, quello di mezzo ha tre punti a metà: da lui si risale ai tre angoli.
		var m := [ix[3 * k], ix[3 * k + 1], ix[3 * k + 2]]
		if not (fra.has(m[0]) and fra.has(m[1]) and fra.has(m[2])):
			continue
		if rado and n[m[0]].y + n[m[1]].y + n[m[2]].y < -0.4:
			continue
		for j in 3:
			var uno: Array = fra[m[j]]
			pochi.append(uno[0] if uno[0] in fra[m[(j + 1) % 3]] else uno[1])
	a[Mesh.ARRAY_TEX_UV2] = null
	var intera := a.duplicate()
	var semplice := a.duplicate()
	semplice[Mesh.ARRAY_INDEX] = pochi
	a[Mesh.ARRAY_TEX_UV2] = foto
	return [_scivola(a, sposta, gira), _ferma(semplice), _ferma(intera)]


## Chi non scivola porta degli zeri: nella pagina un canale che manca non vale zero, vale quello che è rimasto da un'altra forma.
static func _ferma(a: Array) -> ArrayMesh:
	var quanti := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var zeri := PackedFloat32Array()
	zeri.resize(quanti * 3)
	if a[Mesh.ARRAY_TEX_UV2] == null:
		var piani := PackedVector2Array()
		piani.resize(quanti)
		a[Mesh.ARRAY_TEX_UV2] = piani
	return _scivola(a, zeri, zeri)


static func _scivola(a: Array, uno: PackedFloat32Array, due: PackedFloat32Array) -> ArrayMesh:
	a[Mesh.ARRAY_CUSTOM0] = uno
	a[Mesh.ARRAY_CUSTOM1] = due
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, FORMATO)
	return m
