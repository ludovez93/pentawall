extends SceneTree

## **L'ultimo passo del vestito a stampi** (`VestitoStampi`, tappa 19): da quello che ha scritto `impacca_grande.py` al file che
## apre il gioco, con accanto le immagini della luce.
##
##   godot --headless --path . -s tools/monta_stampi.gd -- mappa=paese da=<cartella>
##   godot --headless --path . --import        (le immagini della luce)


func _initialize() -> void:
	var mappa := Mappe.da_riga()
	var da := ""
	for a in Mappe.argomenti():
		if a.begins_with("da="):
			da = a.trim_prefix("da=")
	var testo := FileAccess.get_file_as_string("%s/stampi.json" % da)
	if mappa == "" or testo == "":
		printerr("servono mappa= e da=, con dentro stampi.json")
		quit(1)
		return
	var letto: Dictionary = JSON.parse_string(testo)
	if letto["impronta"] != FileAccess.get_sha256(Mappe.pianta(mappa)):
		printerr("cotto su un'altra pianta: si riparte da forme_grandi.py")
		quit(1)
		return
	var v := VestitoStampi.new()
	v.impronta = letto["impronta"]
	v.posti = PackedStringArray(letto["posti"])
	v.stampi = PackedInt32Array(letto["stampi"].slice(0, 5))
	v.stampi_da = PackedFloat32Array(letto["stampi_da"])
	v.numeri = FileAccess.get_file_as_bytes("%s/stampi.bin" % da)
	for i in 3:
		var dove := "%s/%s_luce%d.png" % [VestitoStampi.CARTELLA, mappa, i]
		if FileAccess.file_exists("%s/luce%d.png" % [da, i]):
			DirAccess.copy_absolute("%s/luce%d.png" % [da, i], ProjectSettings.globalize_path(dove))
		v.luci.append(dove)
	for d: Dictionary in letto["isolati"]:
		var scatole := PackedVector3Array()
		for k in range(0, (d["scatole"] as Array).size(), 3):
			scatole.append(Vector3(d["scatole"][k], d["scatole"][k + 1], d["scatole"][k + 2]))
		v.isolati.append({"gruppo": String(d["gruppo"]), "posto": String(d["posto"]), "strato": String(d["strato"]), "luce": int(d["luce"]),
				"blocco": PackedInt32Array(d["blocco"]), "da": PackedFloat32Array(d["da"]), "livelli": PackedInt32Array(d["livelli"]), "tratti": PackedInt32Array(d["tratti"]),
				"scatole": scatole, "radi": int(d["radi"]), "tri_radi": int(d["tri_radi"])})
	var dove := VestitoStampi.percorso(mappa)
	# Senza compressione: i numeri lo sono già, e meglio di quanto farebbe Godot.
	var esito := ResourceSaver.save(v, dove)
	print("%s: %s, %d KB, %d isolati, posti %s" % [dove, error_string(esito), FileAccess.get_file_as_bytes(dove).size() / 1024,
			v.isolati.size(), ", ".join(v.posti)])
	quit(0 if esito == OK else 1)
