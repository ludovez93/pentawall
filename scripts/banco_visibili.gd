class_name BancoVisibili
extends RefCounted

## **Solo per la prova delle cadute** (`BancoScheda`, tappa 23, E8): dalla vista del banco, ferma, ogni pezzo di pietra coi soli triangoli girati
## verso la camera e grandi almeno mezzo punto. Sono un terzo di quelli che si mandano: se così il telefono non cade, il lavoro è lì.

const LARGO := 1048.0 ## mezzo schermo, in punti della scena a nitidezza 0,80
const ALTO := 450.0
const PIU_PICCOLO := 0.5

var _prima := {}


## Prepara le forme magre, un pezzo per fotogramma.
func prepara(vista: AltoLivelloVista, camera: Camera3D, albero: SceneTree) -> void:
	var pezzi: Array[MeshInstance3D] = vista.get("_pezzi")
	var tabella: PackedByteArray = vista.get("_tabella")
	var riga := vista.zona(camera.global_position)
	if riga < 0:
		return
	var da := riga * (pezzi.size() + (vista.get("_quadri") as Array).size())
	var lati := camera.get_camera_projection() * Projection(camera.global_transform.affine_inverse())
	for i in pezzi.size():
		if tabella[da + i] == AltoLivelloVista.NIENTE or pezzi[i].layers == 0:
			continue
		var magra := _magra(pezzi[i].mesh as ArrayMesh, tabella[da + i], lati, camera.global_position)
		if magra != null:
			_prima[pezzi[i]] = [pezzi[i].mesh, magra]
		await albero.process_frame


func metti(si: bool) -> void:
	for pezzo: MeshInstance3D in _prima:
		pezzo.mesh = _prima[pezzo][1 if si else 0]


func _magra(forma: ArrayMesh, quale: int, lati: Projection, occhio: Vector3) -> ArrayMesh:
	var a := forma.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var indici: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var elenchi: Array = (forma.get("_surfaces")[0] as Dictionary).get("lods", [])
	if quale > 0 and elenchi.size() >= 2 * quale:
		var byte: PackedByteArray = elenchi[2 * quale - 1]
		if v.size() <= 65536:
			indici = PackedInt32Array()
			indici.resize(byte.size() / 2)
			for k in indici.size():
				indici[k] = byte.decode_u16(2 * k)
		else:
			indici = byte.to_int32_array()
	var x := PackedFloat32Array()
	var y := PackedFloat32Array()
	x.resize(v.size())
	y.resize(v.size())
	x.fill(INF)
	for k in indici:
		if x[k] == INF:
			var q := lati * Vector4(v[k].x, v[k].y, v[k].z, 1.0)
			x[k] = q.x / q.w * LARGO if q.w > 0.05 else NAN
			y[k] = q.y / q.w * ALTO
	var restano := PackedInt32Array()
	for t in indici.size() / 3:
		var i := indici[3 * t]
		var j := indici[3 * t + 1]
		var k := indici[3 * t + 2]
		if (v[k] - v[i]).cross(v[j] - v[i]).dot(occhio - v[i]) <= 0.0:
			continue
		var doppia := (x[j] - x[i]) * (y[k] - y[i]) - (x[k] - x[i]) * (y[j] - y[i])
		# Un vertice dietro la camera dà NAN, e il confronto è falso: si tiene.
		if absf(doppia) < PIU_PICCOLO * 2.0:
			continue
		restano.append(i)
		restano.append(j)
		restano.append(k)
	if restano.is_empty():
		return null
	a[Mesh.ARRAY_INDEX] = restano
	var magra := ArrayMesh.new()
	magra.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, forma.surface_get_format(0))
	return magra
