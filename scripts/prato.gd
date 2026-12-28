extends Node

## **Erba, paglia e ciottoli: da vicino interi, da lontano semplici, senza uno scatto** (prototipo, tappa 23, 27/12/2026).
##
## Un ciuffo ha 75 triangoli, un ciottolo 80, e fin qui li avevano uguali fino a 32 metri: i gruppi sono larghi dodici metri, il motore misura la distanza
## dal gruppo e non passa mai alla forma semplice. Qui ogni gruppo è diviso in celle da tre metri: le vicine si disegnano intere, le altre semplici (15
## triangoli il ciuffo, 20 il ciottolo).
##
## **Non cambia niente mentre si cammina**: prima di arrivare alla distanza del cambio la forma intera scivola piano dentro quella semplice (lo fa lo shader,
## con `CUSTOM0`), e quando si scambiano sono già la stessa. Le celle hanno mezzo metro di margine per questo.

const CELLA := 3.0
const SCARTO := 0.5         ## metri: ogni quanto si rifà il conto, e il margine delle celle
## Dove finisce di scivolare: gli stessi numeri sono in `prato.gdshader` e in `castello.gdshader`.
const FINE := {"erba": 6.0, "paglia": 0.0, "sassi": 7.0}
const PIU_LARGO := 1.45     ## la base del filo semplice: così copre quanto quello intero

var accesa := false
## Solo per controllare che il cambio non si veda: tutte intere, ma scivolate come se fossero semplici.
var tutte_intere := false
var _quadri: Array[Dictionary] = []
var _qui := Vector3.INF
var _forme := {}


func prepara(sparse: Array[Dictionary], nodi: Array[MultiMeshInstance3D], semi: Dictionary, prato: Material, pietra: Material, padre: Node) -> void:
	process_priority = 900001
	process_mode = Node.PROCESS_MODE_ALWAYS
	for s: String in semi:
		if s.begins_with("erba"):
			_forme[s] = _ciuffo(semi[s])
		elif s.begins_with("sassi"):
			_forme[s] = _sasso(semi[s])
		else:
			_forme[s] = [_fai((semi[s] as Mesh).surface_get_arrays(0), false)]
	for i in nodi.size():
		var tipo: String = sparse[i]["tipo"]
		var dati: PackedFloat32Array = sparse[i]["dati"]
		var per := {}
		for k in dati.size() / 20:
			var c := Vector2i(floori(dati[20 * k + 3] / CELLA), floori(dati[20 * k + 11] / CELLA))
			if not per.has(c):
				per[c] = [PackedFloat32Array(), INF, -INF]
			var suoi: PackedFloat32Array = per[c][0]
			suoi.append_array(dati.slice(20 * k, 20 * k + 20))
			per[c][0] = suoi
			per[c][1] = minf(per[c][1], dati[20 * k + 7])
			per[c][2] = maxf(per[c][2], dati[20 * k + 7])
		var celle: Array = []
		for c: Vector2i in per:
			celle.append([per[c][0], AABB(Vector3(c.x * CELLA, per[c][1], c.y * CELLA), Vector3(CELLA, per[c][2] - per[c][1], CELLA))])
		var scatola := nodi[i].multimesh.get_aabb()
		var q := {"tipo": tipo, "vicino": nodi[i], "celle": celle, "stato": PackedByteArray(), "prima": nodi[i].multimesh, "pelle": nodi[i].material_override, "scatola": scatola,
				"nuova": prato if tipo != "sassi" else pietra, "lontano": null}
		q["mio"] = _tante(_forme[sparse[i]["seme"]][0], dati)
		if tipo != "paglia":
			var l := MultiMeshInstance3D.new()
			l.multimesh = _tante(_forme[sparse[i]["seme"]][1], dati)
			l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			l.material_override = q["nuova"]
			l.custom_aabb = scatola
			l.visible = false
			padre.add_child(l)
			q["lontano"] = l
		_quadri.append(q)


func _tante(m: Mesh, dati: PackedFloat32Array) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = m
	mm.instance_count = dati.size() / 20
	mm.buffer = dati
	return mm


func accendi(si: bool) -> void:
	accesa = si
	_qui = Vector3.INF
	for q in _quadri:
		var v: MultiMeshInstance3D = q["vicino"]
		v.multimesh = q["mio"] if si else q["prima"]
		v.material_override = q["nuova"] if si else q["pelle"]
		v.custom_aabb = q["scatola"] if si else AABB()
		q["stato"] = PackedByteArray()
		v.visible = true
		if q["lontano"] != null:
			(q["lontano"] as Node3D).visible = false


func _process(_delta: float) -> void:
	if not accesa:
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var occhio := camera.global_position
	if occhio.distance_squared_to(_qui) > SCARTO * SCARTO:
		_qui = occhio
		_dividi(occhio)
	for q in _quadri:
		var l: MultiMeshInstance3D = q["lontano"]
		var v: MultiMeshInstance3D = q["vicino"]
		if l != null and (l.layers != v.layers or l.visibility_range_end != v.visibility_range_end):
			l.layers = v.layers
			l.visibility_range_end = v.visibility_range_end


func _dividi(occhio: Vector3) -> void:
	for q in _quadri:
		if q["lontano"] == null:
			continue
		var celle: Array = q["celle"]
		var stato := PackedByteArray()
		stato.resize(celle.size())
		var fine: float = FINE[q["tipo"]] + SCARTO
		for i in celle.size():
			var a: AABB = celle[i][1]
			stato[i] = 1 if tutte_intere or ((occhio - a.get_center()).abs() - a.size * 0.5).max(Vector3.ZERO).length() < fine else 0
		if stato == q["stato"]:
			continue
		q["stato"] = stato
		var vicine := PackedFloat32Array()
		var lontane := PackedFloat32Array()
		for i in celle.size():
			if stato[i] == 1:
				vicine.append_array(celle[i][0])
			else:
				lontane.append_array(celle[i][0])
		_metti(q["vicino"], vicine, lontane)
		_metti(q["lontano"], lontane, vicine)


## Il blocco resta sempre della stessa misura: se ne disegna solo la prima parte.
func _metti(n: MultiMeshInstance3D, queste: PackedFloat32Array, altre: PackedFloat32Array) -> void:
	n.visible = not queste.is_empty()
	if n.visible:
		n.multimesh.buffer = queste + altre
		n.multimesh.visible_instance_count = queste.size() / 20


## Il ciuffo: quindici fili di sette punti. Ogni punto sa di quanto spostarsi per stare sul triangolo solo del filo semplice.
func _ciuffo(seme: Mesh) -> Array:
	var a := seme.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var t: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var va := PackedFloat32Array()
	var tinte := PackedFloat32Array()
	var punte := PackedVector2Array() ## dove sta la punta del filo: da lontano il vento lo muove tutto insieme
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
		var base := [mezzo + (v[o] - mezzo) * PIU_LARGO, mezzo + (v[o + 1] - mezzo) * PIU_LARGO]
		for k in 7:
			var su := t[o + k].x
			var dove: Vector3 = (base[k % 2] as Vector3).lerp(v[o + 6], su)
			var di := c[o].lerp(c[o + 6], su)
			va.append_array([dove.x - v[o + k].x, dove.y - v[o + k].y, dove.z - v[o + k].z])
			punte.append(Vector2(v[o + 6].x, v[o + 6].z))
			tinte.append_array([di.r - c[o + k].r, di.g - c[o + k].g, di.b - c[o + k].b])
		for k: int in [0, 1, 6]:
			bv.append(base[k] if k < 2 else v[o + 6])
			bn.append(a[Mesh.ARRAY_NORMAL][o + k])
			bc.append(c[o + k])
			bu.append(Vector2(v[o + 6].x, v[o + 6].z))
			bt.append(t[o + k])
			indici.append(indici.size())
	a[Mesh.ARRAY_CUSTOM0] = va
	a[Mesh.ARRAY_CUSTOM1] = tinte
	a[Mesh.ARRAY_TEX_UV] = punte
	b[Mesh.ARRAY_VERTEX] = bv
	b[Mesh.ARRAY_NORMAL] = bn
	b[Mesh.ARRAY_COLOR] = bc
	b[Mesh.ARRAY_TEX_UV] = bu
	b[Mesh.ARRAY_TEX_UV2] = bt
	b[Mesh.ARRAY_INDEX] = indici
	return [_fai(a, true), _fai(b, false)]


## Il ciottolo: i dodici punti che toccano cinque triangoli restano, gli altri trenta scivolano a metà fra i due che hanno accanto.
func _sasso(seme: Mesh) -> Array:
	var a := seme.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var vicini: Array = []
	for k in v.size():
		vicini.append({})
	for k in ix.size() / 3:
		for j in 3:
			vicini[ix[3 * k + j]][ix[3 * k + (j + 1) % 3]] = true
			vicini[ix[3 * k + (j + 1) % 3]][ix[3 * k + j]] = true
	var va := PackedFloat32Array()
	var norme := PackedFloat32Array()
	var uv := PackedVector2Array()
	var fra := {}
	for k in v.size():
		var due: Array = vicini[k].keys().filter(func(x: int) -> bool: return vicini[x].size() == 5)
		if vicini[k].size() == 5 or due.size() != 2:
			va.append_array([0, 0, 0])
			norme.append_array([0, 0, 0])
			uv.append(Vector2.ZERO)
			continue
		fra[k] = due
		var d := (v[due[0]] + v[due[1]]) * 0.5 - v[k]
		var n: Vector3 = ((a[Mesh.ARRAY_NORMAL][due[0]] + a[Mesh.ARRAY_NORMAL][due[1]]) * 0.5) - a[Mesh.ARRAY_NORMAL][k]
		va.append_array([d.x, d.y, d.z])
		norme.append_array([n.x, n.y, n.z])
		uv.append((a[Mesh.ARRAY_TEX_UV][due[0]] + a[Mesh.ARRAY_TEX_UV][due[1]]) * 0.5 - a[Mesh.ARRAY_TEX_UV][k])
	var pochi := PackedInt32Array()
	for k in ix.size() / 3:
		# Dei quattro triangoli in cui ne era diviso uno, quello di mezzo ha tre punti a metà: da lui si risale ai tre angoli.
		var m := [ix[3 * k], ix[3 * k + 1], ix[3 * k + 2]]
		if not (fra.has(m[0]) and fra.has(m[1]) and fra.has(m[2])):
			continue
		for j in 3:
			var uno: Array = fra[m[j]]
			var altro: Array = fra[m[(j + 1) % 3]]
			pochi.append(uno[0] if uno[0] in altro else uno[1])
	print("ciottolo: ", ix.size() / 3, " triangoli, semplice ", pochi.size() / 3, ", punti a metà ", fra.size())
	var b := a.duplicate()
	b[Mesh.ARRAY_INDEX] = pochi
	a[Mesh.ARRAY_CUSTOM0] = va
	a[Mesh.ARRAY_CUSTOM1] = norme
	a[Mesh.ARRAY_TEX_UV2] = uv
	b[Mesh.ARRAY_TEX_UV2] = null
	return [_fai(a, true), _fai(b, false)]


## Chi non scivola porta degli zeri: nella pagina un canale che manca non vale zero, vale quello che è rimasto da un'altra forma.
func _fai(a: Array, scivola: bool) -> ArrayMesh:
	var m := ArrayMesh.new()
	var tre := Mesh.ARRAY_CUSTOM_RGB_FLOAT
	if not scivola:
		var zeri := PackedFloat32Array()
		zeri.resize((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() * 3)
		a[Mesh.ARRAY_CUSTOM0] = zeri
		a[Mesh.ARRAY_CUSTOM1] = zeri
		if a[Mesh.ARRAY_TEX_UV2] == null:
			var piani := PackedVector2Array()
			piani.resize(zeri.size() / 3)
			a[Mesh.ARRAY_TEX_UV2] = piani
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, tre << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | tre << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	return m
