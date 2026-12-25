extends SceneTree

## Attrezzo di diagnosi: **dove il corpo ci sta ma la rete di cammino non arriva** (tappa 17, 25/12/2026).
## Sono le strettoie e le nicchie: un avversario ci finisce schivando e resta a spingere, e chi gioca
## ci si incastra. Un fungo spostato di mezzo metro aveva tolto dalla rete una nicchia di 24 metri
## quadri della GROTTA, e nessun collaudo se n'era accorto.
##
## Ogni venticinque centimetri, su ogni pavimento, si prova la capsula del corpo; se ci sta e la rete è
## a più di `LONTANO` metri, quel punto è fuori. I punti vicini si raccolgono in macchie.
##
## Uso:  godot --headless --path . -s tools/strettoie.gd -- mappa=piana

const PASSO := 0.25
## La rete si tiene mezzo metro dai muri, il corpo 42 centimetri: più in là è un altro posto.
const LONTANO := 0.45
## Una macchia più piccola di così è l'angolo dietro un pilone.
const AREA := 0.3


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	Arena.mappa = Mappe.da_riga()
	if Arena.mappa == "":
		quit(1)
		return
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	for i in 3:
		await physics_frame
	var rete := arena.get_world_3d().navigation_map
	while NavigationServer3D.map_get_path(rete, arena._dove_partenza(0), arena._dove_partenza(1), true).is_empty():
		await physics_frame
	var punti := _fuori_dalla_rete(arena, rete)
	var macchie := _macchie(punti)
	print("%s: %d punti fuori dalla rete, %d macchie" % [Mappe.dati(Arena.mappa)["nome"], punti.size(), macchie.size()])
	for m: Dictionary in macchie:
		if float(m["area"]) >= AREA:
			print("  %.1f m² intorno a %s, fino a %.1f m dalla rete" % [m["area"], (m["dove"] as Vector3).snappedf(0.1), m["lontano"]])
	quit()


func _fuori_dalla_rete(arena: Arena, rete: RID) -> Dictionary:
	var spazio := arena.get_world_3d().direct_space_state
	var corpo := CapsuleShape3D.new()
	corpo.radius = Giocatore.RAGGIO_CORPO - 0.01
	corpo.height = Giocatore.ALTEZZA_CORPO - 0.05
	var domanda := PhysicsShapeQueryParameters3D.new()
	domanda.shape = corpo
	domanda.collision_mask = Strati.SOLIDO
	var fuori := {}
	for z: Dictionary in arena.pianta()["zone"]:
		var contorno := Posti.contorno(z["poligono"])
		var minimo := contorno[0]
		var massimo := contorno[0]
		for p in contorno:
			minimo = minimo.min(p)
			massimo = massimo.max(p)
		var quota := float(z["quota"])
		for i in ceili((massimo.x - minimo.x) / PASSO):
			for j in ceili((massimo.y - minimo.y) / PASSO):
				var qui := minimo + Vector2(i, j) * PASSO
				if not Geometry2D.is_point_in_polygon(qui, contorno):
					continue
				domanda.transform.origin = Vector3(qui.x, quota + 0.05 + corpo.height * 0.5, qui.y)
				if not spazio.intersect_shape(domanda, 1).is_empty():
					continue
				var giu := PhysicsRayQueryParameters3D.create(Vector3(qui.x, quota + 0.5, qui.y),
						Vector3(qui.x, quota - 0.3, qui.y), Strati.SOLIDO)
				if spazio.intersect_ray(giu).is_empty():
					continue
				var vicino := NavigationServer3D.map_get_closest_point(rete, Vector3(qui.x, quota + 0.3, qui.y))
				var quanto := Vector2(vicino.x - qui.x, vicino.z - qui.y).length()
				if quanto > LONTANO or absf(vicino.y - quota - 0.3) > 0.8:
					fuori[Vector3i(roundi(qui.x / PASSO), roundi(quota), roundi(qui.y / PASSO))] = \
							[Vector3(qui.x, quota, qui.y), quanto]
	return fuori


func _macchie(punti: Dictionary) -> Array[Dictionary]:
	var visti := {}
	var macchie: Array[Dictionary] = []
	for primo: Vector3i in punti:
		if visti.has(primo):
			continue
		visti[primo] = true
		var coda: Array[Vector3i] = [primo]
		var quanti := 0
		var somma := Vector3.ZERO
		var lontano := 0.0
		while not coda.is_empty():
			var qui: Vector3i = coda.pop_back()
			quanti += 1
			somma += punti[qui][0]
			lontano = maxf(lontano, punti[qui][1])
			for dx in [-1, 0, 1]:
				for dz in [-1, 0, 1]:
					var accanto := qui + Vector3i(dx, 0, dz)
					if punti.has(accanto) and not visti.has(accanto):
						visti[accanto] = true
						coda.append(accanto)
		macchie.append({"area": quanti * PASSO * PASSO, "dove": somma / float(quanti), "lontano": lontano})
	macchie.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["area"] > b["area"])
	return macchie
