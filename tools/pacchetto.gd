extends SceneTree

## **I pacchetti a parte di una mappa pesante** (tappa 23, 27/12/2026): i file elencati in `Mappe` («pacchetto», a gruppi), che la pagina
## scarica di fila solo quando la mappa si sceglie (`Pacchetto`, `web/pagina.html`). Il nome di ognuno porta la sua impronta: finché dentro non
## cambia niente il nome resta quello, e sul telefono non si riscarica.
##
## Uso:  godot --headless --path . -s tools/pacchetto.gd -- mappa=castello in=build/web
##
## Gli stessi file restano fuori dal pacchetto principale con `exclude_filter` nell'esportazione «Web»: `prova_pacchetto`
## controlla che le due metà combacino. Nell'app per iPhone sta tutto dentro, e questo non serve.

## Quanto può pesare al massimo un file, in byte (GitHub si ferma a 100 MB), e quando un gruppo si divide, se la mappa non dice altro (`a_pezzi`).
const TETTO := 60 * 1000 * 1000
const META := 50 * 1000 * 1000


func _initialize() -> void:
	var dove := ""
	for a in Mappe.argomenti():
		if a.begins_with("in="):
			dove = a.trim_prefix("in=")
	var chiave := Mappe.da_riga()
	var meta := int(Mappe.dati(chiave).get("a_pezzi", META / 1000000)) * 1000000 if chiave != "" else META
	var gruppi: Dictionary = Mappe.dati(chiave).get("pacchetto", {}) if chiave != "" else {}
	if dove == "" or gruppi.is_empty():
		printerr("serve in=<cartella>, e una mappa che ha il suo pacchetto")
		quit(1)
		return
	if dove.is_relative_path():
		dove = ProjectSettings.globalize_path("res://").path_join(dove)
	DirAccess.make_dir_recursive_absolute(dove)
	for vecchio in DirAccess.get_files_at(dove):
		if vecchio.begins_with(chiave + "-") and vecchio.ends_with(".pck"):
			DirAccess.remove_absolute(dove.path_join(vecchio))
	for gruppo: String in gruppi:
		var file := PackedStringArray()
		for uno: String in gruppi[gruppo]:
			file.append_array(_i_file(uno))
		file.sort()
		# Un gruppo che cresce si divide da solo: «forme», «forme2»…
		var parte := PackedStringArray()
		var peso := 0
		var numero := 1
		for i in file.size():
			var suo := FileAccess.get_file_as_bytes(file[i]).size()
			if peso + suo > meta and not parte.is_empty():
				if not _scrivi(dove, chiave, gruppo, numero, parte):
					return
				parte = PackedStringArray()
				peso = 0
				numero += 1
			parte.append(file[i])
			peso += suo
		if not _scrivi(dove, chiave, gruppo, numero, parte):
			return
	quit(0)


func _scrivi(dove: String, chiave: String, gruppo: String, numero: int, file: PackedStringArray) -> bool:
	var provvisorio := dove.path_join("provvisorio.pck")
	var pacco := PCKPacker.new()
	var esito := pacco.pck_start(provvisorio)
	for f in file:
		if esito == OK:
			esito = pacco.add_file(f, f)
	if esito == OK:
		esito = pacco.flush()
	if esito != OK or file.is_empty():
		printerr("il pacchetto non si è scritto: ", error_string(esito), ", %d file" % file.size())
		quit(1)
		return false
	var nome := "%s-%s%s-%s.pck" % [chiave, gruppo, str(numero) if numero > 1 else "", FileAccess.get_sha256(provvisorio).left(12)]
	DirAccess.rename_absolute(provvisorio, dove.path_join(nome))
	var peso := FileAccess.get_file_as_bytes(dove.path_join(nome)).size()
	print("%s: %d file, %.1f MB" % [nome, file.size(), peso / 1e6])
	if peso > TETTO:
		printerr("pesa più di quanto vogliamo per un file")
		quit(1)
		return false
	return true


## I file di una voce dell'elenco: lei stessa, o tutto quello che comincia così se finisce con un asterisco. Di una cosa
## importata si porta la sua scheda `.import` e quello che Godot ne ha fatto, non l'originale.
func _i_file(voce: String) -> PackedStringArray:
	var fuori := PackedStringArray()
	var cartella := voce.get_base_dir()
	for nome in DirAccess.get_files_at(cartella):
		var intero := cartella.path_join(nome)
		if nome.ends_with(".import") or nome.ends_with(".uid") or not intero.match(voce):
			continue
		var scheda := intero + ".import"
		if not FileAccess.file_exists(scheda):
			fuori.append(intero)
			continue
		fuori.append(scheda)
		var letta := ConfigFile.new()
		letta.load(scheda)
		fuori.append_array(PackedStringArray(letta.get_value("deps", "dest_files", [])))
	return fuori
