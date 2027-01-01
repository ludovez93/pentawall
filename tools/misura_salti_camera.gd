extends SceneTree

## Di quanto salta la camera da dietro accanto a pali, ringhiere, porte e per le strade della mappa (`salti_camera.gd`).
##   godot --headless --fixed-fps 60 --path . -s tools/misura_salti_camera.gd -- [mappa=paese] [solo=pali] [peggiori=8] [storia=si] [per_niente=si: solo le corse in cui era avanti senza un muro dietro]

const Salti := preload("res://tools/salti_camera.gd")
const SCHERMO := Vector2i(1280, 585)


class Dita extends Node:
	var leva := Vector2.ZERO

	func movimento() -> Vector2:
		return leva


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	var o := {"solo": "", "peggiori": "6", "storia": "", "per_niente": ""}
	for a in Mappe.argomenti():
		if o.has(a.get_slice("=", 0)):
			o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	Arena.mappa = Mappe.da_riga()
	Arena.modo_partita = true
	Modalita._scelta = Modalita.SCONTRO
	var schermo := SubViewport.new()
	schermo.size = SCHERMO
	root.add_child(schermo)
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	schermo.add_child(arena)
	while arena.conto_alla_rovescia() > 0.0 or arena.avversari().size() < Arena.NOMI.size():
		await process_frame
	arena.set("_tempo", 100000.0)
	for bot in arena.avversari():
		bot.process_mode = Node.PROCESS_MODE_DISABLED
		bot.global_position = Vector3(0, -80, 0)
	var dita := Dita.new()
	arena.giocatore().comandi = dita
	var salti := Salti.new(arena, dita)
	for famiglia: String in ["pali", "ringhiere", "porte", "strade"]:
		if o["solo"] != "" and o["solo"] != famiglia:
			continue
		await salti.call(famiglia)
		var c := salti.conti(famiglia)
		print("%s, %s: %d corse, %d fotogrammi · salto più grande %.2f m in un fotogramma, %.2f in due · oltre 35 cm %d volte · in un muro %d, dietro a un muro %d, avanti per niente %d · braccio %.2f m, corto il %.0f %%, si sposta da sola di %.2f m/s di lato e %.2f avanti" % [
				Arena.mappa if Arena.mappa != "" else "arena", famiglia, c["corse"], c["fotogrammi"], c["uno"], c["due"], c["oltre"], c["dentro"], c["dietro"], c["per_niente"],
				c["braccio"], c["corto"] * 100.0, c["di_lato"], c["avanti"]])
		var sue := salti.corse.filter(func(q: Dictionary) -> bool: return q["famiglia"] == famiglia)
		sue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["uno"] > b["uno"])
		if o["per_niente"] != "":
			sue = sue.filter(func(q: Dictionary) -> bool: return q["per_niente"] > 0)
		for q: Dictionary in sue.slice(0, int(o["peggiori"])):
			print("    %.2f  %s: %s%s" % [q["uno"], q["cosa"] + (" (%d)" % q["per_niente"] if o["per_niente"] != "" else ""), q["dove"], "  DENTRO %d DIETRO %d" % [q["dentro"], q["dietro"]] if q["dentro"] + q["dietro"] > 0 else ""])
			if o["storia"] != "":
				# I venti fotogrammi attorno al salto più grande: dove sta la camera rispetto agli occhi, dov'è chi corre e verso dove guarda.
				var s: Array = q["storia"]
				var k := 1
				for i in range(1, s.size()):
					if (s[i] as Vector3).distance_to(s[i - 1]) > (s[k] as Vector3).distance_to(s[k - 1]):
						k = i
				for i in range(maxi(k - 14, 0), mini(k + 6, s.size())):
					print("        %s%d  %s  %s" % [">" if i == k else " ", i, (s[i] as Vector3).snappedf(0.01), (q["strada"][i] as Vector4).snapped(Vector4.ONE * 0.01)])
	quit(0)
