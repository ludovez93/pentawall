extends SceneTree

## **Mette nelle risorse del gioco il castello ad alto livello** (tappa 23): legge i pezzi nudi che scrive `impacca_alto.py` e scrive
## `assets/castello/forme.res` (le mesh, coi loro tre livelli di finezza), le fotografie a strati e la mappa del sole.
##   godot --headless --path . -s tools/monta_alto.gd -- da=<cartella monta> [colori=<cartella ktx> [solo=c|r]] [forme=1]
const DOVE := "res://assets/castello/"
var _da := ""


func _initialize() -> void:
	var o := {}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	if o.has("colori"):
		for che in ["c", "r"]:
			if o.get("solo", che) != che:
				continue
			var s := Superfici.new()
			var i := 0
			while FileAccess.file_exists("%s/%s%02d.ktx2" % [o["colori"], che, i]):
				s.strati.append(FileAccess.get_file_as_bytes("%s/%s%02d.ktx2" % [o["colori"], che, i]))
				i += 1
			var nome := DOVE + ("colori" if che == "c" else "rilievi") + ".res"
			print(nome, " ", i, " strati, esito ", ResourceSaver.save(s, nome))
	if o.has("da"):
		_da = o["da"]
		_forme()
	quit()


func _leggi(nome: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(_da + "/" + nome)


func _arrays(nome: String, onda: bool, luce: bool) -> Array:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _terne(_leggi(nome + ".v"))
	a[Mesh.ARRAY_NORMAL] = _terne(_leggi(nome + ".n"))
	a[Mesh.ARRAY_TANGENT] = _leggi(nome + ".t").to_float32_array()
	a[Mesh.ARRAY_COLOR] = _leggi(nome + ".c").to_color_array()
	a[Mesh.ARRAY_TEX_UV] = _leggi(nome + ".u").to_vector2_array()
	if onda:
		a[Mesh.ARRAY_TEX_UV2] = _leggi(nome + ".w").to_vector2_array()
	if luce:
		a[Mesh.ARRAY_CUSTOM0] = _leggi(nome + ".k").to_float32_array()
	a[Mesh.ARRAY_INDEX] = _leggi(nome + ".i0").to_int32_array()
	return a


## Gli indici come li vuole la scheda: due byte l'uno finché i vertici ci stanno.
func _stretti(b: PackedByteArray, vertici: int) -> PackedByteArray:
	if vertici > 65536:
		return b
	var fuori := PackedByteArray()
	fuori.resize(b.size() / 2)
	for i in b.size() / 4:
		fuori.encode_u16(2 * i, b.decode_u32(4 * i))
	return fuori


func _terne(b: PackedByteArray) -> PackedVector3Array:
	return b.to_vector3_array()


func _forme() -> void:
	var elenco: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_da + "/elenco.json"))
	var f := AltoLivelloForme.new()
	# Due numeri con dentro due byte l'uno, e non quattro byte: nella pagina (4.7.2, `mesh_storage.cpp`) di quattro byte arriva solo il primo.
	var custom := Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	for i in (elenco["pezzi"] as Array).size():
		var p: Dictionary = elenco["pezzi"][i]
		var nome := "%02d" % i
		# Gli elenchi di quello che si vede, uno per gruppo di zone, e in fondo le due finezze intere: `AltoLivelloVista` dice come si sceglie.
		# Si scrivono nella superficie già fatta: `add_surface_from_arrays` butta via una finezza che non ha meno triangoli dell'intero, e i numeri si spostano.
		var lod := []
		var elenchi: Array = elenco["elenchi"].get(str(i), [])
		var file := range(elenchi.size()).map(func(k: int) -> String: return ".l%d" % k)
		if not elenchi.is_empty():
			file.append_array([".i1", ".i2"])
		for k in file.size():
			lod.append_array([AltoLivelloVista.lungo(k), _stretti(_leggi(nome + file[k]), int(p["vertici"]))])
		var m := ArrayMesh.new()
		# Compresse, un vertice pesa la metà; il mondo fuori dalle mura no, che in 16 bit un chilometro si sgrana.
		var stretto := 0 if String(p["nome"]).contains("fuori") else Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _arrays(nome, p["pelle"] == "fronde", true), [], {}, custom | stretto)
		var superficie: Array = m.get("_surfaces")
		if not lod.is_empty():
			superficie[0]["lods"] = lod
		f.mesh.append(AltoLivelloForme.stringi(superficie))
		f.nomi.append(p["nome"])
		f.fronde.append(p["pelle"] == "fronde")
	for s: String in elenco["semi"]:
		var m := ArrayMesh.new()
		var lontano := {}
		for k in (elenco["finezze"].get(s, []) as Array).size():
			lontano[float(elenco["finezze"][s][k])] = _leggi("s_%s.i%d" % [s, k + 1]).to_int32_array()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _arrays("s_" + s, true, false), [], lontano)
		f.semi[s] = m
	for s: Dictionary in elenco["sparse"]:
		f.sparse.append({"seme": s["seme"], "tipo": s["tipo"], "quanti": int(s["quanti"]), "pochi": int(s["pochi"]), "fronde": s["pelle"] == "fronde", "dati": _leggi(s["file"] + ".m").to_float32_array()})
	f.quadri = elenco["quadri"]
	f.zone = elenco["zone"]
	f.zone["celle"] = _leggi("celle.bin").to_int32_array()
	f.zone["tabella"] = _leggi("tabella.bin")
	f.zone["scatole"] = _leggi("scatole.bin").to_float32_array()
	# Già strette una per una: la compressione dei file di Godot lavora a blocchi di quattro KB, e le forme pesavano un decimo in più, il sole il
	# doppio. A blocchi da trenta MB in file loro: nessun file del castello deve avvicinarsi al limite di GitHub.
	for vecchio in DirAccess.get_files_at(DOVE):
		if vecchio.begins_with("forme-"):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(DOVE + vecchio))
	f.quanti = f.mesh.size()
	var blocco := AltoLivelloForme.new()
	var peso := 0
	var file := 1
	for i in f.mesh.size():
		blocco.mesh.append(f.mesh[i])
		peso += f.mesh[i].size()
		if peso > 30000000 or i == f.mesh.size() - 1:
			print("blocco ", file, " ", ResourceSaver.save(blocco, DOVE + "forme-%d.res" % file), " %.1f MB" % (peso / 1e6))
			blocco = AltoLivelloForme.new()
			peso = 0
			file += 1
	f.mesh.clear()
	print("forme: ", ResourceSaver.save(f, DOVE + "forme.res", ResourceSaver.FLAG_COMPRESS))
	for n: String in f.quadri:
		var q: Array = f.quadri[n]
		var stretta := Superfici.new()
		stretta.strati.append(AltoLivelloForme.stringi(_leggi(n + ".rg")))
		print(n, " ", ResourceSaver.save(stretta, DOVE + n + ".res"))
	var ma := Image.create_from_data(512, 512, false, Image.FORMAT_RGBA8, _leggi("macchie.rgba"))
	ma.convert(Image.FORMAT_RGB8)
	ma.generate_mipmaps()
	print("macchie ", ResourceSaver.save(ma, DOVE + "macchie.res", ResourceSaver.FLAG_COMPRESS))
