extends SceneTree

## Collaudo della PALLA (tappa 11, blocco D2).
##
## Le regole vengono dal 1999 (`RICERCA-ORIGINALE.md` § 2): le palle si raccolgono passandoci
## sopra e se ne portano più d'una; in porta si lanciano, non si portano; lanciata addosso a
## un altro gliela consegni; chi è colpito le perde tutte; la dorata compare quando qualcuno
## ha segnato tutte e sei, e chi le ha segnate e segna la dorata chiude la partita. Ognuna con
## la sua controprova (`LEARNED.md` § 19). Poi il lancio: la strada disegnata è quella vera.
## E un avversario che porta una palla davanti alla porta la mette dentro.
##
## Uso:  godot --headless --path . -s tools/prova_palla.gd

const PARTITE := 3
const ACCELERA := 4.0
const TETTO := 240.0

var _errori := 0
var _prove := 0
var _arena: Arena


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	var di_prima := Modalita.scelta()
	_arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(_arena)
	await process_frame
	await process_frame
	await _la_rete_c_e()

	_porte_e_cannoni()
	await _i_palloni_ci_sono(true)
	await _la_partita_comincia()
	await _i_palloni_ci_sono(false)
	await _la_freccia_porta_alla_palla_e_poi_alla_porta()
	await _il_numero_tutto_o_niente()
	await _si_raccolgono()
	await _in_porta()
	await _colpito_le_perde()
	await _a_facile_solo_chi_porta()
	await _lanciata_addosso()
	await _il_lancio_e_la_sua_strada()
	await _contro_un_muro()
	await _la_dorata()
	await _le_palle_perse()
	await _l_avversario_segna()
	await _poi_lo_scontro_di_sempre()
	await _i_palloni_ci_sono(true)
	await _i_consigli()
	await _la_linea_si_accende()
	await _partite_accelerate()
	_arena.queue_free()
	await process_frame
	await _la_home()
	Modalita.scegli(di_prima)
	_chiudi()


func _la_rete_c_e() -> void:
	var mappa := _arena.get_world_3d().navigation_map
	var scadenza := Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < scadenza and NavigationServer3D.map_get_iteration_id(mappa) == 0:
		await physics_frame
	for i in 3:
		await process_frame
		await physics_frame
	NavigationServer3D.map_force_update(mappa)


# ------------------------------------------------------------------ il campo

func _porte_e_cannoni() -> void:
	var palle := _arena.palle()
	var mappa := _arena.get_world_3d().navigation_map
	_conta("due porte e otto cannoni", palle.porte().size() == 2 and palle.cannoni().size() == 8,
			"%d porte, %d cannoni" % [palle.porte().size(), palle.cannoni().size()])
	_conta("sette palle: sei colorate e la dorata, coi valori del 1999 divisi per dieci",
			palle.palle().size() == 7 and palle.palle()[0].valore == 75 and palle.palle()[5].valore == 200
			and palle.dorata().valore == 500)
	var fuori := ""
	for i in palle.porte().size():
		var davanti := palle.davanti_alla_porta(i, 6.0)
		if NavigationServer3D.map_get_closest_point(mappa, davanti).distance_to(davanti) > 1.5:
			fuori += " porta %d" % i
	for c in palle.cannoni():
		if NavigationServer3D.map_get_closest_point(mappa, c).distance_to(c) > 1.0:
			fuori += " cannone %s" % c
	_conta("davanti a ogni porta e a ogni cannone ci si arriva a piedi", fuori == "", fuori)
	# Nell'arena vestita: la corsia davanti alla bocca libera (otto metri,
	# larga quanto la porta) e intorno a ogni cannone un metro e mezzo di posto. Gli oggetti
	# delle varianti la misura delle porte non li conosceva.
	var spazio := _arena.get_world_3d().direct_space_state
	var ingombri := ""
	for i in palle.porte().size():
		var porta: Dictionary = palle.porte()[i]
		var verso: Vector3 = porta["verso"]
		var scatola := BoxShape3D.new()
		scatola.size = Vector3(Palle.LARGA - 0.4, Palle.ALTA - 0.6, 8.0)
		var domanda := PhysicsShapeQueryParameters3D.new()
		domanda.shape = scatola
		domanda.collision_mask = Strati.SOLIDO
		domanda.transform = Transform3D(Basis.looking_at(-verso, Vector3.UP),
				(porta["bocca"] as Vector3) + verso * 4.2 + Vector3(0, Palle.ALTA * 0.5, 0))
		var urti := spazio.intersect_shape(domanda, 4)
		if not urti.is_empty():
			ingombri += " porta %d (%s)" % [i, (urti[0]["collider"] as Node).name]
	for c in palle.cannoni():
		var cilindro := CylinderShape3D.new()
		cilindro.radius = 1.5
		cilindro.height = 2.2
		var domanda := PhysicsShapeQueryParameters3D.new()
		domanda.shape = cilindro
		domanda.collision_mask = Strati.SOLIDO
		domanda.transform = Transform3D(Basis.IDENTITY, c + Vector3(0, 1.4, 0))
		var urti := spazio.intersect_shape(domanda, 4)
		if not urti.is_empty():
			ingombri += " cannone %s (%s)" % [c, (urti[0]["collider"] as Node).name]
	_conta("nell'aspetto %s le corsie delle porte e i cannoni sono liberi" % Aspetto.NOME,
			ingombri == "", ingombri)
	_conta("fuori dalla PALLA porte e palle non si vedono", not palle.visible)


func _la_partita_comincia() -> void:
	var palle := _arena.palle()
	_arena.imposta_modalita(Modalita.PALLA)
	_arena.avvia_sfida()
	await _entrano_tutti(5)
	await _il_via()
	_conta("nella PALLA si vedono", palle.visible)
	var in_campo := 0
	for palla in palle.palle():
		if palla.in_campo():
			in_campo += 1
	_conta("le sei colorate sono in campo, la dorata no", in_campo == 6 and not palle.dorata().in_campo(),
			"%d in campo, dorata %s" % [in_campo, palle.dorata().in_campo()])
	_conta("le sfere sono tutte e sei, come nello scontro",
			(_arena.get_node("potenziamenti") as Potenziamenti).quante_disponibili() == 6)
	# Fermi tutti: da qui le palle le prende solo la prova.
	for bot in _arena.avversari():
		bot.process_mode = Node.PROCESS_MODE_DISABLED


## **I palloni d'arredo** (tappa 20, C1): sette, a spicchi come le palle che contano. Nella PALLA non ci sono: né il
## disegno, né il solido, né l'ombra a terra; nelle altre modalità sì.
func _i_palloni_ci_sono(attesi: bool) -> void:
	var palloni: Palloni = _arena.get("_palloni")
	# Le toppe si preparano una per fotogramma.
	for i in 12:
		await process_frame
	var spazio := _arena.get_world_3d().direct_space_state
	await physics_frame
	var solidi := 0
	var disegnati := 0
	for o in Gonfiabile.in_campo:
		if o["tipo"] != "palla":
			continue
		var domanda := PhysicsPointQueryParameters3D.new()
		domanda.position = (o["posto"] as Transform3D).origin + Vector3(0, 0.85, 0)
		domanda.collision_mask = Strati.SOLIDO
		solidi += 1 if not spazio.intersect_point(domanda, 1).is_empty() else 0
	for t: Dictionary in palloni.get("_tratti"):
		for tratti in Arena.i_tratti():
			if tratti.di(t["mesh"]):
				var punti: PackedByteArray = tratti.get("_punti")
				var suoi := punti.slice(int(t["da"]) * 12, int(t["da"]) * 12 + (t["vertici"] as PackedByteArray).size())
				disegnati += 1 if suoi == t["vertici"] else 0
	var scure := 0
	var viste := 0
	for ombra: Array in Palloni.OMBRE:
		var pelle: ShaderMaterial = (palloni.get("_pavimenti") as Dictionary)[ombra[0]]["pelle"]
		var foto := (pelle.get_shader_parameter("luce") as Texture2D).get_image()
		if foto == null:
			continue
		viste += 1
		scure += 1 if foto.get_pixelv(ombra[1]).get_luminance() < 0.2 else 0
	var quanti := 7 if attesi else 0
	_conta("%s i palloni d'arredo %s: disegno, solido e ombra" % ["fuori dalla PALLA" if attesi else "nella PALLA",
			"ci sono tutti e sette" if attesi else "non ci sono"], palloni.quanti() == 7 and solidi == quanti
			and disegnati == quanti and viste == 7 and scure == quanti,
			"%d solidi, %d disegnati, %d ombre su %d guardate" % [solidi, disegnati, scure, viste])


## **La freccia** (tappa 20, C1): verso la palla da prendere, seguendo la strada; con la palla in mano, verso la porta.
## Chi fa quello che dice, passo dopo passo, ci arriva: si prova da otto posti sparsi, senza guardare dove sono le palle.
func _la_freccia_porta_alla_palla_e_poi_alla_porta() -> void:
	var palle := _arena.palle()
	var tu := _arena.giocatore()
	await process_frame
	_conta("senza palle in mano la freccia porta a una palla, con la colonna di luce sopra",
			_arena.guida().cosa == "palla" and _arena.guida().palla != null and palle.colonna_accesa())
	var spazio := _arena.get_world_3d().direct_space_state
	var arrivati := 0
	var nel_muro := 0
	var dove_no := ""
	var partenze: Array = _arena.pianta()["partenze"]
	for i in partenze.size():
		var p: Dictionary = partenze[i]
		await _porta(tu, Vector3(float(p["dove"][0]), float(p["quota"]), float(p["dove"][1])))
		_arena.guida().spegni()
		var preso := false
		# Un passo alla volta verso il punto indicato, come chi corre dove dice il segnalino.
		for k in 90:
			_arena.guida().aggiorna(_arena, 1.0)
			var guida := _arena.guida()
			var dritto := guida.strada.dritto
			var passo := guida.meta if dritto else guida.strada.svolta
			if not dritto and not spazio.intersect_ray(PhysicsRayQueryParameters3D.create(
					tu.global_position + Vector3(0, 1.3, 0), passo + Vector3(0, 0.9, 0), Strati.SOLIDO)).is_empty() \
					and tu.global_position.distance_to(passo) > 3.5:
				nel_muro += 1
			var verso := passo - tu.global_position
			if verso.length() < 1.2 and dritto:
				preso = true
				break
			var li := tu.global_position + verso.limit_length(1.5)
			tu.global_position = NavigationServer3D.map_get_closest_point(tu.get_world_3d().navigation_map, li)
			await physics_frame
			if not palle.portate_da(tu).is_empty():
				preso = true
				break
		arrivati += 1 if preso else 0
		dove_no += "" if preso else " %s" % p["nome"]
		palle.lascia_tutte(tu)
	_conta("da ogni partenza, facendo solo quello che dice, si arriva a una palla", arrivati == partenze.size(),
			"%d su %d:%s" % [arrivati, partenze.size(), dove_no])
	_conta("e non manda mai dentro a un muro", nel_muro == 0, "%d volte" % nel_muro)
	# La palla indicata la prende un altro: la freccia passa subito a una libera, non gli corre dietro.
	await _porta(tu, Vector3(0, 0, -24))
	await _a_mani_vuote(tu)
	_arena.guida().spegni()
	_arena.guida().aggiorna(_arena, 1.0)
	var indicata := _arena.guida().palla
	indicata.prendi(_arena.avversari()[0])
	_arena.guida().aggiorna(_arena, 0.02)
	var subito := _arena.guida().palla
	_arena.guida().aggiorna(_arena, 1.3)
	var dopo := _arena.guida().palla
	_conta("se la prende un altro, la freccia la lascia subito, e al massimo dopo un attimo passa a una palla libera",
			subito != indicata and dopo != null and dopo != indicata and dopo.libera())
	# Mentre la palla indicata è lì, una poco più comoda non gliela fa cambiare; una molto più comoda sì.
	await _la_freccia_tiene_la_sua()
	palle.lascia_tutte(_arena.avversari()[0])
	# In mano una palla: la freccia passa alla porta più vicina, e il disco lo dice.
	var blu := palle.palle()[0]
	await _porta(tu, Vector3(-27.0, 0.0, 14.0))
	await _ferma(blu, tu.global_position + Vector3(0, 0.4, 0))
	await _attendi(func() -> bool: return palle.portate_da(tu).has(blu), 2000)
	await process_frame
	await process_frame
	_conta("con la palla in mano la freccia passa alla porta più vicina", _arena.guida().cosa == "porta"
			and _arena.guida().porta == _arena._porta_vicina(tu.global_position)
			and _arena.guida().colore == blu.colore, _arena.guida().cosa)
	palle.lascia_tutte(tu)


## **Il valore di una palla si legge intero o non si legge** (critico, 27/12/2026): dietro a un cannone restava «1/5».
func _il_numero_tutto_o_niente() -> void:
	var tu := _arena.giocatore()
	var palla := _arena.palle().palle()[3]
	var numero: Label3D = palla.get("_numero")
	var camera := tu.camera()
	await _porta(tu, Vector3(0, 0, -24))
	# Si gira finché davanti non c'è niente: il numero di una palla a sette metri si legge, e resta.
	for k in 12:
		tu.punta(30.0 * k, 0.0)
		await _attendi(func() -> bool: return false, 250)
		var avanti := -camera.global_basis.z
		avanti.y = 0.0
		palla.in_campo_da(tu.global_position + avanti.normalized() * 7.0 + Vector3(0, 0.6, 0), Vector3.ZERO)
		palla.freeze = true
		await _attendi(func() -> bool: return false, 250)
		if Strada.si_vede(tu.get_world_3d().direct_space_state, camera.global_position, numero.global_position) and numero.visible:
			break
	_conta("(la premessa: niente davanti, il numero si legge)", numero.visible and camera.is_current())
	# Un palo largo mezzo metro davanti alla metà di destra.
	var palo := StaticBody3D.new()
	palo.collision_layer = Strati.OSTACOLO
	var forma := CollisionShape3D.new()
	var cubo := BoxShape3D.new()
	cubo.size = Vector3(0.7, 5, 0.1)
	forma.shape = cubo
	palo.add_child(forma)
	_arena.add_child(palo)
	var dove := numero.global_position
	palo.global_transform = Transform3D(camera.global_basis, camera.global_position.lerp(dove, 0.9)
			+ camera.global_basis.x * (0.35 + camera.global_position.distance_to(dove) * 0.03))
	await _attendi(func() -> bool: return not numero.visible, 2000)
	_conta("coperto a metà, il numero non si vede affatto", not numero.visible)
	palo.queue_free()
	await _attendi(func() -> bool: return numero.visible, 2000)
	_conta("e tolto il palo torna", numero.visible, "libera: %s, in %s" % [palla.libera(), palla.global_position.snappedf(0.1)])
	palla.global_rotation = Vector3(PI * 0.9, 0.0, 0.0)
	await _attendi(func() -> bool: return false, 200)
	_conta("rotolata sottosopra, il numero le sta sempre sopra", numero.global_position.y > palla.global_position.y + Palla.RAGGIO,
			"%.2f" % (numero.global_position.y - palla.global_position.y))
	palla.freeze = false


## **La freccia non cambia idea per poco** (27/12/2026): restano due palle sole, una lontana e una che le si avvicina.
func _la_freccia_tiene_la_sua() -> void:
	var palle := _arena.palle()
	var tu := _arena.giocatore()
	var guida := _arena.guida()
	for p in palle.palle():
		p.fuori_campo()
	# Gli altri lontani: una palla a cui un altro arriva prima non vale il cambio.
	var dov_erano := {}
	for bot in _arena.avversari():
		dov_erano[bot] = [bot.global_position, bot.process_mode]
		bot.process_mode = Node.PROCESS_MODE_DISABLED
		bot.global_position = Vector3(0, -300, 0)
	var una := palle.palle()[1]
	var altra := palle.palle()[2]
	var rete := tu.get_world_3d().navigation_map
	var metri := func(a: Vector3) -> float:
		var punti := Strada.da_a(_arena, tu.global_position, a)
		var somma := 0.0
		for i in range(1, punti.size()):
			somma += punti[i - 1].distance_to(punti[i])
		return somma
	# Lontano: la ricomparsa più lunga da raggiungere. Le altre due stanno su quella strada, più vicine di 22 e di 40 metri.
	var lontano := Vector3.INF
	var quanto := 0.0
	for r: Dictionary in _arena.get("_rinascite"):
		var li := NavigationServer3D.map_get_closest_point(rete, r["dove"])
		if float(metri.call(li)) > quanto:
			quanto = metri.call(li)
			lontano = li
	var strada := Strada.da_a(_arena, tu.global_position, lontano)
	var poco := Strada.a_metri(strada, quanto - 22.0)
	var molto := Strada.a_metri(strada, quanto - 40.0)
	_conta("(la premessa: c'è posto per tutte e tre)", quanto > 50.0, "%.0f m" % quanto)
	await _ferma(una, lontano + Vector3(0, 0.45, 0))
	guida.spegni()
	for i in 12:
		guida.aggiorna(_arena, 0.3)
	_conta("(la premessa: indica quella che c'è)", guida.palla == una)
	await _ferma(altra, poco + Vector3(0, 0.45, 0))
	for i in 12:
		guida.aggiorna(_arena, 0.3)
	_conta("una palla più vicina di una ventina di metri non fa girare la freccia", guida.palla == una,
			"%.0f metri contro %.0f" % [metri.call(poco), quanto])
	await _ferma(altra, molto + Vector3(0, 0.45, 0))
	for i in 12:
		guida.aggiorna(_arena, 0.3)
	_conta("una molto più comoda sì", guida.palla == altra, "%.0f metri contro %.0f" % [metri.call(molto), quanto])
	# Lanciata verso una porta non si indica: fra un secondo non c'è più.
	altra.lanciata_da = _arena.avversari()[0]
	altra.freeze = false
	altra.linear_velocity = Vector3(12, 2, 0)
	guida.aggiorna(_arena, 0.02)
	_conta("una palla lanciata, finché corre, non si indica", guida.palla != altra)
	altra.fuori_campo()
	for bot: Avversario in dov_erano:
		bot.global_position = dov_erano[bot][0]
		bot.process_mode = dov_erano[bot][1]
	for i in Palla.DORATA:
		if palle.palle()[i] != una:
			palle.fai_uscire(palle.palle()[i])


## **I consigli della prima volta** (tappa 20, C1): uno alla volta, spariscono quando la cosa è fatta, e fatti una volta
## non tornano. In un file di preferenze suo.
func _i_consigli() -> void:
	var di_prima := Preferenze.file
	Preferenze.usa("user://prova_consigli.cfg")
	Preferenze.ricomincia()
	_arena.set("_modo_partita", true)
	var tu := _arena.giocatore()
	var comandi: Comandi = tu.comandi
	_arena.imposta_modalita(Modalita.PALLA)
	_arena.avvia_sfida()
	await _entrano_tutti(5)
	_conta("durante il conto alla rovescia niente consigli", comandi.testo_del_consiglio() == "")
	await _il_via()
	for b in _arena.avversari():
		b.process_mode = Node.PROCESS_MODE_DISABLED
	await process_frame
	await process_frame
	_conta("al VIA il primo consiglio della PALLA", comandi.testo_del_consiglio() == Consigli.testo(Modalita.PALLA, "prendi")[0],
			comandi.testo_del_consiglio())
	var palle := _arena.palle()
	await _porta(tu, Vector3(0, 0, -24))
	await _ferma(palle.palle()[0], tu.global_position + Vector3(0, 0.4, 0))
	await _attendi(func() -> bool: return Preferenze.visto(Consigli.chiave(Modalita.PALLA, "prendi")), 2000)
	_conta("presa la palla è fatto, e resta segnato", Preferenze.visto(Consigli.chiave(Modalita.PALLA, "prendi"))
			and comandi.testo_del_consiglio() == "")
	await _attendi(func() -> bool: return comandi.testo_del_consiglio() != "", 2000)
	_conta("poi il secondo, uno alla volta", comandi.testo_del_consiglio() == Consigli.testo(Modalita.PALLA, "porta")[0],
			comandi.testo_del_consiglio())
	Preferenze.segna_visto(Consigli.chiave(Modalita.PALLA, "porta"))
	await process_frame
	await process_frame
	_conta("lontano dalla porta non si dice di toccare LANCIA", comandi.testo_del_consiglio() == "",
			comandi.testo_del_consiglio())
	await _porta(tu, palle.davanti_alla_porta(0, 7.0))
	await _attendi(func() -> bool: return comandi.testo_del_consiglio() != "", 2000)
	_conta("davanti alla porta sì", comandi.testo_del_consiglio() == Consigli.testo(Modalita.PALLA, "lancia")[0],
			comandi.testo_del_consiglio())
	palle.lascia_tutte(tu)
	await process_frame
	await process_frame
	_conta("persa la palla si spegne: la freccia torna alle palle, e «portala alla porta» confonderebbe",
			comandi.testo_del_consiglio() == "" and _arena.guida().cosa == "palla", comandi.testo_del_consiglio())
	_arena.chiudi_sfida()
	_arena.avvia_sfida()
	await _entrano_tutti(5)
	await _il_via()
	for b in _arena.avversari():
		b.process_mode = Node.PROCESS_MODE_DISABLED
	await _porta(tu, Vector3(0, 0, -24))
	await _ferma(palle.palle()[1], tu.global_position + Vector3(0, 0.4, 0))
	await _attendi(func() -> bool: return not palle.portate_da(tu).is_empty(), 2000)
	await _porta(tu, palle.davanti_alla_porta(0, 7.0))
	await _attendi(func() -> bool: return comandi.testo_del_consiglio() != "", 2000)
	_conta("la partita dopo si riprende da lì: i primi due non tornano", comandi.testo_del_consiglio()
			== Consigli.testo(Modalita.PALLA, "lancia")[0], comandi.testo_del_consiglio())
	for modo in Modalita.NOMI.size():
		for quale in Consigli.di(modo):
			Preferenze.segna_visto(Consigli.chiave(modo, quale))
	_arena.chiudi_sfida()
	_arena.imposta_modalita(Modalita.SCONTRO)
	_arena.avvia_sfida()
	await _entrano_tutti(5)
	await _il_via()
	for i in 20:
		await process_frame
	_conta("controprova: fatti tutti, non se ne vede più nessuno", comandi.testo_del_consiglio() == "")
	_arena.chiudi_sfida()
	_arena.set("_modo_partita", false)
	Preferenze.ricomincia()
	Preferenze.usa(di_prima)
	Preferenze.applica()


## **La linea di mira si accende** mentre si tiene premuto il fuoco (tappa 20, C1), e si spegne lasciandolo.
func _la_linea_si_accende() -> void:
	var tu := _arena.giocatore()
	var comandi: Comandi = tu.comandi
	var linea: LineaMira = tu.get("_linea")
	# Con «Un colpo alla volta»: a raffica la linea c'è solo in mira (`prova_sparo`).
	Preferenze.prova("sparo", "uno")
	_arena.avvia_sfida()
	await _entrano_tutti(5)
	await _il_via()
	comandi.modalita_partita("2:59", 1, 0)
	var fuoco: Button = comandi.get("_tasto_fuoco")
	var spenta := linea.accesa()
	var tocco := InputEventScreenTouch.new()
	tocco.index = 6
	tocco.position = fuoco.get_global_rect().get_center() * Vector2(root.size) / root.get_visible_rect().size
	tocco.pressed = true
	Input.parse_input_event(tocco)
	await _attendi(func() -> bool: return linea.accesa() >= 1.0, 2000)
	var accesa := linea.accesa()
	var via := tocco.duplicate() as InputEventScreenTouch
	via.pressed = false
	Input.parse_input_event(via)
	await _attendi(func() -> bool: return linea.accesa() <= 0.0, 2000)
	_conta("la linea di mira si accende col fuoco premuto, e si spegne lasciandolo", spenta == 0.0 and accesa == 1.0
			and linea.accesa() == 0.0, "%.1f, %.1f, %.1f" % [spenta, accesa, linea.accesa()])
	Preferenze.prova("sparo", "raffica")
	_arena.chiudi_sfida()
	await process_frame


func _si_raccolgono() -> void:
	var palle := _arena.palle()
	var tu := _arena.giocatore()
	var blu := palle.palle()[0]
	var verde := palle.palle()[1]
	# Nell'ala tribuna, lontano dai cannoni: una palla che ne esce non deve cadere qui.
	await _porta(tu, Vector3(-34.0, 0.0, -9.0))
	await _ferma(blu, Vector3(-31.0, 0.4, -9.0))
	await _ferma(verde, Vector3(-27.0, 0.4, -9.0))
	_conta("controprova: da lontano non si prende", blu.portata_da == null)
	await _porta(tu, Vector3(-31.0, 0.0, -9.0))
	await _porta(tu, Vector3(-27.0, 0.0, -9.0))
	var mie := palle.portate_da(tu)
	_conta("passandoci sopra si raccolgono, e se ne portano due", mie.size() >= 2
			and mie.has(blu) and mie.has(verde), "%d portate" % mie.size())
	await process_frame
	_conta("e girano intorno a chi le porta", blu.global_position.distance_to(tu.global_position) < 2.5)
	_conta("compare il pulsante LANCIA, nel colore della prima", tu.comandi.lancia_visibile()
			and tu.comandi.colore_del_lancio().is_equal_approx(blu.colore))


func _in_porta() -> void:
	var palle := _arena.palle()
	var tu := _arena.giocatore()
	var blu := palle.palle()[0]
	# Portata dentro la porta non vale: in porta si lancia.
	var prima := int(_arena.punteggi()[0])
	await _porta(tu, palle.porte()[0]["bocca"] - (palle.porte()[0]["verso"] as Vector3) * 0.8)
	_conta("portata in porta non vale", int(_arena.punteggi()[0]) == prima and blu.portata_da == tu)
	# Lanciata dentro sì: la si mette in volo sopra la bocca, autore il giocatore.
	await _porta(tu, palle.davanti_alla_porta(0, 6.0))
	palle.lancia(tu, blu, Vector3.ZERO)
	blu.global_position = palle.centro_della_porta(0)
	blu.linear_velocity = Vector3.ZERO
	await _attendi(func() -> bool: return not blu.in_campo(), 2000)
	await process_frame
	_conta("lanciata in porta dà il suo valore (75)", int(_arena.punteggi()[0]) - prima == 75,
			"%d punti" % (int(_arena.punteggi()[0]) - prima))
	_conta("e conta fra le segnate", _arena.segnate_da(tu).has(0))
	await _attendi(func() -> bool: return blu.in_campo(), 4000)
	_conta("e torna in campo da un cannone", blu.in_campo() and _vicino_a_un_cannone(blu.global_position),
			str(blu.global_position))
	# Coi PUNTI DOPPI il doppio.
	var verde := palle.palle()[1]
	(_arena.get_node("potenziamenti") as Potenziamenti)._effetti[tu.get_instance_id()] = {"doppio": 10.0}
	prima = int(_arena.punteggi()[0])
	palle.lancia(tu, verde, Vector3.ZERO)
	verde.global_position = palle.centro_della_porta(1)
	verde.linear_velocity = Vector3.ZERO
	await _attendi(func() -> bool: return not verde.in_campo(), 2000)
	await process_frame
	_conta("coi PUNTI DOPPI vale il doppio (200)", int(_arena.punteggi()[0]) - prima == 200,
			"%d punti" % (int(_arena.punteggi()[0]) - prima))
	(_arena.get_node("potenziamenti") as Potenziamenti)._effetti.erase(tu.get_instance_id())
	# Una palla che entra senza che nessuno l'abbia lanciata non vale niente.
	var gialla := palle.palle()[2]
	prima = int(_arena.punteggi()[0])
	await _ferma(gialla, palle.centro_della_porta(0))
	await _attendi(func() -> bool: return not gialla.in_campo(), 2000)
	await process_frame
	_conta("controprova: entrata da sola non vale niente", int(_arena.punteggi()[0]) == prima
			and _punti_di_tutti() == prima)


func _colpito_le_perde() -> void:
	var palle := _arena.palle()
	var tu := _arena.giocatore()
	var bot := _arena.avversari()[0]
	var rossa := palle.palle()[4]
	var viola := palle.palle()[5]
	await _attendi(func() -> bool: return rossa.libera(), 3000)
	await _porta(tu, Vector3(0, 0, -24))
	await _a_mani_vuote(tu)
	await _ferma(rossa, tu.global_position + Vector3(0, 0.4, 0))
	await _ferma(viola, tu.global_position + Vector3(0, 0.4, 0))
	await _attendi(func() -> bool: return palle.portate_da(tu).size() >= 2, 2000)
	var dove := tu.global_position
	await _non_immune(tu)
	tu.incassa(0, bot)
	await process_frame
	await process_frame
	await _attendi(func() -> bool: return not _arena.fuori(), 4000)
	# Tappa 12, C3: un colpo fa cadere solo la palla in mano (la prima non segnata, la rossa).
	_conta("colpito, perde solo la palla che ha in mano",
			palle.portate_da(tu).size() == 1 and palle.portate_da(tu)[0] == viola,
			"porta %d palle" % palle.portate_da(tu).size())
	_conta("che cade dove stava", rossa.libera() and rossa.global_position.distance_to(dove) < 4.0,
			"a %.1f m" % rossa.global_position.distance_to(dove))
	palle.lascia_tutte(tu)
	_conta("e il colpo vale i suoi punti, come nello scontro", _punti_di(bot) == 25, "%d" % _punti_di(bot))


func _lanciata_addosso() -> void:
	var palle := _arena.palle()
	var tu := _arena.giocatore()
	var bot := _arena.avversari()[1]
	bot.disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
	var arancio := palle.palle()[3]
	await _attendi(func() -> bool: return arancio.libera(), 3000)
	await _porta(tu, Vector3(-6, 0, -24))
	await _ferma(arancio, tu.global_position + Vector3(0, 0.4, 0))
	await _attendi(func() -> bool: return arancio.portata_da == tu, 2000)
	bot.global_position = Vector3(2, 0.4, -24)
	await physics_frame
	var verso := (bot.global_position + Vector3(0, 1.0, 0)) - palle.da_dove_si_lancia(tu, Vector3(1, 0, 0))
	palle.lancia(tu, arancio, verso.normalized() * 12.0)
	await _attendi(func() -> bool: return arancio.portata_da != null, 2000)
	_conta("lanciata addosso a un altro, gliela consegni", arancio.portata_da == bot,
			"la porta %s" % (arancio.portata_da.name if arancio.portata_da != null else "nessuno"))
	_conta("controprova: appena lanciata non torna a chi l'ha lanciata",
			not arancio.si_prende(tu, palle._orologio) or arancio.portata_da == bot)
	palle.lascia_tutte(bot)
	# Via dal campo: fermo lì, prenderebbe al volo le palle delle prove dopo.
	bot.global_position = Vector3(0, -60, 0)


func _il_lancio_e_la_sua_strada() -> void:
	var palle := _arena.palle()
	var tu := _arena.giocatore()
	var blu := palle.palle()[0]
	await _attendi(func() -> bool: return blu.libera(), 4000)
	# Nell'ala ocra, girati verso est lungo l'ala, la mira un poco in su: davanti ci sono
	# venti metri di campo libero (verso il catino c'è la sua faccia nord, alta 14 m).
	await _porta(tu, Vector3(-12.0, 0, -24))
	tu.punta(-90.0, 10.0)
	await _ferma(blu, tu.global_position + Vector3(0, 0.4, 0))
	await _attendi(func() -> bool: return blu.portata_da == tu, 2000)
	var velocita := Palle.velocita_del_lancio(-tu.camera().global_transform.basis.z)
	var strada := palle.traiettoria(palle.da_dove_si_lancia(tu, velocita), velocita)
	var previsto := strada[strada.size() - 1]
	_arena.call("_lancia_la_tua")
	var primo_urto := Vector3.INF
	var scadenza := Time.get_ticks_msec() + 4000
	var prima := blu.global_position
	var velocita_prima := blu.linear_velocity
	while Time.get_ticks_msec() < scadenza:
		await physics_frame
		# Il primo urto: la velocità cambia verso di colpo (la caduta la piega piano).
		var adesso := blu.linear_velocity
		if blu.portata_da != null:
			break
		if adesso.length() > 0.5 and velocita_prima.length() > 0.5 				and adesso.normalized().dot(velocita_prima.normalized()) < 0.9:
			primo_urto = prima
			break
		velocita_prima = adesso
		prima = blu.global_position
	var scarto := primo_urto.distance_to(previsto) if primo_urto != Vector3.INF else INF
	_conta("la palla batte dove l'arco disegnato dice (entro un metro)", scarto < 1.0,
			"previsto %s, vero %s" % [previsto, primo_urto])
	# Quanto lontano arriva in piano, senza niente in mezzo: la stessa caduta e lo stesso
	# freno, fino a tornare all'altezza dei piedi. Non dipende dagli oggetti in campo.
	var p := palle.da_dove_si_lancia(tu, velocita)
	var v := velocita
	var piedi := tu.global_position.y
	var via := p
	while p.y > piedi or v.y > 0.0:
		v.y -= Palla.GRAVITA * Palle.PASSO_TRAIETTORIA
		v *= 1.0 - Palla.FRENO_IN_VOLO * Palle.PASSO_TRAIETTORIA
		p += v * Palle.PASSO_TRAIETTORIA
	var lontano := Vector2(p.x - via.x, p.z - via.z).length()
	_conta("il lancio arriva lontano almeno dieci metri in piano", lontano > 10.0, "%.1f m" % lontano)


## **Contro un muro la palla torna indietro come sempre** (tappa 28): di un terzo se è tirata a tutta forza, della metà se arriva piano. È la
## misura presa col motore di fisica di prima, dove il tiro forte perdeva da solo; con Jolt lo fa `Palla._integrate_forces`. In una stanza
## a parte, duecento metri sotto l'arena.
func _contro_un_muro() -> void:
	var muro := StaticBody3D.new()
	muro.collision_layer = Strati.OSTACOLO
	var forma := CollisionShape3D.new()
	var scatola := BoxShape3D.new()
	scatola.size = Vector3(20, 40, 1)
	forma.shape = scatola
	muro.add_child(forma)
	_arena.add_child(muro)
	muro.global_position = Vector3(0, -200, -10.5)
	for caso: Array in [[16.5, 0.25, 0.4, "a tutta forza torna un terzo"], [10.0, 0.5, 0.6, "piano torna la metà"]]:
		var p := Palla.crea(_arena, 0)
		await physics_frame
		p.in_campo_da(Vector3(0, -190, -6), Vector3(0, 0, -float(caso[0])))
		var torna := 0.0
		for i in 60:
			await physics_frame
			if p.linear_velocity.z > 0.05:
				torna = p.linear_velocity.z
				break
		_conta("contro un muro, %s" % caso[3], torna > caso[0] * caso[1] and torna < caso[0] * caso[2], "%.1f m/s su %.1f" % [torna, caso[0]])
		p.queue_free()
	muro.queue_free()
	await physics_frame


func _la_dorata() -> void:
	var palle := _arena.palle()
	var tu := _arena.giocatore()
	var bot := _arena.avversari()[2]
	# Controprova: tre colori a testa, nessuno le ha tutte e sei.
	_arena._righe_di(tu)["segnate"] = [0, 1, 2]
	_arena._righe_di(bot)["segnate"] = [3, 4, 5]
	await _gol(bot, palle.palle()[3])
	_conta("con tre e tre la dorata non c'è", not palle.dorata().in_campo())
	# Il giocatore ne ha cinque e segna la sesta: arriva la dorata.
	_arena._righe_di(tu)["segnate"] = [0, 1, 2, 3, 4]
	await _gol(tu, palle.palle()[5])
	await process_frame
	_conta("chi segna la sesta fa entrare la dorata", palle.dorata().in_campo())
	await _attendi(func() -> bool: return tu.comandi.testo_annunciato() == "HAI TUTTI I COLORI", 4000)
	_conta("e si dice che cosa vuol dire", tu.comandi.testo_annunciato() == "HAI TUTTI I COLORI"
			and tu.comandi.dettaglio_annunciato() == "Se segni la dorata, è finita.", tu.comandi.testo_annunciato())
	# Il secondo a cui riesce vale come il primo: lo sanno tutti, e in classifica ha il segno anche da ultimo.
	var altro := _arena.avversari()[3]
	_arena._righe_di(altro)["segnate"] = [0, 1, 2, 3, 4]
	_arena._righe_di(altro)["punti"] = 0
	for uno in _arena.avversari():
		if uno != altro:
			_arena._righe_di(uno)["punti"] = 900
	_arena._righe_di(tu)["segnate"] = []
	await _gol(altro, palle.palle()[5])
	var nome := String(_arena._righe_di(altro)["nome"])
	await _attendi(func() -> bool: return tu.comandi.testo_annunciato() == nome + " HA TUTTI I COLORI", 6000)
	_conta("un avversario con tutti i colori si annuncia a tutti", tu.comandi.testo_annunciato() == nome + " HA TUTTI I COLORI"
			and tu.comandi.dettaglio_annunciato() == "Se segna la dorata, è finita.", tu.comandi.testo_annunciato())
	var segnati := _arena.classifica_da_mostrare().filter(func(r: Dictionary) -> bool: return bool(r["cerca_la_dorata"]))
	_conta("e in classifica si vede col suo segno, anche se è in fondo", segnati.size() == 1 and segnati[0]["nome"] == nome
			and _arena.classifica_da_mostrare().any(func(r: Dictionary) -> bool: return bool(r["tu"])), str(segnati))
	_arena._righe_di(tu)["punti"] = 5000
	var posti := _arena.classifica_da_mostrare().map(func(r: Dictionary) -> int: return int(r["posizione"]))
	_conta("in ordine, e anche quando sei fra i primi due", posti == [1, 2, 6] and _arena.classifica_da_mostrare().any(
			func(r: Dictionary) -> bool: return bool(r["tu"])), str(posti))
	_arena._righe_di(tu)["punti"] = 0
	_arena._righe_di(altro)["segnate"] = []
	_arena._righe_di(tu)["segnate"] = [0, 1, 2, 3, 4, 5]
	# Segnata da chi non ha le sei: punti sì, fine no. Senza i PUNTI DOPPI addosso: prima che la
	# prova lo fermasse poteva averli presi, e allora la dorata ne vale mille (una volta su
	# ventiquattro, 25/12/2026).
	(_arena.get_node("potenziamenti") as Potenziamenti)._effetti.erase(bot.get_instance_id())
	var prima := _punti_di(bot)
	await _gol(bot, palle.dorata())
	_conta("la dorata segnata da chi non ha le sei vale 500 ma non chiude", _punti_di(bot) - prima == 500
			and not bool(_arena.get("_finita")), "%d punti" % (_punti_di(bot) - prima))
	var suo := String(_arena._righe_di(bot)["nome"])
	await _attendi(func() -> bool: return tu.comandi.testo_annunciato() == suo + " SEGNA LA DORATA", 6000)
	_conta("e si dice perché: gli mancano dei colori", tu.comandi.testo_annunciato() == suo + " SEGNA LA DORATA"
			and tu.comandi.dettaglio_annunciato() == "Ma gli mancano dei colori: si continua.", tu.comandi.testo_annunciato())
	await _attendi(func() -> bool: return palle.dorata().in_campo(), 4000)
	_conta("e torna in campo", palle.dorata().in_campo())
	await _gol(tu, palle.dorata())
	_conta("segnata da chi ha le sei chiude la partita", bool(_arena.get("_finita")))
	_conta("col suo momento: il campo si vede, e la parola grande dice che cosa l'ha chiusa",
			tu.comandi.testo_parola() == "GOL DORATO" and not tu.comandi.fine_aperta() and not root.disable_3d
			and not tu.comandi.tasti_accesi(), "«%s»" % tu.comandi.testo_parola())
	var da := Time.get_ticks_msec()
	await _attendi(func() -> bool: return tu.comandi.fine_aperta(), 6000)
	var dopo := (Time.get_ticks_msec() - da) / 1000.0
	_conta("due secondi, poi la classifica", tu.comandi.fine_aperta() and dopo > 1.5 and dopo < 2.8, "%.1f s" % dopo)
	var dati: Dictionary = tu.comandi.dati_della_fine()
	_conta("e la schermata finale dice perché: il gol dorato tuo", tu.comandi.fine_aperta()
			and String(dati["motivo"]).begins_with("Gol dorato tuo: partita finita."), str(dati.get("motivo")))
	_conta("coi gol di tutti, oltre ai punti", bool(dati["coi_gol"])
			and dati["righe"].any(func(r: Dictionary) -> bool: return bool(r["tu"]) and int(r["gol"]) >= 2), str(dati["righe"]))
	_conta("e a PALLA finita non ci si muove più", not tu.is_physics_processing()
			and not tu.comandi.tasti_accesi())
	_arena.rigioca()
	await _entrano_tutti(5)
	await _il_via()
	for b in _arena.avversari():
		b.process_mode = Node.PROCESS_MODE_DISABLED
	_conta("RIGIOCA: si riparte da zero palle segnate e la dorata fuori",
			_arena.segnate_da(tu).is_empty() and not palle.dorata().in_campo())


func _le_palle_perse() -> void:
	var palle := _arena.palle()
	var blu := palle.palle()[0]
	await _attendi(func() -> bool: return blu.libera(), 4000)
	blu.global_position = Vector3(0, -20, 0)
	blu.linear_velocity = Vector3.ZERO
	palle._controllo = 0.01
	await _attendi(func() -> bool: return blu.global_position.y > -5.0, 3000)
	_conta("una palla persa torna da un cannone", blu.libera() and _vicino_a_un_cannone(blu.global_position),
			str(blu.global_position))


func _l_avversario_segna() -> void:
	var palle := _arena.palle()
	var tu := _arena.giocatore()
	tu.process_mode = Node.PROCESS_MODE_DISABLED
	tu.global_position = Vector3(0, -40, 0)
	var bot := _arena.avversari()[3]
	var gialla := palle.palle()[2]
	await _attendi(func() -> bool: return gialla.libera(), 4000)
	bot.global_position = palle.davanti_alla_porta(1, 9.0) + Vector3(0, 0.4, 0)
	await _ferma(gialla, bot.global_position)
	bot.process_mode = Node.PROCESS_MODE_INHERIT
	await _attendi(func() -> bool: return gialla.portata_da == bot, 2000)
	var prima := _punti_di(bot)
	await _attendi(func() -> bool: return _punti_di(bot) > prima, 15000)
	_conta("un avversario con una palla davanti alla porta la mette dentro", _punti_di(bot) - prima == 125,
			"%d punti" % (_punti_di(bot) - prima))
	bot.process_mode = Node.PROCESS_MODE_DISABLED
	tu.process_mode = Node.PROCESS_MODE_INHERIT
	_arena.chiudi_sfida()
	await process_frame
	_conta("chiusa la PALLA porte e palle spariscono", not palle.visible)


func _poi_lo_scontro_di_sempre() -> void:
	_arena.imposta_modalita(Modalita.SCONTRO)
	_arena.avvia_sfida()
	await _entrano_tutti(5)
	await _il_via()
	var in_campo := 0
	for palla in _arena.palle().palle():
		if palla.in_campo():
			in_campo += 1
	_conta("dopo la PALLA lo scontro è quello di sempre: niente palle, tre minuti",
			not _arena.palle().visible and in_campo == 0
			and _arena.tempo_rimasto() > Arena.DURATA_PARTITA - 3.0)
	_arena.chiudi_sfida()
	await process_frame


## Partite fra soli avversari, accelerate come P0: finiscono, e qualcuno segna.
func _partite_accelerate() -> void:
	Engine.physics_ticks_per_second = int(round(60.0 * ACCELERA))
	Engine.max_physics_steps_per_frame = 16
	Engine.time_scale = ACCELERA
	_arena.imposta_modalita(Modalita.PALLA)
	_arena.imposta_durata(TETTO)
	var tu := _arena.giocatore()
	var finite := 0
	var gol := 0
	for g in PARTITE:
		_arena.avvia_sfida()
		tu.process_mode = Node.PROCESS_MODE_DISABLED
		tu.global_position = Vector3(0, -40, 0)
		var scadenza := Time.get_ticks_msec() + int((TETTO / ACCELERA + 20.0) * 1000.0)
		while Time.get_ticks_msec() < scadenza and not bool(_arena.get("_finita")):
			await process_frame
		if bool(_arena.get("_finita")):
			finite += 1
		for riga in _arena.get("_concorrenti"):
			gol += int(riga.get("gol", 0))
		_arena.chiudi_sfida()
		tu.process_mode = Node.PROCESS_MODE_INHERIT
		await process_frame
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	Engine.max_physics_steps_per_frame = 8
	_conta("le partite accelerate fra soli avversari finiscono", finite == PARTITE, "%d su %d" % [finite, PARTITE])
	_conta("e gli avversari segnano (almeno quattro gol a partita)", gol >= 4 * PARTITE, "%d gol" % gol)


func _la_home() -> void:
	Preferenze.segna_visto("benvenuto")
	Modalita.scegli(Modalita.SCONTRO)
	var ingresso: Ingresso = load("res://scenes/ingresso.tscn").instantiate()
	root.add_child(ingresso)
	current_scene = ingresso
	await process_frame
	_conta("sulla Home ci sono Scontro, Gara e Palla", ["Scontro", "Gara", "Palla"].all(func(n: String) -> bool:
		return ingresso.home().bottone(n) != null))
	(ingresso.home().bottone("Palla") as Button).pressed.emit()
	var scadenza := Time.get_ticks_msec() + 60000
	while Time.get_ticks_msec() < scadenza and ingresso.get("_arena_pronta") == null:
		await process_frame
	ingresso.call("_comincia")
	await process_frame
	var arena := current_scene
	_conta("toccata PALLA, GIOCA entra nella PALLA", arena is Arena and (arena as Arena).modalita() == Modalita.PALLA
			and (arena as Arena).palle().visible)
	if arena is Arena:
		(arena as Arena).chiudi_sfida()
		arena.queue_free()
	await process_frame


# ------------------------------------------------------------------ attrezzi

func _gol(chi: Node3D, palla: Palla) -> void:
	var palle := _arena.palle()
	await _attendi(func() -> bool: return palla.libera() or palla.portata_da == chi, 4000)
	if palla.portata_da != chi:
		palla.prendi(chi)
	palle.lancia(chi, palla, Vector3.ZERO)
	palla.global_position = palle.centro_della_porta(0)
	palla.linear_velocity = Vector3.ZERO
	await _attendi(func() -> bool: return not palla.in_campo(), 2000)
	await process_frame


func _punti_di(corpo: Node3D) -> int:
	for riga in _arena.get("_concorrenti"):
		if riga["corpo"] == corpo:
			return int(riga["punti"])
	return -1


func _punti_di_tutti() -> int:
	var tutti := 0
	for riga in _arena.get("_concorrenti"):
		tutti += int(riga["punti"])
	return tutti


func _vicino_a_un_cannone(dove: Vector3) -> bool:
	for c in _arena.palle().cannoni():
		if Vector2(dove.x - c.x, dove.z - c.z).length() < 7.0:
			return true
	return false


## Una palla ferma in un posto, libera.
## Tappa 13, blocco B: a «facile» nella PALLA un avversario tira solo a chi porta palle, ed
## entro dieci metri. Gli altri avversari si parcheggiano sotto l'arena, così l'unico che
## potrebbe scegliere è chi gioca; poi tornano dov'erano.
func _a_facile_solo_chi_porta() -> void:
	var palle := _arena.palle()
	var tu := _arena.giocatore()
	var bot := _arena.avversari()[0]
	var parcheggiati := {}
	for altro in _arena.avversari():
		if altro != bot:
			parcheggiati[altro] = altro.global_position
			altro.process_mode = Node.PROCESS_MODE_DISABLED
			altro.global_position = Vector3(0, -80, 0)
	palle.lascia_tutte(tu)
	await _porta(tu, Vector3(0, 0, -24))
	await _porta(bot, Vector3(6, 0, -24))
	await _a_mani_vuote(tu)
	await _a_mani_vuote(bot)
	_conta("a facile, nella palla, chi non porta palle non lo sceglie nessuno",
			_arena.call("_chi_attaccare", bot) == null, str(_arena.call("_chi_attaccare", bot)))
	var blu := palle.palle()[0]
	await _attendi(func() -> bool: return blu.libera(), 3000)
	await _ferma(blu, tu.global_position + Vector3(0, 0.4, 0))
	await _attendi(func() -> bool: return not palle.portate_da(tu).is_empty(), 2000)
	await _porta(bot, Vector3(6, 0, -24))
	_conta("chi porta una palla a sei metri sì", _arena.call("_chi_attaccare", bot) == tu,
			str(_arena.call("_chi_attaccare", bot)))
	await _porta(bot, Vector3(14, 0, -24))
	_conta("a quattordici metri no", _arena.call("_chi_attaccare", bot) == null,
			str(_arena.call("_chi_attaccare", bot)))
	palle.lascia_tutte(tu)
	for altro: Node3D in parcheggiati:
		# Restano fermi, come li ha trovati la prova: riaccesi, nella prova dopo si spostavano da sotto alla palla
		# lanciata addosso. Era il suo rosso raro (uno su trenta), trovato il 26/12/2026.
		altro.global_position = parcheggiati[altro]


func _ferma(palla: Palla, dove: Vector3) -> void:
	palla.in_campo_da(dove, Vector3.ZERO, null, -10.0)
	await physics_frame


## Chi arriva in un posto può trovarci una palla per terra e raccoglierla senza volere: da lì in poi la prova parlava
## di un'altra situazione (i suoi rossi rari, uno su dodici, trovati il 26/12/2026). Quelle che ha e quelle vicine
## vanno ai cannoni, da dove tornano sempre in campo.
func _a_mani_vuote(chi: Node3D) -> void:
	var palle := _arena.palle()
	var lontano := palle.cannoni()[0]
	for c in palle.cannoni():
		if c.distance_to(chi.global_position) > lontano.distance_to(chi.global_position):
			lontano = c
	for palla in palle.palle():
		if palla.portata_da == chi or (palla.libera() and palla.global_position.distance_to(chi.global_position) < 6.0):
			await _ferma(palla, lontano + Vector3(0, 0.6, 0))


func _porta(corpo: Node3D, piedi: Vector3) -> void:
	corpo.global_position = piedi + Vector3(0, 0.4, 0)
	if corpo is CharacterBody3D:
		(corpo as CharacterBody3D).velocity = Vector3.ZERO
	for i in 3:
		await physics_frame
		await process_frame


func _attendi(condizione: Callable, ms: int) -> void:
	var scadenza := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < scadenza and not bool(condizione.call()):
		await physics_frame


func _non_immune(corpo: Node3D) -> void:
	await _attendi(func() -> bool: return not bool(corpo.call("immune")), 4000)


func _il_via() -> void:
	var scadenza := Time.get_ticks_msec() + 6000
	while Time.get_ticks_msec() < scadenza:
		await process_frame
		if _arena.conto_alla_rovescia() <= 0.0:
			return


func _entrano_tutti(quanti: int) -> void:
	var scadenza := Time.get_ticks_msec() + 4000
	while Time.get_ticks_msec() < scadenza:
		await process_frame
		if _arena.avversari().size() >= quanti:
			return


func _conta(cosa: String, esito: bool, dettaglio := "") -> void:
	_prove += 1
	if esito:
		print("  ok   ", cosa)
	else:
		_errori += 1
		print("  NO   ", cosa, ("   (%s)" % dettaglio) if dettaglio != "" else "")


func _chiudi() -> void:
	print("\nPALLA: %d prove, %d errori" % [_prove, _errori])
	quit(1 if _errori > 0 else 0)
