extends SceneTree

## **Cuoce la tabella di vista di una mappa** (`Vista`, tappa 17, blocco B): per ogni cella di
## spazio in cui può stare la camera, quali gruppi di pezzi si vedono.
##
## Uso:  godot --headless --path . -s tools/cuoci_vista.gd -- mappa=paese [insieme=4]
## Una mappa grande sono ventimila occhi, sette minuti: `insieme=4` li divide fra quattro Godot.
##
## Una mappa con più di sessantadue gruppi si cuoce a parti (`Vista` le regge): `gruppi=0/2` e poi `gruppi=1/2`, ognuna nel suo file
## (`..._vista.json.0`, `.1`), che si uniscono in `{"parti": [...]}`.
##
## Si cuoce **dopo la rete di cammino** (`tools/cuoci_percorsi.gd`), quando cambia la pianta e
## quando cambia quello che si disegna (`Posti`): la tabella porta
## l'impronta della pianta, e con una pianta diversa il gioco la scarta e disegna tutto.
##
## **Come si guarda.** Un reticolo di occhi ogni `PASSO` metri, solo dove la camera arriva: la
## terza persona sta fino a 4 metri dietro la testa e, guardando in giù, sopra di lei, e il
## corpo salta e cade; quindi da sotto i piedi fino a `SOPRA` metri sopra ogni pavimento che sta
## entro `ATTORNO`. Da ogni occhio un raggio verso ogni elemento disegnato: verso i punti presi
## **sui suoi triangoli veri**, girati verso l'occhio, uno ogni due metri. Un posto intero ne ha
## migliaia: ogni occhio ne guarda `A_TESTA`, sempre diversi, e quelli di una cella — settantadue,
## con le celle intorno — li guardano tutti.
##
## Poi **`A_CASO` camere vere**, messe come le mette il gioco in punti a caso della rete, e queste
## guardano tutto: quello che si scorge solo da uno spiraglio stretto fra due occhi del reticolo —
## una sfera a cinquanta metri, sotto un ponte — si aggiunge alla loro cella e a quelle intorno.
##
## **I margini, tutti dalla parte del disegnare di più:**
## - una cella prende quello che si vede da tutti gli occhi suoi **e delle celle intorno**, per
##   `ANELLI` celle in pianta (sei metri; con due mancavano pochi pixel in 6 inquadrature su 800
##   sulla mappa alta, e in una su 420 sulla piana); in alto no: chi sta più in alto scavalca i muri, e gli spigoli di sopra
##   della cella lo dicono già;
## - quello che sta a ridosso della camera nel gioco è diradato e ci si vede attraverso
##   (`Arena.sfuma`): fino a `SFUMATO` metri dall'occhio fermano solo le facce di sopra e di sotto
##   dei pavimenti e dei tetti, che non si diradano mai;
## - ripari, segni e archi non fanno da paravento;
## - una cella in cui un occhio non è stato cotto resta vuota, e lì il gioco disegna tutto.
##
## Un elemento che sta in due gruppi (un pilone sul confine) è a posto se ne è acceso uno.

const PASSO := Vector3(2.0, 1.5, 2.0)
const ANELLI := 3
const ATTORNO := 6.5
const SOTTO := 2.5
const SOPRA := 8.5
const SFUMATO := Arena.SFUMA_A + 0.1
## Uno ogni quanti metri, sui triangoli, e quanto fuori dalla faccia.
const PUNTI := 2.0
const FUORI := 0.05
const A_TESTA := 300
## Una cosa da prendere è piccola, e da un occhio all'altro può sbucare da uno spigolo: si
## guarda una scatola più grande di lei di tanto, per lato.
const INTORNO_ALLE_COSE := 0.6
const A_CASO := 8000
## Lo strato in più dei pavimenti, per chiedere solo di loro.
const PAVIMENTI := 1 << 10
const NIENTE := -1
const PARTE := "user://vista_parte_%d.bin"

## Quale parte dei gruppi si cuoce, e di quante.
var _parte_dei_gruppi := 0
var _quante_parti := 1

var _spazio: PhysicsDirectSpaceState3D
var _gruppi: Array[String] = []
var _tutti: Array[Dictionary] = []
var _piedi := PackedVector3Array()
var _da := Vector3.ZERO
var _occhi := Vector3i.ZERO
## Per ogni occhio i gruppi che vede, un bit ciascuno; `NIENTE` se la camera lì non arriva. Un
## occhio murato non è un occhio mancante: la camera lì non ci sta (`_murato`).
var _visto := PackedInt64Array()
var _murati := PackedByteArray()
## Le camere a caso: `[dove, gruppi che vede]`.
var _camere: Array = []
var _raggi := 0
var _ultimo := PackedInt32Array()
var _lontano := PhysicsRayQueryParameters3D.new()
var _vicino := PhysicsRayQueryParameters3D.new()


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	Arena.mappa = Mappe.da_riga()
	if Arena.mappa == "":
		quit(1)
		return
	if VestitoStampi.della_mappa(Arena.mappa) != null:
		printerr("questa mappa è vestita a stampi: i suoi gruppi sono gli isolati, duecento, e la tabella la scrive vista_grande.py")
		quit(1)
		return
	Posti.registra = true
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	for i in 6:
		await process_frame
		await physics_frame
	if not Posti.e_a_posti(arena.pianta()):
		printerr("questa mappa non è a posti: non ha gruppi da accendere e spegnere")
		quit(1)
		return
	_spazio = arena.get_world_3d().direct_space_state
	var inizio := Time.get_ticks_msec()
	# Gli aiutanti: lo stesso attrezzo, ognuno con le sue colonne di occhi, che lascia il suo
	# pezzo in un file.
	var insieme := 1
	var quale := 0
	for a in Mappe.argomenti():
		if a.begins_with("insieme="):
			insieme = maxi(1, int(a.trim_prefix("insieme=")))
		elif a.begins_with("parte="):
			quale = int(a.trim_prefix("parte="))
		elif a.begins_with("gruppi="):
			_parte_dei_gruppi = int(a.trim_prefix("gruppi=").get_slice("/", 0))
			_quante_parti = maxi(1, int(a.get_slice("/", 1)))
	var aiutanti := PackedInt32Array()
	if quale == 0:
		for k in range(1, insieme):
			aiutanti.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path",
					ProjectSettings.globalize_path("res://"), "-s", "tools/cuoci_vista.gd", "--",
					"mappa=" + Arena.mappa, "insieme=%d" % insieme, "parte=%d" % k,
					"gruppi=%d/%d" % [_parte_dei_gruppi, _quante_parti]]))
	var caso := RandomNumberGenerator.new()
	caso.seed = 1000 + quale
	var camere := camere_a_caso(arena, A_CASO / insieme, caso)
	_prepara(arena)
	_guarda(insieme, quale)
	for camera in camere:
		_camere.append([camera, _vede(camera, 1)])
	if quale > 0:
		FileAccess.open(PARTE % quale, FileAccess.WRITE).store_var([_visto, _murati, _camere])
		quit()
		return
	for k in aiutanti.size():
		while OS.is_process_running(aiutanti[k]):
			await create_timer(0.2).timeout
		if OS.get_process_exit_code(aiutanti[k]) != 0 or not _unisci(PARTE % (k + 1)):
			printerr("l'aiutante %d non ha finito: la tabella non si salva" % (k + 1))
			quit(1)
			return
	var tabella := _le_celle()
	tabella["impronta"] = FileAccess.get_sha256(Mappe.pianta(Arena.mappa))
	var dove := Mappe.vista(Arena.mappa) + (".%d" % _parte_dei_gruppi if _quante_parti > 1 else "")
	var file := FileAccess.open(dove, FileAccess.WRITE)
	file.store_string(JSON.stringify(tabella, " ") + "\n")
	file.close()
	print("salvata in %s, %d KB, in %.0f s (%d milioni di raggi)" % [dove,
			FileAccess.get_file_as_bytes(dove).size() / 1024,
			(Time.get_ticks_msec() - inizio) / 1000.0, _raggi / 1000000])
	quit()


## Che cosa si guarda, e da dove.
func _prepara(arena: Arena) -> void:
	strati_per_guardare(arena)
	var elementi := elementi_da_vedere(arena)
	for e in elementi:
		for g: String in e["gruppi"]:
			if not _gruppi.has(g):
				_gruppi.append(g)
	if _quante_parti > 1:
		var miei := range(_parte_dei_gruppi, _gruppi.size(), _quante_parti).map(func(i: int) -> String: return _gruppi[i])
		_gruppi.assign(miei)
		for e in elementi:
			e["gruppi"] = (e["gruppi"] as Array).filter(func(g: String) -> bool: return _gruppi.has(g))
		elementi = elementi.filter(func(e: Dictionary) -> bool: return not (e["gruppi"] as Array).is_empty())
	assert(_gruppi.size() <= 62, "troppi gruppi per una maschera sola: %d" % _gruppi.size())
	# Per gruppo, i punti di tutto quello che sta solo lì; a parte chi sta in più d'uno.
	var soli := _tutti
	for g in _gruppi.size():
		soli.append({"maschera": 1 << g, "accende": 1 << g, "punti": PackedVector3Array(), "normali": PackedVector3Array()})
	var a_piu: Array[Dictionary] = []
	var quanti := 0
	for e in elementi:
		quanti += (e["punti"] as PackedVector3Array).size()
		var maschera := 0
		for g: String in e["gruppi"]:
			maschera |= 1 << _gruppi.find(g)
		if (e["gruppi"] as Array).size() == 1:
			var s := soli[_gruppi.find(e["gruppi"][0])]
			s["punti"] = (s["punti"] as PackedVector3Array) + (e["punti"] as PackedVector3Array)
			s["normali"] = (s["normali"] as PackedVector3Array) + (e["normali"] as PackedVector3Array)
		else:
			a_piu.append({"maschera": maschera, "accende": 1 << _gruppi.find(e["gruppi"][0]),
					"punti": e["punti"], "normali": e["normali"]})
	soli.append_array(a_piu)
	print("%d gruppi, %d elementi, %d punti da guardare" % [_gruppi.size(), elementi.size(), quanti])

	# Il reticolo degli occhi: spostato di trenta centimetri dai pavimenti, che stanno a quote tonde.
	var pianta := arena.pianta()
	_piedi = _pavimenti(arena)
	var mezzo := Vector2(float(pianta["misura"]["larghezza"]), float(pianta["misura"]["profondita"])) * 0.5
	var basso := INF
	var alto := -INF
	for p in _piedi:
		basso = minf(basso, p.y)
		alto = maxf(alto, p.y)
	_da = Vector3(-mezzo.x - PASSO.x, basso - SOTTO + 0.3, -mezzo.y - PASSO.z)
	_occhi = Vector3i(ceili((mezzo.x - _da.x) / PASSO.x) + 2, ceili((alto + SOPRA - _da.y) / PASSO.y) + 1,
			ceili((mezzo.y - _da.z) / PASSO.z) + 2)
	_visto.resize(_occhi.x * _occhi.y * _occhi.z)
	_visto.fill(NIENTE)
	_murati.resize(_visto.size())


## Gli occhi, uno per uno: una colonna ogni `insieme`, a partire da `quale`.
func _guarda(insieme: int, quale: int) -> void:
	_ultimo.resize(_tutti.size())
	_lontano.collision_mask = Strati.SOLIDO
	_vicino.collision_mask = PAVIMENTI
	for x in range(quale, _occhi.x, insieme):
		if quale == 0 and x % 10 < insieme:
			print("  %d %% degli occhi" % (100 * x / _occhi.x))
		for z in _occhi.z:
			var quote := _quote_attorno(_piedi, _da.x + PASSO.x * x, _da.z + PASSO.z * z)
			for y in _occhi.y:
				var occhio := _da + PASSO * Vector3(x, y, z)
				if not quote.any(func(q: float) -> bool: return occhio.y > q - SOTTO and occhio.y < q + SOPRA):
					continue
				var i := x + _occhi.x * (z + _occhi.z * y)
				if _murato(occhio):
					_murati[i] = 1
					continue
				_visto[i] = _vede(occhio, 0, absi(hash(i)))


## I gruppi che si vedono da un punto: un bit ciascuno. Con `passo` a zero ne guarda `A_TESTA`
## punti per gruppo, con 1 tutti.
func _vede(occhio: Vector3, passo: int, giro := 0) -> int:
	var accesi := 0
	for k in _tutti.size():
		var s: Dictionary = _tutti[k]
		if accesi & int(s["maschera"]) != 0:
			continue
		# Si comincia dal punto che l'occhio di prima vedeva: quasi sempre basta lui.
		var trovato := _si_vede(occhio, s["punti"], s["normali"], _ultimo[k], giro, passo)
		if trovato >= 0:
			_ultimo[k] = trovato
			accesi |= int(s["accende"])
	return accesi


func _unisci(percorso: String) -> bool:
	var file := FileAccess.open(percorso, FileAccess.READ)
	if file == null:
		return false
	var pezzo: Array = file.get_var()
	file.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(percorso))
	if (pezzo[0] as PackedInt64Array).size() != _visto.size():
		return false
	for i in _visto.size():
		if pezzo[0][i] != NIENTE:
			_visto[i] = pezzo[0][i]
		_murati[i] |= pezzo[1][i]
	_camere.append_array(pezzo[2])
	return true


## Le celle: gli otto occhi agli spigoli e quelli delle celle intorno, più le camere a caso.
func _le_celle() -> Dictionary:
	print("%d occhi e %d camere" % [_visto.size() - _visto.count(NIENTE), _camere.size()])
	var celle := _occhi - Vector3i.ONE
	var in_piu := {}
	for c in _camere:
		var sua := Vector3i((((c[0] as Vector3) - _da) / PASSO).floor())
		for dx in range(-ANELLI, ANELLI + 1):
			for dz in range(-ANELLI, ANELLI + 1):
				var chi := sua + Vector3i(dx, 0, dz)
				in_piu[chi] = int(in_piu.get(chi, 0)) | int(c[1])
	var tabella := PackedByteArray()
	tabella.resize(celle.x * celle.y * celle.z * 2)
	var insiemi := {}
	var piene := 0
	var somma := 0
	for y in celle.y:
		for z in celle.z:
			for x in celle.x:
				var accesi := int(in_piu.get(Vector3i(x, y, z), 0))
				var intera := true
				var qualcuno := false
				for dy in 2:
					for dz in range(-ANELLI, ANELLI + 2):
						for dx in range(-ANELLI, ANELLI + 2):
							var o := Vector3i(x + dx, y + dy, z + dz)
							if o.x < 0 or o.y < 0 or o.z < 0 or o.x >= _occhi.x or o.y >= _occhi.y or o.z >= _occhi.z:
								continue
							var i := o.x + _occhi.x * (o.z + _occhi.z * o.y)
							var suo := dx >= 0 and dx < 2 and dz >= 0 and dz < 2
							if _visto[i] != NIENTE:
								accesi |= _visto[i]
								qualcuno = qualcuno or suo
							elif suo and _murati[i] == 0:
								intera = false
				var dove := 2 * (x + celle.x * (z + celle.z * y))
				if not intera or not qualcuno:
					tabella.encode_u16(dove, Vista.VUOTA)
					continue
				if not insiemi.has(accesi):
					insiemi[accesi] = insiemi.size()
				tabella.encode_u16(dove, insiemi[accesi])
				piene += 1
				for g in _gruppi.size():
					somma += 1 if accesi & (1 << g) != 0 else 0
	assert(insiemi.size() < Vista.VUOTA)
	print("%d celle su %d, %d insiemi diversi; da una cella si vedono in media %.1f gruppi su %d" % [
			piene, celle.x * celle.y * celle.z, insiemi.size(), float(somma) / maxf(piene, 1), _gruppi.size()])
	return {"da": [_da.x, _da.y, _da.z], "passo": [PASSO.x, PASSO.y, PASSO.z],
			"quante": [celle.x, celle.y, celle.z], "gruppi": _gruppi,
			"insiemi": insiemi.keys().map(func(m: int) -> String: return "%x" % m),
			"larghe": tabella.size(),
			"celle": Marshalls.raw_to_base64(tabella.compress(FileAccess.COMPRESSION_DEFLATE))}


## Un punto che si vede da `occhio`, o -1: prima `sicuro`, poi `A_TESTA` sparsi su tutto
## l'elenco, spostati da un occhio all'altro (`giro`).
func _si_vede(occhio: Vector3, punti: PackedVector3Array, normali: PackedVector3Array, sicuro: int, giro: int, passo: int) -> int:
	var quanti := punti.size()
	if (occhio - punti[sicuro]).dot(normali[sicuro]) > 0.0 and libero(_spazio, _lontano, _vicino, occhio, punti[sicuro]):
		return sicuro
	if passo == 0:
		passo = maxi(1, quanti / A_TESTA)
	var i := giro % passo
	while i < quanti:
		var punto := punti[i]
		if (occhio - punto).dot(normali[i]) > 0.0:
			_raggi += 1
			if libero(_spazio, _lontano, _vicino, occhio, punto):
				return i
		i += passo
	return -1


## Che cosa copre, mentre si guarda: ripari, segni e archi no; pavimenti e tetti hanno in più lo
## strato `PAVIMENTI`.
static func strati_per_guardare(arena: Arena) -> void:
	for corpo in arena.get_children():
		if not (corpo is StaticBody3D):
			continue
		if corpo.is_in_group(Apertura.GRUPPO_OGGETTI):
			(corpo as StaticBody3D).collision_layer = 0
		elif corpo.is_in_group(Muratura.GRUPPO_PAVIMENTI) or corpo.has_meta(&"soffitti"):
			(corpo as StaticBody3D).collision_layer |= PAVIMENTI


## Fra l'occhio e un punto non c'è niente che copra: da vicino contano solo i pavimenti, perché
## il resto è diradato. Le due domande (tutto il solido, solo i pavimenti) le presta chi chiama.
static func libero(spazio: PhysicsDirectSpaceState3D, lontano: PhysicsRayQueryParameters3D,
		vicino: PhysicsRayQueryParameters3D, occhio: Vector3, punto: Vector3) -> bool:
	var lungo := occhio.distance_to(punto)
	vicino.from = occhio
	if lungo <= SFUMATO:
		vicino.to = punto
		return _niente_copre(spazio, vicino)
	var oltre := occhio.lerp(punto, SFUMATO / lungo)
	lontano.from = oltre
	lontano.to = punto
	if not spazio.intersect_ray(lontano).is_empty():
		return false
	vicino.to = oltre
	return _niente_copre(spazio, vicino)


## Vero se da vicino niente copre: una faccia dritta è diradata, e si passa oltre quel solido.
static func _niente_copre(spazio: PhysicsDirectSpaceState3D, vicino: PhysicsRayQueryParameters3D) -> bool:
	var passati: Array[RID] = []
	var libera := true
	for tentativo in 4:
		var urto := spazio.intersect_ray(vicino)
		if urto.is_empty():
			break
		if absf((urto["normal"] as Vector3).y) > 0.7:
			libera = false
			break
		passati.append(urto["rid"])
		vicino.exclude = passati
	if not passati.is_empty():
		vicino.exclude = []
	return libera


## La camera lì non ci può stare: è dentro un solido, o sotto l'arena — niente sotto e un
## pavimento sopra. Fuori dal recinto, dove sotto non c'è niente e sopra nemmeno, invece ci va:
## guardando in giù accanto a un muro basso il braccio lo scavalca.
func _murato(occhio: Vector3) -> bool:
	var q := PhysicsPointQueryParameters3D.new()
	q.position = occhio
	q.collision_mask = Strati.SOLIDO
	if not _spazio.intersect_point(q, 1).is_empty():
		return true
	var riga := PhysicsRayQueryParameters3D.create(occhio, occhio + Vector3.DOWN * 60.0, Strati.SOLIDO)
	if not _spazio.intersect_ray(riga).is_empty():
		return false
	riga.to = occhio + Vector3.UP * 60.0
	return not _spazio.intersect_ray(riga).is_empty()


# ------------------------------------------------------------------ cosa si guarda

## Ogni elemento da vedere, coi suoi gruppi, i suoi punti e le loro normali: quelli disegnati da
## `Posti` e, per le cose da prendere, le facce della loro scatola allargata di `intorno`.
static func elementi_da_vedere(arena: Arena, intorno := INTORNO_ALLE_COSE) -> Array[Dictionary]:
	var fuori: Array[Dictionary] = []
	for e in Posti.elementi:
		var punti: Array = _punti_dei_triangoli(e["getto"], int(e["da"]), int(e["a"]))
		fuori.append({"nome": e["nome"], "gruppi": e["gruppi"], "punti": punti[0], "normali": punti[1]})
	for nodo in arena.find_children("*", "Node3D", true, false):
		if not nodo.has_meta(Posti.GRUPPO) or nodo.is_in_group(Giocattolo.GRUPPO):
			continue
		var scatola := AABB((nodo as Node3D).global_position + Vector3(0, 0.5, 0), Vector3.ZERO)
		for pezzo: VisualInstance3D in nodo.find_children("*", "VisualInstance3D", true, false):
			scatola = scatola.merge(pezzo.global_transform * pezzo.get_aabb())
		scatola = scatola.grow(intorno)
		var punti := PackedVector3Array()
		var normali := PackedVector3Array()
		for asse in 3:
			for segno in [0.0, 1.0]:
				for k in 9:
					var v := Vector2(k % 3, k / 3) * 0.5
					var p := Vector3.ZERO
					p[asse] = segno
					p[(asse + 1) % 3] = v.x
					p[(asse + 2) % 3] = v.y
					var n := Vector3.ZERO
					n[asse] = segno * 2.0 - 1.0
					punti.append(scatola.position + scatola.size * p)
					normali.append(n)
		fuori.append({"nome": String(nodo.get_meta(Posti.GRUPPO)), "gruppi": [String(nodo.get_meta(Posti.GRUPPO))], "punti": punti,
				"normali": normali})
	return fuori


## Un punto ogni `PUNTI` metri sui triangoli, appena fuori dalla faccia. I triangolini degli
## spigoli arrotondati si saltano — accanto hanno una faccia vera — a meno che non ci sia altro.
static func _punti_dei_triangoli(getto: Giocattolo.Getto, da: int, a: int) -> Array:
	var punti := PackedVector3Array()
	var normali := PackedVector3Array()
	for minimo in [0.12, 0.0]:
		var presi := {}
		var i := da
		while i < a:
			var p := getto.vertici[getto.indici[i]]
			var q := getto.vertici[getto.indici[i + 1]]
			var r := getto.vertici[getto.indici[i + 2]]
			i += 3
			var croce := (r - p).cross(q - p)
			var lungo := maxf(p.distance_to(q), maxf(q.distance_to(r), r.distance_to(p)))
			if lungo < 0.001 or croce.length() / lungo < minimo or croce.is_zero_approx():
				continue
			var n := croce.normalized()
			var parti := maxi(1, ceili(lungo / PUNTI))
			for u in parti:
				for v in parti - u:
					var dove := p + (q - p) * ((u + 0.333) / parti) + (r - p) * ((v + 0.333) / parti)
					var chiave := Vector3i((dove / 0.9).floor()) * 8 + Vector3i((n * 1.4).round())
					if presi.has(chiave):
						continue
					presi[chiave] = true
					punti.append(dove + n * FUORI)
					normali.append(n)
		if not punti.is_empty():
			break
	return [punti, normali]


## Un punto a caso della rete **a cui si arriva**, per chi ricontrolla la tabella da camere sue: la
## rete ha anche isole dentro i prismi pieni e sopra i tetti, dove non va nessuno.
static func punto_a_caso(arena: Arena) -> Vector3:
	var mappa := arena.get_world_3d().navigation_map
	var casa: Vector3 = arena._rinascite[0]["dove"]
	for tentativo in 200:
		var p := NavigationServer3D.map_get_random_point(mappa, 1, true)
		var strada := NavigationServer3D.map_get_path(mappa, casa, p, true)
		if not strada.is_empty() and strada[-1].distance_to(p) < 0.5:
			return p
	return casa


## Le camere di chi gioca, da punti a caso della rete: la testa, la spalla, e il braccio dietro
## fin dove la sfera della camera trova libero, guardando dove capita. Una su tre a mezz'aria.
static func camere_a_caso(arena: Arena, quante: int, caso: RandomNumberGenerator) -> PackedVector3Array:
	NavigationServer3D.map_force_update(arena.get_world_3d().navigation_map)
	# I punti a caso della rete li tira il motore, col suo seme.
	seed(caso.seed)
	var spazio := arena.get_world_3d().direct_space_state
	var fuori := PackedVector3Array()
	var sfera := PhysicsShapeQueryParameters3D.new()
	sfera.shape = SphereShape3D.new()
	(sfera.shape as SphereShape3D).radius = Giocatore.RAGGIO_CAMERA
	sfera.collision_mask = Strati.SOLIDO
	for i in quante:
		var testa := punto_a_caso(arena) + Vector3(0, Giocatore.ALTEZZA_OCCHI
				+ (caso.randf_range(0.2, 1.06) if i % 3 == 0 else 0.0), 0)
		var verso := Basis(Vector3.UP, caso.randf() * TAU) * Basis(Vector3.RIGHT, caso.randf_range(-1.2, 0.8))
		var qui := testa
		for tratto: Vector3 in [verso * Vector3(Giocatore.SPALLA_TERZA, 0, 0) + Vector3.UP * Giocatore.SOPRA_TERZA,
				verso * Vector3(0, 0, Giocatore.BRACCIO_TERZA)]:
			sfera.transform.origin = qui
			sfera.motion = tratto
			qui += tratto * spazio.cast_motion(sfera)[0]
		fuori.append(qui)
	return fuori


# ------------------------------------------------------------------ dove può stare la camera

## I pavimenti a punti: dove, e a che quota.
static func _pavimenti(arena: Arena) -> PackedVector3Array:
	var fuori := PackedVector3Array()
	var pianta := arena.pianta()
	var piani := []
	for z: Dictionary in pianta["zone"]:
		piani.append([Posti.contorno(z["poligono"]), float(z["quota"]), float(z["quota"])])
	for voce in ["rampe", "scivoli"]:
		for r: Dictionary in pianta.get(voce, []):
			var s := Posti.cuneo(r)
			piani.append([PackedVector2Array([Vector2(s[0].x, s[0].z), Vector2(s[1].x, s[1].z),
					Vector2(s[2].x, s[2].z), Vector2(s[3].x, s[3].z)]), minf(float(r["quota_da"]), float(r["quota_a"])),
					maxf(float(r["quota_da"]), float(r["quota_a"]))])
	for piano: Array in piani:
		var poligono: PackedVector2Array = piano[0]
		var minimo := poligono[0]
		var massimo := poligono[0]
		for p in poligono:
			minimo = minimo.min(p)
			massimo = massimo.max(p)
		var punti := PackedVector2Array(poligono)
		var x := minimo.x
		while x < massimo.x:
			var z := minimo.y
			while z < massimo.y:
				if Geometry2D.is_point_in_polygon(Vector2(x, z), poligono):
					punti.append(Vector2(x, z))
				z += 1.5
			x += 1.5
		for p in punti:
			fuori.append(Vector3(p.x, piano[1], p.y))
			if piano[2] > piano[1]:
				fuori.append(Vector3(p.x, piano[2], p.y))
	return fuori


static func _quote_attorno(piedi: PackedVector3Array, x: float, z: float) -> Array:
	var quote := {}
	for p in piedi:
		if absf(p.x - x) < ATTORNO and absf(p.z - z) < ATTORNO:
			quote[snappedf(p.y, 0.1)] = true
	return quote.keys()
