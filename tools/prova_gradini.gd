extends SceneTree

## Collaudo dei gradini (tappa 10, blocco A).
##
## Dal telefono, il 04/10/2026: *«alcuni gradini o mini gradini si vedevano poco e mi
## bloccavo, dovevo saltare per andare avanti»*. Una capsula come il giocatore, fatta
## salire sulle nove rampe, si fermava sulla scala nord-est al bordo del catino (80 cm:
## i pavimenti a quota zero passavano sopra la rampa) e in cima alla rampa dell'ocra
## (31 cm), e nessun corpo saliva da solo oltre i 12 cm. Gli oltre 270 controlli di
## allora guardavano rimbalzi, punti e fotogrammi: nessuno camminava sulle rampe
## (`LEARNED.md` § 58). Qui si cammina.
##
## Uso:  godot --headless --path . -s tools/prova_gradini.gd [-- mappa=paese]
##
## Senza argomento prova la mappa di oggi. La stanza dei tre gradini non è di nessuna mappa;
## rampe, bordi sul vuoto e rete valgono per tutte, e gli scivoli per chi li ha.

## I tre gradini della stanza di prova: due si salgono, il terzo è la controprova —
## due centimetri sopra il tetto, e deve restare un muro.
const GRADINI := [[0.30, true], [0.47, true], [0.50, false]]

## Quanto si aspetta chi corre verso un gradino, in secondi veri: a 7,62 m/s il
## gradino sta a mezzo secondo, e sopra ce n'è un altro abbondante.
const CORSA := 1.3

## Quanto si aspetta, al massimo, chi sale una rampa: la più lunga è la scala nord-est,
## 23 metri più il metro e mezzo prima del piede, cioè tre secondi e mezzo di corsa.
const PAZIENZA_RAMPA := 6.0

var _errori := 0
var _prove := 0


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	Arena.mappa = Mappe.da_riga()
	if Arena.mappa == "":
		quit(1)
		return
	await _il_gradino_si_sale()
	await _nelle_rampe()
	_la_rete_non_chiede_troppo()
	_chiudi()


# ------------------------------------------------------------- la stanza di prova

## Tre corsie, un gradino per corsia. Il giocatore corre coi comandi finti, come col
## pollice; l'avversario è lo stesso corpo e usa la stessa funzione, spinto a mano.
func _il_gradino_si_sale() -> void:
	var stanza := Node3D.new()
	root.add_child(stanza)
	_scatola(stanza, Vector3(0, -0.5, 0), Vector3(40, 1, 40))
	for i in GRADINI.size():
		var alto: float = GRADINI[i][0]
		_scatola(stanza, Vector3(_corsia(i), alto * 0.5, -10.0), Vector3(2.5, alto, 12.0))
	await physics_frame
	await physics_frame

	for i in GRADINI.size():
		var alto: float = GRADINI[i][0]
		var sale: bool = GRADINI[i][1]
		var g := Giocatore.new()
		stanza.add_child(g)
		g.global_position = Vector3(_corsia(i), 0.05, 0.0)
		g.comandi = _avanti()
		var salito := await _corri(g, func() -> void: pass)
		_conta("tu: un gradino di %d cm %s" % [roundi(alto * 100), "si sale" if sale else "resta un muro"],
				salito == sale, "a quota %.2f, z %.2f" % [g.global_position.y, g.global_position.z])
		if sale:
			# La vista raggiunge il corpo: un decimo di secondo, non di più.
			var partito := _ora()
			while _ora() - partito < 300:
				await process_frame
			var scalino: float = g.get("_scalino")
			_conta("tu: sul gradino da %d cm la vista ha raggiunto il corpo" % roundi(alto * 100),
					is_zero_approx(scalino), "mancano %.2f m" % scalino)
		g.queue_free()
		await physics_frame

	for i in GRADINI.size():
		var alto: float = GRADINI[i][0]
		var sale: bool = GRADINI[i][1]
		var bot := Avversario.crea(stanza, Vector3(_corsia(i), 0.05, 0.0), 1)
		bot.set_physics_process(false)
		var salito := await _corri(bot, func() -> void:
				bot.velocity.x = 0.0
				bot.velocity.z = -Giocatore.VELOCITA
				if not bot.is_on_floor():
					bot.velocity.y -= Giocatore.GRAVITA / float(Engine.physics_ticks_per_second)
				Gradino.sali(bot, 1.0 / float(Engine.physics_ticks_per_second))
				bot.move_and_slide())
		_conta("un avversario: un gradino di %d cm %s" % [roundi(alto * 100),
				"si sale" if sale else "resta un muro"], salito == sale,
				"a quota %.2f, z %.2f" % [bot.global_position.y, bot.global_position.z])
		bot.queue_free()
		await physics_frame
	stanza.queue_free()
	await process_frame


## I millisecondi del gioco, non dell'orologio: a passo fisso (`--fixed-fps 60`) una mappa con trenta scale si prova in un
## terzo del tempo, e dal vivo sono gli stessi.
func _ora() -> int:
	return int(Engine.get_physics_frames() * 1000.0 / Engine.physics_ticks_per_second)


## Corre per `CORSA` secondi e dice se è salito sul gradino. `passo` è chi
## muove il corpo quando non lo muove lui (l'avversario spinto a mano).
func _corri(corpo: CharacterBody3D, passo: Callable) -> bool:
	var partito := _ora()
	while _ora() - partito < CORSA * 1000.0:
		await physics_frame
		passo.call()
	return corpo.global_position.y > 0.2 and corpo.global_position.z < -5.0


func _corsia(i: int) -> float:
	return -6.0 + 6.0 * float(i)


func _scatola(genitore: Node3D, centro: Vector3, misura: Vector3) -> void:
	var corpo := StaticBody3D.new()
	corpo.collision_layer = Strati.OSTACOLO
	corpo.collision_mask = 0
	var forma := CollisionShape3D.new()
	var scatola := BoxShape3D.new()
	scatola.size = misura
	forma.shape = scatola
	corpo.add_child(forma)
	genitore.add_child(corpo)
	corpo.position = centro


## I comandi finti: il pollice tutto in avanti, e nient'altro.
func _avanti() -> Node:
	var script := GDScript.new()
	script.source_code = "extends Node\n\nfunc movimento() -> Vector2:\n\treturn Vector2(0, -1)\n"
	script.reload()
	var comandi := Node.new()
	comandi.set_script(script)
	root.add_child(comandi)
	return comandi


# ------------------------------------------------------------------ le rampe

func _nelle_rampe() -> void:
	var arena: Node3D = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	for i in 4:
		await process_frame
		await physics_frame
	var pianta: Dictionary = arena.call("pianta")
	_nessun_pavimento_sopra(arena, pianta)
	_nessun_bordo_sul_vuoto(arena, pianta)
	await _le_rampe_si_salgono(arena, pianta)
	await _gli_scivoli_si_scendono(arena, pianta)
	if Posti.e_a_posti(pianta):
		await _gli_avversari_si_buttano(arena)
		await _il_tuffo(arena)
	if Gradino.spigoli:
		await _contro_gli_spigoli(arena, arena.call("pianta"))
	arena.queue_free()
	await process_frame


## **Nessun pavimento copre una rampa** fra i piedi e la testa di chi la sale. È il
## controllo che avrebbe trovato la scala nord-est il 26/08/2026: si scende dall'alto
## su ogni rampa, a righe, e la prima cosa che si tocca deve essere la rampa — o un
## soffitto abbastanza alto da passarci sotto in piedi.
func _nessun_pavimento_sopra(arena: Node3D, pianta: Dictionary) -> void:
	var spazio := arena.get_world_3d().direct_space_state
	var sopra := Arena.SPESSORE_PIANO + Giocatore.ALTEZZA_CORPO + 0.05
	var coperti: Array[String] = []
	var punti := 0
	for r in pianta["rampe"]:
		var da := Vector2(float(r["da"][0]), float(r["da"][1]))
		var a := Vector2(float(r["a"][0]), float(r["a"][1]))
		var lato := (a - da).normalized().orthogonal()
		var mezza := float(r["larghezza"]) * 0.5 - 0.3
		var quanti := 0
		for k in 25:
			var t := 0.02 + 0.96 * float(k) / 24.0
			var h := lerpf(float(r["quota_da"]), float(r["quota_a"]), t)
			for s in [-mezza, 0.0, mezza]:
				var p: Vector2 = da.lerp(a, t) + lato * s
				var domanda := PhysicsRayQueryParameters3D.create(Vector3(p.x, h + sopra, p.y),
						Vector3(p.x, h - 0.05, p.y), Strati.SOLIDO)
				var esito := spazio.intersect_ray(domanda)
				punti += 1
				if esito.is_empty():
					continue
				var chi: Object = esito["collider"]
				if (esito["position"] as Vector3).y > h + 0.03 and chi is Node \
						and (chi as Node).is_in_group(Muratura.GRUPPO_PAVIMENTI):
					quanti += 1
		if quanti > 0:
			coperti.append("%s (%d punti)" % [r["nome"], quanti])
	_conta("nessun pavimento sopra una rampa, fra i piedi e la testa", coperti.is_empty(),
			"; ".join(coperti) + " su %d punti" % punti)


## **Ogni rampa si sale da cima a fondo**, dal giocatore vero coi comandi finti: in
## asse e a due metri dai lati, partendo un metro e mezzo prima del piede. Dove ci si
## ferma deve esserci un muro o un pilone — qualcosa più alto del gradino — mai un
## gradino che il corpo poteva salire. Le quattro rampe del catino hanno un pilone in
## asse a un metro e mezzo dal piede: è la pianta, e conta come muro.
func _le_rampe_si_salgono(arena: Node3D, pianta: Dictionary) -> void:
	var g: Giocatore = arena.call("giocatore")
	# Appena la rete di cammino c'è, l'arena gira chi gioca verso la strada: se succede durante la prima corsa si corre da un'altra parte.
	for i in 60:
		await physics_frame
	g.comandi = _avanti()
	var spazio := arena.get_world_3d().direct_space_state
	for r in pianta["rampe"]:
		# La falda di un tetto che finisce sul vuoto: dal suo piede non ci sale nessuno, ci si arriva dall'altra falda.
		if bool(r.get("gronda", false)):
			continue
		var sale_da: bool = float(r["quota_da"]) < float(r["quota_a"])
		var piede := _punto(r["da"] if sale_da else r["a"])
		var cima := _punto(r["a"] if sale_da else r["da"])
		var q_piede := minf(float(r["quota_da"]), float(r["quota_a"]))
		var q_cima := maxf(float(r["quota_da"]), float(r["quota_a"]))
		var d := (cima - piede).normalized()
		var lato := d.orthogonal()
		var lunga := piede.distance_to(cima)
		var in_cima := 0
		var su_un_gradino: Array[String] = []
		# Le due righe di lato a due metri dall'asse, o dentro la rampa se è più stretta.
		var fianco := minf(2.0, float(r["larghezza"]) * 0.5 - 0.6)
		for s in [0.0, -fianco, fianco]:
			var via: Vector2 = piede - d * 1.5 + lato * s
			# Una riga che parte dentro un muro, o dove non c'è pavimento, non dice niente.
			if _vuoto_sotto(spazio, Vector3(via.x, q_piede + 0.3, via.y)) \
					or not _aria(spazio, Vector3(via.x, q_piede + 0.9, via.y)):
				continue
			g.global_position = Vector3(via.x, q_piede + 0.1, via.y)
			g.velocity = Vector3.ZERO
			g.punta(rad_to_deg(atan2(-d.x, -d.y)), 0.0)
			await physics_frame
			var esito: Array = await _sali(g, via, d, lunga + 3.5, lunga + 1.5)
			var fatto: float = esito[0]
			var fermo: bool = esito[1]
			# In cima si è sul filo della rampa, non due metri oltre: dietro il filo di un tetto a due falde si
			# ridiscende, e su un pianerottolo corto c'è il muro.
			if absf(float(esito[2]) - q_cima) < 0.15:
				in_cima += 1
			if fermo and not _muro_davanti(spazio, g, d):
				su_un_gradino.append("a %+.0f m, %.1f m dentro, quota %.2f" % [s, fatto - 1.5,
						g.global_position.y])
		_conta("«%s» si sale da cima a fondo" % r["nome"], in_cima > 0,
				"nessuna delle tre righe arriva in cima")
		_conta("«%s»: dove ci si ferma c'è un muro, mai un gradino" % r["nome"],
				su_un_gradino.is_empty(), "; ".join(su_un_gradino))
	g.comandi = null


## **Uno scivolo si scende e non si risale.** Dalla cima, spingendo in avanti, si arriva in
## fondo; dal fondo, spingendo verso la cima, si resta giù.
func _gli_scivoli_si_scendono(arena: Node3D, pianta: Dictionary) -> void:
	var g: Giocatore = arena.call("giocatore")
	var comandi := _avanti()
	g.comandi = comandi
	for r in pianta.get("scivoli", []):
		var giu: bool = float(r["quota_da"]) > float(r["quota_a"])
		var cima := _punto(r["da"] if giu else r["a"])
		var piede := _punto(r["a"] if giu else r["da"])
		var q_cima := maxf(float(r["quota_da"]), float(r["quota_a"]))
		var q_piede := minf(float(r["quota_da"]), float(r["quota_a"]))
		var d := (piede - cima).normalized()
		var esiti := {}
		for verso in [1.0, -1.0]:
			var via: Vector2 = cima - d if verso > 0.0 else piede + d * 2.0
			g.global_position = Vector3(via.x, (q_cima if verso > 0.0 else q_piede) + 0.1, via.y)
			g.velocity = Vector3.ZERO
			g.punta(rad_to_deg(atan2(-d.x * verso, -d.y * verso)), 0.0)
			await physics_frame
			await _sali(g, via, d * verso, cima.distance_to(piede) + 2.0)
			# Di corsa giù da uno scivolo si vola: si guarda dove si atterra.
			g.comandi = null
			var partito := _ora()
			while not g.is_on_floor() and _ora() - partito < 2000:
				await physics_frame
			g.comandi = comandi
			esiti[verso] = g.global_position.y
		_conta("«%s» si scende" % r["nome"], absf(float(esiti[1.0]) - q_piede) < 0.6, "a quota %.1f" % esiti[1.0])
		_conta("«%s» non si risale" % r["nome"], float(esiti[-1.0]) < q_cima - 1.0, "a quota %.1f" % esiti[-1.0])
	g.comandi = null


## **Gli avversari usano scivoli e cadute**, coi loro piedi: messi in cima col traguardo in fondo
## (come nella GARA, dove si cammina e basta), ci arrivano. E spinti a forza in su per lo scivolo,
## come il pollice spinge te, non risalgono.
func _gli_avversari_si_buttano(arena: Node3D) -> void:
	var provate := {"scivolo": 0, "caduta": 0}
	for l: NavigationLink3D in arena.find_children("*", "NavigationLink3D", true, false):
		var cosa: String = l.get_meta(&"discesa")
		provate[cosa] += 1
		# Le cadute di una mappa grande sono una trentina: ne bastano sei.
		if cosa == "caduta" and int(provate[cosa]) > 6:
			continue
		var avanti := (l.end_position - l.start_position) * Vector3(1, 0, 1)
		var bot := Avversario.crea(arena, l.start_position - avanti.normalized() * 0.3 + Vector3(0, 0.1, 0), 1)
		bot.traguardo = l.end_position
		var partito := _ora()
		var arrivato := false
		while _ora() - partito < PAZIENZA_RAMPA * 1000.0 and not arrivato:
			await physics_frame
			arrivato = bot.global_position.distance_to(l.end_position) < 1.6 and bot.is_on_floor()
		_conta("un avversario scende da %s in (%.0f; %.0f), da %.1f a %.1f" % ["uno scivolo" if cosa == "scivolo" else "una caduta",
				l.start_position.x, l.start_position.z, l.start_position.y, l.end_position.y], arrivato,
				"è in %s" % bot.global_position)
		if cosa == "scivolo":
			bot.traguardo = Vector3.INF
			bot.global_position = l.end_position + avanti.normalized() * 1.0 + Vector3(0, 0.1, 0)
			bot.set_physics_process(false)
			var spinta := -avanti.normalized() * Giocatore.VELOCITA
			partito = _ora()
			while _ora() - partito < 2500:
				await physics_frame
				bot.velocity.x = spinta.x
				bot.velocity.z = spinta.z
				if not bot.is_on_floor():
					bot.velocity.y -= Giocatore.GRAVITA / float(Engine.physics_ticks_per_second)
				Gradino.sali(bot, 1.0 / float(Engine.physics_ticks_per_second))
				bot.move_and_slide()
			_conta("e non lo risale", bot.global_position.y < l.start_position.y - 1.0, "a quota %.1f" % bot.global_position.y)
		bot.queue_free()
		await physics_frame


## **Contro uno spigolo non ci si appende** (tappa 24, 29/12/2026): un corpo appoggiato alla faccia di un muro, col centro giusto sul suo
## spigolo, spinto di traverso a 27 gradi. Vale dove il rimedio è acceso (`spigoli` in `Mappe`). Prima di `Gradino.PELO` restava fermo un quarto delle volte nel castello e un terzo nel PAESE;
## quelli che restano hanno qualcos'altro davanti.
func _contro_gli_spigoli(arena: Node3D, pianta: Dictionary) -> void:
	var spazio := arena.get_world_3d().direct_space_state
	var bot := Avversario.crea(arena, Vector3(0, -60, 0), 1)
	bot.set_physics_process(false)
	var f := SphereShape3D.new()
	f.radius = Giocatore.RAGGIO_CORPO - 0.02
	var prove := 0
	var fermi: Array[String] = []
	await physics_frame
	for m: Dictionary in pianta["muri"]:
		if m["tipo"] == "aria" or m["tipo"] in Posti.TONDI or float(m.get("giro", 0.0)) != 0.0:
			continue
		var meta := Vector2(float(m["misura"][0]), float(m["misura"][1])) * 0.5
		var quota := float(m["quota"])
		for z: Dictionary in pianta["zone"]:
			if float(z["quota"]) >= quota - 0.3 and Geometry2D.is_point_in_polygon(Vector2(m["centro"][0], m["centro"][1]) + meta + Vector2(0.2, 0.2), Posti.contorno(z["poligono"])):
				quota = float(z["quota"])
				break
		if float(m["quota"]) > quota + 0.3 or float(m["quota"]) + float(m["alto"]) < quota + 1.0:
			continue
		for lato: Array in [[Vector3(meta.x, 0, meta.y + Giocatore.RAGGIO_CORPO + 0.0005), Vector3(3.4, 0, -6.8)], [Vector3(meta.x + Giocatore.RAGGIO_CORPO + 0.0005, 0, meta.y), Vector3(-6.8, 0, 3.4)]]:
			var da := Vector3(float(m["centro"][0]), quota + 0.02, float(m["centro"][1])) + (lato[0] as Vector3)
			var c := PhysicsShapeQueryParameters3D.new()
			c.shape = f
			c.collision_mask = Strati.SOLIDO
			c.transform.origin = da + Vector3(0, 0.6, 0)
			if not spazio.intersect_shape(c, 1).is_empty():
				continue
			bot.global_position = da
			for i in 4:
				bot.velocity = Vector3(0, -1, 0)
				bot.move_and_slide()
			if not bot.is_on_floor():
				continue
			bot.global_position = Vector3(da.x, bot.global_position.y, da.z)
			prove += 1
			for i in 20:
				bot.velocity = Vector3(0, -0.1, 0) + (lato[1] as Vector3)
				Gradino.sali(bot, 1.0 / float(Engine.physics_ticks_per_second))
				bot.move_and_slide()
			if Vector2(bot.global_position.x - da.x, bot.global_position.z - da.z).length() < 0.3:
				fermi.append(str(da.snappedf(0.1)))
	_conta("contro uno spigolo non ci si appende (%d spigoli)" % prove, prove == 0 or fermi.size() < prove * 0.1,
			"%d volte fermo, per esempio %s" % [fermi.size(), ", ".join(fermi.slice(0, 4))])
	bot.queue_free()


## **Il tuffo da dodici metri** (dalla piazzola della mappa alta alla vasca): si atterra sul
## pavimento, non sotto, e si riparte a camminare. Tu e un avversario.
func _il_tuffo(arena: Node3D) -> void:
	var spazio := arena.get_world_3d().direct_space_state
	var dove := Vector3.INF
	for r in arena.get("_rinascite"):
		var piede: Vector3 = r["dove"]
		if spazio.intersect_ray(PhysicsRayQueryParameters3D.create(piede, piede + Vector3.UP * 14.0, Strati.SOLIDO)).is_empty():
			dove = piede - Vector3(0, 0.4, 0)
			break
	if dove == Vector3.INF:
		_conta("c'è un posto a cielo aperto da cui provare il tuffo", false)
		return
	var g: Giocatore = arena.call("giocatore")
	var bot := Avversario.crea(arena, Vector3(0, -60, 0), 1)
	for corpo: CharacterBody3D in [g, bot]:
		corpo.velocity = Vector3.ZERO
		corpo.global_position = dove + Vector3(0, 12.0, 0)
		var piu_giu := INF
		var veloce := 0.0
		var partito := _ora()
		await physics_frame
		while _ora() - partito < 4000 and not corpo.is_on_floor():
			await physics_frame
			veloce = minf(veloce, corpo.velocity.y)
			piu_giu = minf(piu_giu, corpo.global_position.y)
		_conta("%s: il tuffo da dodici metri atterra sul pavimento" % ("tu" if corpo == g else "un avversario"),
				corpo.is_on_floor() and absf(corpo.global_position.y - dove.y) < 0.1 and piu_giu > dove.y - 0.1 and veloce < -15.0,
				"a quota %.2f su %.2f, %.1f m/s" % [corpo.global_position.y, dove.y, veloce])
	g.comandi = _avanti()
	var prima := g.global_position
	for i in 40:
		await physics_frame
	_conta("e dopo si cammina", g.global_position.distance_to(prima) > 1.0, "%.1f m" % g.global_position.distance_to(prima))
	g.comandi = null
	bot.queue_free()


## **Da dove si sta in piedi non si cade nel vuoto.** Sotto l'arena non c'è niente, e
## chi esce dal pavimento cade per sempre. Dal telefono, il 21/11/2026: *«l'ultima
## partita mi ha fatto cadere nel vuoto ancora una volta»*. Era la fascia di 80 cm fra i
## muri del catino e i pavimenti delle ali e del portico, nata il 06/10/2026 quando
## l'arena è passata da 66 a 80 metri (la fessura è cresciuta con lei, il corpo no): ai
## capi, dove comincia la rampa, si allargava in un triangolo in cui il corpo passava.
## Una griglia ogni 25 cm (la fessura più stretta che conta è larga quanto il corpo,
## 84): per ogni piano su cui si sta in piedi si guardano le quattro colonne accanto, e
## se alla stessa altezza c'è aria e sotto non c'è niente, quello è un bordo sul vuoto.
## La mappa fine, per sapere dove, la fa `tools/scansione_buchi.gd`.
func _nessun_bordo_sul_vuoto(arena: Node3D, pianta: Dictionary) -> void:
	var spazio := arena.get_world_3d().direct_space_state
	var passo := 0.25
	var mezza := Vector2(float(pianta["misura"]["larghezza"]), float(pianta["misura"]["profondita"])) * 0.5 \
			- Vector2(0.1, 0.1)
	var alto := float(pianta["misura"]["quote"][-1]) + 0.6
	var basso := float(pianta["misura"]["quote"][0]) - 0.6
	# Nelle mappe a posti il recinto ha gli angoli tagliati e cade dentro la griglia: si parte dai
	# pavimenti, non dalla cima dei suoi muri, dove nessuno arriva.
	var piani: Array[PackedVector2Array] = []
	if Posti.e_a_posti(pianta):
		for zona: Dictionary in pianta["zone"]:
			piani.append(Posti.contorno(zona["poligono"]))
	var bordi: Array[String] = []
	for i in int(mezza.x * 2.0 / passo) + 1:
		for j in int(mezza.y * 2.0 / passo) + 1:
			var x := -mezza.x + i * passo
			var z := -mezza.y + j * passo
			if not piani.is_empty() and not piani.any(func(p: PackedVector2Array) -> bool:
					return Geometry2D.is_point_in_polygon(Vector2(x, z), p)):
				continue
			for h in _piani_in_piedi(spazio, x, z, basso, alto):
				for v: Vector2 in [Vector2(passo, 0), Vector2(-passo, 0), Vector2(0, passo), Vector2(0, -passo)]:
					var accanto := Vector3(x + v.x, h + 0.3, z + v.y)
					if not _aria(spazio, accanto):
						continue
					if _vuoto_sotto(spazio, accanto) and bordi.size() < 400:
						bordi.append("(%.2f, %.2f) a quota %.1f" % [accanto.x, accanto.z, h])
	_conta("da dove si sta in piedi non si cade nel vuoto", bordi.is_empty(),
			"%d bordi sul vuoto, per esempio %s" % [bordi.size(), ", ".join(bordi.slice(0, 4))])


## Le quote su cui si sta in piedi in una colonna: pendenza sotto i 45°, un corpo di
## spazio sopra la testa, fra il pavimento più basso e quello più alto della pianta (nella
## palestra 7,6: sopra ci sono le fasce dei soffitti).
func _piani_in_piedi(spazio: PhysicsDirectSpaceState3D, x: float, z: float, basso: float,
		alto: float) -> Array[float]:
	var fuori: Array[float] = []
	var da := 30.0
	for k in 16:
		var giu := PhysicsRayQueryParameters3D.create(Vector3(x, da, z), Vector3(x, basso - 3.4, z),
				Strati.SOLIDO)
		var colpo := spazio.intersect_ray(giu)
		if colpo.is_empty():
			break
		var y: float = (colpo["position"] as Vector3).y
		if (colpo["normal"] as Vector3).y > 0.7 and y < alto and y > basso:
			var su := PhysicsRayQueryParameters3D.create(Vector3(x, y + 0.05, z),
					Vector3(x, y + Giocatore.ALTEZZA_CORPO, z), Strati.SOLIDO)
			if spazio.intersect_ray(su).is_empty() and _aria(spazio, Vector3(x, y + 0.05, z)):
				fuori.append(y)
		da = y - 0.02
	return fuori


## Sotto non c'è niente: cinque raggi, a due centimetri l'uno dall'altro. Uno solo passa anche nel
## filo fra due pavimenti che si toccano di sbieco, dove un corpo non passa.
func _vuoto_sotto(spazio: PhysicsDirectSpaceState3D, punto: Vector3) -> bool:
	for v in [Vector3.ZERO, Vector3(0.02, 0, 0), Vector3(-0.02, 0, 0), Vector3(0, 0, 0.02), Vector3(0, 0, -0.02)]:
		var da: Vector3 = punto + v
		if not spazio.intersect_ray(PhysicsRayQueryParameters3D.create(da, Vector3(da.x, -30.0, da.z),
				Strati.SOLIDO)).is_empty():
			return false
	return true


func _aria(spazio: PhysicsDirectSpaceState3D, punto: Vector3) -> bool:
	var q := PhysicsPointQueryParameters3D.new()
	q.position = punto
	q.collision_mask = Strati.SOLIDO
	return spazio.intersect_point(q, 1).is_empty()


## Corre lungo la rampa: torna quanto ha fatto e se si è fermato prima della fine.
func _sali(g: Giocatore, via: Vector2, d: Vector2, quanto: float, filo := INF) -> Array:
	var al_filo := -INF
	var partito := _ora()
	var ultimo := 0.0
	var fermo_da := _ora()
	while _ora() - partito < PAZIENZA_RAMPA * 1000.0:
		await physics_frame
		var fatto := Vector2(g.global_position.x - via.x, g.global_position.z - via.y).dot(d)
		if fatto >= filo and al_filo == -INF:
			al_filo = g.global_position.y
		if fatto >= quanto:
			return [fatto, false, al_filo]
		if fatto > ultimo + 0.02:
			ultimo = fatto
			fermo_da = _ora()
		elif _ora() - fermo_da > 400:
			return [fatto, true, al_filo]
	return [ultimo, true, al_filo]


## Davanti ai piedi c'è qualcosa più alto del gradino? Un raggio appena sopra i 48
## cm, nel verso della corsa: se tocca, chi ferma è un muro.
func _muro_davanti(spazio: PhysicsDirectSpaceState3D, g: Giocatore, d: Vector2) -> bool:
	var da := g.global_position + Vector3(0, Gradino.ALTEZZA + 0.1, 0)
	var domanda := PhysicsRayQueryParameters3D.create(da,
			da + Vector3(d.x, 0, d.y) * (Giocatore.RAGGIO_CORPO + 0.4), Strati.SOLIDO, [g.get_rid()])
	return not spazio.intersect_ray(domanda).is_empty()


# ------------------------------------------------------------------ la rete

## La rete di cammino non chiede mai un gradino che il corpo non sale: fino al
## 04/10/2026 era cotta con 40 cm mentre il corpo ne saliva 12, e la strada degli
## avversari passava dove i piedi si fermavano.
func _la_rete_non_chiede_troppo() -> void:
	var scheda: Variant = JSON.parse_string(FileAccess.get_file_as_string(Mappe.impronta(Arena.mappa)))
	var scalino := -1.0
	if scheda is Dictionary and (scheda as Dictionary).has("cotta_per"):
		scalino = float(scheda["cotta_per"].get("scalino", -1.0))
	_conta("la rete sale al massimo quanto il corpo", scalino > 0.0 and scalino <= Gradino.ALTEZZA,
			"rete %.2f m, corpo %.2f m" % [scalino, Gradino.ALTEZZA])


# ------------------------------------------------------------------ attrezzi

func _punto(p: Array) -> Vector2:
	return Vector2(float(p[0]), float(p[1]))


func _conta(cosa: String, esito: bool, dettaglio := "") -> void:
	_prove += 1
	if esito:
		print("  ok   ", cosa)
	else:
		_errori += 1
		print("  NO   ", cosa, ("   (%s)" % dettaglio) if dettaglio != "" else "")


func _chiudi() -> void:
	print("\n%d prove, %d errori" % [_prove, _errori])
	quit(1 if _errori > 0 else 0)
