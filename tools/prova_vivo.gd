extends SceneTree

## Collaudo della **tappa 8: il gioco vivo** — corpi veri, forme, suoni,
## particelle, palle colorate.
##
## Le cose di questa tappa si giudicano guardandole e ascoltandole, e quello lo fa
## chi gioca. Qui si controlla quello che una persona non può vedere a occhio e che,
## rompendosi, rovinerebbe tutto in silenzio:
## - che ogni concorrente abbia il suo corpo, con l'albero delle animazioni acceso e
##   il blaster che punta dove guarda (chi gioca, a cartone, lo tiene in su e lo abbassa al
##   colpo: tappa 16);
## - che la corsa usi davvero le animazioni giuste (avanti, indietro, di lato col
##   busto sulla mira);
## - che **i pavimenti si vedano dall'alto e da sotto**: fino al 03/10/2026 erano
##   invisibili dall'alto, e appena raddrizzati lo sono diventati da sotto — e
##   nessun collaudo poteva accorgersene;
## - che le scatole smussate guardino tutte fuori;
## - che sopra ogni punto dell'arena ci sia **un solo pavimento** (dal 04/10/2026: due
##   nello stesso piano lampeggiano) e che **la camera non esca dall'arena** quando ci
##   si addossa ai muri (dal 04/10/2026: la spalla finiva dentro il muro);
## - che i suoni si carichino e la musica cambi;
## - che un colpo faccia schizzare le particelle;
## - che le palle colorate si prendano, facciano quello che dicono e ricompaiano;
## - (tappa 11, blocco B) che un colpo valga 25 diretto e 50 di sponda (nello SCONTRO 10 e 20: `prova_vita`), e che i sei
##   potenziamenti facciano il loro effetto e finiscano.
##
## Uso:  godot --headless --path . -s tools/prova_vivo.gd

var _errori := 0
var _prove := 0


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	await _i_corpi()
	await _il_blaster_di_chi_gioca()
	await _la_caduta()
	await _i_punti_del_colpo()
	_le_forme()
	await _l_arena()
	await _la_resa()
	print("\nVIVO: %d prove, %s" % [_prove, "tutte passate." if _errori == 0 else "%d ERRORI." % _errori])
	quit(1 if _errori > 0 else 0)


# ------------------------------------------------------------------ i corpi

func _i_corpi() -> void:
	var palco := Node3D.new()
	root.add_child(palco)
	for chi in Corpo.PERSONAGGI:
		var corpo := Corpo.crea(String(chi))
		palco.add_child(corpo)
		var albero := corpo.get("_albero") as AnimationTree
		_conta("%s ha il suo corpo e l'albero delle animazioni acceso" % chi,
				albero != null and albero.active and corpo.get("_scheletro") != null)
		var blaster := corpo.get("_blaster") as Node3D
		# Qualche fotogramma: la mano prende la posa di mira quando l'albero delle
		# animazioni ha girato almeno una volta.
		for i in 4:
			await process_frame
			corpo.aggiorna(Vector3.ZERO, true, 0.0, 1.0 / 60.0)
		if corpo.tiene_la_canna_in_su():
			corpo.spara()
			await _tre_fotogrammi(corpo)
		var canna := (blaster.global_transform.basis.z).normalized()
		var avanti := -corpo.global_transform.basis.z
		_conta("%s: il blaster punta dove guarda il corpo" % chi, canna.dot(avanti) > 0.95,
				"allineamento %.2f" % canna.dot(avanti))
		corpo.queue_free()

	# La corsa: a piena velocità in avanti si mescola lo scatto e il passo accelera;
	# all'indietro il passo va al contrario; di lato le gambe girano e il busto no.
	var corpo := Corpo.crea("TU")
	palco.add_child(corpo)
	await process_frame
	for i in 30:
		corpo.aggiorna(corpo.global_transform.basis * Vector3(0, 0, -7.62), true, 0.0, 1.0 / 60.0)
	var albero := corpo.get("_albero") as AnimationTree
	# Le direzioni le fanno le animazioni, e il giro dei passi va coi metri fatti.
	var marcia: Vector2 = albero.get("parameters/avanti/blend_position")
	_conta("in avanti a 7,62 m/s si corre allo scatto", marcia.distance_to(Vector2(0.0, 7.62)) < 0.1
			and float(albero.get("parameters/muove/blend_amount")) > 0.99, str(marcia))
	var prima := float(corpo.get("_giro"))
	for i in 15:
		corpo.aggiorna(corpo.global_transform.basis * Vector3(0, 0, -7.62), true, 0.0, 1.0 / 60.0)
	var metri := fposmod(float(corpo.get("_giro")) - prima, 1.0) * float(Umano.GIRO_AVANTI[2])
	_conta("e il passo fa la strada del corpo, per non pattinare", absf(metri - 7.62 * 0.25) < 0.03, "%.2f m su %.2f" % [metri, 7.62 * 0.25])
	for i in 30:
		corpo.aggiorna(corpo.global_transform.basis * Vector3(0, 0, 7.62), true, 0.0, 1.0 / 60.0)
	_conta("all'indietro il passo va al contrario", float(albero.get("parameters/verso/blend_amount")) > 0.99
			and (albero.get("parameters/indietro/blend_position") as Vector2).y < -7.0,
			str(albero.get("parameters/indietro/blend_position")))
	corpo.spara()
	for i in 24:
		await process_frame
		corpo.spara()
		corpo.aggiorna(corpo.global_transform.basis * Vector3(7.62, 0, 0), true, 0.0, 1.0 / 60.0)
	var gira := func(osso: String) -> float:
		var a := BoneAttachment3D.new()
		a.bone_name = osso
		(corpo.get("_scheletro") as Skeleton3D).add_child(a)
		a.on_skeleton_update() if a.has_method("on_skeleton_update") else null
		return rad_to_deg(atan2(a.global_transform.basis.z.dot(corpo.global_transform.basis.x), -a.global_transform.basis.z.dot(corpo.global_transform.basis.z)))
	var bacino: float = gira.call("pelvis")
	_conta("di lato le gambe girano verso la corsa", bacino > 35.0, "il bacino a %.0f° verso destra" % bacino)
	var busto: float = gira.call("spine_03")
	var arma := (corpo.get("_blaster") as Node3D).global_transform.basis.z.normalized()
	_conta("e il busto gira al contrario: resta sulla mira", absf(busto) < 40.0 and bacino - busto > 20.0
			and arma.dot(-corpo.global_transform.basis.z) > 0.95, "busto %.0f°, canna %.2f" % [busto, arma.dot(-corpo.global_transform.basis.z)])
	for i in 20:
		corpo.aggiorna(Vector3.ZERO, false, 0.0, 1.0 / 60.0)
	_conta("senza terra sotto i piedi si mescola il salto",
			float(albero.get("parameters/aria/blend_amount")) > 0.9)
	palco.queue_free()
	await process_frame
	await _i_sei()


## **I sei sono persone diverse con lo stesso scheletro** (tappa 19, S3): un file di movimenti per tutti, un lanciadardi
## per tutti, e una statura a testa. Chi è più piccolo fa più passi, e il suo passo fa lo stesso la strada del corpo.
func _i_sei() -> void:
	var palco := Node3D.new()
	root.add_child(palco)
	var movimenti := {}
	var armi := {}
	var corpi := {}
	var alti := {}
	var male := []
	for chi: String in Corpo.PERSONAGGI:
		var corpo := Corpo.crea(chi) as Umano
		palco.add_child(corpo)
		await process_frame
		var scheletro := corpo.get("_scheletro") as Skeleton3D
		movimenti[(corpo.get("_albero") as AnimationTree).get_animation_library(&"")] = true
		armi[(corpo.get("_blaster") as MeshInstance3D).mesh] = true
		corpi[corpo._pezzi_di_pelle()[0].mesh] = true
		alti[chi] = (scheletro.global_transform * scheletro.get_bone_global_rest(scheletro.find_bone("head")).origin).y
		for i in 30:
			corpo.aggiorna(Vector3(0, 0, -6.2), true, 0.0, 1.0 / 60.0)
		var prima := float(corpo.get("_giro"))
		for i in 12:
			corpo.aggiorna(Vector3(0, 0, -6.2), true, 0.0, 1.0 / 60.0)
		var k := float(Umano.STATURA[chi])
		var metri := fposmod(float(corpo.get("_giro")) - prima, 1.0) * Umano._strada_del_giro(Umano.GIRO_AVANTI, 6.2 / k) * k
		if absf(metri - 6.2 * 0.2) > 0.03:
			male.append("%s %.2f m" % [chi, metri])
	_conta("dieci concorrenti, dieci corpi diversi", corpi.size() == 10, str(corpi.size()))
	_conta("un file di movimenti e un lanciadardi per tutti", movimenti.size() == 1 and armi.size() == 1,
			"%d e %d" % [movimenti.size(), armi.size()])
	_conta("LAMPO è il più alto e NEBBIA la più piccola", alti.values().max() == alti["LAMPO"] and alti.values().min() == alti["NEBBIA"],
			"%.2f e %.2f" % [alti["LAMPO"], alti["NEBBIA"]])
	_conta("a ogni statura il passo fa la strada del corpo", male.is_empty(), str(male))
	palco.queue_free()
	await process_frame

	# Un gradino di venti centimetri sotto il piede sinistro: ci arrivano tutti, quale che sia la statura.
	var prato := Node3D.new()
	root.add_child(prato)
	for lato in 2:
		var solido := StaticBody3D.new()
		solido.collision_layer = Strati.SOLIDO
		var forma := CollisionShape3D.new()
		forma.shape = BoxShape3D.new()
		(forma.shape as BoxShape3D).size = Vector3(4.0, 1.0, 8.0)
		solido.add_child(forma)
		solido.position = Vector3(-2.0 if lato == 0 else 2.0, -0.7 if lato == 0 else -0.5, 0.0)
		prato.add_child(solido)
	var piedi := {}
	for chi: String in ["TU", "NEBBIA", "LAMPO"]:
		var corpo := Corpo.crea(chi) as Umano
		prato.add_child(corpo)
		var caviglie := []
		for osso in ["foot_l", "foot_r"]:
			var a := BoneAttachment3D.new()
			a.bone_name = osso
			(corpo.get("_scheletro") as Skeleton3D).add_child(a)
			caviglie.append(a)
		await physics_frame
		for i in 90:
			corpo.aggiorna(Vector3.ZERO, true, 0.0, 1.0 / 60.0)
			await process_frame
			await physics_frame
		piedi[chi] = [(caviglie[0] as Node3D).global_position.y + 0.2, (caviglie[1] as Node3D).global_position.y]
		corpo.free()
	var giusti := true
	for chi: String in piedi:
		giusti = giusti and absf(piedi[chi][0] - piedi[chi][1]) < 0.006
	_conta("sul gradino ognuno appoggia tutti e due i piedi", giusti, str(piedi))
	prato.queue_free()
	await process_frame

	# Spostato di peso (la ricomparsa, il podio), un corpo ha subito i piedi sotto di sé.
	var spostato := Corpo.crea("LAMPO") as Umano
	root.add_child(spostato)
	var sotto := []
	for osso in ["foot_l", "foot_r"]:
		var a := BoneAttachment3D.new()
		a.bone_name = osso
		(spostato.get("_scheletro") as Skeleton3D).add_child(a)
		sotto.append(a)
	for i in 30:
		spostato.aggiorna(Vector3.ZERO, true, 0.0, 1.0 / 60.0)
		await process_frame
	spostato.global_position = Vector3(12.0, 1.4, 7.0)
	var via := 0.0
	for i in 12:
		spostato.aggiorna(Vector3.ZERO, true, 0.0, 1.0 / 60.0)
		await process_frame
		for piede: Node3D in sotto:
			var d := piede.global_position - spostato.global_position
			via = maxf(via, maxf(Vector2(d.x, d.z).length(), d.y))
	_conta("chi viene spostato di peso ha subito i piedi sotto di sé", via < 0.35, "%.2f m" % via)
	spostato.queue_free()
	await process_frame

	# Il contorno: un filo più lontano del corpo, e sempre meno (nella profondità) quanto più si è lontani.
	var camera := Camera3D.new()
	var spinte := [Corpo.dietro_di(camera, 3.0), Corpo.dietro_di(camera, 10.0), Corpo.dietro_di(camera, 40.0)]
	camera.free()
	_conta("il contorno sta dietro al corpo", spinte[2] > 1.0 and spinte[1] > spinte[2] and spinte[0] > spinte[1] and spinte[0] < 1.01, str(spinte))


## **Il blaster si vede in mano a chi gioca** (tappa 16, blocco A): in su
## quando non tira, sulla mira al colpo, e la bocca è la punta della canna. Il dardo si vede
## uscire da lì, ma la sua strada resta quella della mira.
func _il_blaster_di_chi_gioca() -> void:
	var palco := Node3D.new()
	root.add_child(palco)
	var corpo := Corpo.crea("TU")
	palco.add_child(corpo)
	var altro := Corpo.crea("BRACE")
	palco.add_child(altro)
	for i in 4:
		await process_frame
		corpo.aggiorna(Vector3.ZERO, true, 0.0, 1.0 / 60.0)
	var blaster := corpo.get("_blaster") as Node3D
	var avanti := -corpo.global_transform.basis.z
	var canna := func() -> Vector3: return blaster.global_transform.basis.z.normalized()
	_conta("chi gioca tiene la canna in su", canna.call().y > 0.8, str(canna.call()))
	_conta("e gli avversari la tengono sulla mira",
			(altro.get("_blaster") as Node3D).global_transform.basis.z.normalized().dot(avanti) > 0.95)
	# Casco, tuta, protezioni, numero e nome stanno nella mesh del corpo e nella sua fotografia, che è di tutti i corpi uguali.
	for c: Corpo in [corpo, altro]:
		var pelle := c._pezzi_di_pelle()
		_conta("%s è un pezzo solo, casco e zaino compresi" % c.chi, pelle.size() == 1
				and c.find_children("*", "Label3D", true, false).is_empty(), "%d pezzi" % pelle.size())
		var materia := (pelle[0] as MeshInstance3D).material_override as ShaderMaterial
		_conta("e veste la sua fotografia", materia.get_shader_parameter(&"pelle") == Umano.pelle_di(c.chi).get_shader_parameter(&"pelle")
				and materia.get_shader_parameter(&"pelle") != null)
	_conta("la pelle è uno shader solo per tutti", Umano.pelle_di("TU").shader == Umano.pelle_di("BRACE").shader)
	corpo.spara()
	# Una persona ci mette tre fotogrammi ad abbassare la canna: il dardo, da subito, si vede nascere dove sarà.
	var subito := corpo.bocca()
	await _tre_fotogrammi(corpo)
	_conta("al colpo la canna è già sulla mira", canna.call().dot(avanti) > 0.95, str(canna.call()))
	_conta("e il dardo nasce lì, non dalla canna alzata", subito.distance_to(corpo.bocca()) < 0.20, "%.2f m" % subito.distance_to(corpo.bocca()))
	var bocca := corpo.bocca()
	var dal_calcio := bocca - blaster.global_position
	_conta("la bocca è sull'asse della canna, davanti",
			dal_calcio.dot(canna.call()) > 0.2 and dal_calcio.cross(canna.call()).length() < 0.25,
			"%.2f avanti, %.2f di lato" % [dal_calcio.dot(canna.call()), dal_calcio.cross(canna.call()).length()])
	for i in 90:
		corpo.aggiorna(Vector3.ZERO, true, 0.0, 1.0 / 60.0)
	await _tre_fotogrammi(corpo)
	_conta("un secondo e mezzo dopo è di nuovo in su", canna.call().y > 0.8, str(canna.call()))

	# Il dardo: due uguali, uno visto dalla bocca. La strada vera è la stessa.
	var qui := Vector3(0.0, 40.0, 0.0)
	var scosto := Vector3(0.3, -0.4, 0.2)
	var visto := Proiettile.lancia(palco, qui, Vector3.FORWARD)
	var nudo := Proiettile.lancia(palco, qui, Vector3.FORWARD)
	visto.set_process(false)
	nudo.set_process(false)
	visto.si_vede_da(qui + scosto)
	var si_vede := func(dardo: Proiettile) -> Vector3:
		return (dardo.get("_corpo") as Node3D).global_position
	_conta("il dardo si vede nascere alla bocca", si_vede.call(visto).distance_to(qui + scosto) < 0.001)
	var stessa_strada := true
	var a_meta := 0.0
	for i in 12:
		visto._process(1.0 / 60.0)
		nudo._process(1.0 / 60.0)
		stessa_strada = stessa_strada and visto.global_position.is_equal_approx(nudo.global_position)
		if i == 4:
			a_meta = si_vede.call(visto).distance_to(visto.global_position)
	_conta("vola dove volerebbe senza", stessa_strada and visto.global_position.distance_to(qui) > 4.0)
	_conta("rientra piano, e dopo quattro metri si vede dov'è davvero",
			a_meta > 0.05 and a_meta < scosto.length()
			and si_vede.call(visto).distance_to(visto.global_position) < 0.001, "a metà %.2f" % a_meta)
	palco.queue_free()
	await process_frame


## **Chi è eliminato cade e resta giù** (tappa 19): un secondo solo da guardare. La prima versione si rialzava dopo mezzo
## secondo, e nessuno lo chiedeva.
func _la_caduta() -> void:
	var palco := Node3D.new()
	root.add_child(palco)
	for avanti in [true, false]:
		var vivo := Corpo.crea("TU" if avanti else "QUARZO") as Umano      # chi gioca cade in avanti, gli altri sulla schiena
		palco.add_child(vivo)
		for i in 6:
			vivo.aggiorna(Vector3(0, 0, -7.0), true, 0.0, 1.0 / 60.0)
			await process_frame
		var caduto := Caduto.crea(vivo.chi)
		palco.add_child(caduto)
		await process_frame
		caduto.cadi(vivo)
		_conta("la caduta non è un solido", caduto.find_children("*", "CollisionObject3D", true, false).is_empty())
		var in_piedi := 0.0
		var dura := 0.0
		var alto_alla_fine := INF
		var prima := Time.get_ticks_usec()
		while caduto.a_terra() and dura < 3.0:
			await process_frame
			var adesso := Time.get_ticks_usec()
			dura += (adesso - prima) / 1000000.0
			prima = adesso
			if caduto.a_terra():
				alto_alla_fine = caduto._corpo.mezzo().y
				if dura > 0.8 and alto_alla_fine > 0.6:
					in_piedi += 1.0
		_conta("chi cade %s finisce a terra e ci resta" % ("in avanti" if avanti else "all'indietro"), alto_alla_fine < 0.45 and in_piedi == 0.0,
				"il busto a %.2f m" % alto_alla_fine)
		_conta("e dopo un secondo non c'è più", dura > 0.7 and dura < 1.4, "%.2f s" % dura)
	palco.queue_free()
	await process_frame


## Tre passi d'animazione veri, e uno perché lo scheletro li scriva.
func _tre_fotogrammi(corpo: Corpo) -> void:
	for i in 4:
		corpo.aggiorna(Vector3.ZERO, true, 0.0, 1.0 / 60.0)
		await process_frame


# --------------------------------------------------------- i punti del colpo

## **Quanto vale un colpo** (tappa 11, blocco B, `DECISIONI.md` § 20): 25 il diretto,
## 50 di sponda con uno, due, tre, quattro o cinque muri — per tutto quello che si può
## colpire, perché il conto passa dall'`incassa` di ognuno. La controprova: la regola di
## prima, col raddoppio a ogni muro, allo stesso controllo non passa.
func _i_punti_del_colpo() -> void:
	var palco := Node3D.new()
	root.add_child(palco)
	var bersaglio := Bersaglio.crea(palco, Vector3(0, 0, -40), Vector3(0, 0, -40), 0.0)
	var bot := Avversario.crea(palco, Vector3(10, 0, -40))
	bot.process_mode = Node.PROCESS_MODE_DISABLED
	var giocatore := Giocatore.new()
	palco.add_child(giocatore)
	giocatore.global_position = Vector3(-10, 0, -40)
	giocatore.process_mode = Node.PROCESS_MODE_DISABLED
	var visti := {"il bersaglio": [], "l'avversario": [], "chi gioca": []}
	bersaglio.centrato.connect(func(p: int, _m: int) -> void: visti["il bersaglio"].append(p))
	bot.preso_da.connect(func(_c: Object, p: int, _m: int) -> void: visti["l'avversario"].append(p))
	giocatore.preso_da.connect(func(_c: Object, p: int, _m: int) -> void: visti["chi gioca"].append(p))
	for muri in 6:
		bersaglio.set("_spento", 0.0)
		bersaglio.incassa(muri)
		bot.set("_immunita", 0.0)
		bot.incassa(muri, giocatore)
		giocatore.set("_immunita", 0.0)
		giocatore.incassa(muri, bot)
	var giusti := [25, 50, 50, 50, 50, 50]
	for chi in visti:
		_conta("%s vale 25 diretto e 50 con 1, 2, 3, 4 e 5 muri" % chi, visti[chi] == giusti,
				str(visti[chi]))
	var di_prima := []
	for muri in 6:
		di_prima.append(25 * int(pow(2, muri)))
	_conta("la regola di prima, il raddoppio a ogni muro, non passa (controprova)",
			di_prima != giusti, str(di_prima))
	palco.queue_free()
	await process_frame


# ------------------------------------------------------------------ le forme

## **Il verso dei triangoli.** Godot disegna una faccia solo se i suoi vertici, visti
## da fuori, girano in senso orario: il prodotto dei lati punta **lontano** da chi
## guarda. Un pavimento al contrario dall'alto non si vede — ed è successo per un
## mese, dalla tappa 5 al 03/10/2026.
##
## **E da sotto.** Raddrizzata la faccia di sopra, lo stesso giorno i piani alti
## sono spariti visti da sotto: la faccia di sotto non c'era, e a fare da soffitto
## era stata fino ad allora quella di sopra girata al contrario. Per questo non
## basta il verso: ogni faccia deve **coprire tutto il contorno**, sopra e sotto.
func _le_forme() -> void:
	for prova in [
		{"nome": "rettangolo", "punti": [Vector2(-3, -2), Vector2(3, -2), Vector2(3, 2), Vector2(-3, 2)]},
		{"nome": "rettangolo al contrario", "punti": [Vector2(-3, 2), Vector2(3, 2), Vector2(3, -2), Vector2(-3, -2)]},
		{"nome": "a elle (concavo)", "punti": [Vector2(0, 0), Vector2(0, 4), Vector2(5, 4), Vector2(5, 2), Vector2(2, 2), Vector2(2, 0)]},
	]:
		var contorno := PackedVector2Array(prova["punti"])
		var mesh := Muratura._prisma(contorno, 0.0, -0.6)
		var dati := mesh.surface_get_arrays(0)
		var vertici: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
		var normali: PackedVector3Array = dati[Mesh.ARRAY_NORMAL]
		var sopra_ok := true
		var sotto_ok := true
		var fianchi_ok := true
		var piatte := true
		var area_sopra := 0.0
		var area_sotto := 0.0
		for t in range(0, vertici.size(), 3):
			var a := vertici[t]
			var b := vertici[t + 1]
			var c := vertici[t + 2]
			var croce := (b - a).cross(c - a)
			var orizzontale := absf(a.y - b.y) < 0.0001 and absf(a.y - c.y) < 0.0001
			if orizzontale:
				# Sopra si guarda dall'alto, sotto dal basso: chi guarda sta dalla
				# parte di `verso`, e il prodotto dei lati deve puntare lontano da lui.
				var sopra := a.y > -0.3
				var verso := Vector3.UP if sopra else Vector3.DOWN
				if croce.dot(verso) >= 0.0:
					if sopra:
						sopra_ok = false
					else:
						sotto_ok = false
				if sopra:
					area_sopra += croce.length() * 0.5
				else:
					area_sotto += croce.length() * 0.5
				# La luce di un piano è piatta: le normali dritte, non piegate verso
				# i fianchi.
				for k in 3:
					if normali[t + k].dot(verso) < 0.999:
						piatte = false
			else:
				# Un fianco: deve guardare fuori dal poligono.
				var meta := (a + b + c) / 3.0
				var fuori := Vector3(croce.x, 0.0, croce.z).normalized() * -1.0
				var passo := Vector2(meta.x + fuori.x * 0.02, meta.z + fuori.z * 0.02)
				if Geometry2D.is_point_in_polygon(passo, contorno):
					fianchi_ok = false
		var area := _area(contorno)
		_conta("pavimento %s: la faccia di sopra si vede dall'alto e lo copre tutto" % prova["nome"],
				sopra_ok and is_equal_approx(area_sopra, area), "%.2f m² su %.2f" % [area_sopra, area])
		_conta("pavimento %s: la faccia di sotto si vede da sotto e lo copre tutto" % prova["nome"],
				sotto_ok and is_equal_approx(area_sotto, area), "%.2f m² su %.2f" % [area_sotto, area])
		_conta("pavimento %s: i fianchi guardano fuori" % prova["nome"], fianchi_ok)
		_conta("pavimento %s: sopra e sotto la luce è piatta" % prova["nome"], piatte)

	var scatola := Muratura.scatola_smussata(Vector3(4.0, 2.2, 3.0), 0.3)
	var vertici: PackedVector3Array = scatola.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var dentro := 0
	for t in range(0, vertici.size(), 3):
		var croce := (vertici[t + 1] - vertici[t]).cross(vertici[t + 2] - vertici[t])
		var meta := (vertici[t] + vertici[t + 1] + vertici[t + 2]) / 3.0
		if croce.length_squared() > 0.0000001 and croce.dot(meta) > 0.0:
			dentro += 1
	_conta("la scatola smussata guarda tutta fuori", dentro == 0, "%d triangoli girati" % dentro)
	var scatola_aabb := scatola.get_aabb()
	_conta("e ha le misure della scatola che sostituisce",
			scatola_aabb.size.is_equal_approx(Vector3(4.0, 2.2, 3.0)), str(scatola_aabb.size))


# ------------------------------------------------------------------ l'arena

## I pezzi del vestito cotto della mappa (`VestitoArena`), di quelli che si vedono sempre; `solo_pavimenti` guarda il
## materiale, non il nome: a due pezzi con lo stesso nome Godot ne cambia uno.
func _del_vestito(arena: Node, solo_pavimenti := false) -> Array[MeshInstance3D]:
	var fuori: Array[MeshInstance3D] = []
	for nodo in arena.find_children("*", "MeshInstance3D", true, false):
		var pelle := (nodo as MeshInstance3D).material_override as ShaderMaterial
		if nodo.has_meta(&"parte") and (nodo as Node3D).is_visible_in_tree() and pelle != null \
				and (not solo_pavimenti or pelle.shader.resource_path == Vestito.PAVIMENTO):
			fuori.append(nodo)
	return fuori


func _l_arena() -> void:
	var arena: Node = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	for i in 3:
		await process_frame

	# Le superfici: ogni zona ha il suo pavimento cotto, col tappetino e la sua immagine della luce, e i solidi sotto non
	# disegnano niente di loro.
	var vestiti := 0
	var pavimenti := _del_vestito(arena, true)
	var luci := {}
	for pezzo in pavimenti:
		var pelle := pezzo.material_override as ShaderMaterial
		if pelle != null and pelle.shader.resource_path == Vestito.PAVIMENTO and pelle.get_shader_parameter("tappeto") != null \
				and pelle.get_shader_parameter("luce") != null:
			vestiti += 1
			luci[pelle.get_shader_parameter("luce")] = true
	_conta("i pavimenti delle sei zone sono vestiti, ognuno con la sua luce", pavimenti.size() == 6 and vestiti == 6 and luci.size() == 6,
			"%d pavimenti, %d vestiti, %d luci" % [pavimenti.size(), vestiti, luci.size()])
	var nudi := 0
	for gruppo in [Muratura.GRUPPO_PAVIMENTI, Muratura.GRUPPO_MURI, Muratura.GRUPPO_SPONDE]:
		for corpo in arena.get_tree().get_nodes_in_group(gruppo):
			nudi += corpo.find_children("*", "MeshInstance3D", true, false).size()
	_conta("e sotto il vestito i solidi non disegnano niente", nudi == 0, "%d pezzi di prima" % nudi)

	# La luce (04/10/2026): sul telefono le lampade calcolate su ogni pixel valevano 26 ms su 48. L'arena non la calcola
	# affatto: è cotta (tappa 18). I corpi sì, su ogni pixel.
	var pezzi := 0
	var senza_luce := 0
	for pezzo in _del_vestito(arena):
		pezzi += 1
		var pelle := pezzo.material_override as ShaderMaterial
		if pelle != null and pelle.shader.code.contains("render_mode unshaded"):
			senza_luce += 1
	_conta("nessun pezzo dell'arena calcola la luce", pezzi > 15 and senza_luce == pezzi, "%d su %d" % [senza_luce, pezzi])
	var del_corpo := 0
	for nodo in (arena.call("giocatore") as Giocatore).corpo().find_children("*", "MeshInstance3D", true, false):
		# Il materiale che il pezzo usa davvero: il corpo usa quelli del suo file, senza nessun
		# materiale messo sopra.
		var m := (nodo as MeshInstance3D).get_active_material(0) as ShaderMaterial
		if m != null and not m.shader.code.contains("unshaded") and not m.shader.code.contains("vertex_lighting"):
			del_corpo += 1
	_conta("e il corpo del giocatore resta su ogni pixel (controprova)", del_corpo > 0,
			"%d pezzi" % del_corpo)

	# Le forme: colonne, piloni e pilastri sono tondi anche per i colpi.
	var tondi := 0
	for corpo in arena.get_tree().get_nodes_in_group(Muratura.GRUPPO_MURI):
		for figlio in corpo.get_children():
			if figlio is CollisionShape3D and (figlio as CollisionShape3D).shape is CylinderShape3D:
				tondi += 1
	_conta("colonne, piloni e pilastri sono tondi", tondi == 10, "%d tondi" % tondi)

	# Il pubblico: persone, sui loro gradini.
	_conta("il pubblico è gente, almeno cento persone", int(arena.call("quanto_pubblico")) >= 100,
			str(arena.call("quanto_pubblico")))

	_i_pavimenti(arena)
	await _la_camera(arena)
	await _lo_scatto_non_sposta_la_mira(arena)

	# Le scritte ritagliate a soglia si vedono o non si vedono: una trasparenza sotto la
	# soglia le ritaglia tutte. Il nome dipinto nel catino, a 0,42, dalla tappa 8 non si
	# vedeva più, e nessuno se n'era accorto (04/10/2026).
	var ritagliate := 0
	var sparite := []
	for nodo in arena.find_children("*", "Label3D", true, false):
		var scritta := nodo as Label3D
		if scritta.alpha_cut != Label3D.ALPHA_CUT_DISCARD:
			continue
		ritagliate += 1
		if scritta.modulate.a < scritta.alpha_scissor_threshold:
			sparite.append(scritta.text)
	_conta("nessuna scritta ritagliata a soglia è più trasparente della soglia",
			ritagliate > 0 and sparite.is_empty(), "%d scritte, sparite: %s" % [ritagliate, sparite])

	# I suoni: tutti si caricano, e la musica della partita parte col fischio.
	var mancano := []
	for nome in Suoni.NOMI:
		if Suoni.attivo._flussi.get(nome) == null:
			mancano.append(nome)
	_conta("tutti i suoni si caricano", mancano.is_empty(), str(mancano))

	arena.call("avvia_sfida")
	_conta("col fischio parte la musica della partita", Suoni.brano() == "musica_partita", Suoni.brano())
	await _il_via(arena)

	var giocatore: Giocatore = arena.call("giocatore")
	var bots: Array = arena.call("avversari")
	_conta("i cinque avversari hanno ognuno il suo corpo", bots.size() == 5
			and bots.all(func(b: Avversario) -> bool: return b.get("_corpo") != null))
	var nomi := {}
	for b in bots:
		nomi[(b as Avversario).personaggio] = true
	_conta("e sono cinque persone diverse", nomi.size() == 5, str(nomi.keys()))
	await _i_corpi_costano_poco(giocatore, bots)

	# Il tabellone dice il tempo.
	await _aspetta(0.4)
	var tabellone := arena.get_node_or_null("tabellone")
	var riga: Label3D = null
	if tabellone != null:
		for lato in tabellone.get_children():
			if lato.get_node_or_null("riga_0") != null:
				riga = lato.get_node("riga_0") as Label3D
				break
	_conta("il tabellone sopra il catino dice il tempo",
			riga != null and riga.text == String(arena.call("tempo_scritto")),
			riga.text if riga != null else "manca")

	# **Le palle colorate.** Si va sopra a una e la si prende.
	# Gli avversari, intanto, fermi e sotto l'arena: una palla la prende chiunque ci
	# passi, e il 03/10/2026 nella lavorazione uno di loro ci arrivava prima del
	# giocatore — il collaudo falliva su un gioco sano, per due pubblicazioni di fila.
	for b in bots:
		(b as Node3D).process_mode = Node.PROCESS_MODE_DISABLED
		(b as Node3D).global_position = Vector3(0.0, -50.0, 0.0)
	var potenziamenti := arena.get_node("potenziamenti") as Potenziamenti
	# E le palle rimesse tutte in campo: nei secondi prima, qualcuno può averne presa una.
	potenziamenti.riparti()
	_conta("ci sono sei palle colorate, tutte disponibili", potenziamenti.quante_disponibili() == 6,
			str(potenziamenti.quante_disponibili()))
	var tipi := {}
	for p in potenziamenti.posti():
		tipi[p["tipo"]] = true
	_conta("una per tipo", tipi.size() == 6 and tipi.keys().all(
			func(t: String) -> bool: return Potenziamenti.TIPI.has(t)), str(tipi.keys()))
	potenziamenti.imposta_ricomparsa(0.6)
	var posti: Array = potenziamenti.posti()
	var turbo: Dictionary = posti.filter(func(p: Dictionary) -> bool: return p["tipo"] == "turbo")[0]
	var doppio: Dictionary = posti.filter(func(p: Dictionary) -> bool: return p["tipo"] == "doppio")[0]
	giocatore.global_position = (turbo["dove"] as Vector3) + Vector3(0, 0.3, 0)
	giocatore.velocity = Vector3.ZERO
	await _aspetta(0.25)
	_conta("passandoci sopra si prende il turbo", potenziamenti.ha(giocatore, "turbo"))
	_conta("e il turbo spinge", is_equal_approx(giocatore.spinta, Potenziamenti.SPINTA_TURBO),
			"%.2f" % giocatore.spinta)
	_conta("la palla presa sparisce", potenziamenti.quante_disponibili() == 5)
	# Ci si sposta, o appena ricompare la si riprende subito: su un punto di rinascita,
	# che è libero per costruzione.
	giocatore.global_position = (arena.get("_rinascite") as Array)[8]["dove"]
	await _aspetta(0.9)
	var turbo_c_e := false
	for p in Potenziamenti.disponibili:
		if p.distance_to(turbo["dove"]) < 0.1:
			turbo_c_e = true
	_conta("e ricompare", turbo_c_e)

	# La premessa, prima della prova (LEARNED.md § 19): la palla c'è.
	var doppio_c_e := false
	for p in Potenziamenti.disponibili:
		if p.distance_to(doppio["dove"]) < 0.1:
			doppio_c_e = true
	_conta("la palla dei punti doppi è lì, libera", doppio_c_e)
	giocatore.global_position = (doppio["dove"] as Vector3) + Vector3(0, 0.3, 0)
	giocatore.velocity = Vector3.ZERO
	await _aspetta(0.25)
	_conta("si prendono i punti doppi", potenziamenti.ha(giocatore, "doppio"))
	# Un colpo diretto del giocatore vale cinquanta invece di venticinque.
	var prima := int((arena.call("punteggi") as Array)[0])
	var bersaglio := bots[0] as Avversario
	bersaglio.set("_immunita", 0.0)
	bersaglio.incassa(0, giocatore)
	await process_frame
	var dopo := int((arena.call("punteggi") as Array)[0])
	_conta("con i punti doppi un colpo diretto vale 20", dopo - prima == 20, "%d punti" % (dopo - prima))

	await _i_potenziamenti_nuovi(arena, giocatore, bots, potenziamenti)

	# Le particelle: un dardo che prende un corpo schizza gommapiuma.
	var scintille: Scintille = Scintille.attivo
	var prima_colpo := scintille.accese("colpo")
	Scintille.colpo(giocatore.global_position + Vector3(0, 1, -2), Vector3.UP, Color.WHITE)
	_conta("un colpo fa schizzare le particelle", scintille.accese("colpo") > prima_colpo)
	await _i_colpi_di_gomma(scintille, giocatore, bots)
	await _niente_quadrati(scintille, giocatore)
	await _chi_cade_su_una_rampa(arena as Arena, scintille, bots)

	arena.queue_free()
	await process_frame


## **I colpi di gomma** (tappa 18, passo 5): lo schizzo dice chi ha preso il colpo e lo scoppio chi l'ha
## tirato; chi esce cade e scoppia; le palline saltano solo nella vasca; e niente nasce giocando.
func _i_colpi_di_gomma(scintille: Scintille, giocatore: Giocatore, bots: Array) -> void:
	var nodi_prima := scintille.get_child_count()
	var preso := bots[1] as Avversario
	var riserve: Dictionary = scintille.get("_riserve")
	var schizzo := riserve["colpo"]["nodi"][int(riserve["colpo"]["prossimo"])] as CPUParticles3D
	var scoppio := riserve["scoppio"]["nodi"][int(riserve["scoppio"]["prossimo"])] as CPUParticles3D
	Scintille.preso(preso, giocatore.global_position + Vector3(0, 1, -3), giocatore)
	_conta("lo schizzo ha il colore di chi è stato preso", schizzo.color_initial_ramp.colors[0]
			.is_equal_approx(Corpo.colore_di(preso.personaggio)), preso.personaggio)
	_conta("e lo scoppio quello di chi ha tirato",
			floori(scoppio.anim_offset_min * 16.0) == int(Scintille.SCOPPI["TU"]))
	var caduto := (scintille.get("_caduti") as Dictionary)[preso.personaggio] as Caduto
	_conta("premessa: nessuno per terra", not caduto.a_terra())
	Scintille.uscita(preso.corpo(), preso.personaggio)
	_conta("chi esce resta dov'era, e cade", caduto.a_terra())
	await _aspetta(Caduto.DURATA + 0.25)
	_conta("poi scoppia in palline e pezzi di gomma", not caduto.a_terra() and scintille.accese("botto") > 0)
	_conta("la vasca di palline è il catino, a filo del fondo", scintille.nella_vasca(Vector3(7.0, -2.0, 0.0))
			and not scintille.nella_vasca(Vector3(7.0, 0.0, 0.0)) and not scintille.nella_vasca(Vector3(30.0, -2.0, 0.0)))
	_conta("e in tutto questo non è nato niente", scintille.get_child_count() == nodi_prima)


## **Niente quadrati piatti** (critico, 27/12/2026): ogni particella ha la sua immagine, e il punto dove batte il colpo pure; e
## contro un muro vicino non copre il mirino.
func _niente_quadrati(scintille: Scintille, giocatore: Giocatore) -> void:
	var nudi := {}
	for nodo in scintille.find_children("*", "CPUParticles3D", true, false):
		var forma := (nodo as CPUParticles3D).mesh as QuadMesh
		if forma != null and (forma.material as StandardMaterial3D).albedo_texture == null:
			nudi[String(nodo.name).get_slice("_", 0)] = true
	_conta("nessuna particella è un quadrato senza immagine", nudi.is_empty(), ", ".join(PackedStringArray(nudi.keys())))
	var punto: MeshInstance3D = (giocatore.get("_linea") as LineaMira).get("_marcatore")
	_conta("e il punto della mira nemmeno", (punto.material_override as StandardMaterial3D).albedo_texture != null)
	# Con «Un colpo alla volta» il punto si vede sempre; a raffica solo in mira (`prova_sparo`).
	Preferenze.prova("sparo", "uno")
	var muro := StaticBody3D.new()
	muro.collision_layer = Strati.OSTACOLO
	var forma_muro := CollisionShape3D.new()
	var cubo := BoxShape3D.new()
	cubo.size = Vector3(8, 6, 0.2)
	forma_muro.shape = cubo
	muro.add_child(forma_muro)
	giocatore.get_parent().add_child(muro)
	muro.global_transform = Transform3D(giocatore.global_basis, giocatore.global_position - giocatore.global_basis.z * 1.2)
	await _aspetta(0.4)
	var camera := giocatore.camera()
	var distanza := camera.global_position.distance_to(punto.global_position)
	var largo := (punto.mesh as QuadMesh).size.y * punto.global_basis.y.length() / (2.0 * distanza * tan(deg_to_rad(camera.fov) * 0.5))
	_conta("(la premessa: il muro è vicino, e il punto si vede)", punto.visible and distanza < 5.5, "%.1f m" % distanza)
	_conta("contro un muro vicino resta un punto: il %.1f %% dello schermo" % (largo * 100.0), largo < 0.035)
	Preferenze.prova("sparo", "raffica")
	muro.queue_free()
	await process_frame


## **Chi esce su una rampa ci si adagia** (critico, 27/12/2026): restava steso a mezz'aria, orizzontale, e sporgeva dal muretto.
func _chi_cade_su_una_rampa(arena: Arena, scintille: Scintille, bots: Array) -> void:
	var bot := bots[1] as Avversario
	var caduto := (scintille.get("_caduti") as Dictionary)[bot.personaggio] as Caduto
	var ossa: Skeleton3D = (caduto.get("_corpo") as Umano).get("_scheletro")
	var spazio := arena.get_world_3d().direct_space_state
	var alti := PackedStringArray()
	var massimo := 0.0
	var provate := 0
	for r: Dictionary in (arena.pianta()["rampe"] as Array).slice(0, 4):
		var da := Vector3(float(r["da"][0]), float(r["quota_da"]), float(r["da"][1]))
		var a := Vector3(float(r["a"][0]), float(r["quota_a"]), float(r["a"][1]))
		var mezzo := da.lerp(a, 0.5)
		var giu := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(mezzo + Vector3(0, 1, 0), mezzo + Vector3(0, -2, 0), Strati.SOLIDO))
		if giu.is_empty() or (giu["normal"] as Vector3).y > 0.985:
			continue
		for giro: float in [0.0, 90.0, 200.0]:
			provate += 1
			var prima := bot.global_transform
			bot.global_position = giu["position"]
			bot.rotation.y = deg_to_rad(giro)
			Scintille.uscita(bot.corpo(), bot.personaggio)
			bot.global_transform = prima
			await _aspetta(0.85)
			for osso: String in ["head", "pelvis", "foot_l", "foot_r"]:
				var dove := (ossa.global_transform * ossa.get_bone_global_pose(ossa.find_bone(osso))).origin
				var sotto := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(dove + Vector3(0, 0.5, 0), dove + Vector3(0, -9, 0), Strati.SOLIDO))
				var alto := dove.y - (sotto["position"] as Vector3).y if not sotto.is_empty() else 9.0
				massimo = maxf(massimo, alto)
				if alto > 0.55:
					alti.append("%s a %.2f m" % [osso, alto])
			await _aspetta(0.35)
	_conta("chi esce su una rampa resta per terra, non a mezz'aria (%d cadute, al massimo a %.2f m)" % [provate, massimo], provate >= 6 and alti.is_empty(), ", ".join(alti))


## **I quattro potenziamenti nuovi** (tappa 11, blocco B): ognuno si prende passandoci
## sopra, fa il suo effetto e finisce. Gli avversari restano fermi sotto l'arena; quello
## che serve a una prova si mette a mano dove la prova lo vuole, e la premessa si
## controlla prima (LEARNED.md § 19). La fine di un effetto si avvicina a mano: quello
## che si prova è che finisca, non quanto dura.
func _i_potenziamenti_nuovi(arena: Node, giocatore: Giocatore, bots: Array,
		potenziamenti: Potenziamenti) -> void:
	await _scade_tutto(potenziamenti, giocatore)
	# Le palle prese non ricompaiono durante le prove, e l'arena non cambia i bersagli da
	# sola: chi punta chi lo decidono le prove.
	potenziamenti.imposta_ricomparsa(Potenziamenti.RICOMPARSA)
	arena.set("_prossima_riscelta", 1000.0)
	var rinascite: Array = arena.get("_rinascite")
	var vicino := bots[0] as Avversario

	# FANTASMA.
	vicino.punta_a(giocatore)
	_conta("premessa: un avversario ti sta puntando", vicino.bersaglio == giocatore)
	var preso: bool = await _prendi_la_palla(giocatore, potenziamenti, "fantasma")
	_conta("passandoci sopra si prende il fantasma", preso)
	_conta("chi ti stava puntando ti perde", vicino.bersaglio != giocatore)
	_conta("il corpo è un velo", giocatore.corpo().e_fantasma())
	giocatore.global_position = rinascite[6]["dove"]
	_conta("premessa: un avversario a tre metri ti vede", await _a_tre_metri(arena, giocatore, vicino))
	_conta("col fantasma nessun avversario ti sceglie",
			arena.call("_chi_attaccare", vicino) != giocatore)
	await _scade(potenziamenti, giocatore, "fantasma")
	_conta("finito il fantasma, lo stesso avversario dallo stesso posto ti sceglie (controprova)",
			arena.call("_chi_attaccare", vicino) == giocatore)
	_conta("e il corpo torna com'era", not giocatore.corpo().e_fantasma())
	vicino.global_position = Vector3(0.0, -50.0, 0.0)

	# FULMINE.
	var velocita := func() -> String:
		return str(bots.map(func(b: Avversario) -> float: return b.spinta))
	_conta("premessa: gli avversari vanno a velocità piena",
			bots.all(func(b: Avversario) -> bool: return is_equal_approx(b.spinta, 1.0)), velocita.call())
	preso = await _prendi_la_palla(giocatore, potenziamenti, "fulmine")
	_conta("passandoci sopra si prende il fulmine", preso)
	_conta("col fulmine gli avversari vanno a metà",
			bots.all(func(b: Avversario) -> bool: return is_equal_approx(b.spinta, Potenziamenti.FRENO_FULMINE)),
			velocita.call())
	_conta("e tu no", giocatore.spinta >= 1.0, "%.2f" % giocatore.spinta)
	await _scade(potenziamenti, giocatore, "fulmine")
	_conta("finito il fulmine tornano a velocità piena",
			bots.all(func(b: Avversario) -> bool: return is_equal_approx(b.spinta, 1.0)), velocita.call())

	# RADAR.
	_conta("premessa: senza radar nessuna sagoma",
			bots.all(func(b: Avversario) -> bool: return not _ha_la_sagoma(b.corpo())))
	preso = await _prendi_la_palla(giocatore, potenziamenti, "radar")
	_conta("passandoci sopra si prende il radar", preso)
	await process_frame
	_conta("col radar ogni avversario ha la sua sagoma dietro i muri",
			bots.all(func(b: Avversario) -> bool: return _ha_la_sagoma(b.corpo())))
	# Su chi si vede la sagoma si spegne: sporcherebbe il corpo dove copre sé stesso.
	var in_vista := (bots[2] as Avversario).corpo()
	in_vista.aggiorna_la_sagoma(5.0, false)
	_conta("su un avversario in vista la sagoma si spegne", not _ha_la_sagoma(in_vista))
	in_vista.aggiorna_la_sagoma(5.0, true)
	_conta("e torna appena è coperto", _ha_la_sagoma(in_vista))
	await _scade(potenziamenti, giocatore, "radar")
	await process_frame
	_conta("finito il radar le sagome si spengono",
			bots.all(func(b: Avversario) -> bool: return not _ha_la_sagoma(b.corpo())))

	# LADRO.
	var righe: Array = arena.get("_concorrenti")
	var vittima := bots[1] as Avversario
	var mia := -1
	var sua := -1
	for i in righe.size():
		if righe[i]["corpo"] == giocatore:
			mia = i
		elif righe[i]["corpo"] == vittima:
			sua = i
	preso = await _prendi_la_palla(giocatore, potenziamenti, "ladro")
	_conta("passandoci sopra si prende il ladro", preso)
	righe[sua]["punti"] = 15
	var miei := int(righe[mia]["punti"])
	vittima.set("_immunita", 0.0)
	vittima.incassa(0, giocatore)
	_conta("col ladro il colpo toglie a chi lo incassa i punti che dà a te",
			int(righe[sua]["punti"]) == 5 and int(righe[mia]["punti"]) == miei + 10,
			"lui %d, tu +%d" % [int(righe[sua]["punti"]), int(righe[mia]["punti"]) - miei])
	vittima.set("_immunita", 0.0)
	vittima.incassa(0, giocatore)
	_conta("e chi incassa non scende sotto zero",
			int(righe[sua]["punti"]) == 0 and int(righe[mia]["punti"]) == miei + 20,
			"lui %d, tu +%d" % [int(righe[sua]["punti"]), int(righe[mia]["punti"]) - miei])
	await _scade(potenziamenti, giocatore, "ladro")
	righe[sua]["punti"] = 30
	vittima.set("_immunita", 0.0)
	vittima.incassa(0, giocatore)
	_conta("finito il ladro, chi incassa non perde niente (controprova)",
			int(righe[sua]["punti"]) == 30, "lui %d" % int(righe[sua]["punti"]))
	# E dall'altra parte: un avversario col ladro ti ruba, e l'annuncio lo dice.
	var effetti: Dictionary = potenziamenti.get("_effetti")
	effetti[vittima.get_instance_id()] = {"ladro": 5.0}
	righe[mia]["punti"] = 40
	giocatore.set("_immunita", 0.0)
	giocatore.incassa(0, vittima)
	var annuncio: String = giocatore.comandi.testo_annunciato()
	_conta("un avversario col ladro ti toglie i punti", int(righe[mia]["punti"]) == 30,
			"%d" % int(righe[mia]["punti"]))
	_conta("e l'annuncio lo dice", annuncio == "%s TI RUBA 10 PUNTI" % vittima.personaggio, annuncio)
	effetti.erase(vittima.get_instance_id())
	arena.set("_prossima_riscelta", Arena.RISCELTA)


## Chi gioca va sopra la palla di quel tipo: risponde se l'ha presa.
func _prendi_la_palla(giocatore: Giocatore, potenziamenti: Potenziamenti, tipo: String) -> bool:
	var posto: Dictionary = potenziamenti.posti().filter(
			func(p: Dictionary) -> bool: return p["tipo"] == tipo)[0]
	giocatore.global_position = (posto["dove"] as Vector3) + Vector3(0, 0.3, 0)
	giocatore.velocity = Vector3.ZERO
	await _aspetta(0.25)
	return potenziamenti.ha(giocatore, tipo)


## La fine di un effetto, avvicinata a mano.
func _scade(potenziamenti: Potenziamenti, chi: Node3D, tipo: String) -> void:
	var effetti: Dictionary = (potenziamenti.get("_effetti") as Dictionary).get(chi.get_instance_id(), {})
	if effetti.has(tipo):
		effetti[tipo] = 0.01
	await _aspetta(0.15)


func _scade_tutto(potenziamenti: Potenziamenti, chi: Node3D) -> void:
	var effetti: Dictionary = (potenziamenti.get("_effetti") as Dictionary).get(chi.get_instance_id(), {})
	for tipo in effetti:
		effetti[tipo] = 0.01
	await _aspetta(0.15)


## Mette un avversario a tre metri da chi gioca, nella prima direzione da cui si vedono,
## e risponde se l'ha trovata.
func _a_tre_metri(arena: Node, giocatore: Giocatore, bot: Avversario) -> bool:
	await _aspetta(0.2)
	for k in 8:
		var verso := Vector3.FORWARD.rotated(Vector3.UP, TAU * float(k) / 8.0)
		bot.global_position = giocatore.global_position + verso * 3.0
		await physics_frame
		await physics_frame
		if bool(arena.call("_si_vedono", giocatore, bot)):
			return true
	return false


## Il corpo ha la sagoma del radar appesa a qualche pezzo: una passata disegnata solo
## dietro le cose.
func _ha_la_sagoma(corpo: Corpo) -> bool:
	for nodo in corpo.find_children("*", "MeshInstance3D", true, false):
		var materiale: Material = (nodo as MeshInstance3D).material_override
		while materiale != null:
			if materiale is BaseMaterial3D \
					and (materiale as BaseMaterial3D).depth_test == BaseMaterial3D.DEPTH_TEST_INVERTED:
				return true
			materiale = materiale.next_pass
	return false


## **I corpi costano poco** (04/10/2026). In Compatibility ogni corpo animato si
## deforma a ogni passo d'animazione, pezzo per pezzo, e il contorno era fatto di due
## **copie** del corpo che si deformavano per conto loro. Adesso il contorno sono due
## passate in più degli stessi pezzi, e chi è lontano o alle spalle si anima più di
## rado. Qui: nessun pezzo deformato è la copia di un altro; il contorno si accende da
## vicino e si spegne da lontano; il ritmo segue distanza e inquadratura.
func _i_corpi_costano_poco(giocatore: Giocatore, bots: Array) -> void:
	var copie := 0
	for b in bots:
		var visti := {}
		for nodo in ((b as Node).get("_corpo") as Node).find_children("*", "MeshInstance3D", true, false):
			var pezzo := nodo as MeshInstance3D
			if not (pezzo.mesh is ArrayMesh):
				continue
			var mesh := pezzo.mesh as ArrayMesh
			if mesh.get_surface_count() == 0 or not (mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_BONES):
				continue
			if visti.has(mesh):
				copie += 1
			visti[mesh] = true
	_conta("nessun pezzo deformato è la copia di un altro", copie == 0, "%d copie" % copie)

	var camera := giocatore.camera()
	var bot := bots[0] as Avversario
	var corpo := bot.get("_corpo") as Corpo
	bot.set_physics_process(false)
	var avanti := -camera.global_transform.basis.z
	avanti.y = 0.0
	avanti = avanti.normalized()
	var esiti := []
	var sbagliati := 0
	for prova in [{"metri": 6.0, "contorno": true, "ogni": 1},
			{"metri": 18.0, "contorno": false, "ogni": 2},
			{"metri": 32.0, "contorno": false, "ogni": 3},
			{"metri": -6.0, "contorno": true, "ogni": Corpo.OGNI_FUORI}]:
		bot.global_position = camera.global_position + avanti * float(prova["metri"]) 				- Vector3(0.0, Corpo.ALTEZZA_CORPO * 0.5, 0.0)
		for i in 3:
			await process_frame
		var ogni: int = corpo._ogni()
		var acceso := corpo.contorni_accesi()
		var giusto: bool = ogni == int(prova["ogni"]) and acceso == bool(prova["contorno"])
		esiti.append("%+.0f m: uno su %d, contorno %s%s" % [prova["metri"], ogni,
				"acceso" if acceso else "spento", "" if giusto else " ←"])
		if not giusto:
			sbagliati += 1
	bot.set_physics_process(true)
	_conta("contorno e ritmo seguono distanza e inquadratura", sbagliati == 0, " · ".join(esiti))


## **Un pavimento solo sopra ogni punto.** Dal telefono, il 04/10/2026: *«qualche zona
## del pavimento lampeggia quando ci passo»*. I passaggi diagonali stavano sopra le ali
## e gli angoli alla stessa quota, e la scheda video disegnava due pavimenti nello
## stesso piano: a ogni passo vinceva l'altro. Si campiona la pianta ogni metro, a ogni
## quota: sopra ogni punto di una zona ci deve essere **una** faccia di sopra. Due
## lampeggiano, zero sono un buco.
func _i_pavimenti(arena: Node) -> void:
	var zone: Array = (arena.call("pianta") as Dictionary)["zone"]
	# La premessa (LEARNED.md § 19): la pianta ha davvero zone che si sovrappongono,
	# altrimenti la prova passerebbe senza aver provato niente.
	var coppie := 0
	for i in zone.size():
		for j in range(i + 1, zone.size()):
			if absf(float(zone[i]["quota"]) - float(zone[j]["quota"])) > 0.01:
				continue
			for pezzo in Geometry2D.intersect_polygons(_poligono(zone[i]), _poligono(zone[j])):
				if _area(pezzo) > 0.01:
					coppie += 1
					break
	_conta("la pianta ha zone sovrapposte alla stessa quota (la premessa)", coppie >= 4,
			"%d coppie" % coppie)

	# Le facce di sopra dei pavimenti cotti, per quota: triangoli orizzontali che si vedono dall'alto (il prodotto dei
	# lati punta in giù, lontano da chi guarda).
	var facce := {}
	for pezzo in _del_vestito(arena, true):
		var dati := pezzo.mesh.surface_get_arrays(0)
		var vertici: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
		var indici: PackedInt32Array = dati[Mesh.ARRAY_INDEX]
		for t in range(0, indici.size(), 3):
			var a := vertici[indici[t]]
			var b := vertici[indici[t + 1]]
			var c := vertici[indici[t + 2]]
			if absf(a.y - b.y) > 0.001 or absf(a.y - c.y) > 0.001:
				continue
			if (b - a).cross(c - a).y >= 0.0:
				continue
			var quota := snappedf(a.y, 0.01)
			if not facce.has(quota):
				facce[quota] = []
			(facce[quota] as Array).append([Vector2(a.x, a.z), Vector2(b.x, b.z), Vector2(c.x, c.z)])

	# Un metro di passo, spostato di 27 e di 63 centimetri: così nessun punto cade su un
	# bordo, né dritto né in diagonale. Erano un quarto e sei decimi finché la pianta
	# stava sui metri interi; a 80 × 80 (06/10/2026) i bordi stanno sui 5 cm, e un quarto
	# ci cadeva sopra.
	var doppi := 0
	var buchi := 0
	var punti := 0
	for indice in zone.size():
		var quota := snappedf(float(zone[indice]["quota"]), 0.01)
		# La pianta già ritagliata dalle rampe (tappa 10): dove una rampa passa sotto
		# un pavimento, lì il pavimento non c'è apposta.
		var pezzi: Array = arena.call("pezzi_della_zona", indice)
		var triangoli: Array = facce.get(quota, [])
		var x := -40.0 + 0.27
		while x < 40.0:
			var z := -40.0 + 0.63
			while z < 40.0:
				var p := Vector2(x, z)
				if pezzi.any(func(pezzo: PackedVector2Array) -> bool:
						return Geometry2D.is_point_in_polygon(p, pezzo)):
					punti += 1
					var sopra := 0
					for tri in triangoli:
						if Geometry2D.point_is_inside_triangle(p, tri[0], tri[1], tri[2]):
							sopra += 1
					if sopra == 0:
						buchi += 1
					elif sopra > 1:
						doppi += 1
				z += 1.0
			x += 1.0
	_conta("sopra ogni punto della pianta un pavimento solo, mai due nello stesso piano",
			doppi == 0, "%d punti con due pavimenti, su %d" % [doppi, punti])
	_conta("e nessun buco dove la pianta ha un pavimento", buchi == 0,
			"%d punti scoperti, su %d" % [buchi, punti])


## **La camera non esce dall'arena.** Dal telefono, il 04/10/2026: *«se sono attaccato
## ai bordi dell'arena e giro la visuale vedo il nero fuori dell'arena»*. La spalla della
## camera sta 85 cm a destra della testa: col muro a destra finiva dentro il muro, e il
## braccio — che cerca gli ostacoli partendo da lì — ignorava proprio quello. Il
## giocatore contro i quattro muri e nei quattro angoli, girato su otto direzioni: la
## camera abbastanza lontana dalle facce interne (±33 m) perché il piano vicino non ci
## entri, e raggiungibile dalla testa passando dalla spalla senza attraversare niente.
func _la_camera(arena: Node) -> void:
	# Gli angoli del piano vicino stanno a 11 cm dal centro della camera, sul telefono.
	const VICINO := 0.12
	var giocatore: Giocatore = arena.call("giocatore")
	var testa := giocatore.get("_testa") as Node3D
	var braccio := giocatore.get("_braccio") as Node3D
	var spazio := giocatore.get_world_3d().direct_space_state
	var prove := 0
	var spostati := 0
	var nel_muro := 0
	var fuori := 0
	var attraversa := 0
	var dove_attraversa := ""
	# Contro i muri, dove ci si può stare davvero: a ovest e a sud, lungo il muro, corre
	# una sponda bassa a mezzo metro dalla parete, e un punto messo lì nasce dentro la
	# sponda (la fisica lo spinge nell'intercapedine, dove nessuno può stare).
	# I perimetri hanno la faccia a ±40 dal 06/10/2026: i punti stanno alla stessa
	# distanza dal muro di prima.
	for dove in [Vector3(39.5, 0.4, 2.0), Vector3(-38.9, 0.4, 1.0), Vector3(2.0, 0.4, -39.5),
			Vector3(-3.0, 0.4, 39.1), Vector3(39.5, 0.4, -39.5), Vector3(-39.5, 0.4, -39.5),
			Vector3(39.5, 0.4, 39.5), Vector3(-39.5, 0.4, 39.5)]:
		for giro in range(0, 360, 45):
			giocatore.global_position = dove
			giocatore.velocity = Vector3.ZERO
			giocatore.punta(float(giro), -6.0)
			# Il braccio si allunga nella fisica, la spalla si cerca nel disegno.
			for i in 3:
				await physics_frame
				await process_frame
			prove += 1
			# Le premesse (LEARNED.md § 19): il giocatore sta dove l'ho messo, e senza
			# rimedio la spalla sarebbe finita oltre il muro.
			var scarto: Vector3 = giocatore.global_position - (dove as Vector3)
			if Vector2(scarto.x, scarto.z).length() > 0.1:
				spostati += 1
			var spalla := testa.global_transform * Vector3(Giocatore.SPALLA_TERZA, Giocatore.SOPRA_TERZA, 0.0)
			if absf(spalla.x) > 40.0 or absf(spalla.z) > 40.0:
				nel_muro += 1
			var c := giocatore.camera().global_position
			if absf(c.x) > 40.0 - VICINO or absf(c.z) > 40.0 - VICINO:
				fuori += 1
			for tratto in [[testa.global_position, braccio.global_position],
					[braccio.global_position, c]]:
				var domanda := PhysicsRayQueryParameters3D.create(tratto[0], tratto[1],
						Strati.SOLIDO, [giocatore.get_rid()])
				if not spazio.intersect_ray(domanda).is_empty():
					attraversa += 1
					dove_attraversa = "(da %s giro %d, tocca in %s)" % [dove, giro,
							spazio.intersect_ray(domanda)["position"]]
	_conta("il giocatore sta dove la prova lo mette (la premessa)", spostati == 0,
			"%d volte spostato su %d" % [spostati, prove])
	_conta("la prova mette davvero la spalla oltre il muro (la premessa)", nel_muro >= 8,
			"%d volte su %d" % [nel_muro, prove])
	_conta("addossati ai muri, la camera resta dentro e il piano vicino non tocca il muro",
			fuori == 0, "%d volte troppo vicina su %d" % [fuori, prove])
	_conta("e dalla testa alla spalla alla camera non si attraversa niente", attraversa == 0,
			"%d tratti su %d %s" % [attraversa, prove * 2, dove_attraversa])


## **Lo scatto della camera non sposta il tiro** (tappa 14, blocco E). Al colpo a segno il
## campo si stringe di due gradi e mezzo per un decimo di secondo. La mira parte dalla
## camera: lo stesso tiro, calcolato a camera ferma e nel colmo dello scatto, deve partire
## dallo stesso punto e andare nello stesso verso. La premessa: lo scatto c'è davvero.
func _lo_scatto_non_sposta_la_mira(arena: Node) -> void:
	var giocatore: Giocatore = arena.call("giocatore")
	giocatore.global_position = Vector3(2.0, 0.4, 20.0)
	giocatore.velocity = Vector3.ZERO
	giocatore.punta(30.0, -4.0)
	for i in 3:
		await physics_frame
		await process_frame
	giocatore.set_process(false)
	giocatore.set_physics_process(false)
	giocatore.set("_scossa", 0.0)
	giocatore.call("_aggiorna_camera", 0.0)
	var campo_fermo: float = giocatore.camera().fov
	var fermo: Array = giocatore.call("_soluzione_di_tiro")
	giocatore.set("_scossa", Giocatore.SCOSSA)
	giocatore.call("_aggiorna_camera", 0.0)
	var campo_scatto: float = giocatore.camera().fov
	var scatto: Array = giocatore.call("_soluzione_di_tiro")
	giocatore.set("_scossa", 0.0)
	giocatore.call("_aggiorna_camera", 0.0)
	giocatore.set_process(true)
	giocatore.set_physics_process(true)
	_conta("al colpo a segno il campo della camera si stringe (la premessa)",
			campo_fermo - campo_scatto > Giocatore.SCATTO_CAMPO * 0.5,
			"da %.1f a %.1f gradi" % [campo_fermo, campo_scatto])
	_conta("e lo stesso tiro parte dallo stesso punto e va nello stesso verso",
			(fermo[0] as Vector3).distance_to(scatto[0]) < 0.001
			and (fermo[1] as Vector3).angle_to(scatto[1]) < 0.0001,
			"partenza a %.3f m, verso a %.4f rad" % [(fermo[0] as Vector3).distance_to(scatto[0]),
			(fermo[1] as Vector3).angle_to(scatto[1])])


func _poligono(zona: Dictionary) -> PackedVector2Array:
	var fuori := PackedVector2Array()
	for p in zona["poligono"]:
		fuori.append(Vector2(float(p[0]), float(p[1])))
	return fuori


# ------------------------------------------------------------------ la resa

## **La risoluzione che si adatta** (tappa 9). Sul telefono non la si può provare
## da qui; la decisione sì. Dal 04/10/2026 (terza parte) si scende **guardando il
## lavoro**: se il gioco lavora meno di metà del fotogramma il limite è la scheda video
## e si scende; se lavora quasi tutto, non si tocca niente. E non si confrontano più
## due momenti di gioco (`LEARNED.md` § 53): si scende e basta, non si risale.
func _la_resa() -> void:
	var di_prima := root.scaling_3d_scale
	# Quanti gradini ci sono dalla partenza alla metà: i conti seguono le costanti, così
	# cambiare la scala di partenza non rompe la prova.
	var gradini := int(ceil((Resa.SCALA_TELEFONO - Resa.SCALA_MINIMA) / Resa.GRADINO - 0.001))

	# Il telefono del 04/10: 30 fotogrammi, e il gioco ne lavora 8 ms su 33.
	var resa := Resa.new()
	root.add_child(resa)
	root.scaling_3d_scale = Resa.SCALA_TELEFONO
	resa._decidi(30.0, 8.0)
	_conta("aspettando la scheda video la scena scende di un gradino",
			is_equal_approx(root.scaling_3d_scale, Resa.SCALA_TELEFONO - Resa.GRADINO),
			"%.2f" % root.scaling_3d_scale)
	for i in gradini + 2:
		resa._decidi(30.0, 8.0)
	_conta("e continua fino a metà, non oltre, anche se resta sotto la soglia", resa.ferma()
			and is_equal_approx(root.scaling_3d_scale, Resa.SCALA_MINIMA), "%.2f" % root.scaling_3d_scale)
	resa.queue_free()

	# Gli stessi 30 fotogrammi, ma il gioco ne lavora 30 ms: il limite è il calcolo, e
	# una scena sfocata non servirebbe. La controprova è la prova sopra: stessi
	# fotogrammi, lavoro corto, e si scende.
	resa = Resa.new()
	root.add_child(resa)
	root.scaling_3d_scale = Resa.SCALA_TELEFONO
	for i in gradini + 2:
		resa._decidi(30.0, 30.0)
	_conta("se il limite è il calcolo non si tocca niente", not resa.ferma()
			and is_equal_approx(root.scaling_3d_scale, Resa.SCALA_TELEFONO), "%.2f" % root.scaling_3d_scale)
	resa.queue_free()

	# Sceso un gradino, la scena si fa leggera: non si risale, perché tornerà pesante
	# appena ci si gira.
	resa = Resa.new()
	root.add_child(resa)
	root.scaling_3d_scale = Resa.SCALA_TELEFONO
	resa._decidi(30.0, 8.0)
	resa._decidi(60.0, 8.0)
	_conta("sopra la soglia si resta dove si è arrivati",
			is_equal_approx(root.scaling_3d_scale, Resa.SCALA_TELEFONO - Resa.GRADINO),
			"%.2f" % root.scaling_3d_scale)
	resa.queue_free()

	# La riga della partita del 04/10 mattina: un fotogramma da 17,4 secondi con la
	# pagina probabilmente ferma. Una finestra così non dice niente della scena.
	resa = Resa.new()
	root.add_child(resa)
	root.scaling_3d_scale = Resa.SCALA_TELEFONO
	resa._decidi(1.9, 2.0, 17416.0)
	_conta("una finestra con la pagina ferma non si giudica",
			is_equal_approx(root.scaling_3d_scale, Resa.SCALA_TELEFONO), "%.2f" % root.scaling_3d_scale)
	resa._decidi(1.9, 2.0)
	_conta("e senza il fotogramma lungo la stessa finestra farebbe scendere (controprova)",
			is_equal_approx(root.scaling_3d_scale, Resa.SCALA_TELEFONO - Resa.GRADINO),
			"%.2f" % root.scaling_3d_scale)
	resa.queue_free()

	resa = Resa.new()
	root.add_child(resa)
	root.scaling_3d_scale = Resa.SCALA_TELEFONO
	resa._decidi(59.0, 3.0)
	_conta("a 59 fotogrammi non si tocca niente",
			is_equal_approx(root.scaling_3d_scale, Resa.SCALA_TELEFONO) and not resa.ferma())
	resa.queue_free()
	# I giri veri, fotogramma per fotogramma (partita del 26/12/2026 sul PAESE: scesa due volte coi fermi della prima volta,
	# e i fotogrammi dopo erano gli stessi di prima). Un fermo isolato non è la scena che pesa.
	var a_sessanta := func(i: int) -> float: return 16.7
	for prova: Array in [
			["due secondi a 60 con tre fermi da 150 ms isolati non fanno scendere", a_sessanta, {20: 150.0, 45: 150.0, 70: 150.0}, false],
			["né con due fermi uno dopo l'altro, 145 e 111 ms", a_sessanta, {30: 145.0, 31: 111.0}, false],
			["né con tre fermi da 60 ms fra i salti di un fotogramma che il telefono fa sempre",
				func(i: int) -> float: return 33.3 if i % 9 == 0 else 16.7, {20: 60.0, 45: 60.0, 70: 60.0}, false],
			["metà fotogrammi a 16,7 e metà a 33 fanno scendere", func(i: int) -> float: return 33.3 if i % 2 else 16.7, {}, true],
			["22 ms fissi fanno scendere", func(i: int) -> float: return 22.0, {}, true],
			["22 ms fissi con un fermo in mezzo anche", func(i: int) -> float: return 22.0, {40: 150.0}, true],
			["e una scena che va a strappi, un fotogramma lungo ogni dieci, anche",
				func(i: int) -> float: return 70.0 if i % 10 == 0 else 16.7, {}, true]]:
		resa = Resa.new()
		root.add_child(resa)
		resa.set_process(false)
		resa.set_physics_process(false)
		root.scaling_3d_scale = Resa.SCALA_TELEFONO
		var passati := 0.0
		var i := 0
		while passati < Resa.GIRO * 1000.0:
			var ms: float = prova[2].get(i, prova[1].call(i))
			resa._segna(ms)
			passati += ms
			i += 1
		_conta(prova[0], prova[3] == not is_equal_approx(root.scaling_3d_scale, Resa.SCALA_TELEFONO),
				"%d fotogrammi, scala %.2f" % [i, root.scaling_3d_scale])
		resa.queue_free()
	# Fino al 26/12/2026 qui si vietava di partire sopra 0,65: erano i materiali di ottobre. Con la luce cotta
	# l'iPhone tiene 58-60 fotogrammi a nitidezza piena; quello che conta è scendere in fretta se una mappa pesa.
	_conta("se la mappa pesa si arriva alla scala minima in non più di dieci secondi",
			gradini * Resa.GIRO <= 10.0 + 0.001, "%d gradini da %.0f secondi" % [gradini, Resa.GIRO])
	root.scaling_3d_scale = di_prima
	await process_frame


## L'area di un contorno, con la formula dei lacci.
func _area(contorno: PackedVector2Array) -> float:
	var doppia := 0.0
	for i in contorno.size():
		var p := contorno[i]
		var q := contorno[(i + 1) % contorno.size()]
		doppia += p.x * q.y - q.x * p.y
	return absf(doppia) * 0.5


func _il_via(arena: Node) -> void:
	var scadenza := Time.get_ticks_msec() + 8000
	while Time.get_ticks_msec() < scadenza and float(arena.call("conto_alla_rovescia")) > 0.0:
		await process_frame
	await _aspetta(0.3)


func _aspetta(secondi: float) -> void:
	var fine := Time.get_ticks_msec() + int(secondi * 1000.0)
	while Time.get_ticks_msec() < fine:
		await physics_frame


func _conta(cosa: String, esito: bool, dettaglio := "") -> void:
	_prove += 1
	if esito:
		print("  ok   ", cosa)
	else:
		_errori += 1
		print("  NO   ", cosa, ("   (%s)" % dettaglio) if dettaglio != "" else "")
