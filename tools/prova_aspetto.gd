extends SceneTree

## Collaudo dell'aspetto: il PARCO GONFIABILE (tappa 10, blocchi C e D; tappa 11, C2). Dalla
## tappa 17 (25/12/2026) è l'unico: le altre sei varianti se ne sono andate.
##
## Un pezzo che non nasce o un gruppo rinominato non danno errori: l'arena si apre a metà, e
## se ne accorge chi gioca. Qui si costruisce e si guarda che ci sia tutto quello che la fa.
## In più il criterio del blocco D: **ogni modulo copre la sua scatola**. Quello che si vede
## e quello che ferma il dardo devono coincidere entro pochi centimetri, o un dardo si ferma
## nel vuoto davanti a un muro, o ci entra dentro. E **niente facce doppie**
## (`tools/facce_doppie.gd`): due facce nello stesso piano, di colori diversi, lampeggiano.
##
## E **chi aveva salvato una variante che non c'è più apre il GONFIABILE**: il file della
## scelta è rimasto sui telefoni, con dentro un numero da 0 a 6.
##
## Uso:  godot --headless --path . -s tools/prova_aspetto.gd

const FacceDoppie := preload("res://tools/facce_doppie.gd")

## Di quanto il pezzo che si vede può stare davanti alla scatola (cuscini, montanti e
## cappelli sporgono di `Giocattolo.SPORGE`) e dietro (niente: un dardo che si ferma
## nel vuoto si vede).
const DAVANTI := 0.06
const DIETRO := 0.01

var _errori := 0
var _prove := 0
## Il posto libero da cui parte un raggio: dieci centimetri tutt'intorno.
var _palla := _sfera(0.1)


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	await _i_telefoni_di_prima()
	var arena := await _apri()
	_guarda(arena)
	_copre_le_scatole(arena)
	_niente_facce_doppie(arena)
	_i_piani_sono_interi(arena)
	_le_ombre_sono_di_questa_pianta(arena)
	await _la_festa_del_podio(arena)
	arena.queue_free()
	await process_frame
	print("\n%d prove, %d errori" % [_prove, _errori])
	quit(1 if _errori > 0 else 0)


func _apri() -> Node3D:
	var arena: Node3D = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	for i in 3:
		await process_frame
	for i in 2:
		await physics_frame
	return arena


## **I telefoni che avevano salvato una variante.** Fino al 25/12/2026 la scelta stava in
## `user://aspetto.cfg` (`variante=` da 0 a 6, `giro=`): il gioco non lo legge più, ma il
## file resta sui telefoni. Si scrive il file di allora, con ogni numero, coi due giri, fuori
## misura e rovinato, si apre l'arena vera e si guarda che sia il GONFIABILE. Sul codice di
## prima la stessa prova dava rosso sei volte su sette (25/12/2026).
const SCELTA_DI_PRIMA := "user://aspetto.cfg"


func _i_telefoni_di_prima() -> void:
	var c_era := FileAccess.file_exists(SCELTA_DI_PRIMA)
	var di_prima := FileAccess.get_file_as_bytes(SCELTA_DI_PRIMA) if c_era else PackedByteArray()
	var casi := {}
	for variante in 7:
		casi["la variante %d" % variante] = "[aspetto]\n\nvariante=%d\ngiro=1\n" % variante
	casi["la variante 4 di ottobre, senza giro"] = "[aspetto]\n\nvariante=4\n"
	casi["un numero che non è mai esistito"] = "[aspetto]\n\nvariante=99\ngiro=7\n"
	casi["un file rovinato"] = "[aspe\u0001tto\nvariante===\"PISTA\n]]giro"
	casi["un file vuoto"] = ""
	for caso: String in casi:
		var file := FileAccess.open(SCELTA_DI_PRIMA, FileAccess.WRITE)
		file.store_string(casi[caso])
		file.close()
		var arena := await _apri()
		var manca := _che_cosa_manca(arena)
		_conta("un telefono che aveva salvato %s apre il GONFIABILE" % caso, manca == "", manca)
		arena.queue_free()
		await process_frame
	if c_era:
		var file := FileAccess.open(SCELTA_DI_PRIMA, FileAccess.WRITE)
		file.store_buffer(di_prima)
		file.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SCELTA_DI_PRIMA))


## Quello che distingue il GONFIABILE dalle altre sei, e che la sonda lo dica: vuoto se c'è tutto.
func _che_cosa_manca(arena: Node3D) -> String:
	var manca: Array[String] = []
	for pezzo in ["oggetti_gonfiabili", "vasca_di_palline", "palloni", "tribune"]:
		if arena.get_node_or_null(pezzo) == null:
			manca.append(pezzo)
	if _solido_in(arena, Vector3(0.0, 6.0, -40.4)):
		manca.append("il perimetro basso")
	var sonda: Sonda = arena.get("_sonda")
	if not sonda.riga("prova").contains("&aspetto=5&"):
		manca.append("aspetto=5 nella sonda")
	return ", ".join(manca)


## **L'arena aperta** (tappa 11, blocco C2): niente tetto e il cielo, il perimetro a 4 metri,
## i pezzi di GIOCATTOLO e quelli del gonfiabile, gli oggetti in campo, le sponde tutte. E
## **dai piani alti non si cade fuori**: lungo ogni orlo di terrazza, passerella o ballatoio
## che tocca il perimetro, un raggio a 60 centimetri sopra il pavimento verso fuori trova il
## parapetto. La controprova tira gli stessi raggi a 1,4 metri, sopra il parapetto: lì
## l'arena è aperta, e devono passare.
func _guarda(arena: Node3D) -> void:
	var cielo := false
	var lampade := 0
	var oggetti := 0
	var sponde := 0
	var muri := 0
	var pezzi := {}
	for figlio in arena.get_children():
		if figlio is WorldEnvironment:
			cielo = (figlio as WorldEnvironment).environment.background_mode == Environment.BG_SKY
		if figlio is OmniLight3D:
			lampade += 1
		if figlio.is_in_group(Apertura.GRUPPO_OGGETTI):
			oggetti += 1
		if figlio.is_in_group(Muratura.GRUPPO_SPONDE):
			sponde += 1
		if figlio.is_in_group(Giocattolo.GRUPPO):
			pezzi[String(figlio.name)] = figlio
			if String(figlio.name).begins_with("muri"):
				muri += 1
	# A cielo aperto **anche nella fisica**: un dardo non deve fermarsi nel vuoto dove nel
	# 1999 c'era il soffitto (otto metri sulle ali, dodici sul cuore).
	var tetto := 0
	for dove in [Vector3(-29.1, 8.3, -29.1), Vector3(0, 12.3, 0), Vector3(29.1, 8.3, 0),
			Vector3(-29.1, 8.3, 0), Vector3(0, 12.3, 29.1), Vector3(-18.2, 10.0, 0)]:
		tetto += 1 if _solido_in(arena, dove) else 0
	_conta("niente tetto, nemmeno nella collisione, il cielo e nessuna lampada",
			tetto == 0 and cielo and lampade == 0,
			"%d punti solidi, cielo %s, %d lampade" % [tetto, cielo, lampade])
	_conta("il perimetro è a 4 metri (a 3,5 c'è, a 6 no)",
			_solido_in(arena, Vector3(0.0, 3.5, -40.4)) and not _solido_in(arena, Vector3(0.0, 6.0, -40.4)), "")
	var mancano: Array[String] = []
	for nome in ["decalcomanie", "rampe", "paraurti", "pance", "fuori_0", "fuori_1", "fuori_2",
			"fuori_3", "dardi_a_terra", "palloni", "cavi", "terreno_e_pali", "vasca_di_palline",
			"oggetti_gonfiabili"]:
		if not pezzi.has(nome):
			mancano.append(nome)
	_conta("i muri in settori (almeno nove), e tutti gli altri pezzi", muri >= 9 and mancano.is_empty(),
			"%d settori di muri, mancano %s" % [muri, mancano])
	# Venticinque e non più trenta: dal 23/10/2026 gli oggetti che ingombravano porte e
	# cannoni della PALLA si saltano (da 42 a 32).
	_conta("almeno venticinque oggetti in campo", oggetti >= 25, "%d oggetti" % oggetti)
	print("         %d oggetti in campo" % oggetti)
	var quadri := 0
	if pezzi.has("decalcomanie"):
		quadri = (pezzi["decalcomanie"] as MeshInstance3D).mesh.surface_get_array_len(0) / 4
	_conta("le decalcomanie (almeno venti grafiche)", quadri >= 20, "%d grafiche" % quadri)
	var pianta: Dictionary = arena.call("pianta")
	_conta("le sponde ci sono tutte, compresa quella sopra la buca",
			sponde == (pianta["sponde"] as Array).size(),
			"%d sponde su %d" % [sponde, (pianta["sponde"] as Array).size()])
	var ombre := 0
	for figlio in (arena.call("giocatore") as Node).get_children():
		if figlio is MeshInstance3D and (figlio as MeshInstance3D).mesh is QuadMesh:
			ombre += 1
	_conta("l'ombra sotto i corpi", ombre == 1, "%d ombre" % ombre)
	var bassi := _raggi_dal_bordo(arena, pianta, 0.6)
	_conta("dai piani alti non si cade fuori (raggi a 60 cm verso il perimetro)",
			int(bassi[0]) >= 40 and int(bassi[1]) == 0, "%d raggi, %d passano" % bassi)
	var alti := _raggi_dal_bordo(arena, pianta, 1.4)
	_conta("controprova: sopra il parapetto l'arena è aperta (raggi a 1,4 m)",
			int(alti[1]) > int(alti[0]) / 2, "%d raggi, %d passano" % alti)


## Raggi ogni mezzo metro lungo gli orli dei piani alti che stanno sul perimetro, da
## mezzo metro dentro a un metro e mezzo fuori, `sopra` il pavimento. `[raggi, passano]`.
func _raggi_dal_bordo(arena: Node3D, pianta: Dictionary, sopra: float) -> Array:
	var spazio := arena.get_world_3d().direct_space_state
	var bordo := float(pianta["misura"]["larghezza"]) * 0.5
	var raggi := 0
	var passano := 0
	for zona: Dictionary in pianta["zone"]:
		var quota := float(zona["quota"])
		if quota <= 0.5:
			continue
		var punti: Array = zona["poligono"]
		for i in punti.size():
			var da := Vector2(float(punti[i][0]), float(punti[i][1]))
			var a := Vector2(float(punti[(i + 1) % punti.size()][0]), float(punti[(i + 1) % punti.size()][1]))
			for asse in 2:
				if absf(da[asse]) < bordo - 0.5 or absf(da[asse] - a[asse]) > 0.01:
					continue
				var fuori := Vector3.ZERO
				fuori[0 if asse == 0 else 2] = signf(da[asse])
				var passi := int(floor(da.distance_to(a) / 0.5))
				for k in range(1, passi):
					var p := da.lerp(a, float(k) / float(passi))
					var dentro := Vector3(p.x, quota + sopra, p.y) - fuori * 0.5
					var colpo := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(dentro,
							dentro + fuori * 2.0, Strati.SOLIDO))
					raggi += 1
					if colpo.is_empty():
						passano += 1
	return [raggi, passano]


func _solido_in(arena: Node3D, dove: Vector3) -> bool:
	var domanda := PhysicsPointQueryParameters3D.new()
	domanda.position = dove
	domanda.collision_mask = Strati.TIRO
	return not arena.get_world_3d().direct_space_state.intersect_point(domanda).is_empty()


## **Ogni modulo copre la sua scatola.** Contro ogni muro della pianta si tirano raggi da
## un metro fuori, su ogni faccia, in tre punti lungo il muro e a due altezze; dove la
## fisica colpisce proprio quel muro, il pezzo che si vede deve cominciare fra `DIETRO`
## dietro e `DAVANTI` davanti. La controprova sposta un settore di trenta centimetri: lo
## stesso controllo deve accorgersene.
func _copre_le_scatole(arena: Node3D) -> void:
	var visibili := []
	for figlio in arena.get_children():
		if figlio is MeshInstance3D and figlio.is_in_group(Giocattolo.GRUPPO) \
				and String(figlio.name).begins_with("muri"):
			visibili.append([figlio, (figlio as MeshInstance3D).mesh.generate_triangle_mesh()])
	var esito := _confronta(arena, visibili)
	_conta("ogni modulo copre la sua scatola (vista e fisica entro -%d/+%d cm)"
			% [int(DIETRO * 100), int(DAVANTI * 100)],
			int(esito[0]) >= 200 and int(esito[1]) == 0,
			"%d raggi, %d fuori misura, peggiore %.3f m (%s)" % esito)
	print("         %d raggi, peggiore %.3f m" % [int(esito[0]), float(esito[2])])
	# La controprova: un settore spostato in diagonale di trenta centimetri.
	var spostato: MeshInstance3D = visibili[0][0]
	spostato.position += Vector3(0.3, 0.0, 0.3)
	var storto := _confronta(arena, visibili)
	spostato.position -= Vector3(0.3, 0.0, 0.3)
	_conta("controprova: un settore spostato di 30 cm non passa",
			int(storto[1]) > 0, "%d raggi, %d fuori misura" % [int(storto[0]), int(storto[1])])


## **Niente facce doppie.** Dal telefono, il 05/10/2026: *«le parti superiori di alcune
## forme lampeggiavano veloci»* — sulle cime dei moduli corpo, cappello e montanti
## finivano alla stessa quota. Si contano le coppie fra colori diversi con dentro un pezzo
## dell'arena-giocattolo, che si vedono (senza un solido subito davanti). La controprova
## mette un settore di muri accanto a una sua copia spostata di venti centimetri e tinta
## di rosso: le cime delle due stanno in pari, e il controllo deve accorgersene.
func _niente_facce_doppie(arena: Node3D) -> void:
	var esito: Dictionary = FacceDoppie.cerca(arena)
	_conta("niente facce doppie fra colori diversi (stesso piano, stesso verso, si coprono)",
			int(esito["da_correggere"]) == 0, "%d coppie" % int(esito["da_correggere"]))
	print("         %d triangoli, %d coppie fra pezzi dello stesso colore"
			% [int(esito["triangoli"]), int(esito["coppie"]) - int(esito["da_correggere"])])
	var settore: MeshInstance3D = null
	for figlio in arena.get_children():
		if figlio is MeshInstance3D and String(figlio.name).begins_with("muri"):
			settore = figlio
			break
	var prova := Node3D.new()
	arena.add_child(prova)
	for spostamento in [Vector3.ZERO, Vector3(0.2, 0.0, 0.2)]:
		var copia := MeshInstance3D.new()
		copia.mesh = settore.mesh
		copia.material_override = settore.material_override
		copia.position = settore.position + spostamento
		copia.add_to_group(Giocattolo.GRUPPO)
		prova.add_child(copia)
	var rosso := StandardMaterial3D.new()
	rosso.albedo_color = Color(1.0, 0.0, 0.0)
	rosso.vertex_color_use_as_albedo = true
	(prova.get_child(1) as MeshInstance3D).material_override = rosso
	var storto: Dictionary = FacceDoppie.cerca(prova)
	_conta("controprova: un settore e la sua copia spostata di 20 cm non passano",
			int(storto["da_correggere"]) > 0, "%d coppie" % int(storto["da_correggere"]))
	arena.remove_child(prova)
	prova.queue_free()


## **Le ombre cotte sono quelle di questa pianta** (tappa 16, blocco B): se si sposta un muro
## o un oggetto e nessuno rilancia `tools/cuoci_ombre.gd`, l'ombra resta dov'era. Su
## milleduecento punti a caso si guarda se il sole arriva davvero: dove i raggi sono tutti
## coperti l'immagine dev'essere scura, dove passano tutti e intorno è aperto, chiara. La
## controprova è la stessa immagine girata di mezzo giro.
func _le_ombre_sono_di_questa_pianta(arena: Node3D) -> void:
	var immagine := Image.load_from_file(Gonfiabile.OMBRE)
	var girata := immagine.duplicate() as Image
	girata.rotate_180()
	var zone: Array = (arena as Arena).pianta()["zone"]
	var contorni: Array[PackedVector2Array] = []
	for z in zone:
		contorni.append(Apertura._contorno(z["poligono"]))
	var sole := Gonfiabile.VERSO_IL_SOLE.normalized()
	var spazio := arena.get_world_3d().direct_space_state
	var rng := RandomNumberGenerator.new()
	rng.seed = 16
	var provati := 0
	var sbagliati := 0
	var sbagliati_girata := 0
	for i in 1200:
		var p := Vector2(rng.randf_range(-38.0, 38.0), rng.randf_range(-38.0, 38.0))
		var quota := NAN
		for z in contorni.size():
			if float(zone[z]["quota"]) <= 0.5 and Geometry2D.is_point_in_polygon(p, contorni[z]):
				quota = float(zone[z]["quota"])
		if is_nan(quota):
			continue
		# Quattro raggi larghi mezzo metro: sul bordo di un'ombra non si giudica.
		var coperti := 0
		for scarto in [Vector2(0.5, 0), Vector2(-0.5, 0), Vector2(0, 0.5), Vector2(0, -0.5)]:
			var da := Vector3(p.x + scarto.x, quota + 0.03, p.y + scarto.y)
			var q := PhysicsRayQueryParameters3D.create(da, da + sole * 40.0, Strati.SOLIDO)
			q.hit_from_inside = true
			if not spazio.intersect_ray(q).is_empty():
				coperti += 1
		if coperti != 0 and coperti != 4:
			continue
		provati += 1
		var punto := Vector2i(((p / Gonfiabile.OMBRE_METRI) + Vector2(0.5, 0.5)) * float(immagine.get_width()))
		var al_sole := coperti == 0
		if (immagine.get_pixelv(punto).r > 0.5) != al_sole:
			sbagliati += 1
		if (girata.get_pixelv(punto).r > 0.5) != al_sole:
			sbagliati_girata += 1
	_conta("le ombre cotte sono quelle di questa pianta (se no: tools/cuoci_ombre.gd)",
			provati > 400 and sbagliati < provati / 50, "%d sbagliati su %d" % [sbagliati, provati])
	_conta("controprova: le ombre di un'altra pianta si riconoscono",
			sbagliati_girata > provati / 10, "%d sbagliati su %d" % [sbagliati_girata, provati])
	print("       ombre: %d sbagliati su %d, girate %d" % [sbagliati, provati, sbagliati_girata])


## **Niente spunta da un pavimento** (22/12/2026). Le colonne del portico finiscono dentro
## la lastra del ballatoio, e la palla bianca che i piloni gonfiabili hanno in cima usciva a
## metà dal pavimento: cinque mezze palle, dove si cammina. La controprova posa un cubetto
## sul ballatoio, sopra una colonna: lo stesso conto deve vederlo.
func _i_piani_sono_interi(arena: Node3D) -> void:
	var bucati := piani_bucati(arena)
	_conta("niente spunta dal pavimento sopra i muri che lo reggono",
			bucati.is_empty(), ", ".join(PackedStringArray(bucati.keys())))
	var cubetto := MeshInstance3D.new()
	cubetto.name = "muri_controprova"
	cubetto.mesh = BoxMesh.new()
	cubetto.position = Vector3(0.0, 7.3, 23.05)
	cubetto.add_to_group(Giocattolo.GRUPPO)
	arena.add_child(cubetto)
	_conta("controprova: un cubetto sopra una colonna del portico si vede",
			piani_bucati(arena).has("portico, colonna 2"), "")
	arena.remove_child(cubetto)
	cubetto.queue_free()


## I muri che reggono un piano e da cui, sopra quel piano, spunta qualcosa: `{nome: metri}`.
## Si guardano i vertici dei moduli dentro l'impronta del muro, fino a un metro e mezzo sopra
## il pavimento; un parapetto o un altro muro che sta davvero lì sopra non conta.
static func piani_bucati(arena: Node3D) -> Dictionary:
	var pianta: Dictionary = arena.call("pianta")
	var muri: Array = pianta["muri"]
	var reggono := []
	for m: Dictionary in muri:
		if not Apertura._regge_un_piano(m, pianta):
			continue
		var cima := float(m["quota"]) + float(m["alto"])
		for zona: Dictionary in pianta["zone"]:
			var piano := float(zona["quota"])
			var centro := Vector2(float(m["centro"][0]), float(m["centro"][1]))
			if piano > 0.5 and cima >= piano - Arena.SPESSORE_PIANO - 0.05 and cima <= piano + 0.01 \
					and Geometry2D.is_point_in_polygon(centro, Apertura._contorno(zona["poligono"])):
				reggono.append([m, piano])
	var bucati := {}
	for figlio in arena.get_children():
		if not (figlio is MeshInstance3D and figlio.is_in_group(Giocattolo.GRUPPO)
				and String(figlio.name).begins_with("muri")):
			continue
		var posto := (figlio as MeshInstance3D).global_transform
		for v in (figlio as MeshInstance3D).mesh.get_faces():
			var p := posto * v
			for r: Array in reggono:
				var piano: float = r[1]
				if p.y < piano + 0.02 or p.y > piano + 1.5 or not _nell_impronta(r[0], p, -0.05):
					continue
				var di_un_altro := false
				for m: Dictionary in muri:
					if float(m["quota"]) + float(m["alto"]) > piano + 0.05 \
							and float(m["quota"]) < piano + 1.5 and _nell_impronta(m, p, 0.15):
						di_un_altro = true
						break
				if not di_un_altro:
					var nome := String(r[0].get("nome", ""))
					bucati[nome] = maxf(float(bucati.get(nome, 0.0)), p.y - piano)
	return bucati


## Se un punto, visto dall'alto, sta nell'impronta di un muro allargata di `margine`.
static func _nell_impronta(m: Dictionary, p: Vector3, margine: float) -> bool:
	var locale := (Vector2(p.x, p.z) - Vector2(float(m["centro"][0]), float(m["centro"][1]))) \
			.rotated(deg_to_rad(float(m.get("giro", 0.0))))
	return absf(locale.x) <= float(m["misura"][0]) * 0.5 + margine \
			and absf(locale.y) <= float(m["misura"][1]) * 0.5 + margine


func _confronta(arena: Node3D, visibili: Array) -> Array:
	var spazio := arena.get_world_3d().direct_space_state
	var muri: Array = (arena.call("pianta") as Dictionary)["muri"]
	var raggi := 0
	var storti := 0
	var peggiore := 0.0
	var dove_peggiore := ""
	var dove_storti := {}
	for corpo in arena.get_children():
		if not (corpo is StaticBody3D and corpo.is_in_group(Arena.GRUPPO_PARETI)):
			continue
		var m: Dictionary = muri[int(corpo.get_meta(&"muro"))]
		var misura := Vector3(float(m["misura"][0]), float(m["alto"]), float(m["misura"][1]))
		var quota := float(m["quota"])
		var facce: Array = []
		if Arena._e_tondo(String(m.get("nome", ""))) and absf(misura.x - misura.z) < 0.01:
			for a in [0.0, PI * 0.5, PI, PI * 1.5]:
				facce.append([Vector3(cos(a), 0.0, sin(a)), Vector3.ZERO, misura.x * 0.5])
		else:
			facce.append([Vector3.RIGHT, Vector3.BACK * misura.z, misura.x * 0.5])
			facce.append([Vector3.LEFT, Vector3.BACK * misura.z, misura.x * 0.5])
			facce.append([Vector3.BACK, Vector3.RIGHT * misura.x, misura.z * 0.5])
			facce.append([Vector3.FORWARD, Vector3.RIGHT * misura.x, misura.z * 0.5])
		for faccia in facce:
			for t in [-0.3, 0.0, 0.3]:
				for altezza in [minf(1.2, misura.y * 0.5), misura.y * 0.5]:
					var locale: Vector3 = faccia[0] * faccia[2] + faccia[1] * t \
							+ Vector3.UP * (altezza - misura.y * 0.5)
					var su_muro: Vector3 = (corpo as Node3D).transform * locale
					var fuori: Vector3 = ((corpo as Node3D).transform.basis * faccia[0]).normalized()
					var da := su_muro + fuori * 1.0
					var a := su_muro - fuori * 0.3
					# Chi parte dentro un altro muro, o a filo, non dice niente su questo: a
					# filo del perimetro il raggio partiva dentro il cuscino del perimetro, che
					# sporge di quattro centimetri come deve (05/10/2026).
					var intorno := PhysicsShapeQueryParameters3D.new()
					intorno.shape = _palla
					intorno.transform = Transform3D(Basis(), da)
					intorno.collision_mask = Strati.TIRO
					if not spazio.intersect_shape(intorno, 1).is_empty():
						continue
					var colpo := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(da, a, Strati.TIRO))
					if colpo.is_empty() or colpo["collider"] != corpo:
						continue
					var fisica := da.distance_to(colpo["position"])
					var vista := INF
					for v in visibili:
						var pezzo: MeshInstance3D = v[0]
						var dentro := pezzo.global_transform.affine_inverse()
						var tocco: Dictionary = (v[1] as TriangleMesh).intersect_segment(dentro * da,
								dentro * (da + (a - da) * 3.0))
						if not tocco.is_empty():
							vista = minf(vista, da.distance_to(pezzo.global_transform * (tocco["position"] as Vector3)))
					raggi += 1
					var scarto := fisica - vista
					if scarto < -DIETRO or scarto > DAVANTI:
						storti += 1
						dove_storti[String(m.get("nome", ""))] = true
					if absf(scarto) > peggiore:
						peggiore = absf(scarto)
						dove_peggiore = "%s, quota %.1f" % [String(m.get("nome", "")), su_muro.y]
	if dove_storti.size() > 0:
		dove_peggiore += "; fuori misura su: " + ", ".join(PackedStringArray(dove_storti.keys()))
	return [raggi, storti, peggiore, dove_peggiore]


## **La festa del podio** (tappa 14, blocco F), dove ci sono le tribune. Lo scontro non
## finisce sul riquadro: per tre secondi e mezzo la camera lascia chi gioca e guarda i
## primi tre che saltano davanti alla gradinata, con la parola in alto; poi arriva il podio
## di sempre. Qui si controlla quello che a occhio non si vede: che duri meno di quattro
## secondi, che la camera non entri in niente e veda chi ha vinto, che RIGIOCA rimetta chi
## gioca alla sua camera e ai suoi comandi, che un tocco la salti senza diventare un colpo
## (ma non nei primi decimi, quando è ancora il pollice che giocava), e che in gara non
## ci sia: la tappa 14 riguarda lo scontro.
func _la_festa_del_podio(arena: Node3D) -> void:
	var giocatore: Giocatore = arena.call("giocatore")
	var comandi: Comandi = giocatore.comandi
	var spazio := arena.get_world_3d().direct_space_state
	var tribune := arena.get_node_or_null("tribune")
	await _gioca_fino_alla_fine(arena, giocatore)
	var inizio := Time.get_ticks_msec()
	_conta("finito lo scontro parte la festa, e il podio aspetta",
			bool(arena.call("in_festa")) and (comandi.get("_podio") == null
			or not (comandi.get("_podio") as Control).visible), "in festa: %s" % arena.call("in_festa"))
	var camera := arena.get_viewport().get_camera_3d()
	_conta("la camera lascia chi gioca", camera != null and camera != giocatore.camera(), "")
	_conta("in alto la parola: hai vinto tu", comandi.testo_parola() == "HAI VINTO",
			comandi.testo_parola())
	_conta("il pubblico delle tribune salta per tutta la festa",
			tribune != null and float(tribune.get_meta("tifo", 0.0)) > Arena.FESTA - 0.5,
			"%.1f s" % float(tribune.get_meta("tifo", 0.0)))
	var lontani := 0
	var podio: Array = (arena.call("classifica") as Array).slice(0, Arena.PODIO)
	var concorrenti: Array = arena.get("_concorrenti")
	for riga: Dictionary in podio:
		var corpo: Node3D = concorrenti[int(riga["ordine"])]["corpo"]
		if corpo.global_position.distance_to(Arena.POSTO_FESTA) > 2.5 or corpo.is_physics_processing():
			lontani += 1
	_conta("i primi tre stanno davanti alla gradinata, fermi", lontani == 0, "%d fuori posto" % lontani)

	# Per tutta la festa: la camera non entra in niente, dal basso vede chi ha vinto, e
	# chi ha vinto salta.
	var dentro := 0
	var coperto := 0
	var salto := 0.0
	var palla := PhysicsShapeQueryParameters3D.new()
	palla.shape = _sfera(0.3)
	palla.collision_mask = Strati.SOLIDO
	while Time.get_ticks_msec() < inizio + 6000 and bool(arena.call("in_festa")):
		palla.transform = Transform3D(Basis(), camera.global_position)
		if not spazio.intersect_shape(palla, 1).is_empty():
			dentro += 1
		var testa := giocatore.global_position + Vector3(0, 1.4, 0)
		if (Time.get_ticks_msec() - inizio) < int(Arena.FESTA_BASSA * 1000.0) and not spazio.intersect_ray(
				PhysicsRayQueryParameters3D.create(camera.global_position, testa, Strati.SOLIDO)).is_empty():
			coperto += 1
		salto = maxf(salto, giocatore.corpo().position.y)
		await process_frame
	var durata := float(Time.get_ticks_msec() - inizio) / 1000.0
	_conta("la camera della festa non entra in niente e vede chi ha vinto",
			dentro == 0 and coperto == 0, "%d fotogrammi dentro un solido, %d coperta" % [dentro, coperto])
	_conta("chi ha vinto salta (più di trenta centimetri)", salto > 0.3, "%.2f m" % salto)
	_conta("la festa dura meno di quattro secondi, e poi sale il podio",
			durata > 3.0 and durata < 4.0 and (comandi.get("_podio") as Control).visible
			and comandi.testo_parola() == "", "%.1f s" % durata)
	arena.call("rigioca")
	await process_frame
	await process_frame
	_conta("RIGIOCA rimette chi gioca alla sua camera, ai suoi comandi e alla partenza",
			arena.get_viewport().get_camera_3d() == giocatore.camera() and giocatore.is_physics_processing()
			and giocatore.is_processing() and (comandi.get("_disegno") as Control).visible
			and giocatore.corpo().position.y == 0.0
			and giocatore.global_position.distance_to(Arena.POSTO_FESTA) > 5.0, "")

	# Un tocco la salta. Nei primi decimi no: è ancora il pollice che stava giocando.
	await _gioca_fino_alla_fine(arena, giocatore)
	var schermo := root.get_visible_rect().size
	_tocca(schermo * Vector2(0.6, 0.8))
	await process_frame
	_conta("un tocco nei primi decimi non salta la festa", bool(arena.call("in_festa")), "")
	await create_timer(Arena.FESTA_SORDA + 0.1).timeout
	_tocca(schermo * Vector2(0.6, 0.8))
	await process_frame
	_conta("dopo, un tocco la salta: sale il podio",
			not bool(arena.call("in_festa")) and (comandi.get("_podio") as Control).visible, "")
	_conta("e quel tocco non diventa un colpo", not comandi.fuoco_richiesto(), "")
	arena.call("chiudi_sfida")
	await process_frame

	# In gara il podio sale subito, come prima.
	arena.call("imposta_modalita", Modalita.GARA)
	arena.call("avvia_sfida")
	for i in 12:
		await process_frame
	arena.call("_finisci_la_partita", true)
	_conta("in gara: niente festa, il podio sale subito",
			not bool(arena.call("in_festa")) and (comandi.get("_podio") as Control).visible, "")
	arena.call("chiudi_sfida")
	arena.call("imposta_modalita", Modalita.SCONTRO)
	arena.call("imposta_durata", Arena.DURATA_PARTITA)
	await process_frame


## Uno scontro da un secondo, con un colpo a segno di chi gioca: finisce col giocatore primo.
func _gioca_fino_alla_fine(arena: Node3D, giocatore: Giocatore) -> void:
	arena.call("imposta_durata", 1.0)
	arena.call("avvia_sfida")
	var scadenza := Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < scadenza and ((arena.call("avversari") as Array).size() < 5
			or float(arena.call("conto_alla_rovescia")) > 0.0):
		await process_frame
	((arena.call("avversari") as Array)[0] as Avversario).call("incassa", 0, giocatore)
	while Time.get_ticks_msec() < scadenza and not bool(arena.get("_finita")):
		await process_frame
	await process_frame


## Un tocco breve in un punto dello schermo, come lo manda il telefono: giù e su.
func _tocca(dove: Vector2) -> void:
	for giu in [true, false]:
		var tocco := InputEventScreenTouch.new()
		tocco.index = 3
		tocco.position = dove
		tocco.pressed = giu
		root.push_input(tocco)


func _conta(cosa: String, esito: bool, dettaglio := "") -> void:
	_prove += 1
	if esito:
		print("  ok   ", cosa)
	else:
		_errori += 1
		print("  NO   ", cosa, ("   (%s)" % dettaglio) if dettaglio != "" else "")


static func _sfera(raggio: float) -> SphereShape3D:
	var palla := SphereShape3D.new()
	palla.radius = raggio
	return palla
