extends SceneTree

## Cuoce la rete di cammino dell'arena e la salva nel repository.
##
## **Perché in anticipo e non all'apertura della scena.** La pagina web gira senza
## thread (`variant/thread_support=false`, e su GitHub Pages non si può fare
## altrimenti): lì una cottura sarebbe mezzo secondo di gioco fermo in faccia a chi
## ha appena aperto il link. Cotta qui, l'arena la carica e basta.
##
## **Accanto alla rete si scrive l'impronta della pianta da cui è nata.** È quello
## che permette al collaudo di dire «questa rete è vecchia» il giorno che si sposta
## un muro nel `.json` — altrimenti il bot cammina dentro il muro e non se ne
## accorge nessuno. La pianta è un file di testo che si corregge a mano, e questa è
## la sua guardia.
##
## Uso:  godot --headless --path . -s tools/cuoci_percorsi.gd [-- mappa=piana]
##
## Si cuoce l'arena vestita: gli oggetti in mezzo al campo (`Gonfiabile`) sono ostacoli, e la
## rete deve conoscerli. Se cambiano loro, si ricuoce anche senza toccare la pianta.

## Il corpo di chi cammina: raggio 0,42 e altezza 1,8 sono quelli del giocatore e
## dell'avversario, che sono lo stesso corpo. Il raggio si arrotonda in su, così la
## rete non passa mai più vicino a un muro di quanto ci si possa passare davvero.
const RAGGIO := 0.5
const ALTEZZA := 1.8

## Quanto si scavalca camminando. Le sponde a pavimento sporgono sette centimetri
## e gli zoccoli poco più; i cassoni sono alti due metri e restano ostacoli, che è
## esattamente quello che devono essere.
##
## Il corpo ne sale 48 (`Gradino.ALTEZZA`, dalla tappa 10): la rete resta sotto, così
## non chiede mai un gradino che il corpo non sale. Fino al 04/10/2026 era il
## contrario — la rete 40, il corpo 12 — e la strada passava dove i piedi si
## fermavano. Con celle alte 20 cm, del resto, 48 diventerebbe comunque 40.
const SCALINO := 0.4

## La rampa più ripida dell'arena è quella che sale in piattaforma nell'ocra: 3,5
## metri di dislivello in 3,8 di pianta, cioè 43°. Il tetto sta appena sopra.
const PENDENZA_MASSIMA := 47.0

## La griglia della cottura. Un quarto di metro su un'arena di sessantasei è la
## misura in cui una rampa larga sette metri resta larga sette metri.
const CELLA := 0.25
const CELLA_ALTA := 0.2

## Sotto questa superficie un pezzo di rete è un'isola: il tetto di un cassone, il
## box del catino. Scartarle serve a non far calcolare percorsi verso posti dove
## non si sale.
const ISOLA_MINIMA := 2.0


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	Arena.mappa = Mappe.da_riga()
	if Arena.mappa == "":
		quit(1)
		return
	var arena: Node = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	# Due fotogrammi: la scena si costruisce in `_ready`, e le forme di collisione
	# esistono per il parser solo dopo che sono entrate nell'albero.
	await process_frame
	await process_frame

	var rete := _rete_vuota()
	var sorgente := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(rete, sorgente, arena)
	if Posti.e_a_posti(arena.call("pianta")):
		_fianchi_delle_rampe(sorgente, arena.call("pianta"))
	if sorgente.has_data():
		NavigationServer3D.bake_from_source_geometry_data(rete, sorgente)

	if Posti.e_a_posti(arena.call("pianta")):
		_senza_isole(rete, (arena.get("_rinascite") as Array)[0]["dove"])

	var poligoni := rete.get_polygon_count()
	var vertici := rete.get_vertices().size()
	print("cotti %d poligoni su %d vertici" % [poligoni, vertici])
	if poligoni == 0:
		printerr("la cottura non ha prodotto niente: la rete non si salva")
		quit(1)
		return

	var esito := ResourceSaver.save(rete, Mappe.rete(Arena.mappa))
	if esito != OK:
		printerr("non si è potuta salvare la rete: errore %d" % esito)
		quit(1)
		return

	_scrivi_impronta(poligoni, vertici)
	print("salvata in ", Mappe.rete(Arena.mappa))
	print("impronta in ", Mappe.impronta(Arena.mappa))
	quit()


## **Una rampa si imbocca dal piede, non dal fianco** (mappe a posti, 25/12/2026). Dove il fianco è più
## basso di uno scalino la rete ci saliva di traverso; la strada passava lì, e l'avversario restava a
## spingere contro il pezzo di fianco un po' più alto. Una striscia lungo ogni fianco la chiude: dentro
## la rampa, che fuori stringeva i passaggi ai suoi piedi.
## Larga più di una cella, o fra due celle passa inosservata.
const STRISCIA := 0.3


func _fianchi_delle_rampe(sorgente: NavigationMeshSourceGeometryData3D, pianta: Dictionary) -> void:
	for r: Dictionary in pianta["rampe"]:
		var s := Posti.cuneo(r)
		var basso := minf(s[0].y, s[1].y)
		for lato: Array in [[s[0], s[1], s[3]], [s[3], s[2], s[0]]]:
			var dentro := ((lato[2] as Vector3) - (lato[0] as Vector3)) * Vector3(1, 0, 1)
			dentro = dentro.normalized() * STRISCIA
			sorgente.add_projected_obstruction(PackedVector3Array([lato[0], lato[1], lato[1] + dentro, lato[0] + dentro]),
					basso - 0.2, absf(s[0].y - s[1].y), false)


## **Via i pezzi di rete dove non si arriva** (mappe a posti, 25/12/2026): le cime dei muri e dei
## ripari, il dentro dei piani pieni e dei piloni. La strada parte dal pezzo di rete più vicino ai
## piedi: in una nicchia stretta della GROTTA era il dentro di un pilone, e l'avversario ci restava
## contro finché qualcuno non lo colpiva. Resta il pezzo su cui sta la prima ricomparsa; che da lì si
## arrivi dappertutto lo dice `prova_mappe`.
func _senza_isole(rete: NavigationMesh, dove: Vector3) -> void:
	var vertici := rete.get_vertices()
	var quanti := rete.get_polygon_count()
	var padre := PackedInt32Array(range(quanti))
	var lati := {}
	var vicino := 0
	var distanza := INF
	for i in quanti:
		var p := rete.get_polygon(i)
		for k in p.size():
			distanza = minf(distanza, vertici[p[k]].distance_to(dove))
			if distanza == vertici[p[k]].distance_to(dove):
				vicino = i
			var lato := [vertici[p[k]].snappedf(0.05), vertici[p[(k + 1) % p.size()]].snappedf(0.05)]
			lato.sort()
			if lati.has(lato):
				padre[_capo(padre, i)] = _capo(padre, lati[lato])
			lati[lato] = i
	var tenuti: Array[PackedInt32Array] = []
	for i in quanti:
		if _capo(padre, i) == _capo(padre, vicino):
			tenuti.append(rete.get_polygon(i))
	rete.clear_polygons()
	for p in tenuti:
		rete.add_polygon(p)
	print("tolti %d poligoni di isole su %d" % [quanti - tenuti.size(), quanti])


func _capo(padre: PackedInt32Array, i: int) -> int:
	while padre[i] != i:
		i = padre[i]
	return i


func _rete_vuota() -> NavigationMesh:
	var rete := NavigationMesh.new()
	rete.cell_size = CELLA
	rete.cell_height = CELLA_ALTA
	rete.agent_radius = RAGGIO
	rete.agent_height = ALTEZZA
	rete.agent_max_climb = SCALINO
	rete.agent_max_slope = PENDENZA_MASSIMA
	rete.region_min_size = ISOLA_MINIMA
	# Si guardano **le forme di collisione**, non le mesh: nell'arena la parte che
	# si vede e la parte che ferma sono due cose diverse, e a chi cammina interessa
	# la seconda. Le insegne, i lucernari e gli anelli del rimbalzo sono decori
	# puri e qui non esistono, che è giusto.
	rete.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	rete.geometry_collision_mask = Strati.SOLIDO
	# Un pertugio alto meno di un corpo non è un passaggio: senza questo la rete
	# ne fa uno sotto le rampe.
	rete.filter_walkable_low_height_spans = true
	return rete


## L'impronta è il `sha256` della pianta: due righe, e il collaudo può dire se la
## rete racconta l'arena di oggi o quella di ieri.
func _scrivi_impronta(poligoni: int, vertici: int) -> void:
	var scheda := {
		"pianta": Mappe.pianta(Arena.mappa),
		"impronta": FileAccess.get_sha256(Mappe.pianta(Arena.mappa)),
		"cotta_il": Time.get_date_string_from_system(),
		"poligoni": poligoni,
		"vertici": vertici,
		"cotta_per": {
			"raggio": RAGGIO,
			"altezza": ALTEZZA,
			"scalino": SCALINO,
			"pendenza_massima": PENDENZA_MASSIMA,
			"cella": CELLA,
		},
	}
	var file := FileAccess.open(Mappe.impronta(Arena.mappa), FileAccess.WRITE)
	file.store_string(JSON.stringify(scheda, "  ") + "\n")
	file.close()
