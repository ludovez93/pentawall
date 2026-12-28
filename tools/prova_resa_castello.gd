extends SceneTree

## Collaudo della nitidezza al castello (tappa 23, `Resa`, `AltoLivello`): parte dalla sua, scende da sola come sempre, e al secondo gradino
## calano anche i dettagli, una volta sola. A partita in corso non cambia nessuno shader: quelli aspettano la pausa.
##
## E **nessuno legge la foto delle ombre mentre la si disegna** (27/12/2026): le copie della pelle che ogni avversario ha per il suo contorno
## leggevano sempre la stessa, e il browser scartava il loro disegno un fotogramma sì e uno no.
##
## E quello che alleggerisce il castello senza cambiarlo (E9, 28/12/2026): l'erba c'è tutta, intera da vicino e semplice da lontano; il bagliore è acceso
## solo con un dardo inquadrato; la mappa delle soglie è quella del sole di oggi.
##
## Uso:  godot --headless --path . -s tools/prova_resa_castello.gd

var _errori := 0
var _prove := 0


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	Preferenze.usa("user://preferenze_resa_%d.cfg" % OS.get_process_id())
	await process_frame
	Arena.mappa = "palestra"
	_conta("le altre mappe partono da uno", is_equal_approx(Resa.scala_di_partenza(), 1.0), "%.2f" % Resa.scala_di_partenza())
	Arena.mappa = "castello"
	var sua: float = Mappe.dati("castello")["nitidezza"]
	_conta("il castello parte dalla sua", sua < 1.0 and is_equal_approx(Resa.scala_di_partenza(), sua), "%.2f" % Resa.scala_di_partenza())
	Preferenze.scrivi("qualita", "alta")
	_conta("anche per chi ha scelto «alta»", is_equal_approx(Resa.scala_di_partenza(), sua))
	Preferenze.scrivi("qualita", "leggera")
	_conta("e chi ha scelto «leggera» ha la più bassa delle due", is_equal_approx(Resa.scala_di_partenza(), minf(sua, Resa.SCALA_LEGGERA)))
	Preferenze.scrivi("qualita", "automatica")

	Modalita._scelta = Modalita.PALLA
	Arena.modo_partita = true
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	while AltoLivello.acceso() < 0 or arena.giocatore() == null:
		await process_frame
	for i in 5:
		await process_frame
	var alto := arena.get_node("alto livello") as AltoLivello
	_conta("(la premessa: si comincia con tutti i dettagli)", AltoLivello.acceso() == 1)
	# Un telefono che fatica come nella partita del 27/12/2026: 49 fotogrammi al secondo, e il gioco ne lavora 4 millesimi.
	var resa := Resa.new()
	root.add_child(resa)
	root.scaling_3d_scale = sua
	var shader := alto._pietra.shader
	resa._decidi(49.0, 4.0)
	_conta("sotto i cinquanta scende di un gradino, coi dettagli di prima", is_equal_approx(root.scaling_3d_scale, sua - Resa.GRADINO)
			and AltoLivello.acceso() == 1, "%.2f" % root.scaling_3d_scale)
	resa._decidi(49.0, 4.0)
	_conta("al secondo gradino calano i dettagli, e la sonda lo dice", AltoLivello.acceso() == 0 and Aspetto.numero() == 51)
	_conta("a partita in corso nessuno shader cambia", alto._pietra.shader == shader)
	_conta("e non si scrive niente sul telefono", String(Preferenze.leggi("dettagli")) == "tutti")
	# Con «Alta»: nel castello la nitidezza scende lo stesso, i dettagli no; nelle altre mappe non si muove niente.
	Preferenze.scrivi("qualita", "alta")
	_conta("con «alta» nel castello la nitidezza scende da sola", Resa.scende())
	AltoLivello._acceso = null
	_conta("con «alta» nelle altre mappe no", not Resa.scende())
	AltoLivello._acceso = alto
	AltoLivello.livello = 1
	var altra := Resa.new()
	root.add_child(altra)
	for i in Resa.GRADINI_PRIMA_DEI_DETTAGLI + 1:
		altra._decidi(30.0, 4.0)
	_conta("e i dettagli restano tutti", AltoLivello.acceso() == 1)
	altra.queue_free()
	AltoLivello.livello = 0
	Preferenze.scrivi("qualita", "automatica")
	AltoLivello.completa()
	await process_frame
	_conta("alla pausa arrivano gli shader più leggeri, e la scelta resta", alto._pietra.shader != shader
			and String(Preferenze.leggi("dettagli")) == "pochi")
	AltoLivello.prossimo()
	_conta("chi li rimette a mano li ritrova", AltoLivello.acceso() == 1 and String(Preferenze.leggi("dettagli")) == "tutti")
	AltoLivello.alleggerisci()
	_conta("e non calano più da soli", AltoLivello.acceso() == 1)
	await _le_ombre(arena, alto)
	_l_erba(arena, alto)
	await _il_bagliore(arena, alto)
	_le_soglie()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Preferenze.file))
	print("\nNITIDEZZA DEL CASTELLO: %d prove, %s" % [_prove, "tutte passate." if _errori == 0 else "%d ERRORI." % _errori])
	quit(1 if _errori > 0 or _prove != 28 else 0)


## Chi arriva dopo gli altri: dopo tutti, vede la scena com'è quando la si disegna.
class Ultimo extends Node:
	var guarda: Callable

	func _init(quando := 1000) -> void:
		process_priority = quando

	func _process(_delta: float) -> void:
		guarda.call()


func _le_ombre(arena: Arena, alto: AltoLivello) -> void:
	while arena.avversari().size() < Arena.NOMI.size():
		await process_frame
	var guasti := {}
	var guardate := {}
	var a_puntini := [false]
	var ieri := [null] # dove guardava la camera del sole nel fotogramma prima: è lì che i corpi si cercano l'ombra
	var corpi := func() -> Array: return arena.avversari().map(func(b: Avversario) -> Corpo: return b.corpo()) + [arena.giocatore().corpo()]
	# Si diradano dopo che chi gioca ha deciso di no, e prima che l'alto livello dia loro le ombre: come in partita.
	var dirada := Ultimo.new(5)
	dirada.guarda = func() -> void:
		for corpo: Corpo in corpi.call() if a_puntini[0] else []:
			corpo.dirada(0.5)
	arena.add_child(dirada)
	var ultimo := Ultimo.new()
	ultimo.guarda = func() -> void:
		var in_scrittura := (alto.get("_vista") as SubViewport).get_texture().get_rid()
		for corpo: Corpo in corpi.call():
			for p: MeshInstance3D in corpo.find_children("*", "MeshInstance3D", true, false):
				var m := p.get_active_material(0) as ShaderMaterial if p.is_visible_in_tree() else null
				if m == null or m.get_shader_parameter("quadro_vivo") == null:
					continue
				var legge: Variant = m.get_shader_parameter("ombre_vive")
				var nome := "%s %s%s" % [corpo.chi, p.name, " a puntini" if a_puntini[0] else ""]
				guardate[nome] = true
				if not legge is Texture2D or (legge as Texture2D).get_rid() == in_scrittura or (ieri[0] != null and m.get_shader_parameter("quadro_vivo") != ieri[0]):
					guasti[nome] = int(guasti.get(nome, 0)) + 1
		ieri[0] = alto._pietra.get_shader_parameter("quadro_vivo")
	arena.add_child(ultimo)
	for i in 40:
		a_puntini[0] = i >= 20
		await process_frame
	ultimo.queue_free()
	dirada.queue_free()
	_conta("(la premessa: si guardano tutti e sei, pieni e a puntini)", guardate.size() >= 12, str(guardate.size()))
	_conta("nessuno legge la foto delle ombre che si sta disegnando, né una vecchia", guasti.is_empty(), str(guasti))
	AltoLivello.prossimo()
	var indietro := PackedStringArray()
	for b in arena.avversari():
		for m: ShaderMaterial in b.corpo().copie():
			if m.shader != (b.corpo().copie()[m] as ShaderMaterial).shader or m.get_shader_parameter("sole_vicino") == null:
				indietro.append(b.personaggio)
	_conta("e cambiando i dettagli cambiano anche le copie della pelle", indietro.is_empty(), ", ".join(indietro))
	AltoLivello.prossimo()


## Da quattro posti: ogni ciuffo e ogni ciottolo si disegna una volta sola, e nessuno sta fra i semplici prima di aver finito di scivolare.
func _l_erba(arena: Arena, alto: AltoLivello) -> void:
	alto._erbe.set_process(false)
	for tutta in [true, false]:
		alto._erbe.quantita(tutta)
		var mancano := PackedStringArray()
		var presto := 0
		var intere := 0
		var semplici := 0
		for i in 4:
			var occhio := arena._dove_partenza(i) + Vector3.UP * 2.2
			alto._erbe.aggiorna(occhio)
			for k in alto._sparse.size():
				var lontano := alto._semplici[k]
				if lontano == null:
					continue
				var due := [0, 0]
				for n in 2:
					var nodo: MultiMeshInstance3D = [alto._sparse[k], lontano][n]
					if nodo.visible:
						due[n] = nodo.multimesh.visible_instance_count
				var dati := lontano.multimesh.buffer
				for j in due[1]:
					presto += int(Vector3(dati[20 * j + 3], dati[20 * j + 7], dati[20 * j + 11]).distance_to(occhio) < 10.0)
				intere += due[0]
				semplici += due[1]
				if due[0] + due[1] != (alto._sparse[k].multimesh.instance_count if tutta else alto._pochi[k]):
					mancano.append("%d da %d" % [k, i])
		var come := "tutta" if tutta else "poca"
		_conta("l'erba c'è %s, una volta sola" % come, mancano.is_empty(), ", ".join(mancano.slice(0, 6)))
		_conta("%s: vicino è intera, lontano semplice, e nessuna cambia prima di dieci metri" % come, presto == 0 and intere > 50 and semplici > intere * 4,
				"presto %d, intere %d, semplici %d" % [presto, intere, semplici])
	alto._erbe.quantita(true)
	alto._erbe.set_process(true)


func _il_bagliore(arena: Arena, alto: AltoLivello) -> void:
	for b in arena.avversari():
		b.process_mode = Node.PROCESS_MODE_DISABLED
	for d in get_nodes_in_group(Proiettile.GRUPPO):
		d.queue_free()
	var ambiente: Environment = arena._mondo.environment
	var camera := root.get_camera_3d()
	root.scaling_3d_scale = 0.8
	_conta("(la premessa: fino all'ultimo secondo prima del VIA è acceso)", arena.conto_alla_rovescia() > 1.0 and ambiente.glow_enabled)
	while arena.conto_alla_rovescia() > 0.0:
		await process_frame
	for i in 3:
		await process_frame
	_conta("senza dardi il bagliore è spento", not ambiente.glow_enabled)
	var avanti := -camera.global_basis.z
	var dardo := Proiettile.lancia(arena, camera.global_position + avanti * 3.0, avanti)
	dardo.process_mode = Node.PROCESS_MODE_DISABLED
	await process_frame
	await process_frame
	_conta("con un dardo davanti si accende", ambiente.glow_enabled)
	dardo.global_position = camera.global_position - avanti * 6.0
	await process_frame
	await process_frame
	_conta("col dardo alle spalle si spegne", not ambiente.glow_enabled)
	root.scaling_3d_scale = 1.0
	await process_frame
	await process_frame
	_conta("a nitidezza piena resta acceso: spegnerlo farebbe compilare tutto", ambiente.glow_enabled)
	root.scaling_3d_scale = 0.8
	dardo.queue_free()
	alto.bagliore_fisso = false


## Ogni soglia si riconta dalla mappa del sole: chi rifà quella e dimentica questa si ritrova ombre con l'orlo sbagliato.
func _le_soglie() -> void:
	var q: Array = (load(AltoLivello.CARTELLA + "forme.res") as AltoLivelloForme).quadri["sole-vicino"]
	var largo := int(q[4])
	var alta := int(q[5])
	var sole: PackedByteArray = AltoLivelloForme.allarga((load(AltoLivello.CARTELLA + "sole-vicino.res") as Superfici).strati[0])
	var soglie: PackedByteArray = AltoLivelloForme.allarga((load(AltoLivello.CARTELLA + "sole-soglia.res") as Superfici).strati[0])
	var caso := RandomNumberGenerator.new()
	caso.seed = 7
	var storte := 0
	for k in 4000:
		var bx := caso.randi_range(1, largo / 2 - 2)
		var by := caso.randi_range(1, alta / 2 - 2)
		var su := 0
		var giu := 0
		for y in range(2 * by, 2 * by + 2):
			for x in range(2 * bx, 2 * bx + 2):
				var qui := sole[2 * (y * largo + x)] * 255 + sole[2 * (y * largo + x) + 1]
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var i := 2 * ((y + dy) * largo + x + dx)
						su = maxi(su, sole[i] * 255 + sole[i + 1] - qui)
						giu = maxi(giu, qui - sole[i] * 255 - sole[i + 1])
		var vera := _soglia(su) * 16 + _soglia(giu)
		storte += int(soglie[by * (largo / 2) + bx] != vera)
	_conta("le soglie sono quelle della mappa del sole di oggi", soglie.size() == largo * alta / 4 and storte == 0, "%d storte su 4000" % storte)


## Come `soglia.py`: il livello k vale due millimetri per il quadrato, sempre per eccesso; quindici è «senza limite».
func _soglia(scarto: int) -> int:
	var k := ceili(sqrt((scarto + 1.0) * 160.0 / 65280.0 / 0.002))
	return 15 if k > 14 else k


func _conta(cosa: String, bene: bool, dettaglio := "") -> void:
	_prove += 1
	if not bene:
		_errori += 1
	print("  %s  %s%s" % ["ok" if bene else "NO", cosa, "" if bene or dettaglio == "" else "  (%s)" % dettaglio])
