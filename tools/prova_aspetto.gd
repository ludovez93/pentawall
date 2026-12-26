extends SceneTree

## Collaudo dell'aspetto: il PARCO GONFIABILE (tappa 10, blocchi C e D; tappa 11, C2). Dalla
## tappa 17 (25/12/2026) è l'unico: le altre sei varianti se ne sono andate.
##
## Un pezzo che non nasce o un gruppo rinominato non danno errori: l'arena si apre a metà, e
## se ne accorge chi gioca. Qui si costruisce e si guarda che ci sia tutto quello che la fa.
## In più il criterio del blocco D: **il vestito copre le sue scatole**. Quello che si vede
## e quello che ferma il dardo devono coincidere entro pochi centimetri, o un dardo si ferma
## nel vuoto davanti a un muro, o ci entra dentro. E **niente facce doppie**
## (`tools/facce_doppie.gd`): due facce nello stesso piano, di colori diversi, lampeggiano.
##
## Dalla tappa 18 (25/12/2026) il vestito è cotto sul PC (`VestitoArena`): qui si guarda che sia di
## questa pianta, che ci sia tutto, e che le ombre cadano dove il sole non arriva.
##
## E **chi aveva salvato una variante che non c'è più apre il GONFIABILE**: il file della
## scelta è rimasto sui telefoni, con dentro un numero da 0 a 6.
##
## Uso:  godot --headless --path . -s tools/prova_aspetto.gd

const FacceDoppie := preload("res://tools/facce_doppie.gd")

## Di quanto il pezzo che si vede può stare davanti alla scatola che ferma, e dietro: sulla pancia di un
## cuscino pochi centimetri, verso la cucitura fra due cuscini o fra due salvagenti fino a `CUCITURA`. Più della metà
## dei raggi deve cadere sulle pance.
const DAVANTI := 0.06
const DIETRO := 0.06
const CUCITURA := 0.30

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
	_il_vestito_e_di_questa_pianta(arena)
	_copre_le_scatole(arena)
	_niente_facce_doppie(arena)
	_i_piani_sono_interi(arena)
	_le_ombre_sono_al_loro_posto(arena)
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
	for parte: String in VestitoArena.PARTI:
		if _pezzi(arena).all(func(p: MeshInstance3D) -> bool: return not String(p.name).begins_with(parte.to_lower() + "_")):
			manca.append(parte)
	for pezzo in ["palloni", "tribune", "tabellone"]:
		if arena.get_node_or_null(pezzo) == null:
			manca.append(pezzo)
	if _solido_in(arena, Vector3(0.0, 6.0, -40.4)):
		manca.append("il perimetro basso")
	var sonda: Sonda = arena.get("_sonda")
	if not sonda.riga("prova").contains("&aspetto=5&"):
		manca.append("aspetto=5 nella sonda")
	return ", ".join(manca)


## **L'arena aperta** (tappa 11, blocco C2): niente tetto e il cielo, il perimetro a 4 metri,
## il vestito con tutte le sue parti, gli oggetti in campo, le sponde tutte. E
## **dai piani alti non si cade fuori**: lungo ogni orlo di terrazza, passerella o ballatoio
## che tocca il perimetro, un raggio a 60 centimetri sopra il pavimento verso fuori trova il
## parapetto. La controprova tira gli stessi raggi a 1,4 metri, sopra il parapetto: lì
## l'arena è aperta, e devono passare.
func _guarda(arena: Node3D) -> void:
	var cielo := false
	var lampade := 0
	var oggetti := 0
	var sponde := 0
	for figlio in arena.get_children():
		if figlio is WorldEnvironment:
			cielo = (figlio as WorldEnvironment).environment.background_mode == Environment.BG_SKY
		if figlio is OmniLight3D:
			lampade += 1
		if figlio.is_in_group(Apertura.GRUPPO_OGGETTI):
			oggetti += 1
		if figlio.is_in_group(Muratura.GRUPPO_SPONDE):
			sponde += 1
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
	# Ogni voce della pianta ha il suo pezzo di vestito, col suo nome: un muro senza vestito ferma e non si vede.
	var nomi := _nomi_vestiti()
	var mancano := PackedStringArray()
	var voci: Array = (arena.call("pianta") as Dictionary)["muri"] + (arena.call("pianta") as Dictionary)["sponde"] \
			+ (arena.call("pianta") as Dictionary)["rampe"] + Gonfiabile.in_campo
	for v: Dictionary in voci:
		if not _ha_un_vestito(nomi, String(v["nome"])):
			mancano.append(v["nome"])
	_conta("ogni muro, sponda, rampa e oggetto della pianta è vestito", voci.size() > 150 and mancano.is_empty(),
			"%d voci, senza vestito: %s" % [voci.size(), ", ".join(mancano)])
	_conta("controprova: un muro che non c'è non risulta vestito", not _ha_un_vestito(nomi, "un muro che non c'è"))
	_conta("la gente c'è: più di cento sulla gradinata, più di trecento sugli spalti", int(arena.call("quanto_pubblico")) > 100
			and Tribune.quante(arena.get_node_or_null("tribune"), "spalti") > 300, "%d e %d" % [int(arena.call("quanto_pubblico")),
			Tribune.quante(arena.get_node_or_null("tribune"), "spalti")])
	# Le scritte che si riscrivono giocando: il cubo ha due righe per lato, ogni tabellone tre nomi e i punti.
	_conta("il cubo ha le sue otto scritte e i due tabelloni quattro ciascuno",
			arena.get_node("tabellone").find_children("*", "Label3D", true, false).size() == 8
			and arena.get_node("tribune").find_children("*", "Label3D", true, false).size() == 8)
	# Venticinque e non più trenta: dal 23/10/2026 gli oggetti che ingombravano porte e
	# cannoni della PALLA si saltano (da 42 a 32).
	_conta("almeno venticinque oggetti in campo", oggetti >= 25, "%d oggetti" % oggetti)
	print("         %d oggetti in campo" % oggetti)
	# I nomi delle ali, dipinti a terra dove si entra: prima erano decalcomanie sui muri. Le lettere coprono da un quinto
	# a due terzi del loro rettangolo; due metri e mezzo più in là non c'è scritto niente.
	var scritte := PackedStringArray()
	for nome: String in VestitoArena.NOMI:
		var qui := _dipinto(arena, nome, 0.0)
		var fuori := _dipinto(arena, nome, 2.5)
		if qui < 0.2 or qui > 0.67 or fuori > 0.08:
			scritte.append("%s %.2f, accanto %.2f" % [nome, qui, fuori])
	_conta("le quattro ali hanno il loro nome scritto a terra, e accanto no", scritte.is_empty(), ", ".join(scritte))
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


## **Il vestito copre le sue scatole.** Contro ogni muro della pianta si tirano raggi da
## un metro fuori, su ogni faccia, in sei punti lungo il muro e a due altezze; dove la
## fisica colpisce proprio quel muro, il pezzo che si vede deve cominciare fra `DIETRO`
## dietro e `DAVANTI` davanti, o fino a `CUCITURA` dietro verso le cuciture. La controprova
## sposta tutto il vestito di trenta centimetri: lo stesso controllo deve accorgersene.
func _copre_le_scatole(arena: Node3D) -> void:
	var visibili := []
	for pezzo in _pezzi(arena):
		if String(pezzo.name).contains("forme"):
			visibili.append([pezzo, pezzo.mesh.generate_triangle_mesh()])
	var esito := _confronta(arena, visibili)
	_conta("il vestito copre le sue scatole (vista e fisica entro -%d/+%d cm, nelle cuciture -%d)"
			% [int(DIETRO * 100), int(DAVANTI * 100), int(CUCITURA * 100)],
			int(esito[0]) >= 200 and int(esito[1]) == 0 and int(esito[4]) * 2 < int(esito[0]),
			"%d raggi, %d fuori misura, peggiore %.3f m (%s); %d nelle cuciture" % esito)
	print("         %d raggi, peggiore %.3f m, %d nelle cuciture" % [int(esito[0]), float(esito[2]), int(esito[4])])
	for v: Array in visibili:
		(v[0] as Node3D).position += Vector3(0.3, 0.0, 0.3)
	var storto := _confronta(arena, visibili)
	for v: Array in visibili:
		(v[0] as Node3D).position -= Vector3(0.3, 0.0, 0.3)
	_conta("controprova: un vestito spostato di 30 cm non passa",
			int(storto[1]) > 50, "%d raggi, %d fuori misura" % [int(storto[0]), int(storto[1])])


## **Niente facce doppie.** Dal telefono, il 05/10/2026: *«le parti superiori di alcune
## forme lampeggiavano veloci»* — sulle cime dei moduli corpo, cappello e montanti
## finivano alla stessa quota. Si contano le coppie fra colori diversi con dentro un pezzo
## dell'arena-giocattolo, che si vedono (senza un solido subito davanti). La controprova
## mette un pavimento accanto a una sua copia spostata di venti centimetri e tinta
## di rosso: i due stanno in pari, e il controllo deve accorgersene.
func _niente_facce_doppie(arena: Node3D) -> void:
	var esito: Dictionary = FacceDoppie.cerca(arena)
	_conta("niente facce doppie fra colori diversi (stesso piano, stesso verso, si coprono)",
			int(esito["da_correggere"]) == 0, "%d coppie" % int(esito["da_correggere"]))
	print("         %d triangoli, %d coppie fra pezzi dello stesso colore"
			% [int(esito["triangoli"]), int(esito["coppie"]) - int(esito["da_correggere"])])
	var settore: MeshInstance3D = _pezzi(arena).filter(func(p: MeshInstance3D) -> bool:
			return String(p.name).contains("pavimento"))[0]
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
	_conta("controprova: un pavimento e la sua copia spostata di 20 cm non passano",
			int(storto["da_correggere"]) > 0, "%d coppie" % int(storto["da_correggere"]))
	arena.remove_child(prova)
	prova.queue_free()


## **Il vestito è di questa pianta**: ogni parte porta l'impronta della mappa da cui è stata cotta. Se si sposta un muro
## o un oggetto e nessuno rilancia `vesti_arena.sh`, qui diventa rosso. La controprova sposta un muro di dieci centimetri.
func _il_vestito_e_di_questa_pianta(arena: Node3D) -> void:
	var sua := VestitoArena.impronta(arena)
	var vecchie := PackedStringArray()
	for parte: String in VestitoArena.PARTI + ["PALLA", "GARA"]:
		var v := load(Vestito.percorso(VestitoArena.MAPPA, parte)) as Vestito
		if v == null or v.impronta != sua:
			vecchie.append(parte)
	_conta("il vestito è cotto su questa pianta (se no: vesti_arena.sh)", vecchie.is_empty(), "da ricuocere: %s" % ", ".join(vecchie))
	var muro: Dictionary = (arena.call("pianta") as Dictionary)["muri"][20]
	var dov_era: Array = (muro["centro"] as Array).duplicate()
	muro["centro"][0] = float(dov_era[0]) + 0.1
	_conta("controprova: con un muro spostato di dieci centimetri l'impronta cambia", VestitoArena.impronta(arena) != sua)
	muro["centro"] = dov_era


## **Le ombre stanno dove il sole non arriva** (tappa 16, blocco B): il sole e l'arena stanno fermi, e la luce dei
## pavimenti è un'immagine per zona. Su milleduecento punti a caso si guarda se il sole arriva davvero: dove i raggi
## sono tutti coperti l'immagine dev'essere scura, dove passano tutti e intorno è aperto, chiara. Il sole si ferma sui
## solidi, l'ombra è di quello che si vede: una ciambella ha il buco e la sua scatola no, la corona sopra la vasca non ha
## solido. Per questo uno su `OMBRE_STORTE` può non tornare. La controprova legge le stesse immagini girate di mezzo giro.
const OMBRE_STORTE := 25
## Al sole l'immagine sta fra 0,85 e 0,95, all'ombra sotto 0,75: anche sotto i piani alti, dove ci sono luci morbide
## (misurato su 822 punti, 25/12/2026).
const AL_SOLE := 0.80


func _le_ombre_sono_al_loro_posto(arena: Node3D) -> void:
	var zone: Array = (arena as Arena).pianta()["zone"]
	var contorni: Array[PackedVector2Array] = []
	for z in zone:
		contorni.append(Apertura._contorno(z["poligono"]))
	var carte := []
	for pezzo in _pezzi(arena):
		if String(pezzo.name).contains("pavimento") and not String(pezzo.name).begins_with("catino"):
			carte.append(_carta(pezzo))
	var sole := Gonfiabile.VERSO_IL_SOLE.normalized()
	var spazio := arena.get_world_3d().direct_space_state
	var rng := RandomNumberGenerator.new()
	rng.seed = 16
	var provati := 0
	var sbagliati := 0
	var sbagliati_girata := 0
	for i in 1200:
		var p := Vector2(rng.randf_range(-38.0, 38.0), rng.randf_range(-38.0, 38.0))
		var a_terra := false
		for z in contorni.size():
			if absf(float(zone[z]["quota"])) < 0.01 and Geometry2D.is_point_in_polygon(p, contorni[z]):
				a_terra = true
		if not a_terra:
			continue
		# Quattro raggi larghi mezzo metro: sul bordo di un'ombra non si giudica.
		var coperti := 0
		for scarto in [Vector2(0.5, 0), Vector2(-0.5, 0), Vector2(0, 0.5), Vector2(0, -0.5)]:
			var da := Vector3(p.x + scarto.x, 0.03, p.y + scarto.y)
			var q := PhysicsRayQueryParameters3D.create(da, da + sole * 40.0, Strati.SOLIDO)
			q.hit_from_inside = true
			if not spazio.intersect_ray(q).is_empty():
				coperti += 1
		if coperti != 0 and coperti != 4:
			continue
		var luce := Vector2(-1, -1)
		for carta: Dictionary in carte:
			luce = _luce_in(carta, p)
			if luce.x >= 0.0:
				break
		if luce.x < 0.0:
			continue
		provati += 1
		if (luce.x > AL_SOLE) != (coperti == 0):
			sbagliati += 1
		if (luce.y > AL_SOLE) != (coperti == 0):
			sbagliati_girata += 1
	_conta("le ombre cotte stanno dove il sole non arriva (se no: vesti_arena.sh)",
			provati > 400 and sbagliati < provati / OMBRE_STORTE, "%d sbagliati su %d" % [sbagliati, provati])
	_conta("controprova: con le immagini girate non torna",
			sbagliati_girata > provati / 5, "%d sbagliati su %d" % [sbagliati_girata, provati])
	print("       ombre: %d sbagliati su %d, girate %d" % [sbagliati, provati, sbagliati_girata])


## I triangoli a terra di un pavimento cotto, con dove leggono la luce, e la sua immagine.
func _carta(pezzo: MeshInstance3D) -> Dictionary:
	var dati := pezzo.mesh.surface_get_arrays(0)
	var immagine := ((pezzo.material_override as ShaderMaterial).get_shader_parameter("luce") as Texture2D).get_image()
	if immagine.is_compressed():
		immagine.decompress()
	return {"vertici": dati[Mesh.ARRAY_VERTEX], "uv": dati[Mesh.ARRAY_TEX_UV], "indici": dati[Mesh.ARRAY_INDEX], "immagine": immagine}


## La luce cotta in un punto a terra, e quella dello stesso punto con l'immagine girata; -1 se lì non c'è pavimento.
func _luce_in(carta: Dictionary, p: Vector2) -> Vector2:
	var vertici: PackedVector3Array = carta["vertici"]
	var uv: PackedVector2Array = carta["uv"]
	var indici: PackedInt32Array = carta["indici"]
	var immagine: Image = carta["immagine"]
	for t in range(0, indici.size(), 3):
		var a := vertici[indici[t]]
		var b := vertici[indici[t + 1]]
		var c := vertici[indici[t + 2]]
		if absf(a.y) > 0.01 or absf(b.y) > 0.01 or absf(c.y) > 0.01:
			continue
		var quanto := Geometry3D.get_triangle_barycentric_coords(Vector3(p.x, 0, p.y), Vector3(a.x, 0, a.z), Vector3(b.x, 0, b.z),
				Vector3(c.x, 0, c.z))
		if quanto.x < 0.0 or quanto.y < 0.0 or quanto.z < 0.0 or not quanto.is_finite():
			continue
		var dove := (uv[indici[t]] * quanto.x + uv[indici[t + 1]] * quanto.y + uv[indici[t + 2]] * quanto.z) * Vector2(immagine.get_size())
		var qui := Vector2i(dove).clamp(Vector2i.ZERO, immagine.get_size() - Vector2i.ONE)
		return Vector2(immagine.get_pixelv(qui).get_luminance(), immagine.get_pixelv(immagine.get_size() - Vector2i.ONE - qui).get_luminance())
	return Vector2(-1, -1)


## I pezzi del vestito che si vedono.
func _pezzi(arena: Node3D) -> Array[MeshInstance3D]:
	var fuori: Array[MeshInstance3D] = []
	for nodo in arena.find_children("*", "MeshInstance3D", true, false):
		if nodo.has_meta(&"parte") and (nodo as Node3D).is_visible_in_tree():
			fuori.append(nodo)
	return fuori


## I nomi di tutto quello che è stato vestito, come li ha scritti chi l'ha modellato.
func _nomi_vestiti() -> PackedStringArray:
	var fuori := PackedStringArray()
	for parte: String in VestitoArena.PARTI:
		for pezzo in (load(Vestito.percorso(VestitoArena.MAPPA, parte)) as Vestito).pezzi:
			fuori.append_array(pezzo["nomi"])
	return fuori


## Un perimetro è vestito a tratti, e la gradinata porta la sua gente a parte: basta che il nome cominci così.
func _ha_un_vestito(nomi: PackedStringArray, nome: String) -> bool:
	return Array(nomi).any(func(n: String) -> bool: return n.begins_with(nome))


## Quanta parte del rettangolo di una scritta a terra è dipinta di chiaro; `sotto`: il rettangolo spostato di tanto, verso
## il piede delle lettere.
func _dipinto(arena: Node3D, nome: String, sotto: float) -> float:
	var dati: Array = VestitoArena.NOMI[nome]
	var giro := deg_to_rad(float(dati[3]))
	var largo := float(dati[2]) * 0.62 * nome.length()
	var chiari := 0
	var tutti := 0
	for pezzo in _pezzi(arena):
		if not String(pezzo.name).contains("pavimento"):
			continue
		var forma := pezzo.mesh.surface_get_arrays(0)
		var vertici: PackedVector3Array = forma[Mesh.ARRAY_VERTEX]
		var colori: PackedColorArray = forma[Mesh.ARRAY_COLOR]
		var indici: PackedInt32Array = forma[Mesh.ARRAY_INDEX]
		for i in 30:
			for k in 9:
				var p := Vector2((i / 29.0 - 0.5) * largo, (k / 8.0 - 0.5) * float(dati[2]) + sotto).rotated(giro) \
						+ Vector2(float(dati[0]), float(dati[1]))
				for t in range(0, indici.size(), 3):
					var a := vertici[indici[t]]
					var b := vertici[indici[t + 1]]
					var c := vertici[indici[t + 2]]
					if absf(a.y) > 0.01 or absf(b.y) > 0.01 or absf(c.y) > 0.01 or not Geometry2D.point_is_inside_triangle(p,
							Vector2(a.x, a.z), Vector2(b.x, b.z), Vector2(c.x, c.z)):
						continue
					tutti += 1
					# Il dipinto ha meno trama del tappeto (l'alfa) ed è quasi bianco.
					chiari += 1 if colori[indici[t]].a < 0.5 else 0
					break
	return float(chiari) / maxi(tutti, 1)


## **Niente spunta da un pavimento** (22/12/2026). Le colonne del portico finiscono dentro
## la lastra del ballatoio, e la palla bianca che i piloni gonfiabili hanno in cima usciva a
## metà dal pavimento: cinque mezze palle, dove si cammina. La controprova posa un cubetto
## sul ballatoio, sopra una colonna: lo stesso conto deve vederlo.
func _i_piani_sono_interi(arena: Node3D) -> void:
	var bucati := piani_bucati(arena)
	_conta("niente spunta dal pavimento sopra i muri che lo reggono",
			bucati.is_empty(), ", ".join(PackedStringArray(bucati.keys())))
	var cubetto := MeshInstance3D.new()
	cubetto.set_meta(&"parte", "controprova")
	cubetto.mesh = BoxMesh.new()
	cubetto.position = Vector3(0.0, 7.3, 23.05)
	cubetto.add_to_group(Giocattolo.GRUPPO)
	arena.add_child(cubetto)
	_conta("controprova: un cubetto sopra una colonna del portico si vede",
			piani_bucati(arena).has("portico, colonna 2"), "")
	arena.remove_child(cubetto)
	cubetto.queue_free()


## I muri che reggono un piano e da cui, sopra quel piano, spunta qualcosa: `{nome: metri}`.
## Si guardano i vertici del vestito dentro l'impronta del muro, fino a un metro e mezzo sopra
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
		if not (figlio is MeshInstance3D and figlio.has_meta(&"parte")):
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
	var cuciture := 0
	var vasca := PackedVector2Array()
	for zona: Dictionary in (arena.call("pianta") as Dictionary)["zone"]:
		if zona["nome"] == "catino":
			vasca = Apertura._contorno(zona["poligono"])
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
			# A passi disuguali: a passi uguali cadevano tutti sulle cuciture, o nessuno.
			for t in [-0.37, -0.23, -0.11, 0.07, 0.19, 0.31]:
				for altezza in [minf(1.35, misura.y * 0.55), misura.y * 0.45]:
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
					# Di là dal perimetro non c'è nessuno a guardare: la schiena dei muri di fuori non si modella.
					if maxf(absf(da.x), absf(da.z)) > 40.8:
						continue
					# E sotto terra, fuori dalla vasca, nemmeno: le sue facce scendono due metri sotto il pavimento.
					if da.y < 0.0 and not Geometry2D.is_point_in_polygon(Vector2(da.x, da.z), vasca):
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
					if scarto < -DIETRO and scarto >= -CUCITURA:
						cuciture += 1
					elif scarto < -DIETRO or scarto > DAVANTI:
						storti += 1
						dove_storti[String(m.get("nome", ""))] = true
					if absf(scarto) > peggiore:
						peggiore = absf(scarto)
						dove_peggiore = "%s, quota %.1f" % [String(m.get("nome", "")), su_muro.y]
	if dove_storti.size() > 0:
		dove_peggiore += "; fuori misura su: " + ", ".join(PackedStringArray(dove_storti.keys()))
	return [raggi, storti, peggiore, dove_peggiore, cuciture]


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
	# chi ha vinto salta (è lui che salta, coi piedi suoi: si guarda il suo piede più basso).
	var piedi := []
	for osso in ["foot_l", "foot_r"]:
		var piede := BoneAttachment3D.new()
		piede.bone_name = osso
		(giocatore.corpo().get("_scheletro") as Skeleton3D).add_child(piede)
		piedi.append(piede)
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
		salto = maxf(salto, minf((piedi[0] as Node3D).global_position.y, (piedi[1] as Node3D).global_position.y) - giocatore.global_position.y)
		await process_frame
	var durata := float(Time.get_ticks_msec() - inizio) / 1000.0
	_conta("la camera della festa non entra in niente e vede chi ha vinto",
			dentro == 0 and coperto == 0, "%d fotogrammi dentro un solido, %d coperta" % [dentro, coperto])
	for piede: Node in piedi:
		piede.queue_free()
	_conta("chi ha vinto salta (tutti e due i piedi più su di trenta centimetri)", salto > 0.3, "%.2f m" % salto)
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
