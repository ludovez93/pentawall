extends SceneTree

## Attrezzo di lavorazione: scrive il profilo dei gradini che si vedono (`GradiniVisti`), scala per scala, guardando dall'alto
## i triangoli del vestito della mappa. **Si rilancia quando cambiano le scale o il vestito di una mappa.**
##
##   godot --headless --path . -s tools/cuoci_gradini.gd -- mappa=paese      (una mappa alla volta: palestra, paese, castellone, castello)

const PASSO := 0.05
const OLTRE := 1.0      ## si guarda anche un metro prima e uno dopo: il primo e l'ultimo gradino escono dal piano


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	for q in OS.get_cmdline_user_args():
		if q.begins_with("mappa="):
			Arena.mappa = q.trim_prefix("mappa=")
	Arena.modo_partita = true
	Modalita._scelta = Modalita.SCONTRO
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	for i in 90:
		await process_frame
	var forme := []
	for nodo in arena.find_children("*", "MeshInstance3D", true, false):
		var m := nodo as MeshInstance3D
		if m.is_visible_in_tree() and m.mesh is ArrayMesh and not arena.giocatore().is_ancestor_of(m) and m.mesh.get_faces().size() > 200:
			forme.append([m, m.mesh.generate_triangle_mesh(), m.global_transform.affine_inverse()])
	var pianta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://arene/%s.json" % Arena.mappa))
	var fuori := []
	for r: Dictionary in pianta.get("rampe", []):
		var da := Vector2(r["da"][0], r["da"][1])
		var a := Vector2(r["a"][0], r["a"][1])
		var verso := (a - da).normalized()
		var lunga := da.distance_to(a) + 2.0 * OLTRE
		var inizio := da - verso * OLTRE
		var quote := []
		var peggio := 0.0
		for i in int(lunga / PASSO) + 1:
			var piano := clampf((i * PASSO - OLTRE) / da.distance_to(a), 0.0, 1.0)
			var quota := lerpf(float(r["quota_da"]), float(r["quota_a"]), piano)
			# Tre file di sguardi, e vale quella di mezzo: un corrimano o un vaso non sono un gradino.
			var viste := []
			for lato: float in [-0.28, 0.02, 0.27]:
				var p := inizio + verso * (i * PASSO + 0.5 * PASSO) + verso.orthogonal() * lato * float(r["larghezza"])
				viste.append(_vista(forme, Vector3(p.x, quota + 0.25, p.y), quota))
			viste.sort()
			quote.append(snappedf(viste[1], 0.001))
			peggio = maxf(peggio, absf(viste[1] - quota))
		# Un gradino è piatto: se la strada che si vede sale liscia non è una scala, e il piede segue la pendenza.
		var piatti := 0
		var in_salita := 0
		for i in quote.size() - 1:
			var piano := (i * PASSO - OLTRE) / da.distance_to(a)
			if piano > 0.05 and piano < 0.95:
				in_salita += 1
				piatti += 1 if absf(quote[i + 1] - quote[i]) < 0.006 else 0
		if peggio < 0.03 or piatti < in_salita * 0.55:
			print("liscia %s, %s (%d su %d)" % [Arena.mappa, r.get("nome", "?"), piatti, in_salita])
			continue
		fuori.append({"nome": r.get("nome", ""), "da": [inizio.x, inizio.y], "verso": [verso.x, verso.y], "mezza": float(r["larghezza"]) * 0.5 + 0.1,
				"passo": PASSO, "quote": quote})
		print("GRADINI %s, %s: il piano sta fino a %.0f cm lontano da quello che si vede" % [Arena.mappa, r.get("nome", "?"), peggio * 100.0])
	var tutti := {}
	if FileAccess.file_exists(GradiniVisti.FILE):
		tutti = JSON.parse_string(FileAccess.get_file_as_string(GradiniVisti.FILE))
	tutti[Arena.mappa] = fuori
	var f := FileAccess.open(GradiniVisti.FILE, FileAccess.WRITE)
	f.store_string(JSON.stringify(tutti))
	f.close()
	print("scritto %s: %d scale" % [Arena.mappa, fuori.size()])
	quit()


## La cosa più alta che si vede sotto questo punto, entro mezzo metro; se non c'è niente, il piano.
func _vista(forme: Array, da: Vector3, quota: float) -> float:
	var alto := -INF
	for f: Array in forme:
		var t := (f[1] as TriangleMesh).intersect_segment((f[2] as Transform3D) * da, (f[2] as Transform3D) * (da - Vector3(0, 0.85, 0)))
		if not t.is_empty():
			alto = maxf(alto, ((f[0] as Node3D).global_transform * (t["position"] as Vector3)).y)
	return alto if alto > -INF else quota
