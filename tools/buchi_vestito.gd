extends SceneTree

## **I buchi del vestito** (tappa 18): dove un solido ferma e lì non si disegna niente, quindi ci si vede
## attraverso. È il contrario di quello che guarda `prova_mappe` (il gonfio che esce dal suo solido).
##
##   godot --headless --path . -s tools/buchi_vestito.gd -- mappa=piana [camere=1500] [raggi=160]
##
## Da camere messe dove le mette il gioco partono raggi in tutte le direzioni: uno sui solidi, uno sui
## triangoli del vestito, che si incontrano solo dal davanti, come fa la scheda. Se il disegno arriva più di
## `SCARTO` dietro il solido si riprova di fronte, dritti dentro la faccia che ferma: di striscio uno spigolo
## tondo si manca sempre. Se nemmeno così c'è niente, lì manca una faccia. Si stampano i posti, dal più bucato,
## a caselle di due metri. Le gradinate restano fuori: la scatola che ferma è piena, e i gradini col pubblico le
## stanno dentro. E l'ombrellone di una torre si vede sempre in elenco: la sua scatola è un tamburo, il telo è curvo.

const Cuoco := preload("res://tools/cuoci_vista.gd")
const SCARTO := 0.9
const DISEGNO := 1 << 15


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	Arena.mappa = Mappe.da_riga()
	var quante := 1500
	var raggi := 160
	for a in Mappe.argomenti():
		if a.begins_with("camere="):
			quante = int(a.trim_prefix("camere="))
		elif a.begins_with("raggi="):
			raggi = int(a.trim_prefix("raggi="))
	if Arena.mappa == "":
		quit(1)
		return
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	for i in 6:
		await process_frame
		await physics_frame
	for nodo in arena.get_children():
		if nodo is MeshInstance3D and nodo.is_in_group(Giocattolo.GRUPPO):
			var corpo := StaticBody3D.new()
			corpo.collision_layer = DISEGNO
			corpo.collision_mask = 0
			var forma := CollisionShape3D.new()
			forma.shape = (nodo as MeshInstance3D).mesh.create_trimesh_shape()
			corpo.add_child(forma)
			arena.add_child(corpo)
	for i in 3:
		await physics_frame
	var gradinate := (arena.pianta().get("muri", []) as Array).filter(func(m: Dictionary) -> bool:
			return m.get("tipo", "") == "gradinata" or String(m["nome"]).contains("gradinata"))
	var spazio := arena.get_world_3d().direct_space_state
	var caso := RandomNumberGenerator.new()
	caso.seed = 77
	var domanda := PhysicsRayQueryParameters3D.new()
	var buchi := {}
	var tutti := 0
	var bucati := 0
	for occhio: Vector3 in Cuoco.camere_a_caso(arena, quante, caso):
		for k in raggi:
			var giro := caso.randf() * TAU
			var su := caso.randf_range(-0.75, 0.6)
			domanda.from = occhio
			domanda.to = occhio + Vector3(cos(giro) * cos(su), sin(su), sin(giro) * cos(su)) * 90.0
			domanda.collision_mask = Strati.OSTACOLO
			var solido := spazio.intersect_ray(domanda)
			if solido.is_empty() or occhio.distance_to(solido["position"]) < 0.3 or _in_gradinata(gradinate, solido["position"]):
				continue
			tutti += 1
			domanda.collision_mask = DISEGNO
			var disegno := spazio.intersect_ray(domanda)
			if not disegno.is_empty() and occhio.distance_to(disegno["position"]) < occhio.distance_to(solido["position"]) + SCARTO:
				continue
			var fuori: Vector3 = solido["position"] + solido["normal"] * 0.06
			domanda.from = fuori
			domanda.to = fuori - solido["normal"] * (SCARTO + 0.1)
			if not spazio.intersect_ray(domanda).is_empty():
				continue
			bucati += 1
			var casella := ((solido["position"] as Vector3) / 2.0).round() * 2.0
			if not buchi.has(casella):
				buchi[casella] = [0, solido["position"], solido["normal"], occhio]
			buchi[casella][0] += 1
	print("%s: %d raggi su %d (%.3f %%) passano dove un solido ferma" % [Arena.mappa, bucati, tutti, 100.0 * bucati / maxi(tutti, 1)])
	var ordine := buchi.keys()
	ordine.sort_custom(func(a: Vector3, b: Vector3) -> bool: return buchi[a][0] > buchi[b][0])
	for casella: Vector3 in ordine.slice(0, 150):
		var b: Array = buchi[casella]
		print("  %4d  intorno a %s  (per esempio %s, faccia %s, visto da %s)" % [b[0], casella, (b[1] as Vector3).snappedf(0.01),
				(b[2] as Vector3).snappedf(0.01), (b[3] as Vector3).snappedf(0.1)])
	quit()


static func _in_gradinata(gradinate: Array, dove: Vector3) -> bool:
	for m: Dictionary in gradinate:
		var qui := Posti.posto_del_muro(m).affine_inverse() * dove
		var mezza := Posti.misura_del_muro(m) * 0.5 + Vector3.ONE * 0.05
		if absf(qui.x) < mezza.x and absf(qui.y) < mezza.y and absf(qui.z) < mezza.z:
			return true
	return false
