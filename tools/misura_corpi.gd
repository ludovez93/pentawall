extends SceneTree

## Attrezzo di lavorazione: **quanto calcolo costano i sei corpi** (tappa 19). Prima dell'S3 qui c'erano anche i pupazzi:
## sei pupazzi 0,110 ms a fotogramma, sei TU 0,664 (PC con altri lavori in corso).
##
## Senza schermo: la durata di un fotogramma è solo calcolo (animazioni, ossa, script). Una scena vuota, sei corpi per
## parte che corrono in sei direzioni diverse mirando in su e in giù e sparando; si misurano a blocchi alternati nella stessa sessione
## (vuoto, i sei, sei TU, e da capo), perché il rumore della macchina si vede solo così. Tutti vicini, a ogni
## fotogramma: è il caso peggiore. In partita chi è lontano si anima uno su due o uno su tre (`Corpo.RITMO_VICINO`).
##
##   godot --headless --path . -s tools/misura_corpi.gd

const GIRI := 7
const FOTOGRAMMI := 500
const QUANTI := 6

var _tempo := 0.0


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	Engine.max_fps = 0
	# Senza schermo il motore dorme 6,9 ms a fotogramma, e misurava il sonno.
	OS.low_processor_usage_mode_sleep_usec = 1
	Corpo.ritmo_pieno = true
	await process_frame
	var gruppi := {"vuoto": [], "i_sei": [], "sei_TU": [], "sei_senza_assetto": []}
	for i in QUANTI:
		for chi: String in [Corpo.PERSONAGGI.keys()[i], "TU"]:
			var corpo := Corpo.crea(chi)
			root.add_child(corpo)
			corpo.position = Vector3(i * 2.0, 0.0, 0.0)
			(gruppi["sei_TU" if (gruppi["i_sei"] as Array).size() > i else "i_sei"] as Array).append(corpo)
	# Gli stessi sei, con l'assetto (piedi fermi, busto, braccia) spento: dice dove limare.
	gruppi["sei_senza_assetto"] = gruppi["i_sei"]
	var misure := {"vuoto": [], "i_sei": [], "sei_TU": [], "sei_senza_assetto": []}
	for giro in GIRI:
		for nome: String in gruppi:
			for altro: String in gruppi:
				for corpo: Corpo in gruppi[altro]:
					corpo.process_mode = Node.PROCESS_MODE_DISABLED
			for corpo: Corpo in gruppi[nome]:
				corpo.process_mode = Node.PROCESS_MODE_INHERIT
				(corpo.get("_torsione") as SkeletonModifier3D).active = nome != "sei_senza_assetto"
			for i in 30:
				await _passo(gruppi[nome])
			var da := Time.get_ticks_usec()
			for i in FOTOGRAMMI:
				await _passo(gruppi[nome])
			(misure[nome] as Array).append((Time.get_ticks_usec() - da) / float(FOTOGRAMMI) / 1000.0)
	var niente := _mediana(misure["vuoto"])
	for nome: String in misure:
		var m := _mediana(misure[nome])
		print("CALCOLO %-20s %.3f ms a fotogramma, netto %.3f, per corpo %.3f  (giri: %s)" % [nome, m, m - niente,
				(m - niente) / QUANTI, ", ".join((misure[nome] as Array).map(func(q: float) -> String: return "%.3f" % q))])
	for corpo: Corpo in gruppi["i_sei"]:
		var triangoli := 0
		var pezzi := 0
		for nodo in corpo.find_children("*", "MeshInstance3D", true, false):
			var mesh := (nodo as MeshInstance3D).mesh
			pezzi += mesh.get_surface_count()
			for s in mesh.get_surface_count():
				triangoli += (mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		print("PESO %s: %d triangoli, %d pezzi, %d ossa" % [corpo.chi, triangoli, pezzi, (corpo.get("_scheletro") as Skeleton3D).get_bone_count()])
	quit()


func _passo(corpi: Array) -> void:
	_tempo += 1.0 / 60.0
	for i in corpi.size():
		var a := TAU * i / QUANTI
		(corpi[i] as Corpo).aggiorna(Vector3(sin(a), 0.0, cos(a)) * 7.0, true, sin(_tempo + i) * 0.4, 1.0 / 60.0)
	await process_frame


static func _mediana(l: Array) -> float:
	var q := l.duplicate()
	q.sort()
	return q[q.size() / 2]
