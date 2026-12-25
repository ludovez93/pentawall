extends SceneTree

## **Tutto quello che ferma, scritto in un file** (tappa 18): per ogni corpo dell'arena lo strato, i gruppi, i segni
## che porta e le sue forme, coi numeri; e poi la rete di cammino, i punti in cui si ricompare, le bandiere, le porte e
## i cannoni. Serve a dimostrare che un vestito nuovo non ha toccato il gioco: si scrive prima, si scrive dopo, e i due
## file devono essere uguali byte per byte.
##
## Uso:  godot --headless --path . -s tools/elenco_solidi.gd -- [mappa=palestra] [modo=0|1|2] fuori=<file>


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	Arena.mappa = Mappe.da_riga()
	var fuori := ""
	var modo := Modalita.SCONTRO
	for a in Mappe.argomenti():
		if a.begins_with("fuori="):
			fuori = a.trim_prefix("fuori=")
		elif a.begins_with("modo="):
			modo = int(a.trim_prefix("modo="))
	if Arena.mappa == "" or fuori == "":
		printerr("servono mappa= e fuori=")
		quit(1)
		return
	Arena.modo_partita = true
	Modalita._scelta = modo
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	for i in 4:
		await process_frame
		await physics_frame
	var righe := PackedStringArray()
	for nodo in arena.find_children("*", "", true, false):
		if nodo is NavigationRegion3D:
			var rete := (nodo as NavigationRegion3D).navigation_mesh
			righe.append("rete %s: %d punti, %s" % [rete.resource_path, rete.vertices.size(),
					var_to_str(rete.vertices).sha256_text()])
		elif nodo is NavigationLink3D:
			righe.append("discesa %s -> %s" % [_tre(nodo.start_position), _tre(nodo.end_position)])
		elif nodo is CollisionObject3D and not (nodo is CharacterBody3D or nodo is RigidBody3D):
			righe.append(_corpo(nodo))
	righe.sort()
	for r: Dictionary in arena.get("_rinascite"):
		righe.append("ricomparsa %s" % _voci(r))
	for i in arena.bandiere().quante():
		righe.append("bandiera %s" % _tre(arena.bandiere().dove(i)))
	for p in arena.palle().porte():
		righe.append("porta %s" % _voci(p))
	for c in arena.palle().cannoni():
		righe.append("cannone %s" % _tre(c))
	FileAccess.open(fuori, FileAccess.WRITE).store_string("\n".join(righe) + "\n")
	print("%s, modo %d: %d righe in %s" % [Arena.mappa, modo, righe.size(), fuori])
	quit()


func _corpo(c: CollisionObject3D) -> String:
	var gruppi := c.get_groups().map(func(g: StringName) -> String: return String(g))
	gruppi.sort()
	var segni := []
	for m in c.get_meta_list():
		segni.append("%s=%s" % [m, c.get_meta(m)])
	segni.sort()
	var forme := []
	for f in c.find_children("*", "CollisionShape3D", true, false):
		forme.append("%s %s" % [_forma((f as CollisionShape3D).shape), _posa((f as Node3D).global_transform)])
	return "%s strato=%d maschera=%d gruppi=%s segni=%s posa=%s forme=%s" % [c.get_class(), c.collision_layer,
			c.collision_mask, ",".join(gruppi), ",".join(segni), _posa(c.global_transform), " | ".join(forme)]


func _forma(s: Shape3D) -> String:
	if s is BoxShape3D:
		return "scatola %s" % _tre((s as BoxShape3D).size)
	if s is CylinderShape3D:
		return "cilindro %.4f x %.4f" % [(s as CylinderShape3D).radius, (s as CylinderShape3D).height]
	if s is SphereShape3D:
		return "sfera %.4f" % (s as SphereShape3D).radius
	if s is ConvexPolygonShape3D:
		return "guscio %s" % " ".join(Array((s as ConvexPolygonShape3D).points).map(func(p: Vector3) -> String: return _tre(p)))
	return var_to_str(s)


func _posa(t: Transform3D) -> String:
	return "%s %s %s @ %s" % [_tre(t.basis.x), _tre(t.basis.y), _tre(t.basis.z), _tre(t.origin)]


func _voci(d: Dictionary) -> String:
	var fuori := PackedStringArray()
	for k in d:
		fuori.append("%s=%s" % [k, _posa(d[k]) if d[k] is Transform3D else (_tre(d[k]) if d[k] is Vector3 else str(d[k]))])
	return " ".join(fuori)


## Un decimo di millimetro; lo zero non ha il meno davanti.
func _tre(p: Vector3) -> String:
	var q := p.snappedf(0.0001) + Vector3.ZERO
	return "(%.4f;%.4f;%.4f)" % [q.x + 0.0, q.y + 0.0, q.z + 0.0]
