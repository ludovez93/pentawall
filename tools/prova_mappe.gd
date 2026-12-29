extends SceneTree

## Collaudo delle mappe (tappa 17, blocco B): la scelta, il costruttore a posti, i pezzi uniti e
## la tabella di vista. Gira sulla **mappa finta** (`tools/finta/finta.json`, `Mappe.FINTA`): due
## posti, un'apertura, una rampa e una forma per tipo. Ogni prova di un'assenza ha la sua
## controprova.
##
## Uso:  godot --headless --path . -s tools/prova_mappe.gd [-- mappa=paese]
## Con una mappa a posti vera si rifanno su di lei i solidi, i pezzi uniti e la tabella; la scelta
## si prova sempre sulla finta.

const Cuoco := preload("res://tools/cuoci_vista.gd")
## Gli occhi a caso su cui si ricontrolla la tabella.
const OCCHI := 250

var _errori := 0
var _prove := 0
var _in_fondo := 0


func _initialize() -> void:
	Preferenze.segna_visto("benvenuto")
	_lavora()


func _lavora() -> void:
	var quale := Mappe.da_riga()
	if quale == "":
		quit(1)
		return
	if quale == Mappe.DI_SERIE:
		quale = "finta"
	# Un file suo: gli altri collaudi girano insieme, e quello del telefono non si tocca.
	Mappe.file = "user://mappa_prova_%d.cfg" % OS.get_process_id()
	_la_scelta()
	await _la_home()
	await _il_tocco_su_gioca()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Mappe.file))
	await _la_mappa_di_serie()
	Posti.registra = true
	Arena.mappa = quale
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	# La rete di cammino entra nella mappa di navigazione qualche giro di fisica dopo, e quanti dipende
	# dalla macchina: si aspetta che la mappa sia stata rifatta.
	var mappa := root.get_world_3d().navigation_map
	var giro := NavigationServer3D.map_get_iteration_id(mappa)
	root.add_child(arena)
	var scadenza := Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < scadenza and (NavigationServer3D.map_get_iteration_id(mappa) <= giro
			or NavigationServer3D.map_get_path(mappa, arena._dove_partenza(0), arena._dove_partenza(1), true).is_empty()):
		await physics_frame
	for i in 4:
		await process_frame
		await physics_frame
	_la_sonda(arena, quale)
	_i_solidi(arena)
	await _i_pezzi_uniti(arena)
	_i_vestiti_cotti(arena)
	await _il_cammino(arena)
	await _la_tabella(arena)
	Posti.registra = false
	_conta("le prove sono arrivate in fondo", _in_fondo == 10, "%d su 10" % _in_fondo)
	print("\n%d prove, %d errori" % [_prove, _errori])
	quit(1 if _errori > 0 else 0)


# ------------------------------------------------------------------ la scelta

func _la_scelta() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Mappe.file))
	_conta("niente file: si apre la mappa di serie", _rilegge() == "palestra", _rilegge())
	_scrivi("[mappa\nscelta=%%%")
	_conta("file rovinato: quella di serie", _rilegge() == "palestra", _rilegge())
	_scrivi("[mappa]\n\nscelta=7\n")
	_conta("un numero che non dice niente: quella di serie", _rilegge() == "palestra", _rilegge())
	_scrivi("[mappa]\n\nscelta=\"finta\"\n")
	_conta("la mappa finta non è nell'elenco: nel gioco non si apre nemmeno scritta nel file",
			_rilegge() == "palestra", _rilegge())
	# LA FIERA e LE TERRAZZE se ne sono andate (tappa 24): sul telefono di chi le aveva scelte c'è il castello grande, e il resto non si tocca.
	for tolta: String in Mappe.AL_POSTO_DI:
		_scrivi("[mappa]\n\nscelta=\"%s\"\nper_%d=\"%s\"\nper_%d=\"castello\"\n" % [tolta, Modalita.SCONTRO, tolta, Modalita.PALLA])
		_conta("chi aveva scelto «%s», che non c'è più, trova il castello grande" % tolta, Mappe.dati(tolta).is_empty() and _rilegge() == "castellone"
				and Mappe.per(Modalita.SCONTRO) == "castellone" and Mappe.per(Modalita.PALLA) == "castello" and Mappe.per(Modalita.GARA) == "palestra", _rilegge())
	for m in Mappe.elenco:
		if not Mappe.pronta(m["chiave"]):
			_scrivi("[mappa]\n\nscelta=\"%s\"\n" % m["chiave"])
			_conta("«%s» non ha ancora i suoi file: si apre quella di serie, e non compare" % m["nome"],
					_rilegge() == "palestra" and not Mappe.pronte().has(m["chiave"]), _rilegge())

	# La controprova: con la finta fra le mappe del gioco, la stessa riga nel file la apre.
	Mappe.elenco.append(Mappe.FINTA)
	_scrivi("[mappa]\n\nscelta=\"finta\"\n")
	_conta("controprova: una mappa dell'elenco coi suoi file si apre", _rilegge() == "finta", _rilegge())
	_conta("ma solo nello SCONTRO: gara e palla restano su quella di serie",
			Mappe.per(Modalita.SCONTRO) == "finta" and Mappe.per(Modalita.GARA) == "palestra"
			and Mappe.per(Modalita.PALLA) == "palestra")
	Mappe.scegli("palestra")
	_conta("scelta quella di serie, resta quella", _rilegge() == "palestra", _rilegge())
	Mappe.scegli("finta")
	_conta("la scelta resta sul telefono", _rilegge() == "finta", _rilegge())
	_conta("e si dice perché in GARA non vale", Mappe.ci_si_gioca("finta", Modalita.SCONTRO)
			and not Mappe.ci_si_gioca("finta", Modalita.GARA)
			and Mappe.perche_no("finta") == "Per ora qui si gioca solo lo Scontro.", Mappe.perche_no("finta"))
	Mappe.elenco.erase(Mappe.FINTA)
	_conta("tolta dall'elenco, chi l'aveva scelta torna a quella di serie", Mappe.scelta() == "palestra", Mappe.scelta())
	_in_fondo += 1


## Quello che leggerebbe il gioco appena aperto.
func _rilegge() -> String:
	Mappe._scelta = ""
	return Mappe.scelta()


func _scrivi(testo: String) -> void:
	var file := FileAccess.open(Mappe.file, FileAccess.WRITE)
	file.store_string(testo)
	file.close()


## La Home vera e l'arena che si prepara. I tocchi veri stanno in `prova_ingresso`.
func _la_home() -> void:
	var modalita_di_prima := Modalita.scelta()
	Modalita._scelta = Modalita.SCONTRO
	Mappe._scelta = "palestra"
	var porta: Ingresso = load("res://scenes/ingresso.tscn").instantiate()
	root.add_child(porta)
	await process_frame
	_conta("la Home mostra la mappa di serie", porta.home().mappa_mostrata() == "palestra", porta.home().mappa_mostrata())
	porta.queue_free()
	await process_frame

	Mappe.elenco.append(Mappe.FINTA)
	Mappe.scegli("finta")
	porta = load("res://scenes/ingresso.tscn").instantiate()
	root.add_child(porta)
	await process_frame
	_conta("scelta un'altra, la Home mostra quella", porta.home().mappa_mostrata() == "finta", porta.home().mappa_mostrata())
	_conta("e una mappa senza immagini ha quelle di serie", Visiera.immagine("riflesso_finta") == null
			and porta.home().muro == Visiera.immagine("stanza_" + Mappe.DI_SERIE) and porta.home().muro != null)
	_conta("e l'arena che si prepara è quella", Arena.mappa == "finta", Arena.mappa)
	var attesa := Time.get_ticks_msec()
	while porta.get("_arena_pronta") == null and Time.get_ticks_msec() - attesa < 60000:
		await process_frame
	var pronta: Node = porta.get("_arena_pronta")
	_conta("pronta dietro l'ingresso", pronta is Arena and (pronta as Arena).mappa_aperta() == "finta")
	porta.queue_free()
	await process_frame

	Modalita._scelta = Modalita.GARA
	porta = load("res://scenes/ingresso.tscn").instantiate()
	root.add_child(porta)
	await process_frame
	_conta("con la GARA si prepara quella di serie, anche se è scelta un'altra, e la Home la mostra",
			Arena.mappa == "palestra" and porta.home().mappa_mostrata() == "palestra", Arena.mappa)
	porta.queue_free()
	await process_frame
	Mappe.elenco.erase(Mappe.FINTA)
	Modalita._scelta = modalita_di_prima
	_in_fondo += 1


## Chi cambia modalità mentre l'arena si prepara e poi tocca GIOCA: cambia la mappa, l'arena si riprepara con la Home
## aperta, e la partita parte lo stesso. La controprova: senza GIOCA non parte da sola.
func _il_tocco_su_gioca() -> void:
	var modalita_di_prima := Modalita.scelta()
	Mappe.elenco.append(Mappe.FINTA)
	Mappe.scegli("finta")
	for toccato in [true, false]:
		Modalita._scelta = Modalita.SCONTRO
		change_scene_to_file("res://scenes/ingresso.tscn")
		var porta := await _la_scena_nuova()
		# A metà della preparazione, come un dito: nel primo fotogramma non tocca nessuno.
		for i in 12:
			await process_frame
		_conta("(la premessa: l'arena si sta ancora preparando)", porta.get("_arena_pronta") == null)
		porta.home().modo_scelto.emit(Modalita.GARA)
		if toccato:
			porta.home().gioca.emit()
		await process_frame
		_conta("la Home resta aperta: niente ricarica", current_scene == porta)
		var scadenza := Time.get_ticks_msec() + 60000
		while Time.get_ticks_msec() < scadenza and current_scene == porta and porta.get("_arena_pronta") == null:
			await process_frame
		if toccato:
			_conta("GARA e poi GIOCA mentre si prepara: la gara parte da sola sulla mappa di serie",
					current_scene is Arena and (current_scene as Arena).mappa_aperta() == Mappe.DI_SERIE
					and (current_scene as Arena).in_gara(), str(current_scene))
		else:
			_conta("controprova: senza GIOCA la Home resta lì, con l'arena pronta", current_scene == porta, str(current_scene))
		current_scene.queue_free()
		await process_frame
		await process_frame
	Modalita.scegli(modalita_di_prima)
	Mappe.elenco.erase(Mappe.FINTA)
	_in_fondo += 1


## La Home appena caricata.
func _la_scena_nuova() -> Ingresso:
	var scadenza := Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < scadenza and not (current_scene is Ingresso and (current_scene as Ingresso).home() != null):
		await process_frame
	return current_scene


## Chi non chiede niente ha la mappa di sempre, senza vista a celle.
func _la_mappa_di_serie() -> void:
	Arena.mappa = Mappe.DI_SERIE
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	await process_frame
	var sonda := Sonda.new()
	sonda.arena = arena
	arena.add_child(sonda)
	_conta("la sonda dice «mappa=palestra»", (sonda.riga() + "&").contains("&mappa=palestra&"), sonda.riga())
	_conta("la palestra non è a posti e non ha la vista a celle", not Posti.e_a_posti(arena.pianta())
			and arena.get_node_or_null("vista") == null)
	arena.queue_free()
	await process_frame
	await process_frame
	_in_fondo += 1


# ------------------------------------------------------------------ la mappa

func _la_sonda(arena: Arena, quale: String) -> void:
	var sonda := Sonda.new()
	sonda.arena = arena
	arena.add_child(sonda)
	_conta("la sonda dice la mappa", (sonda.riga() + "&").contains("&mappa=%s&" % quale), sonda.riga())
	sonda.queue_free()
	_in_fondo += 1


## Un solido per voce della pianta, e dove la pianta dice che c'è.
func _i_solidi(arena: Arena) -> void:
	var pianta := arena.pianta()
	for voce: Array in [["zona", "zone"], ["rampe", "rampe"], ["scivoli", "scivoli"], ["muro", "muri"],
			["rocce", "rocce"], ["soffitti", "soffitti"]]:
		var quanti := 0
		for corpo in arena.get_children():
			if corpo is StaticBody3D and corpo.has_meta(voce[0]):
				quanti += 1
		var attesi: int = (pianta.get(voce[1], []) as Array).size()
		_conta("%s: un solido per voce" % voce[1], quanti == attesi, "%d su %d" % [quanti, attesi])
	# Da sopra, in mezzo a ogni rampa e a ogni scivolo si trova il suo piano inclinato.
	var spazio := arena.get_world_3d().direct_space_state
	var storte := PackedStringArray()
	for voce in ["rampe", "scivoli"]:
		for r: Dictionary in pianta.get(voce, []):
			var s := Posti.cuneo(r)
			var mezzo := (s[0] + s[1] + s[2] + s[3]) * 0.25
			var urto := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(mezzo + Vector3.UP * 0.5,
					mezzo + Vector3.DOWN * 0.5, Strati.SOLIDO))
			var pende := rad_to_deg(acos(clampf((urto.get("normal", Vector3.DOWN) as Vector3).y, -1.0, 1.0)))
			var ripida := pende > 45.0
			if urto.is_empty() or absf((urto["position"] as Vector3).y - mezzo.y) > 0.02 or ripida != (voce == "scivoli"):
				storte.append("%s (%.0f gradi)" % [r["nome"], pende])
	_conta("rampe e scivoli sono dove dice la pianta: le rampe si salgono, gli scivoli no", storte.is_empty(),
			", ".join(storte))
	# Sotto un piano sospeso si passa: lungo ogni ponte c'è almeno un punto in cui un corpo in piedi
	# ci sta (sotto può esserci un riparo, o la ciambella che lo abbraccia).
	var bassi := PackedStringArray()
	for p: Dictionary in pianta.get("ponti", []):
		var passa := false
		for k in range(1, 10):
			var qui := Posti._punto2(p["da"]).lerp(Posti._punto2(p["a"]), k / 10.0)
			var sotto := Vector3(qui.x, float(p["quota"]) - 0.7, qui.y)
			var giu := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(sotto, sotto + Vector3.DOWN * 12.0, Strati.SOLIDO))
			passa = passa or (not giu.is_empty() and sotto.y - (giu["position"] as Vector3).y > Giocatore.ALTEZZA_CORPO + 0.3)
		if not passa:
			bassi.append(String(p["nome"]))
	_conta("sotto i ponti si passa", bassi.is_empty(), ", ".join(bassi))
	_in_fondo += 1


## **Pochi pezzi per posto, e ogni sponda resta sé stessa.**
func _i_pezzi_uniti(arena: Arena) -> void:
	var per_gruppo := {}
	for nodo in arena.get_children():
		if nodo is MeshInstance3D and nodo.has_meta(Posti.GRUPPO):
			per_gruppo[nodo.get_meta(Posti.GRUPPO)] = int(per_gruppo.get(nodo.get_meta(Posti.GRUPPO), 0)) + 1
	var troppi := PackedStringArray()
	for g in per_gruppo:
		if int(per_gruppo[g]) > 6:
			troppi.append("%s %d" % [g, per_gruppo[g]])
	if AltoLivello.c_e(arena.mappa_aperta()):
		_i_pezzi_del_castello(arena, per_gruppo)
	else:
		_conta("al massimo sei pezzi per posto: muri, tre fasce di pavimenti, sponde, cornici", troppi.is_empty()
				and per_gruppo.size() >= 2, str(per_gruppo))
	var con_la_mesh := 0
	for gruppo in [Muratura.GRUPPO_MURI, Muratura.GRUPPO_SPONDE, Apertura.GRUPPO_OGGETTI]:
		for corpo in get_nodes_in_group(gruppo):
			if arena.is_ancestor_of(corpo) and not corpo.find_children("*", "MeshInstance3D", true, false).is_empty():
				con_la_mesh += 1
	_conta("nessun solido si porta dietro un pezzo suo", con_la_mesh == 0, "%d" % con_la_mesh)

	# Ogni sponda è ancora un corpo suo: un dardo tirato in faccia a ognuna rimbalza su di lei.
	var pianta := arena.pianta()
	var spazio := arena.get_world_3d().direct_space_state
	var toccate := {}
	var storte := PackedStringArray()
	for s: Dictionary in pianta["sponde"]:
		var dove := Vector3(float(s["centro"][0]), float(s["quota"]), float(s["centro"][1]))
		var fuori := Basis.from_euler(arena._giro_sponda(s) * (PI / 180.0)).z
		var presa: Object = null
		for verso in [1.0, -1.0]:
			var tratti := Balistica.traiettoria(spazio, dove + fuori * verso * 1.2, -fuori * verso, 6.0, 1, [])
			if tratti.size() > 1 and (tratti[0] as Balistica.Tratto).corpo is Node \
					and ((tratti[0] as Balistica.Tratto).corpo as Node).is_in_group(Muratura.GRUPPO_SPONDE):
				presa = (tratti[0] as Balistica.Tratto).corpo
		if presa == null or toccate.has(presa) or (presa as Node3D).global_position.distance_to(dove) > 0.01:
			storte.append(String(s["nome"]))
		toccate[presa] = true
	_conta("ogni sponda è un corpo suo, e il dardo ci rimbalza", storte.is_empty()
			and toccate.size() == (pianta["sponde"] as Array).size(), ", ".join(storte))
	await process_frame
	_in_fondo += 1


## **Il castello non è a posti ma a isolati** (`AltoLivello`): i pezzi grezzi non ci sono più, e quelli suoi si contano dove si gioca.
## Il telefono ne regge 200 in tutto: qui si contano i suoi, senza chi corre, guardando in otto direzioni da ogni partenza, da ogni porta e dalle mura.
const PEZZI_DAVANTI := 170

func _i_pezzi_del_castello(arena: Arena, grezzi: Dictionary) -> void:
	_conta("vestito il castello, di grezzo non resta un pezzo", grezzi.is_empty(), str(grezzi))
	var alto := arena.get_node("alto livello") as AltoLivello
	var vista := alto.get_node("vista") as AltoLivelloVista
	var pezzi: Array = (alto._fisse + alto._sparse + alto._semplici).filter(func(p: GeometryInstance3D) -> bool: return p != null)
	var camera := Camera3D.new()
	camera.fov = arena.giocatore().camera().fov
	camera.far = arena.giocatore().camera().far
	root.add_child(camera)
	var occhi: Array[Vector3] = []
	for i in (arena.pianta()["partenze"] as Array).size():
		occhi.append(arena._dove_partenza(i) + Vector3.UP * 2.2)
	for porta: Dictionary in arena.pianta().get("porte", []): # il castello grande non ne ha: ci si gioca solo lo SCONTRO
		var davanti := Posti._punto2(porta["bocca"]) + Posti._punto2(porta["verso"]) * 3.0
		occhi.append(Vector3(davanti.x, float(porta["quota"]) + 2.2, davanti.y))
	# E da lassù: in cima a ogni scala che porta sulle mura.
	for r: Dictionary in arena.pianta()["rampe"]:
		var cima := maxf(float(r["quota_da"]), float(r["quota_a"]))
		if cima > 4.0 and not bool(r.get("gronda", false)):
			var su := Posti._punto2(r["da"] if float(r["quota_da"]) > float(r["quota_a"]) else r["a"])
			occhi.append(Vector3(su.x, cima + 2.2, su.y))
	var peggio := [0, ""]
	for occhio in occhi:
		for giro in 8:
			camera.global_transform = Transform3D(Basis(Vector3.UP, giro * PI / 4.0), occhio)
			var piani := camera.get_frustum()
			var quanti := 0
			# Solo gli accesi da qui, con la scatola che portano adesso (`AltoLivelloVista`).
			vista.aggiorna(camera)
			alto._erbe.aggiorna(occhio)
			for p: GeometryInstance3D in pezzi:
				if p.layers == 0 or not p.visible:
					continue
				var scatola := p.global_transform * (p.custom_aabb if p.custom_aabb.has_volume() else p.get_aabb())
				if p.visibility_range_end > 0.0 and scatola.get_center().distance_to(occhio) > p.visibility_range_end:
					continue
				quanti += int(piani.all(func(piano: Plane) -> bool: return not piano.is_point_over(scatola.get_support(-piano.normal))))
			if quanti > peggio[0]:
				peggio = [quanti, "da %s, giro %d" % [occhio, giro * 45]]
	camera.queue_free()
	_conta("da dove si gioca non più di %d pezzi del castello davanti" % PEZZI_DAVANTI, peggio[0] > 20 and peggio[0] <= PEZZI_DAVANTI, str(peggio))
	print("         il castello: %d pezzi in tutto, al massimo %d davanti (%s)" % [pezzi.size(), peggio[0], peggio[1]])


## **I posti col vestito cotto** (`Vestito`, tappa 18): c'è tutto, non resta niente di grezzo sotto, e dove
## si sta in piedi quello che si vede sta sulla sua collisione. La controprova: con un'altra impronta il
## vestito si scarta, e il posto torna grezzo.
func _i_vestiti_cotti(arena: Arena) -> void:
	var posti: Array = arena.pianta()["posti"]
	var mappa := arena.mappa_aperta()
	var vestiti := Vestito.della_mappa(mappa, posti)
	var sul_disco := (posti.map(func(p: Dictionary) -> String: return p["nome"]) + [Vestito.FUORI]).filter(
			func(nome: String) -> bool: return ResourceLoader.exists(Vestito.percorso(mappa, nome))).size()
	_conta("i vestiti cotti sono della pianta di oggi", vestiti.size() == sul_disco, "%d buoni su %d: si ricuociono" % [vestiti.size(), sul_disco])
	var stampi := VestitoStampi.della_mappa(mappa)
	if stampi != null:
		var restano := PackedStringArray()
		for nodo in arena.get_children():
			if nodo is MeshInstance3D and (nodo as MeshInstance3D).mesh != null and nodo.is_in_group(Giocattolo.GRUPPO) \
					and not (nodo as MeshInstance3D).mesh.has_meta(Vestito.COTTO):
				restano.append(nodo.name)
		_conta("il vestito a stampi copre tutti i posti, e sotto non resta niente di grezzo", restano.is_empty()
				and stampi.posti.size() == posti.size(), "%d posti, resta %s" % [stampi.posti.size(), ", ".join(restano.slice(0, 6))])
	var spazio := arena.get_world_3d().direct_space_state
	var raggio := PhysicsRayQueryParameters3D.new()
	raggio.collision_mask = Strati.SOLIDO
	# Un metro sopra si può essere già dentro il solido (lo zoccolo di un sasso, il piede di una palla accesa): il raggio
	# deve dirlo, o lo salta e trova il pavimento.
	raggio.hit_from_inside = true
	# Il pubblico siede sopra la gradinata, e la cresta delle pareti di roccia sale sopra il muro del recinto: è roba da
	# guardare, a otto metri o in mezzo alla folla. Il filo di una sponda è largo un dito.
	var da_guardare := (arena.pianta()["muri"] as Array).filter(func(m: Dictionary) -> bool:
			return m["tipo"] in ["gradinata", "roccia"] and Posti.resta_pieno(m)).map(func(m: Dictionary) -> String: return m["nome"])
	da_guardare.append_array((arena.pianta()["sponde"] as Array).map(func(s: Dictionary) -> String: return s["nome"]))
	# I pavimenti di un paese sono lastre larghe: pochi triangoli, e bastano pochi punti.
	var paese: bool = arena.pianta().get("vestito", "") == "paese"
	var scale := {}
	for r: Dictionary in arena.pianta()["rampe"]:
		scale[r["nome"]] = r
	var pavimenti := (arena.pianta()["zone"] as Array).map(func(z: Dictionary) -> String: return z["nome"])
	for v in vestiti:
		if v.posto == Vestito.FUORI:
			continue
		var grezzi := PackedStringArray()
		for nodo in arena.get_children():
			if nodo is MeshInstance3D and nodo.get_meta(Posti.GRUPPO, "") == v.posto and not (nodo as MeshInstance3D).mesh.has_meta(Vestito.COTTO):
				grezzi.append(nodo.name)
		_conta("%s è tutto cotto: sotto non resta niente di grezzo" % v.posto, grezzi.is_empty(), ", ".join(grezzi))
		# Le facce in su, da un metro sopra: il solido si incontra alla stessa quota. Le palline della vasca
		# si attraversano; le palle in cima ai piloni, il rotondo degli archi e l'orlo di un ponte, che sta fuori dal
		# suo piano e un filo sotto, non hanno chi ci sale.
		var alte := PackedStringArray()
		var guardate := 0
		for dati in v.pezzi:
			if dati["gruppo"] != v.posto or dati["strato"] == "fronde":
				continue
			var mesh := ArrayMesh.new()
			mesh.set("_surfaces", [dati["superficie"]])
			var arrays := mesh.surface_get_arrays(0)
			var punti: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			# Il paese simil-reale non porta le normali: la faccia dice da sola da che parte guarda.
			var normali := PackedVector3Array() if arrays[Mesh.ARRAY_NORMAL] == null else arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array
			var indici: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for e in (dati["nomi"] as PackedStringArray).size():
				var nome: String = dati["nomi"][e]
				if nome.contains("pilone") or nome.contains(", la vasca ") or nome.begins_with("arco ") \
						or nome.begins_with("orlo ") or da_guardare.has(nome):
					continue
				# In un paese vero (tappa 19) si sta in piedi sui pavimenti e sulle scale: tegole, davanzali, merce sui banchi
				# e cappelli dei muretti stanno un dito sopra il loro solido, e non sono piani.
				if dati["strato"] == "paese" and not scale.has(nome) and not pavimenti.has(nome) \
						and not nome.begins_with("selciato ") and not nome.begins_with("erba "):
					continue
				for i in range(dati["da"][e], dati["a"][e], 7):
					# Un dito verso il mezzo del suo triangolo: sul filo di un bordo il raggio passa di fianco al solido.
					var tre := i - (i - int(dati["da"][e])) % 3
					var p := punti[indici[i]].move_toward((punti[indici[tre]] + punti[indici[tre + 1]] + punti[indici[tre + 2]]) / 3.0, 0.03)
					var su := normali[indici[i]].y if not normali.is_empty() else (punti[indici[tre + 2]] - punti[indici[tre]]).cross(
							punti[indici[tre + 1]] - punti[indici[tre]]).normalized().y
					if su < 0.9:
						continue
					# I cosciali di una scala salgono sopra i gradini: lì non si mette un piede.
					if paese and scale.has(nome) and _di_fianco(scale[nome], p):
						continue
					raggio.from = p + Vector3.UP * 1.0
					raggio.to = p + Vector3.DOWN * 0.6
					var urto := spazio.intersect_ray(raggio)
					guardate += 1
					# Più in alto di mezzo metro sopra c'è un'altra cosa (un parapetto sopra il bordo): non è la sua cima.
					if urto.is_empty() or (urto["position"] as Vector3).y > p.y + 0.5:
						continue
					if p.y - (urto["position"] as Vector3).y > 0.05:
						alte.append("%s in %s, %.0f cm" % [nome, p.snappedf(0.1), 100.0 * (p.y - (urto["position"] as Vector3).y)])
		_conta("%s: dove si sta in piedi il gonfio non sale sopra la collisione" % v.posto, guardate > (30 if paese else 200) and alte.is_empty(),
				"%d su %d, per esempio %s" % [alte.size(), guardate, ", ".join(alte.slice(0, 4))])
	if not vestiti.is_empty():
		var buona := vestiti[0].impronta
		vestiti[0].impronta = "un'altra"
		_conta("controprova: un vestito di un'altra pianta si scarta, e il posto resta grezzo (qui sopra l'avviso)",
				Vestito.della_mappa(mappa, posti).size() == vestiti.size() - 1)
		vestiti[0].impronta = buona
	_in_fondo += 1


## Se un punto sta sul bordo di una rampa, negli ultimi trenta centimetri della sua larghezza.
func _di_fianco(rampa: Dictionary, p: Vector3) -> bool:
	var da := Posti._punto2(rampa["da"])
	var lungo := (Posti._punto2(rampa["a"]) - da).normalized()
	return absf(lungo.cross(Vector2(p.x, p.z) - da)) > float(rampa["larghezza"]) * 0.5 - 0.3


## La rete di cammino: da ogni ricomparsa a ogni altra, e nessuna strada verso fuori.
func _il_cammino(arena: Arena) -> void:
	var scheda: Variant = JSON.parse_string(FileAccess.get_file_as_string(Mappe.impronta(arena.mappa_aperta())))
	_conta("la rete è cotta dalla pianta di oggi", scheda is Dictionary
			and scheda["impronta"] == FileAccess.get_sha256(Mappe.pianta(arena.mappa_aperta())), "rilancia tools/cuoci_percorsi.gd")
	var mappa := arena.get_world_3d().navigation_map
	var posti: Array = arena.get("_rinascite")
	var rotte := PackedStringArray()
	for i in posti.size():
		var a: Vector3 = posti[i]["dove"]
		if not _ci_si_arriva(mappa, posti[0]["dove"], a) or not _ci_si_arriva(mappa, a, posti[0]["dove"]):
			rotte.append("%d in %s" % [i, a])
	_conta("a piedi si va e si torna da tutti i %d posti in cui si ricompare" % posti.size(), rotte.is_empty(), ", ".join(rotte))
	# E da dove ci si vuole andare: ogni sfera, e di qua e di là di ogni ponte passandoci sopra. Una
	# bocca stretta fra due paletti lasciava fuori un'isola intera, e non se ne accorgeva nessuno.
	var chiusi := PackedStringArray()
	for s: Dictionary in arena.sfere_della_pianta():
		if not _ci_si_arriva(mappa, posti[0]["dove"], s["dove"]):
			chiusi.append("la sfera in %s" % s["dove"])
	for p: Dictionary in arena.pianta().get("ponti", []):
		var da := Vector3(float(p["da"][0]), float(p["quota"]), float(p["da"][1]))
		var a := Vector3(float(p["a"][0]), float(p["quota"]), float(p["a"][1]))
		if _lunga(mappa, da, a) > da.distance_to(a) + 4.0:
			chiusi.append(String(p["nome"]))
	_conta("si arriva a ogni sfera, e ogni ponte si passa", chiusi.is_empty(), ", ".join(chiusi))
	_conta("controprova: fuori dal recinto non ci si arriva", not _ci_si_arriva(mappa, posti[0]["dove"],
			Vector3(0, 0.4, float(arena.pianta()["misura"]["profondita"]) * 0.5 + 8.0)))
	# Scivoli e cadute: passaggi a senso unico in discesa, e la strada ci passa davvero.
	var discese := arena.find_children("*", "NavigationLink3D", true, false)
	var scivoli := discese.filter(func(l: Node) -> bool: return l.get_meta(&"discesa") == "scivolo").size()
	var attesi := (arena.pianta().get("scivoli", []) as Array).size()
	_conta("ogni scivolo è un passaggio, e le cadute anche", scivoli == attesi and (discese.size() > scivoli
			or (arena.pianta().get("cadute", []) as Array).is_empty()), "%d scivoli su %d, %d cadute" % [scivoli, attesi,
			discese.size() - scivoli])
	var saltate := PackedStringArray()
	for l: NavigationLink3D in discese:
		var dritta := l.start_position.distance_to(l.end_position)
		if l.bidirectional or l.start_position.y <= l.end_position.y \
				or _lunga(mappa, l.start_position, l.end_position) > dritta + 3.0:
			saltate.append("%s in %s, %.0f metri invece di %.0f" % [l.get_meta(&"discesa"), l.start_position,
					_lunga(mappa, l.start_position, l.end_position), dritta])
	_conta("sono a senso unico, e in giù la strada prende tutti e %d" % discese.size(), saltate.is_empty(), ", ".join(saltate))
	_in_fondo += 1


## Quanto è lunga la strada; infinita se non arriva.
func _lunga(mappa: RID, da: Vector3, a: Vector3) -> float:
	var strada := NavigationServer3D.map_get_path(mappa, da, a, true)
	if strada.is_empty() or strada[-1].distance_to(a) > 1.5:
		return INF
	var metri := 0.0
	for i in strada.size() - 1:
		metri += strada[i].distance_to(strada[i + 1])
	return metri


func _ci_si_arriva(mappa: RID, da: Vector3, a: Vector3) -> bool:
	var strada := NavigationServer3D.map_get_path(mappa, da, a, true)
	return not strada.is_empty() and strada[-1].distance_to(a) < 1.5


## **La tabella**: da camere a caso, messe come le mette il gioco, tutto quello che si vede è
## acceso. E accende davvero solo quello: da qualche parte un posto intero è spento.
func _la_tabella(arena: Arena) -> void:
	var viste := Vista.di(arena)
	_conta("la mappa ha la sua tabella, cotta dalla pianta di oggi", not viste.is_empty(), "rilancia tools/cuoci_vista.gd")
	if viste.is_empty():
		return
	for vista in viste:
		vista.set_process(false)
	var gruppi := {}
	for nodo in arena.find_children("*", "", true, false):
		if nodo.has_meta(Posti.GRUPPO):
			gruppi[String(nodo.get_meta(Posti.GRUPPO))] = true
	var tabella: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Mappe.vista(arena.mappa_aperta())))
	# Una mappa a isolati ha la tabella a parti, una `Vista` ciascuna: i gruppi noti sono quelli di tutte.
	var parti: Array = tabella.get("parti", [tabella])
	var noti: Array = []
	for parte: Dictionary in parti:
		noti.append_array(parte["gruppi"])
	# Al castello i posti li veste `AltoLivello`, che si disegna tutto (il cortile è aperto): nella scena restano i gruppi delle cose.
	var posti: Array = arena.pianta()["posti"].map(func(p: Dictionary) -> String: return p["nome"])
	var vestito := AltoLivello.c_e(arena.mappa_aperta())
	var in_piu := noti.filter(func(g: String) -> bool: return not gruppi.has(g) and not (vestito and (posti.has(g) or g.begins_with("tetto "))))
	_conta("conosce tutti i gruppi della scena, e solo quelli", in_piu.is_empty() and noti.size() > 0
			and gruppi.keys().all(func(g: String) -> bool: return noti.has(g)), "%d su %d, in più %s" % [noti.size(), gruppi.size(), in_piu])

	# Altri tiri a caso da quelli di chi cuoce, o si rivedrebbero le stesse camere.
	var caso := RandomNumberGenerator.new()
	caso.seed = 25
	var occhi := Cuoco.camere_a_caso(arena, OCCHI, caso)
	# In una mappa a isolati un posto non è un gruppo: valgono i primi isolati.
	var chi_si_spegne := posti
	if vestito:
		chi_si_spegne = gruppi.keys()
	elif not parti[0]["gruppi"].has(chi_si_spegne[0]):
		chi_si_spegne = (parti[0]["gruppi"] as Array).slice(0, 8)
	# Una mappa a stampi si controlla a immagini (sotto): qui resta la controprova, e per quella bastano le camere più vicine
	# agli isolati che si spengono. Guardarle tutte, duecento isolati alla volta, erano cinque minuti.
	var a_stampi := VestitoStampi.della_mappa(arena.mappa_aperta()) != null
	if a_stampi:
		var qui := Vector3.ZERO
		for nodo in arena.get_children():
			if nodo is MeshInstance3D and String(nodo.get_meta(Posti.GRUPPO, "")) == chi_si_spegne[0]:
				qui = (nodo as MeshInstance3D).get_aabb().get_center()
		var in_fila := Array(occhi)
		in_fila.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(qui) < b.distance_squared_to(qui))
		occhi = PackedVector3Array(in_fila.slice(0, 12))
	# Come la vede chi la cuoce: ripari, segni e archi non coprono, i pavimenti hanno il loro strato.
	Cuoco.strati_per_guardare(arena)
	await physics_frame
	var elementi := Cuoco.elementi_da_vedere(arena, 0.1)
	for e in elementi:
		var maschere := PackedInt64Array()
		for parte: Dictionary in parti:
			var maschera := 0
			for g: String in e["gruppi"]:
				if (parte["gruppi"] as Array).has(g):
					maschera |= 1 << (parte["gruppi"] as Array).find(g)
			maschere.append(maschera)
		e["maschere"] = maschere
	var manca := _mancano(arena, viste, elementi, occhi)
	# Una mappa a stampi ha la tabella cotta sulle forme vere, e i solidi (qui sotto si guarda attraverso quelli) coprono meno: i
	# suoi tetti sono scatole a gradini. Il suo controllo è a immagini, con la tabella e senza: `tools/prova_vista_stampi.gd`.
	if not a_stampi:
		_conta("da %d camere a caso tutto quello che si vede è acceso" % occhi.size(), manca[0] == 0,
				"%d mancanze, la prima: %s" % [manca[0], manca[1]])
	# Si cerca in tutte le celle, non nelle camere a caso: sulla mappa alta sono due celle su cento, e a
	# prenderne una con 250 tiri era fortuna.
	var spenti := {}
	var vista := viste[0]
	for x in vista._quante.x:
		for y in vista._quante.y:
			for z in vista._quante.z:
				var occhio := vista._da + vista._passo * (Vector3(x, y, z) + Vector3.ONE * 0.5)
				var qui := vista.da_qui(occhio)
				for nome: String in chi_si_spegne:
					if qui & (1 << (parti[0]["gruppi"] as Array).find(nome)) == 0:
						spenti[nome] = occhio
	_conta("e da qualche parte un posto intero è spento", not spenti.is_empty(), "si vede tutto da dappertutto")
	print("         posti spenti da qualche camera: %s" % str(spenti))

	# Il primo posto spento davvero: i suoi pezzi non si disegnano, i solidi e i corpi restano.
	if not spenti.is_empty():
		var chi: String = spenti.keys()[0]
		vista.aggiorna(spenti[chi])
		var suoi := arena.get_children().filter(func(n: Node) -> bool:
				return n is MeshInstance3D and String(n.get_meta(Posti.GRUPPO, "")) == chi)
		if vestito:
			suoi = vista._pezzi[(parti[0]["gruppi"] as Array).find(chi)]
		_conta("i suoi pezzi sono fuori dal disegno, senza toccare «visible»", suoi.size() > 0
				and suoi.all(func(m: VisualInstance3D) -> bool: return m.layers == 0 and (m.visible or vestito)))
		var corpi := arena.giocatore().find_children("*", "VisualInstance3D", true, false)
		_conta("chi gioca c'è tutto", corpi.all(func(v: VisualInstance3D) -> bool: return v.layers != 0))
		vista.aggiorna(Vector3(0, 500, 0))
		_conta("fuori dalle celle si disegna tutto", suoi.all(func(m: VisualInstance3D) -> bool: return m.layers == 1))

	# La controprova: una tabella che si dimentica un posto, lo stesso controllo la boccia.
	var buoni := vista._insiemi.duplicate()
	var piani := vista._piani.duplicate()
	for i in vista._insiemi.size():
		vista._insiemi[i] &= ~(1 << (parti[0]["gruppi"] as Array).find(chi_si_spegne[0]))
	for k in chi_si_spegne.size() if not piani.is_empty() else 0:
		for i in vista._piano:
			vista._piani[vista._piano * ((parti[0]["gruppi"] as Array).find(chi_si_spegne[k]) + 1) + i] = 0
	_conta("controprova: con una tabella che dimentica un posto il controllo se ne accorge",
			int(_mancano(arena, viste, elementi, occhi)[0]) > int(manca[0]))
	vista._insiemi.assign(buoni)
	vista._piani = piani

	# E una tabella di un'altra pianta non si usa.
	var altra := Node.new()
	root.add_child(altra)
	Vista.accendi(altra, Mappe.vista(arena.mappa_aperta()), Mappe.pianta(Mappe.DI_SERIE))
	_conta("una tabella cotta su un'altra pianta si scarta: si disegna tutto", altra.get_child_count() == 0)
	altra.queue_free()
	_in_fondo += 1


func _mancano(arena: Arena, viste: Array[Vista], elementi: Array[Dictionary], occhi: PackedVector3Array) -> Array:
	var spazio := arena.get_world_3d().direct_space_state
	var lontano := PhysicsRayQueryParameters3D.new()
	var vicino := PhysicsRayQueryParameters3D.new()
	lontano.collision_mask = Strati.SOLIDO
	vicino.collision_mask = Cuoco.PAVIMENTI
	var quante := 0
	var prima := ""
	var chi := {}
	for occhio in occhi:
		var accesi := PackedInt64Array()
		for vista in viste:
			accesi.append(vista.da_qui(occhio))
		for e in elementi:
			var acceso := false
			for k in accesi.size():
				acceso = acceso or accesi[k] & e["maschere"][k] != 0
			if acceso:
				continue
			var punti: PackedVector3Array = e["punti"]
			var normali: PackedVector3Array = e["normali"]
			for i in punti.size():
				if (occhio - punti[i]).dot(normali[i]) > 0.0 and Cuoco.libero(spazio, lontano, vicino, occhio, punti[i]):
					quante += 1
					chi[e["nome"]] = int(chi.get(e["nome"], 0)) + 1
					if prima == "":
						prima = "«%s» in %s, dalla camera in %s" % [e["nome"], punti[i], occhio]
					break
	return [quante, "%s; %s" % [prima, chi]]


# ------------------------------------------------------------------ esito

func _conta(cosa: String, esito: bool, dettaglio := "") -> void:
	_prove += 1
	if esito:
		print("  ok   ", cosa)
	else:
		_errori += 1
		print("  NO   ", cosa, ("   (%s)" % dettaglio) if dettaglio != "" else "")
