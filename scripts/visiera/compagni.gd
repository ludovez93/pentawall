class_name CompagniVisiera
extends Control

## **I segni dei compagni** (tappa 26, pezzo 4): sopra alla testa di ognuno una punta blu col suo nome in piccolo, che si vedono anche dietro ai muri. Sono
## etichette dell'interfaccia, non una passata in più della scena: un pezzo a testa, disegnato una volta sola e poi soltanto spostato, così le lettere non
## nascono mentre si gioca. Gli avversari non ce l'hanno: loro portano nome e barra nel mondo, e i muri li coprono.
##
## **Non riempiono lo schermo**: di chi è vicino e in vista resta la punta, di chi è lontano pure; due nomi non si coprono mai (tace quello più lontano), e
## vicino al mirino il segno si spegne quasi.
##
## **Le punte non mentono** (30/12/2026; il critico: «Nebbia» sulla testa di Duna, che è arancio): quella di un compagno si spegne quando sullo schermo cade su un avversario
## in vista che gli sta davanti. **E dei nomi degli avversari se ne legge uno**, quello più vicino al mirino: in mischia si montavano addosso, «LATORO», «BRAMOSTO». La
## barra resta a tutti.

const NOME := 12.5
const S_NOME := {"peso": 720, "largo": 104, "lettere": 0.0, "parole": 0.0}
## Quanto sta sopra ai piedi, in metri: poco più su della testa.
const SOPRA := 2.15
## Da quanto lontano si dice il nome, e fin dove; in mezzo c'è, da coperto sempre.
const VICINO := 9.0
const NOME_FINO_A := 45.0
## La punta, in punti dello schermo.
const PUNTA := Vector2(8.5, 10.0)
## Sotto alla fascia in alto, dove c'è il punteggio, non ci si va.
const FASCIA := 66.0
const DAL_MIRINO := 46.0
## Un altro si prende il nome solo se è più vicino al mirino di un bel po': se no fra due pari ballerebbe.
const PIU_VICINO := 0.75
const PIU_VICINO_DI := 14.0
## Quanto ci mette una punta a spegnersi e a riaccendersi.
const SFUMA := 0.12

## `{"chi", "nodo", "col_nome", "coperto"}`.
var _segni: Array[Dictionary] = []
## Gli avversari, `{"chi", "in_vista"}`: dove c'è il loro nome quello di un compagno tace.
var _contro: Array[Dictionary] = []
var _turno := 0
var _turno_contro := 0
## Quello di cui si legge il nome.
var _col_nome: Avversario = null
## Mentre si combatte nel terzo di mezzo i nomi dei compagni tacciono, e restano le punte: lo dice `Comandi`.
var libero := Rect2()
## Quello che c'è già sullo schermo, in riquadri: lì i nomi tacciono, e le punte non si mettono sopra. Glielo dice `Comandi`.
var occupati: Array[Rect2] = []
var _u := 1.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


## Chi seguire, e chi c'è dall'altra parte; vuoto, nessuno.
func segui(chi: Array, contro: Array = []) -> void:
	_contro.clear()
	for bot: Avversario in contro:
		_contro.append({"chi": bot, "in_vista": false})
	for s in _segni:
		(s["nodo"] as Control).queue_free()
	_segni.clear()
	for bot: Avversario in chi:
		var nodo := Control.new()
		nodo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nodo.visible = false
		var segno := {"chi": bot, "nodo": nodo, "col_nome": true, "coperto": true, "luce": 1.0, "nome": Esito.nome(bot.personaggio)}
		nodo.draw.connect(func() -> void:
			var p := Penna.new(nodo, _u)
			disegna(p, segno["nome"] if segno["col_nome"] else ""))
		add_child(nodo)
		_segni.append(segno)
	set_process(not _segni.is_empty())


## La punta, con la cima nello zero, e il nome sopra. Lo chiama anche `LettereVisiera`.
static func disegna(p: Penna, nome: String) -> void:
	punta(p, 0.0, 0.0)
	if nome != "":
		p.scritta(nome, 0.0, -PUNTA.y - 5.0, NOME, S_NOME, Visiera.BIANCO, Penna.CENTRO, true)
	p.posa()


## Il segno dei tuoi: una punta che guarda giù, blu col filo nero. Sta anche accanto a «BLU», in alto.
static func punta(p: Penna, x: float, y: float) -> void:
	for passata in [[2.2, Visiera.GOMMA], [0.0, Corpo.SEGNI[0]]]:
		var largo: float = PUNTA.x + float(passata[0])
		var sopra: float = PUNTA.y + float(passata[0])
		var sotto: float = passata[0]
		p.pieno(PackedVector2Array([p.punto(x - largo, y - sopra), p.punto(x, y - sopra + 3.4), p.punto(x + largo, y - sopra), p.punto(x, y + sotto)]), passata[1])


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not is_visible_in_tree() or _segni.is_empty():
		return
	var u := Visiera.unita(size)
	if u != _u:
		_u = u
		for s in _segni:
			(s["nodo"] as Control).queue_redraw()
	# Uno per fotogramma: se fra la camera e lui c'è un muro.
	_turno = (_turno + 1) % _segni.size()
	if is_instance_valid(_segni[_turno]["chi"]):
		var domanda := PhysicsRayQueryParameters3D.create(camera.global_position, (_segni[_turno]["chi"] as Node3D).global_position + Vector3(0, 1.3, 0), Strati.SOLIDO)
		_segni[_turno]["coperto"] = not camera.get_world_3d().direct_space_state.intersect_ray(domanda).is_empty()
	_guarda_un_avversario(camera)
	_un_nome_solo(camera)
	var davanti := _gli_avversari_davanti(camera)
	var mezzo := size * 0.5
	var campo := Rect2(0, FASCIA * _u, size.x, size.y - FASCIA * _u)
	var visti: Array = []
	for s in _segni:
		var nodo: Control = s["nodo"]
		nodo.visible = false
		if not is_instance_valid(s["chi"]):
			continue
		# `visible` qui non si guarda: chi sta dietro a un muro il castello non lo disegna nemmeno (`VistaCorpi`), ed è proprio lui che si cerca.
		var bot: Avversario = s["chi"]
		var sopra := bot.global_position + Vector3(0, SOPRA, 0)
		if camera.is_position_behind(sopra):
			continue
		var dove := camera.unproject_position(sopra)
		if campo.has_point(dove):
			visti.append([camera.global_position.distance_to(sopra), dove, s])
	visti.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var presi: Array[Rect2] = []
	presi.append_array(occupati)
	for c in _contro:
		if is_instance_valid(c["chi"]) and (c["chi"] as Avversario).visible and (c["chi"] as Avversario).nome_acceso():
			presi.append((c["chi"] as Avversario).rettangolo_del_nome(camera))
	for v: Array in visti:
		var s: Dictionary = v[2]
		var nodo: Control = s["nodo"]
		var lontano: float = v[0]
		var dove: Vector2 = v[1]
		var col_nome := lontano < NOME_FINO_A and (bool(s["coperto"]) or lontano > VICINO)
		if col_nome:
			var w := float((s["nome"] as String).length()) * 8.0 * _u
			var qui := Rect2(dove.x - w * 0.5, dove.y - 28.0 * _u, w, 17.0 * _u)
			if libero.intersects(qui) or presi.any(func(r: Rect2) -> bool: return r.intersects(qui)):
				col_nome = false
			else:
				presi.append(qui)
		if col_nome != bool(s["col_nome"]):
			s["col_nome"] = col_nome
			nodo.queue_redraw()
		nodo.position = dove.round()
		var sua := Rect2(dove.x - PUNTA.x * _u, dove.y - PUNTA.y * _u, PUNTA.x * 2.0 * _u, PUNTA.y * _u)
		var mente := davanti.any(func(d: Array) -> bool: return float(d[0]) < lontano and (d[1] as Rect2).intersects(sua)) or occupati.any(func(r: Rect2) -> bool: return r.intersects(sua))
		s["luce"] = move_toward(float(s["luce"]), 0.0 if mente else 1.0, delta / SFUMA)
		nodo.modulate.a = float(s["luce"]) * (0.35 if dove.distance_to(mezzo) < DAL_MIRINO * _u else (0.85 if bool(s["coperto"]) else 1.0))
		nodo.visible = float(s["luce"]) > 0.0


## Uno per fotogramma, come i compagni: se si vede davvero, dentro allo schermo, non dietro a un muro e non più in là di dove arriva il suo nome. Si guarda la testa:
## dietro a un parapetto è quella che spunta.
func _guarda_un_avversario(camera: Camera3D) -> void:
	if _contro.is_empty():
		return
	_turno_contro = (_turno_contro + 1) % _contro.size()
	var c := _contro[_turno_contro]
	c["in_vista"] = false
	var bot := c["chi"] as Avversario
	if not is_instance_valid(bot) or not bot.visible or not bot.si_mostra():
		return
	var testa := bot.global_position + Vector3(0, 1.6, 0)
	if camera.is_position_behind(testa) or camera.global_position.distance_to(testa) > Avversario.PORTATA_NOMI_APERTA \
			or not Rect2(Vector2.ZERO, size).has_point(camera.unproject_position(testa)):
		return
	c["in_vista"] = Strada.si_vede(camera.get_world_3d().direct_space_state, camera.global_position, testa)


## Fra quelli in vista tiene il nome il più vicino al mirino; gli altri tacciono finché non tocca a loro.
func _un_nome_solo(camera: Camera3D) -> void:
	var mezzo := size * 0.5
	var meglio: Avversario = null
	var meno := INF
	var suo := INF
	for c in _contro:
		if not bool(c["in_vista"]) or not is_instance_valid(c["chi"]):
			continue
		var bot: Avversario = c["chi"]
		var petto := bot.global_position + Vector3(0, 1.1, 0)
		if camera.is_position_behind(petto):
			continue
		var quanto := camera.unproject_position(petto).distance_to(mezzo) / _u
		if bot == _col_nome:
			suo = quanto
		if quanto < meno:
			meno = quanto
			meglio = bot
	if suo == INF or meno < suo * PIU_VICINO - PIU_VICINO_DI:
		_col_nome = meglio
	for c in _contro:
		if is_instance_valid(c["chi"]) and c["chi"] != _col_nome:
			(c["chi"] as Avversario).zittisci_il_nome(ZITTO)


## Per ognuno in vista: a che distanza sta, e il riquadro che si prende, dal nome ai fianchi.
func _gli_avversari_davanti(camera: Camera3D) -> Array:
	var fuori := []
	for c in _contro:
		if not bool(c["in_vista"]) or not is_instance_valid(c["chi"]):
			continue
		var bot: Avversario = c["chi"]
		var testa := bot.global_position + Vector3(0, 2.0, 0)
		if camera.is_position_behind(testa) or camera.is_position_behind(bot.global_position):
			continue
		var cima := camera.unproject_position(testa)
		var alto := absf(camera.unproject_position(bot.global_position).y - cima.y)
		var corpo := Rect2(cima.x - alto * 0.3, cima.y, alto * 0.6, alto * 0.55)
		var nome := bot.rettangolo_del_nome(camera)
		fuori.append([camera.global_position.distance_to(testa), corpo.merge(nome) if nome.has_area() else corpo])
	return fuori


## Più di un fotogramma, meno di quanto si nota.
const ZITTO := 0.1


## Se adesso si vede almeno un avversario.
func ne_vede_uno() -> bool:
	return _contro.any(func(c: Dictionary) -> bool: return c["in_vista"])


## I segni che si vedono adesso: chi, dove, col nome o no, dietro a un muro o no. Per i collaudi.
func in_mostra() -> Array:
	var fuori := []
	for s in _segni:
		if (s["nodo"] as Control).is_visible_in_tree():
			fuori.append({"chi": s["chi"], "dove": (s["nodo"] as Control).position, "col_nome": s["col_nome"], "coperto": s["coperto"]})
	return fuori
