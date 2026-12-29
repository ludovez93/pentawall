extends SceneTree

## **Mette nelle risorse del gioco un castello fatto coi modi nuovi** (tappa 24): i pezzi nudi di `impacca24.py`, le pagine della luce e la libreria dei conci.
##   godot --headless --path . -s tools/monta24.gd -- da=<cartella monta> nome=<tre> [luce=<cartella ktx>] [materie=<cartella ktx>] [forme=0]

## Un blocco di forme resta aperto finché i suoi pezzi non sono montati: più è piccolo, meno memoria tiene la pagina (29/12/2026).
const BLOCCO := 7000000
## In quante strisce si cuoce la foto del sole: si allargano una alla volta (`AltoLivello._a_strisce`).
const STRISCE := 16

var _da := ""
var _dove := ""


func _initialize() -> void:
	var o := {}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_da = o.get("da", "")
	_dove = "res://assets/castello24/%s/" % o["nome"]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dove))
	for che: String in ["luce", "materie", "foglie", "rilievo"]:
		if o.has(che):
			var s := Superfici.new()
			while FileAccess.file_exists("%s/%s-%d.ktx2" % [o[che], che, s.strati.size()]):
				s.strati.append(FileAccess.get_file_as_bytes("%s/%s-%d.ktx2" % [o[che], che, s.strati.size()]))
			print(che, " ", s.strati.size(), " ", ResourceSaver.save(s, _dove + che + ".res"))
	if o.get("forme", "1") == "1":
		_forme()
	quit()


func _leggi(nome: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(_da + "/" + nome)


## `corta`: la pietra e tutto il resto, che tengono tutto in `CUSTOM0` e non hanno normale, tangente né colore.
func _arrays(nome: String, onda: bool, luce: bool, corta := false) -> Array:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var s := "s" if luce else "" # dei pezzi, solo i vertici che servono (`dirada24.mjs`)
	a[Mesh.ARRAY_VERTEX] = _leggi(nome + "." + s + "v").to_vector3_array()
	if not corta:
		a[Mesh.ARRAY_NORMAL] = _leggi(nome + "." + s + "n").to_vector3_array()
		a[Mesh.ARRAY_COLOR] = _leggi(nome + "." + s + "c").to_color_array()
	if not corta and not onda:
		a[Mesh.ARRAY_TANGENT] = _leggi(nome + "." + s + "t").to_float32_array()
	a[Mesh.ARRAY_TEX_UV] = _leggi(nome + "." + s + "u").to_vector2_array()
	if onda:
		a[Mesh.ARRAY_TEX_UV2] = _leggi(nome + "." + s + "w").to_vector2_array()
	if luce:
		a[Mesh.ARRAY_CUSTOM0] = _leggi(nome + "." + s + "k").to_float32_array()
	a[Mesh.ARRAY_INDEX] = _leggi(nome + (".l0" if luce else ".i0")).to_int32_array()
	return a


func _stretti(b: PackedByteArray, vertici: int) -> PackedByteArray:
	if vertici > 65536:
		return b
	var fuori := PackedByteArray()
	fuori.resize(b.size() / 2)
	for i in b.size() / 4:
		fuori.encode_u16(2 * i, b.decode_u32(4 * i))
	return fuori


func _forme() -> void:
	var elenco: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_da + "/elenco.json"))
	var f := AltoLivelloForme.new()
	var custom := Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var largo := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var quanti := (elenco["pezzi"] as Array).size()
	for i in quanti:
		var p: Dictionary = elenco["pezzi"][i]
		var nome := "%02d" % i
		# Le finezze di `dirada24.mjs`, in fila come le vuole `AltoLivelloVista`: decide la distanza del pezzo (`soglie`).
		var lod := []
		for k in (elenco["soglie"] as Array).size():
			lod.append_array([AltoLivelloVista.lungo(k), _stretti(_leggi(nome + ".l%d" % (k + 1)), int(p["usati"]))])
		var m := ArrayMesh.new()
		var stretto := 0 if String(p["nome"]).contains("fuori") else Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _arrays(nome, p["pelle"] == "fronde", true, p["pelle"] == "grande"), [], {}, (largo if p["pelle"] == "grande" else custom) | stretto)
		var superficie: Array = m.get("_surfaces")
		superficie[0]["lods"] = lod
		f.mesh.append(AltoLivelloForme.stringi(superficie))
		f.nomi.append(p["nome"])
		f.fronde.append(p["pelle"] == "fronde")
	for s: String in elenco["semi"]:
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _arrays("s_" + s, true, false))
		f.semi[s] = m
	for s: Dictionary in elenco["sparse"]:
		f.sparse.append({"seme": s["seme"], "tipo": s["tipo"], "quanti": int(s["quanti"]), "pochi": int(s["pochi"]), "fronde": s["pelle"] == "fronde", "dati": _leggi(s["file"] + ".m").to_float32_array()})
	f.quadri = elenco["quadri"]
	f.zone = {"semplice": true, "da": [0, 0, 0], "quante": [0, 0, 0], "passo": [1, 1, 1], "celle": PackedInt32Array(), "tabella": PackedByteArray(), "falde": [], "elenchi": [],
			"scatole": _leggi("scatole.bin").to_float32_array(), "soglie": PackedFloat32Array(elenco["soglie"]), "terra": elenco["terra"]}
	if elenco.has("vista"): # da dove si vede che cosa (`castellone/tabella.py`)
		var v: Dictionary = elenco["vista"]
		f.zone.merge({"da": v["da"], "quante": v["quante"], "passo": v["passo"], "celle": _leggi("celle.bin").to_int32_array(), "tabella": _leggi("tabella.bin")}, true)
	if elenco.has("fermo"): # dove il sole non arriva mai a un corpo (`castellone/fermo.py`)
		f.zone["fermo"] = (elenco["fermo"] as Dictionary).merged({"dati": _leggi("fermo.bin")})
	for i in quanti:
		f.zone["falde"].append(0)
		f.zone["elenchi"].append(0)
	for vecchio in DirAccess.get_files_at(_dove):
		if vecchio.begins_with("forme"):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(_dove + vecchio))
	f.quanti = f.mesh.size()
	var blocco := AltoLivelloForme.new()
	var peso := 0
	var file := 1
	for i in f.mesh.size():
		blocco.mesh.append(f.mesh[i])
		peso += f.mesh[i].size()
		if peso > BLOCCO or i == f.mesh.size() - 1:
			print("blocco ", file, " ", ResourceSaver.save(blocco, _dove + "forme-%d.res" % file), " %.1f MB" % (peso / 1e6))
			blocco = AltoLivelloForme.new()
			peso = 0
			file += 1
	f.mesh.clear()
	print("forme: ", ResourceSaver.save(f, _dove + "forme.res", ResourceSaver.FLAG_COMPRESS))
	for n: String in ["sole-vicino.rg", "sole-tutto.rg", "sole-soglia.r"]:
		var stretta := Superfici.new()
		var nuda := _leggi(n)
		var quante := STRISCE if n.begins_with("sole-vicino") else 1
		for i in quante:
			stretta.strati.append(AltoLivelloForme.stringi(nuda.slice(nuda.size() / quante * i, nuda.size() / quante * (i + 1))))
		print(n, " ", ResourceSaver.save(stretta, _dove + n.get_slice(".", 0) + ".res"), " in %d" % quante)
