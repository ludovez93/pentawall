extends SceneTree

## **Terzo passo del vestito cotto** (tappa 18): da quello che ha scritto Blender al file che apre il gioco
## (`Vestito`). Il primo è `tools/esporta_vestito.gd`.
##
##   godot --headless --path . -s tools/monta_vestito.gd -- mappa=piana posto=PIAZZA da=<cartella>
##   godot --headless --path . --import        (l'immagine della luce)
##
## Legge `<posto>_cotto.json` e i numeri in `<posto>_cotto.bin`; scrive `arene/vestiti/<mappa>_<posto>.res` e copia
## accanto l'immagine della luce. Le mesh passano da qui, e non dritte da Blender, perché così hanno il
## formato della versione di Godot che le apre.


func _initialize() -> void:
	var mappa := Mappe.da_riga()
	var posto := ""
	var da := ""
	for a in Mappe.argomenti():
		if a.begins_with("posto="):
			posto = a.trim_prefix("posto=").to_upper()
		elif a.begins_with("da="):
			da = a.trim_prefix("da=")
	var testo := FileAccess.get_file_as_string("%s/%s_cotto.json" % [da, posto.to_lower()])
	if mappa == "" or testo == "":
		printerr("servono mappa=, posto= e da=, con dentro <posto>_cotto.json")
		quit(1)
		return
	var letto: Dictionary = JSON.parse_string(testo)
	var numeri := FileAccess.get_file_as_bytes("%s/%s_cotto.bin" % [da, posto.to_lower()])
	var v := Vestito.new()
	v.impronta = letto["impronta"]
	v.posto = posto
	# L'impronta della mappa di oggi non è quella del file: la controlla `prova_aspetto` (`VestitoArena.impronta`).
	if mappa != Mappe.DI_SERIE and v.impronta != FileAccess.get_sha256(Mappe.pianta(mappa)):
		printerr("cotto su un'altra pianta: si riparte da esporta_vestito.gd")
		quit(1)
		return
	var pianta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Mappe.pianta(mappa)))
	var posti: Array = pianta.get("posti", []).map(func(p: Dictionary) -> String: return p["nome"])
	var ha_pavimento := false
	for p: Dictionary in letto["pezzi"]:
		# Il pezzo di confine di un vicino già vestito ce l'ha lui: qui sarebbe peso morto.
		if p["gruppo"] != posto and p["gruppo"] in posti and FileAccess.file_exists(Vestito.percorso(mappa, p["gruppo"])):
			continue
		ha_pavimento = ha_pavimento or p["strato"] in ["pavimento", "paese"]
		var dati := []
		dati.resize(Mesh.ARRAY_MAX)
		dati[Mesh.ARRAY_VERTEX] = _pezzo(numeri, p["punti"]).to_vector3_array()
		# Le case del paese non le hanno: la loro luce è tutta cotta, e nessuno le legge.
		if p.has("normali"):
			dati[Mesh.ARRAY_NORMAL] = _pezzo(numeri, p["normali"]).to_vector3_array()
		dati[Mesh.ARRAY_COLOR] = _pezzo(numeri, p["colori"]).to_color_array()
		if p.has("uv"):
			dati[Mesh.ARRAY_TEX_UV] = _pezzo(numeri, p["uv"]).to_vector2_array()
		if p.has("uv2"):
			dati[Mesh.ARRAY_TEX_UV2] = _pezzo(numeri, p["uv2"]).to_vector2_array()
		var indici := _pezzo(numeri, p["indici"]).to_int32_array()
		dati[Mesh.ARRAY_INDEX] = indici
		var mesh := _mesh(dati)
		var superficie: Dictionary = (mesh.get("_surfaces") as Array)[0]
		var fuori := {"gruppo": p["gruppo"], "strato": p["strato"], "superficie": superficie,
				"nomi": PackedStringArray(p["nomi"]), "gruppi": p["gruppi"], "da": PackedInt32Array(p["da"]),
				"a": PackedInt32Array(p["a"]), "tratti": PackedInt32Array(p["tratti"]), "scatole": PackedVector3Array(),
				"radi": int(p["radi"]), "quanti_indici_radi": int(p["indici_radi"])}
		var scatole := PackedVector3Array()
		for s: Array in p["scatole"]:
			scatole.append(Vector3(s[0], s[1], s[2]))
			scatole.append(Vector3(s[3], s[4], s[5]))
		fuori["scatole"] = scatole
		v.pezzi.append(fuori)
		print("  %-10s %-28s %6d vertici %6d triangoli, %3d elementi, %3d tratti" % [p["strato"], p["gruppo"],
				(dati[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), indici.size() / 3, (p["nomi"] as Array).size(),
				(p["tratti"] as Array).size() / 2])
	var dove := Vestito.percorso(mappa, posto)
	var esito := ResourceSaver.save(v, dove, ResourceSaver.FLAG_COMPRESS)
	if ha_pavimento and FileAccess.file_exists("%s/%s_luce.png" % [da, posto.to_lower()]):
		DirAccess.copy_absolute("%s/%s_luce.png" % [da, posto.to_lower()], ProjectSettings.globalize_path(dove.replace(".res", "_luce.png")))
	print("%s: %s, %d KB" % [dove, error_string(esito), FileAccess.get_file_as_bytes(dove).size() / 1024])
	quit(0 if esito == OK else 1)


func _mesh(dati: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
	return mesh


## Un tratto del file dei numeri: `[da che byte, quanti]`.
func _pezzo(numeri: PackedByteArray, dove: Array) -> PackedByteArray:
	return numeri.slice(int(dove[0]), int(dove[0]) + int(dove[1]))
