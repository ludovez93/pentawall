extends SceneTree

## Collaudo della nitidezza nel castello grande (29/12/2026, dal telefono: un fermo da un secondo al primo gradino): i programmi della nitidezza ridotta si
## scaldano prima di giocare, e in partita si scende solo a schermo coperto. Quanto dura il fermo lo dice la pagina vera (`uscita/nitidezza.js`).
##   godot --headless --path . -s tools/prova_nitidezza.gd

var _errori := 0
var _prove := 0


func _initialize() -> void:
	_lavora()


func _conta(che: String, bene: bool, quanto := "") -> void:
	_prove += 1
	_errori += int(not bene)
	print("  %s  %s%s" % ["ok" if bene else "NO", che, "" if quanto == "" else ": " + quanto])


func _lavora() -> void:
	Preferenze.usa("user://preferenze_nitidezza_%d.cfg" % OS.get_process_id())
	await process_frame
	Arena.mappa = "castellone"
	Arena.modo_partita = true
	Modalita._scelta = Modalita.SCONTRO
	_conta("nelle altre mappe si scalda una nitidezza sola", str(Resa.da_scaldare(true)) == str([1.0]))
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	while arena.giocatore() == null or arena.avversari().is_empty() or arena.conto_alla_rovescia() > 0.0:
		await process_frame
	# Con il tipo scritto, come la prende la vetrina: una lista senza tipo lì la fermava a metà, e sul telefono il castello restava spento (29/12/2026).
	var due: Array[float] = Resa.da_scaldare(true)
	_conta("nel castello grande due, quella piena e quella del primo gradino", due.size() == 2 and str(due) == str([1.0, 1.0 - Resa.GRADINO]), str(Resa.da_scaldare(true)))
	Preferenze.scrivi("qualita", "leggera")
	_conta("a chi ha scelto «leggera» solo la sua", str(Resa.da_scaldare(true)) == str([Resa.SCALA_LEGGERA]))
	Preferenze.scrivi("qualita", "automatica")
	var resa: Resa = arena.find_children("*", "Resa", true, false)[0]
	root.scaling_3d_scale = 1.0
	resa._decidi(40.0, 4.0)
	resa._aspetta_di_scendere(0.02)
	_conta("mentre si corre la nitidezza non cambia, si aspetta", is_equal_approx(root.scaling_3d_scale, 1.0) and float(resa.get("_da_scendere")) > 0.0)
	arena.set("_fuori", 0.5)
	resa._aspetta_di_scendere(0.02)
	_conta("a «FUORI!» scende di un gradino", is_equal_approx(root.scaling_3d_scale, 1.0 - Resa.GRADINO), "%.2f" % root.scaling_3d_scale)
	arena.set("_fuori", 0.0)
	resa._decidi(40.0, 4.0)
	resa._aspetta_di_scendere(Resa.ASPETTA_COPERTO + 1.0)
	_conta("e se non si esce mai scende lo stesso, dopo un po'", is_equal_approx(root.scaling_3d_scale, 1.0 - 2.0 * Resa.GRADINO), "%.2f" % root.scaling_3d_scale)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Preferenze.file))
	print("NITIDEZZA: %d prove, %s" % [_prove, "tutte passate." if _errori == 0 else "%d ERRORI." % _errori])
	quit(int(_errori > 0 or _prove != 6))
