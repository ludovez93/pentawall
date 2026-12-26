extends SceneTree

## Attrezzo di lavorazione: **i momenti difficili dell'umano dentro al PAESE** (tappa 19, passo S2, fermata 2), con chi gioca
## vero, la sua camera e la sua fisica, ma con un copione: scale, spalle al muro, vicolo, salto dal ballatoio, schivata sotto
## tiro, eliminazione. Si registra col registratore di Godot o si fotografa.
##
##   godot --path . --rendering-method mobile --rendering-driver vulkan --gpu-index 1 --fixed-fps 60 --write-movie x.avi \
##       -s tools/momenti_umano.gd [-- solo=scalone,vicolo]

## nome, da dove, giro, pendenza, passi: [secondi, leva, che cosa (salta, schiva, spara, fuori), giro al secondo]
const MOMENTI := [
	["scalone", Vector3(7.2, 0.1, 0.6), 0.0, 4.0, [[1.75, Vector2(0, 1), "", 0.0], [0.7, Vector2.ZERO, "", 260.0], [1.5, Vector2(0, 1), "", 0.0], [0.5, Vector2.ZERO, "", 0.0]]],
	["scalone_di_lato", Vector3(5.6, 1.9, -6.6), 0.0, 4.0, [[0.4, Vector2(1, 0), "", 0.0], [0.5, Vector2(-1, 0), "", 0.0], [0.6, Vector2(0, 0.3), "", 0.0]]],
	["spalle_al_muro", Vector3(-8.0, 0.1, 9.6), -118.0, 0.0, [[0.8, Vector2(0, -1), "", 0.0], [0.8, Vector2.ZERO, "spara", 0.0], [0.7, Vector2(0.7, 0.3), "", -40.0], [0.6, Vector2(-1, 0), "", 0.0]]],
	["vicolo", Vector3(-9.8, 0.1, -9.0), 90.0, 0.0, [[1.0, Vector2(0, 1), "", 0.0], [0.6, Vector2.ZERO, "spara", 200.0], [1.2, Vector2(0, 1), "", 0.0]]],
	["ballatoio", Vector3(-5.7, 3.7, -5.6), 180.0, -6.0, [[0.4, Vector2(0, 1), "", 0.0], [0.35, Vector2(0, 0.2), "", 255.0], [0.9, Vector2(0, 1), "salta_alto", 0.0], [0.9, Vector2(0, 1), "", 0.0]]],
	["schivata_sotto_tiro", Vector3(0.9, 0.1, 13.0), 3.0, 0.0, [[0.5, Vector2.ZERO, "tiro", 0.0], [0.1, Vector2(1, 0), "schiva", 0.0], [0.7, Vector2(1, 0), "spara", 0.0], [0.6, Vector2(-1, 0), "colpo", 0.0], [1.6, Vector2(-0.3, 1), "schiva", 0.0], [0.8, Vector2(0, 1), "spara", 0.0]]],
	["eliminazione", Vector3(0.9, 0.1, 13.0), 3.0, 0.0, [[0.6, Vector2(0, 1), "", 0.0], [1.6, Vector2.ZERO, "fuori", 0.0]]],
	["eliminazione_spalle_al_muro", Vector3(-10.6, 0.1, 9.0), -118.0, 0.0, [[0.6, Vector2(0, -1), "", 0.0], [1.6, Vector2.ZERO, "fuori", 0.0]]],
]

var _n := 0


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	var solo := PackedStringArray()
	for q in OS.get_cmdline_user_args():
		if q.begins_with("solo="):
			solo = q.trim_prefix("solo=").split(",")
	Arena.mappa = "paese"
	Arena.modo_partita = true
	Modalita._scelta = Modalita.SCONTRO
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	for i in 420:
		await _passo()
		if i > 60 and float(arena.conto_alla_rovescia()) <= 0.0:
			break
	for i in arena.avversari().size():
		var bot: Avversario = arena.avversari()[i]
		bot.bersaglio = null
		bot.set_physics_process(false)
		bot.global_position = Vector3(0, -40.0 - 4.0 * i, 0)
	var tiratore: Avversario = arena.avversari()[0]
	tiratore.global_position = Vector3(3.4, 0.02, 3.0)
	tiratore.rotation.y = PI + 0.25
	var tu := arena.giocatore()
	var finti = load("res://tools/banco_umano.gd").Finti.new()
	root.add_child(finti)
	tu.set("comandi", finti)
	# La camera che guarda la caduta da fuori, finché chi gioca è già altrove.
	var fuori := Camera3D.new()
	fuori.fov = 48.0
	root.add_child(fuori)
	for m: Array in MOMENTI:
		if not solo.is_empty() and not solo.has(m[0]):
			continue
		tu.camera().make_current()
		finti.leva = Vector2.ZERO
		tu.global_position = m[1]
		tu.velocity = Vector3.ZERO
		tu.punta(m[2], m[3])
		for i in 40:
			await _passo()
		print("MOMENTO %s da %d" % [m[0], _n])
		for passo: Array in m[4]:
			finti.leva = passo[1]
			for i in int(float(passo[0]) * 60.0):
				if float(passo[3]) != 0.0:
					tu.gira(deg_to_rad(float(passo[3])) / 60.0, 0.0)
				if i == 0:
					match String(passo[2]):
						"salta": tu.salta()
						"salta_alto": tu.velocity.y = 7.6      # quanto basta a scavalcare il parapetto
						"schiva":
							tu.set("_ricarica_schivata", 0.0)
							tu.schiva()
						"colpo":
							tu.set("_immunita", 0.0)
							tu.incassa(0, tiratore)
						"fuori":
							var c := tu.camera().global_transform
							fuori.global_transform = c
							tu.incassa(0, tiratore)
							if tu.has_method("camera") and not arena.has_method("fuori"):
								fuori.make_current()
							arena.call("_ricompari", tu, tiratore)
				if String(passo[2]) in ["spara"] and i % 26 == 2:
					tu.set("_ricarica", 0.0)
					tu.spara()
				if String(passo[2]) in ["tiro"] and i == 12:
					Proiettile.lancia(arena, tiratore.global_position + Vector3(0, 1.3, 0),
							(tu.global_position + Vector3(0.0, 1.1, 0) - tiratore.global_position - Vector3(0, 1.3, 0)).normalized(), [], tiratore)
				await _passo()
		print("FINE %s a %d" % [m[0], _n])
	quit()


func _passo() -> void:
	await process_frame
	_n += 1
