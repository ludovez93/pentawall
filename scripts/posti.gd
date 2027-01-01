class_name Posti
extends RefCounted

## **Il costruttore delle mappe a posti** (tappa 17, blocco B, 25/12/2026): da una pianta con
## i `posti` (`arene/paese.json`, `arene/castello.json`, `arene/castellone.json`) fa i solidi e, sopra, un vestito grezzo.
## La palestra non passa di qui: ha il suo cantiere in `Arena._costruisci` e `Giocattolo`.
##
## **Quello che si vede nasce dagli stessi numeri di quello che ferma**: per ogni voce della
## pianta il solido e il disegno leggono la stessa forma.
##
## **Pochi pezzi per la scheda.** I solidi restano uno per voce, separati. Il disegno no: tutto
## quello che sta in un posto si unisce per materiale — una mesh coi colori sui vertici per
## muri, rampe, rocce, ripari e archi, una per fascia di pavimenti, due per le sponde (lastre e
## cornici). Ogni mesh porta il suo **gruppo** (`GRUPPO`), che è quello che la tabella di vista
## accende e spegne (`Vista`). Gruppi a sé sono le cose che si vedono da lontano sopra i muri
## (`segni` e `soffitti`) e quelle da prendere (sfere, bersagli, dischi).
##
## **Fra due posti ognuno ha la sua metà del muro** (`tinta_dietro`): se il muro fosse tutto di
## uno dei due, dall'altro lato lo si vedrebbe sempre, e con lui si disegnerebbe tutto il posto
## che sta dietro. Per lo stesso motivo un pilone sul confine, e l'arco sopra un'apertura, stanno
## nella mesh di tutti e due.
##
## Forme della pianta: `zone` (piani a poligono qualunque, pieni da `base` a `quota`), `rampe` e
## `scivoli` (con `piena` e `base`, sotto è pieno; `aspetto: gradoni` disegna i gradini),
## `muri` (`tipo` pilone e paletto sono tondi, aria non si vede; `giro` li mette in diagonale), `rocce` e
## `soffitti` (prismi a poligono: un muro curvo si fa così), archi delle `aperture`, `ripari` e
## `segni` coi loro `solidi` (scatola, cilindro, sfera), `cadute` (una striscia). Scivoli e cadute
## sono anche passaggi a senso unico per gli avversari: la rete di cammino li salta.
##
## L'ordine delle voci conta: alla stessa quota si vede il piano scritto dopo (`prevale_su`).
##
## **Il vestito vero è cotto sul PC** (tappa 18, `Vestito`): un posto che ha il suo file esce da lì, con le
## forme gonfie e la luce già dentro, e quello qui sotto non lo disegna. Un posto che non ce l'ha ancora
## resta grezzo.

## Il metadato con cui una mesh, o una cosa da prendere, dice il suo gruppo.
const GRUPPO := &"gruppo"
## E quello con cui porta, fino al diradato, il suo getto e dove comincia ogni elemento (`Tratti`).
const TRATTI := &"tratti"

const TONDI := ["pilone", "paletto"]
## Lo spessore di una rampa non piena.
const SPESSORE_RAMPA := 0.45
## L'arco parte dentro i due piloni dell'apertura (il loro raggio), coi due tubi a questa distanza
## dal filo del muro: le misure dei disegni del 25/12/2026.
const RAGGIO_PILONE := 0.95
const FUORI_ARCO := 0.42
const PASSI_ARCO := 14

## Quanto è alto il cappello dei muri. Il colore pieno del posto sta lì; il corpo è l'indaco
## dell'arena calma (tappa 14) e i pavimenti il colore spento (`Giocattolo.calmo`): mescolati
## all'indaco i gialli e gli arancioni diventavano marroni (scatto del 25/12/2026).
const CAPPELLO := 0.28

## Fin dove si disegnano sfere, dischi e bersagli (`non_da_lontano`).
const LONTANO_COSE := 50.0

## Le tracce per chi cuoce la tabella: ogni elemento disegnato, coi suoi gruppi e i suoi
## triangoli. Le accende solo l'attrezzo (`tools/cuoci_vista.gd`) e il collaudo.
static var registra := false
## Senza i vestiti cotti: tutto grezzo, come serve a chi li cuoce (`tools/esporta_vestito.gd`).
static var grezzo := false
static var elementi: Array[Dictionary] = []


static func e_a_posti(pianta: Dictionary) -> bool:
	return pianta.has("posti")


# ------------------------------------------------------------------ i solidi

static func solidi(arena: Arena) -> void:
	var pianta := arena.pianta()
	var zone: Array = pianta["zone"]
	for i in zone.size():
		var corpo := _corpo(arena, "zona", i, [Muratura.GRUPPO_MURI, Muratura.GRUPPO_PAVIMENTI])
		for pezzo: PackedVector2Array in arena.pezzi_della_zona(i):
			_prismi(corpo, pezzo, float(zone[i]["base"]), float(zone[i]["quota"]))
	await arena._respiro()
	for voce in ["rampe", "scivoli"]:
		var tutte: Array = pianta.get(voce, [])
		for i in tutte.size():
			var corpo := _corpo(arena, voce, i, [Muratura.GRUPPO_MURI]
					+ ([Arena.GRUPPO_RAMPE] if voce == "rampe" else []))
			_convesso(corpo, cuneo(tutte[i]))
			for sponda: Array in _sponde_dello_scivolo(tutte[i]):
				_forma(corpo, Apertura.scatola(sponda[0]), sponda[1])
			if voce == "scivoli":
				_discesa_dello_scivolo(arena, tutte[i])
	for c: Dictionary in pianta.get("cadute", []):
		_discesa_della_caduta(arena, c)
	await arena._respiro()
	var muri: Array = pianta["muri"]
	for i in muri.size():
		var corpo := _corpo(arena, "muro", i, [Muratura.GRUPPO_MURI, Arena.GRUPPO_PARETI])
		var misura := misura_del_muro(muri[i])
		corpo.transform = posto_del_muro(muri[i])
		if muri[i]["tipo"] in TONDI:
			_forma(corpo, Apertura.cilindro(misura.x * 0.5, misura.y), Transform3D())
		else:
			_forma(corpo, Apertura.scatola(misura), Transform3D())
	for voce in [["rocce", "base", "cima"], ["soffitti", "quota", "cima"]]:
		var tutte: Array = pianta.get(voce[0], [])
		for i in tutte.size():
			_prismi(_corpo(arena, voce[0], i, [Muratura.GRUPPO_MURI]),
					contorno(tutte[i]["poligono"]), float(tutte[i][voce[1]]), float(tutte[i][voce[2]]))
	await arena._respiro()
	# Quello che sta in campo, e gli archi: solidi come un muro, ma non fanno da paravento quando
	# si cuoce la tabella (l'arco e la ciambella hanno un buco che le loro scatole non dicono).
	for voce in ["ripari", "segni"]:
		for o: Dictionary in pianta.get(voce, []):
			var forme := []
			for s: Dictionary in o["solidi"]:
				var c := _punto3(s["centro"])
				match String(s["forma"]):
					"scatola": forme.append([Apertura.scatola(_punto3(s["misura"])), Transform3D(Basis(), c)])
					"cilindro": forme.append([Apertura.cilindro(float(s["raggio"]), float(s["alto"])), Transform3D(Basis(), c)])
					"sfera":
						var sfera := SphereShape3D.new()
						sfera.radius = float(s["raggio"])
						forme.append([sfera, Transform3D(Basis(), c)])
			# I ritti del pozzo per conto loro: un palo non sposta la camera (`Arena.sottili`), la vera sì.
			var pali := forme.filter(func(f: Array) -> bool: return Arena.e_sottile(f[0]))
			if pali.size() < forme.size() and not pali.is_empty():
				Apertura.solido(arena, posto_della_cosa(o), pali, String(o["nome"]).validate_node_name() + " pali")
				forme = forme.filter(func(f: Array) -> bool: return not pali.has(f))
			Apertura.solido(arena, posto_della_cosa(o), forme, String(o["nome"]).validate_node_name())
	for a: Dictionary in pianta.get("aperture", []):
		for tubo: Dictionary in _archi(pianta, a):
			var forme := []
			var anelli: Array = _anelli(tubo["punti"], tubo["raggio"], 8)
			for k in anelli.size() - 1:
				var guscio := ConvexPolygonShape3D.new()
				guscio.points = PackedVector3Array(Array(anelli[k][0]) + Array(anelli[k + 1][0]))
				forme.append([guscio, Transform3D()])
			Apertura.solido(arena, Transform3D(), forme, "arco")


static func _corpo(arena: Node3D, voce: String, i: int, gruppi: Array) -> StaticBody3D:
	var corpo := StaticBody3D.new()
	corpo.collision_layer = Strati.OSTACOLO
	corpo.collision_mask = 0
	corpo.set_meta(voce, i)
	for g in gruppi:
		corpo.add_to_group(g)
	arena.add_child(corpo)
	return corpo


static func _forma(corpo: Node3D, forma: Shape3D, posto: Transform3D) -> void:
	var nodo := CollisionShape3D.new()
	nodo.shape = forma
	nodo.transform = posto
	corpo.add_child(nodo)


static func _convesso(corpo: Node3D, punti: PackedVector3Array) -> void:
	var forma := ConvexPolygonShape3D.new()
	forma.points = punti
	_forma(corpo, forma, Transform3D())


## Un prisma a contorno qualunque: un poligono concavo si spezza in parti convesse.
static func _prismi(corpo: Node3D, pianta_del_pezzo: PackedVector2Array, basso: float, alto: float) -> void:
	for convesso in Geometry2D.decompose_polygon_in_convex(pianta_del_pezzo):
		var punti := PackedVector3Array()
		for p in convesso:
			punti.append(Vector3(p.x, alto, p.y))
			punti.append(Vector3(p.x, basso, p.y))
		_convesso(corpo, punti)


## Un passaggio a senso unico nelle strade degli avversari, dall'alto al basso.
static func _discesa(arena: Node3D, da: Vector3, a: Vector3, cosa: String) -> void:
	var link := NavigationLink3D.new()
	link.bidirectional = false
	link.start_position = da
	link.end_position = a
	link.set_meta(&"discesa", cosa)
	arena.add_child(link)


## Da un bordo da cui ci si butta: uno ogni sei metri circa, da settanta centimetri dentro (la rete
## finisce a mezzo metro dall'orlo) a poco oltre, dove sotto c'è un pavimento sgombro: non una
## rampa che scende proprio lì, né un riparo.
static func _discesa_della_caduta(arena: Arena, c: Dictionary) -> void:
	var p := _punto2(c["da"])
	var q := _punto2(c["a"])
	var lungo := p.distance_to(q)
	if lungo < 1.5:
		return
	var dentro := _dentro_dal_bordo(arena, c)
	var ultimo := -INF
	var metri := 0.7
	while metri < lungo - 0.6:
		var bordo := p.lerp(q, metri / lungo)
		var su := bordo + dentro * 0.7
		var giu := bordo - dentro * 1.3
		if metri - ultimo >= 6.0 and _sgombro(arena, su, float(c["quota"])) and _sgombro(arena, giu, float(c["atterra_a"])):
			_discesa(arena, Vector3(su.x, float(c["quota"]), su.y), Vector3(giu.x, float(c["atterra_a"]), giu.y),
					"caduta")
			ultimo = metri
		metri += 0.5


## C'è un pavimento a quella quota, e niente sopra entro settanta centimetri: si legge la pianta,
## perché i solidi appena nati la fisica non li conosce ancora.
static func _sgombro(arena: Arena, dove: Vector2, quota: float) -> bool:
	if not arena._piano_alla_quota(dove, quota):
		return false
	var pianta := arena.pianta()
	for voce in ["rampe", "scivoli"]:
		for r: Dictionary in pianta.get(voce, []):
			var s := cuneo(r)
			var impronta := PackedVector2Array([Vector2(s[0].x, s[0].z), Vector2(s[1].x, s[1].z),
					Vector2(s[2].x, s[2].z), Vector2(s[3].x, s[3].z)])
			if maxf(s[0].y, s[1].y) > quota - 0.1 and s[4].y < quota + 1.8 \
					and (Geometry2D.is_point_in_polygon(dove, impronta) or _dal_confine(dove, impronta) < 0.7):
				return false
	for m: Dictionary in pianta["muri"]:
		if float(m["quota"]) > quota + 1.8 or float(m["quota"]) + float(m["alto"]) < quota + 0.1:
			continue
		var locale := (dove - _punto2(m["centro"])).rotated(deg_to_rad(float(m.get("giro", 0.0))))
		if (locale.abs() - _punto2(m["misura"]) * 0.5).max(Vector2.ZERO).length() < 0.7:
			return false
	for o: Dictionary in pianta.get("ripari", []) + pianta.get("segni", []):
		if absf(float(o["quota"]) - quota) < 1.0 and dove.distance_to(_punto2(o["dove"])) < 2.6:
			return false
	return true


## Da che parte di un bordo sta il suo pavimento.
static func _dentro_dal_bordo(arena: Arena, c: Dictionary) -> Vector2:
	var p := _punto2(c["da"])
	var q := _punto2(c["a"])
	var dentro := (q - p).normalized().orthogonal()
	return dentro if arena._piano_alla_quota((p + q) * 0.5 + dentro * 0.4, float(c["quota"])) else -dentro


## Dalla cima di uno scivolo al suo piede: un metro e mezzo oltre, o chi scende gira prima di aver
## passato le sponde e ci resta contro.
static func _discesa_dello_scivolo(arena: Node3D, r: Dictionary) -> void:
	var da := _punto2(r["da"])
	var a := _punto2(r["a"])
	var q_da := float(r["quota_da"])
	var q_a := float(r["quota_a"])
	if q_a > q_da:
		var scambio := da
		da = a
		a = scambio
		q_da = float(r["quota_a"])
		q_a = float(r["quota_da"])
	var verso := (a - da).normalized()
	_discesa(arena, Vector3(da.x - verso.x, q_da, da.y - verso.y),
			Vector3(a.x + verso.x * 1.4, q_a, a.y + verso.y * 1.4), "scivolo")


# ------------------------------------------------------------------ le forme

static func misura_del_muro(m: Dictionary) -> Vector3:
	return Vector3(float(m["misura"][0]), float(m["alto"]), float(m["misura"][1]))


static func posto_del_muro(m: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(float(m.get("giro", 0.0)))),
			Vector3(float(m["centro"][0]), float(m["quota"]) + float(m["alto"]) * 0.5, float(m["centro"][1])))


static func posto_della_cosa(o: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(float(o.get("giro", 0.0)))),
			Vector3(float(o["dove"][0]), float(o["quota"]), float(o["dove"][1])))


## Gli otto spigoli di una rampa o di uno scivolo: i quattro di sopra (da-sinistra, a-sinistra,
## a-destra, da-destra) e i quattro sotto di loro, alla `base` se è piena.
static func cuneo(r: Dictionary) -> PackedVector3Array:
	var da := _punto2(r["da"])
	var a := _punto2(r["a"])
	var lato := (a - da).normalized().orthogonal() * float(r["larghezza"]) * 0.5
	var fuori := PackedVector3Array()
	for sotto in [false, true]:
		for v: Array in [[da + lato, r["quota_da"]], [a + lato, r["quota_a"]],
				[a - lato, r["quota_a"]], [da - lato, r["quota_da"]]]:
			var y := float(v[1])
			if sotto:
				y = float(r["base"]) if bool(r.get("piena", false)) else y - float(r.get("spessore", SPESSORE_RAMPA))
			fuori.append(Vector3((v[0] as Vector2).x, y, (v[0] as Vector2).y))
	return fuori


## La posa di una rampa: x di lato, y fuori dal piano inclinato, -z verso `a`. L'origine è nel
## mezzo del piano di sopra. Con lei, la sua lunghezza.
static func _posa_della_rampa(r: Dictionary) -> Array:
	var spigoli := cuneo(r)
	var da := (spigoli[0] + spigoli[3]) * 0.5
	var a := (spigoli[1] + spigoli[2]) * 0.5
	var avanti := (a - da).normalized()
	var destra := avanti.cross(Vector3.UP).normalized()
	return [Transform3D(Basis(destra, destra.cross(avanti), -avanti), (da + a) * 0.5), da.distance_to(a)]


## Le due sponde di uno scivolo, dentro la sua larghezza: `[misura, posa]`.
static func _sponde_dello_scivolo(r: Dictionary) -> Array:
	var alte := float(r.get("sponde_alte", 0.0))
	if alte <= 0.0:
		return []
	var posa: Array = _posa_della_rampa(r)
	var fuori := []
	for lato in [-1.0, 1.0]:
		fuori.append([Vector3(0.26, alte + 0.1, float(posa[1])), (posa[0] as Transform3D)
				* Transform3D(Basis(), Vector3(lato * (float(r["larghezza"]) * 0.5 - 0.13), alte * 0.5 - 0.05, 0.0))])
	return fuori


## I due tubi dell'arco sopra un'apertura, uno per faccia: quello che guarda un posto ha il colore
## dell'altro — dice dove si va passandoci sotto.
static func _archi(pianta: Dictionary, a: Dictionary, passi := PASSI_ARCO) -> Array:
	if not a.has("arco"):
		return []
	var p := _punto2(a["da"])
	var q := _punto2(a["a"])
	var mezzo := (p + q) * 0.5
	var lungo := (q - p).normalized()
	var fuori := lungo.orthogonal()
	var raggio := float(a["arco"]["raggio"])
	var largo := p.distance_to(q) * 0.5 + RAGGIO_PILONE
	var parte := float(a["arco"]["imposta"]) + 0.35
	if not Geometry2D.is_point_in_polygon(mezzo + fuori * 1.5, contorno(_posto(pianta, a["fra"][0])["poligono"])):
		fuori = -fuori
	var archi := []
	for k in 2:
		var centro := mezzo + fuori * (FUORI_ARCO if k == 0 else -FUORI_ARCO)
		var punti := PackedVector3Array()
		for i in passi + 1:
			var t := PI * float(i) / float(passi)
			var piano := centro + lungo * largo * cos(t)
			punti.append(Vector3(piano.x, parte + (float(a["arco"]["monta"]) + 0.7) * sin(t), piano.y))
		archi.append({"colore": a["fra"][1 - k], "punti": punti, "raggio": raggio})
	return archi


## Gli anelli di un tubo lungo una curva piana: `[punti, normali]` per ogni punto della curva.
static func _anelli(curva: PackedVector3Array, raggio: float, lati: int) -> Array:
	var asse := (curva[1] - curva[0]).cross(curva[curva.size() - 1] - curva[0]).normalized()
	var fuori := []
	for i in curva.size():
		var verso := (curva[mini(i + 1, curva.size() - 1)] - curva[maxi(i - 1, 0)]).normalized()
		var su := asse.cross(verso)
		var punti := PackedVector3Array()
		var normali := PackedVector3Array()
		for k in lati:
			var t := TAU * float(k) / float(lati)
			var n := asse * cos(t) + su * sin(t)
			normali.append(n)
			punti.append(curva[i] + n * raggio)
		fuori.append([punti, normali])
	return fuori


# ------------------------------------------------------------------ dove si è

static func _posto(pianta: Dictionary, nome: String) -> Dictionary:
	for p: Dictionary in pianta["posti"]:
		if p["nome"] == nome:
			return p
	push_error("posto sconosciuto nella pianta: %s" % nome)
	return pianta["posti"][0]


## In che posto sta un punto. Dove un posto passa sotto un altro decide la quota: il più alto
## che non stia sopra i piedi. Fuori da tutti, il più vicino.
static func posto_di(pianta: Dictionary, dove: Vector3) -> String:
	var qui := Vector2(dove.x, dove.z)
	var scelto := ""
	var quota := -INF
	var vicino := ""
	var quanto := INF
	for p: Dictionary in pianta["posti"]:
		var poligono := contorno(p["poligono"])
		if Geometry2D.is_point_in_polygon(qui, poligono):
			if scelto == "" or (float(p["quota"]) <= dove.y + 1.0 and float(p["quota"]) > quota):
				scelto = p["nome"]
				quota = float(p["quota"]) if float(p["quota"]) <= dove.y + 1.0 else -INF
		var lontano := _dal_confine(qui, poligono)
		if lontano < quanto:
			quanto = lontano
			vicino = p["nome"]
	return scelto if scelto != "" else vicino


static func _dal_confine(p: Vector2, poligono: PackedVector2Array) -> float:
	var minimo := INF
	for i in poligono.size():
		minimo = minf(minimo, p.distance_to(Geometry2D.get_closest_point_to_segment(p, poligono[i],
				poligono[(i + 1) % poligono.size()])))
	return minimo


# ------------------------------------------------------------------ il vestito

## Il cantiere: un getto per gruppo e per strato, e i colori della pianta.
class Cantiere:
	var pianta: Dictionary
	var getti := {}
	## Per ogni getto, da che vertice a che vertice va ogni elemento che si può diradare (`Tratti`).
	var tratti := {}
	var tinte := {}
	var confini := {}
	## Quello che arriva già cotto: per gruppo, i nomi degli elementi (`Vestito`), o tutti (`VestitoStampi.Tutti`).
	var cotti := {}

	func _init(p: Dictionary) -> void:
		pianta = p
		for posto: Dictionary in p["posti"]:
			tinte[String(posto["nome"]).to_lower()] = Color.html(posto["colore"])
			confini[posto["nome"]] = Posti.contorno(posto["poligono"])

	func tinta(nome: String) -> Color:
		return tinte.get(nome.to_lower(), Color.WHITE)

	## Il corpo dei muri. **Sotto terra è più chiaro**, e i fianchi delle rampe no: nella GROTTA erano
	## tutti lo stesso viola notte, e non si capiva dove finiva uno e cominciava l'altro (scatti del
	## 25/12/2026). Finché non ha le sue luci, chiara viene prima di bella.
	func corpo(nome: String) -> Color:
		var colore := Giocattolo.corpo_calmo(tinta(nome))
		return colore.lerp(tinta(nome), 0.3).lightened(0.12) if sotto_terra(nome) else colore

	func sotto_terra(nome: String) -> bool:
		return (pianta["posti"] as Array).any(func(p: Dictionary) -> bool:
				return float(p["quota"]) < -1.0 and String(p["nome"]).to_lower() == nome.to_lower())

	## Un elemento, disegnato in ogni gruppo a cui appartiene. `pieno`: a ridosso della camera **non** si
	## dirada. Sono i piani pieni, le rampe, le rocce, le gradinate e il recinto: grossi come una casa, a diradarli
	## si guardava dall'altra parte della TORRE, dove il dardo non arriva (pilota, 25/12/2026).
	func metti(nome: String, gruppi: Array, strato: String, disegna: Callable, pieno := false) -> void:
		for g: String in gruppi:
			var suoi: Variant = cotti.get(g)
			if suoi != null and suoi.has(nome):
				continue
			if not getti.has(g):
				getti[g] = {}
			if not getti[g].has(strato):
				getti[g][strato] = Giocattolo.Getto.new()
				tratti[getti[g][strato]] = []
			var getto: Giocattolo.Getto = getti[g][strato]
			var da := getto.indici.size()
			var primo := getto.vertici.size()
			disegna.call(getto)
			if not pieno and getto.vertici.size() > primo:
				(tratti[getto] as Array).append(Vector2i(primo, getto.vertici.size()))
			if Posti.registra and g == gruppi[0]:
				Posti.elementi.append({"nome": nome, "gruppi": gruppi, "getto": getto, "da": da,
						"a": getto.indici.size()})

	## Il posto di una cosa e quelli che la toccano: chi sta sul confine si vede da tutti e due.
	func intorno(posto: String, dove: Vector2, raggio: float) -> Array:
		var fuori := [posto]
		for nome: String in confini:
			if nome != posto and Posti._dal_confine(dove, confini[nome]) < raggio + 0.3:
				fuori.append(nome)
		return fuori


## **Un pezzo grande che si dirada a tratti** (25/12/2026). Quello che sta a ridosso della camera si
## dirada (`Arena._sfuma_da_vicino`), e il materiale che lo fa scarta pixel: sull'iPhone è caro, e
## per questo la palestra lo dà solo ai pezzi vicini. Qui un pezzo è il posto intero, e chi gioca ci
## sta sempre dentro: sarebbe acceso sempre, su tutto.
##
## Allora il pezzo ha un gemello diradato con gli stessi vertici, tutti schiacciati in un punto —
## triangoli senza area, che la scheda butta via. Quando la camera entra nella scatola di un
## elemento (un muro, un pilone, un riparo), le sue posizioni passano dal pezzo al gemello, e tornano
## quando ne esce: si diradano solo quei triangoli, e il resto del posto resta pieno.
class Tratti:
	var _pieno: ArrayMesh
	var _rado: ArrayMesh
	var _gemello: MeshInstance3D
	var _tutto := AABB()
	var _scatole: Array[AABB] = []
	var _tratti: Array[Vector2i] = []
	var _punti := PackedByteArray()
	var _accesi := PackedByteArray()
	var _quanti := 0

	## `getto` è quello da cui è nato il pezzo, `tratti` da che vertice a che vertice va ogni elemento.
	static func dal_getto(pezzo: MeshInstance3D, getto: Giocattolo.Getto, tratti: Array, materiale: Material) -> Tratti:
		var vertici := getto.vertici
		var scatole: Array[AABB] = []
		for tratto: Vector2i in tratti:
			var basso := vertici[tratto.x]
			var alto := basso
			for i in range(tratto.x + 1, tratto.y):
				basso = basso.min(vertici[i])
				alto = alto.max(vertici[i])
			scatole.append(AABB(basso, alto - basso))
		var fuori := Tratti.new(pezzo, getto.mesh(), vertici.to_byte_array(), tratti, scatole, materiale)
		fuori._sposta(fuori._rado, Vector2i(0, vertici.size()), false)
		return fuori

	## `rado` è il gemello, coi vertici già tutti in un punto (o da schiacciare subito dopo); `punti` le
	## posizioni vere, tre numeri da quattro byte l'una; `scatole` quanto spazio prende ogni tratto.
	func _init(pezzo: MeshInstance3D, rado: ArrayMesh, punti: PackedByteArray, tratti: Array, scatole: Array[AABB],
			materiale: Material) -> void:
		_pieno = pezzo.mesh as ArrayMesh
		_rado = rado
		_punti = punti
		_tratti.assign(tratti)
		for scatola in scatole:
			_tutto = scatola if _scatole.is_empty() else _tutto.merge(scatola)
			_scatole.append(scatola.grow(Arena.SFUMA_A))
		_tutto = _tutto.grow(Arena.SFUMA_A)
		_accesi.resize(_scatole.size())
		_accesi.fill(0)
		_gemello = MeshInstance3D.new()
		_gemello.mesh = _rado
		_gemello.material_override = materiale
		_gemello.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_gemello.visible = false
		pezzo.add_child(_gemello)

	## Dalla camera di chi gioca, a ogni fotogramma: si tocca solo quello che cambia.
	func guarda(occhio: Vector3, acceso: bool) -> void:
		if not is_instance_valid(_gemello):
			return
		var qui := acceso and _tutto.has_point(occhio)
		if not qui and _quanti == 0:
			return
		for k in _scatole.size():
			var vicino := 1 if qui and _scatole[k].has_point(occhio) else 0
			if vicino == _accesi[k]:
				continue
			_accesi[k] = vicino
			_quanti += 1 if vicino == 1 else -1
			_sposta(_pieno, _tratti[k], vicino == 0)
			_sposta(_rado, _tratti[k], vicino == 1)
		_gemello.visible = _quanti > 0

	## Se è lui che disegna questo pezzo.
	func di(mesh: ArrayMesh) -> bool:
		return mesh == _pieno

	## Cambia le posizioni vere dei vertici dal numero `da` in poi, e rimette a posto chi li sta disegnando
	## (`Palloni`).
	func sostituisci(da: int, byte: PackedByteArray) -> void:
		var fino := da + byte.size() / 12
		var nuovi := _punti.slice(0, da * 12)
		nuovi.append_array(byte)
		nuovi.append_array(_punti.slice(fino * 12))
		_punti = nuovi
		for k in _tratti.size():
			if _tratti[k].x < fino and _tratti[k].y > da:
				_sposta(_pieno, _tratti[k], _accesi[k] == 0)
				_sposta(_rado, _tratti[k], _accesi[k] == 1)

	## Le posizioni vere di un tratto, o tutte in un punto. Una posizione sono tre numeri da quattro
	## byte, e nella memoria della scheda stanno tutte in fila, prima del resto.
	func _sposta(mesh: ArrayMesh, tratto: Vector2i, vere: bool) -> void:
		var byte := _punti.slice(tratto.x * 12, tratto.y * 12)
		if not vere:
			byte.fill(0)
		mesh.surface_update_vertex_region(0, tratto.x * 12, byte)


## Ogni quante voci della pianta la costruzione lascia passare un fotogramma, quando si prepara dietro
## l'ingresso: trecento muri in uno solo erano 154 millesimi sul PC, e la Home restava ferma.
const VOCI_PER_FOTOGRAMMA := 30


static func veste(arena: Arena) -> void:
	var pianta := arena.pianta()
	if AltoLivello.c_e(arena.mappa_aperta()) and not grezzo:
		await AltoLivello.veste(arena)
		return
	var c := Cantiere.new(pianta)
	if registra:
		elementi.clear()
	if not grezzo:
		await Vestito.metti_i_cotti(arena, c)
		# Una mappa vestita tutta a stampi non ha più niente di grezzo: a passare lo stesso le sue seicento voci si perdeva mezzo
		# secondo di attesa nella Home.
		if (pianta["posti"] as Array).all(func(p: Dictionary) -> bool: return c.cotti.get(p["nome"]) is VestitoStampi.Tutti):
			return
	_pavimenti(arena, c)
	_rampe(c)
	await arena._respiro()
	await _muri(arena, c)
	_rocce(c)
	await arena._respiro()
	await _in_campo(arena, c)
	_archi_e_strisce(arena, c)
	await arena._respiro()
	_sponde(arena, c)
	await arena._respiro()
	await _posa(arena, c)
	_fuori(arena, c)
	await arena._respiro()


## Sopra e sotto il tappeto, che vicino alla camera **non si dirada** (`Arena.sfuma`): diradato, da
## sotto un piano basso si vedrebbe il cielo. I fianchi invece stanno coi muri: quelli di una mesa
## alta quattro metri sono un muro.
static func _pavimenti(arena: Arena, c: Cantiere) -> void:
	var zone: Array = c.pianta["zone"]
	for i in zone.size():
		var z: Dictionary = zone[i]
		var quota := float(z["quota"])
		var fianco := c.corpo(z["tinta"]).lightened(0.12)
		c.metti(z["nome"], [z["posto"]], "pavimento %d" % _fascia(quota), func(g: Giocattolo.Getto) -> void:
			for parte in arena._parti_scoperte(i):
				g.piatto(parte, quota, Vector3.UP, Color.WHITE)
			if bool(z.get("sospesa", false)):
				for pezzo: PackedVector2Array in arena.pezzi_della_zona(i):
					g.piatto(pezzo, float(z["base"]), Vector3.DOWN, Color.WHITE))
		c.metti(z["nome"], [z["posto"]], "muri", func(g: Giocattolo.Getto) -> void:
			for pezzo: PackedVector2Array in arena.pezzi_della_zona(i):
				_fianchi(g, pezzo, float(z["base"]), quota, fianco), not bool(z.get("sospesa", false)))


## A terra, sotto terra, in alto: tre tinte, perché una quota si legga dall'altra.
static func _fascia(quota: float) -> int:
	return 0 if quota < -1.0 else (2 if quota > 1.0 else 1)


static func _rampe(c: Cantiere) -> void:
	for r: Dictionary in c.pianta["rampe"]:
		c.metti(r["nome"], [r["posto"]], "muri", func(g: Giocattolo.Getto) -> void:
			if String(r.get("aspetto", "")) == "gradoni":
				_gradoni(g, r, c.tinta(r["tinta"]))
				return
			_solido_a_spigoli(g, cuneo(r), Giocattolo.RAMPA, Giocattolo.corpo_calmo(c.tinta(r["tinta"])))
			_frecce(g, r), true)
	for r: Dictionary in c.pianta.get("scivoli", []):
		c.metti(r["nome"], [r["posto"]], "muri", func(g: Giocattolo.Getto) -> void:
			var colore := c.tinta(r["tinta"])
			_solido_a_spigoli(g, cuneo(r), colore.lightened(0.35), Giocattolo.corpo_calmo(colore))
			for sponda: Array in _sponde_dello_scivolo(r):
				g.scatola(sponda[0], 0.1, colore, sponda[1], 1), true)


## La faccia di sopra col suo colore, i quattro fianchi e il fondo: `spigoli` come in `cuneo`.
static func _solido_a_spigoli(g: Giocattolo.Getto, s: PackedVector3Array, sopra: Color, fianco: Color) -> void:
	var centro := Vector3.ZERO
	for p in s:
		centro += p / 8.0
	_quadro(g, [s[0], s[1], s[2], s[3]], centro, sopra)
	for f in [[0, 1, 5, 4], [2, 3, 7, 6], [1, 2, 6, 5], [3, 0, 4, 7], [4, 5, 6, 7]]:
		_quadro(g, [s[f[0]], s[f[1]], s[f[2]], s[f[3]]], centro, fianco)


## Un quadrilatero che guarda dalla parte opposta a `dentro`.
static func _quadro(g: Giocattolo.Getto, punti: Array, dentro: Vector3, colore: Color) -> void:
	var fuori: Vector3 = (punti[2] - punti[0]).cross(punti[3] - punti[1])
	if fuori.length_squared() < 0.000001:
		return
	fuori = fuori.normalized()
	if fuori.dot((punti[0] + punti[1] + punti[2] + punti[3]) * 0.25 - dentro) < 0.0:
		fuori = -fuori
	var primo := g.vertici.size()
	for p: Vector3 in punti:
		g.vertici.append(p)
		g.normali.append(fuori)
		g.colori.append(colore)
	g._quadro(primo, fuori)


## Le frecce in salita, come sulle rampe della palestra: una V bianca ogni due metri.
static func _frecce(g: Giocattolo.Getto, r: Dictionary) -> void:
	var posa: Array = _posa_della_rampa(r)
	var salita := Basis() if float(r["quota_a"]) > float(r["quota_da"]) else Basis(Vector3.UP, PI)
	var largo := minf(float(r["larghezza"]), 6.0)
	var quante := int(floor(float(posa[1]) / 2.2))
	for k in quante:
		var z := float(posa[1]) * 0.5 - 1.4 - 2.2 * float(k)
		for verso in [-1.0, 1.0]:
			var braccio := Transform3D(Basis(Vector3.UP, verso * deg_to_rad(52.0)),
					Vector3(verso * largo * 0.13, 0.0, z + 0.5))
			g.scatola(Vector3(0.22, 0.03, largo * 0.36), 0.008, Giocattolo.BIANCO,
					(posa[0] as Transform3D) * Transform3D(salita, Vector3.ZERO) * braccio, 1)


## Una gradinata sopra un piano inclinato: gradini da una ventina di centimetri, col piano della
## collisione a metà di ognuno.
static func _gradoni(g: Giocattolo.Getto, r: Dictionary, colore: Color) -> void:
	var da := _punto2(r["da"])
	var a := _punto2(r["a"])
	var lato := (a - da).normalized().orthogonal() * float(r["larghezza"]) * 0.5
	var salto := float(r["quota_a"]) - float(r["quota_da"])
	var quanti := maxi(2, roundi(absf(salto) / 0.2))
	var base := float(r.get("base", minf(float(r["quota_da"]), float(r["quota_a"])) - SPESSORE_RAMPA))
	for k in quanti:
		var p := da.lerp(a, float(k) / float(quanti))
		var q := da.lerp(a, float(k + 1) / float(quanti))
		var y := float(r["quota_da"]) + salto * (float(k) + 0.5) / float(quanti)
		var spigoli := PackedVector3Array()
		for h in [y, base]:
			for v: Vector2 in [p + lato, q + lato, q - lato, p - lato]:
				spigoli.append(Vector3(v.x, h, v.y))
		# L'alzata nel colore del posto, più scura: da davanti di una gradinata si vedono solo quelle.
		_solido_a_spigoli(g, spigoli, pavimento_di(colore, 1).lightened(0.1 if k % 2 == 0 else 0.0),
				pavimento_di(colore, 1).darkened(0.25))


static func _muri(arena: Arena, c: Cantiere) -> void:
	var fatti := 0
	for m: Dictionary in c.pianta["muri"]:
		fatti += 1
		if fatti % VOCI_PER_FOTOGRAMMA == 0:
			await arena._respiro()
		# Un muro d'aria ferma chi vola oltre il bordo e non si vede.
		if m["tipo"] == "aria":
			continue
		var misura := misura_del_muro(m)
		var posto := posto_del_muro(m)
		var dove := Vector2(posto.origin.x, posto.origin.z)
		var colore := c.tinta(m["tinta"])
		if m["tipo"] in TONDI:
			c.metti(m["nome"], c.intorno(m["posto"], dove, misura.x * 0.5), "muri", func(g: Giocattolo.Getto) -> void:
				var base := posto * Giocattolo._su(-misura.y * 0.5)
				var lati := 20 if m["tipo"] == "pilone" else 10
				g.tondo(misura.x * 0.5, misura.y - 0.05, 0.08, c.corpo(m["tinta"]), base, lati)
				g.tondo(misura.x * 0.5 + 0.045, CAPPELLO, 0.1, colore,
						base * Giocattolo._su(misura.y - CAPPELLO), lati))
			continue
		if not m.has("tinta_dietro"):
			c.metti(m["nome"], [m["posto"]], "muri", func(g: Giocattolo.Getto) -> void:
				if m["tipo"] == "roccia":
					_strati(g, _pianta_del_muro(misura, posto), float(m["quota"]),
							float(m["quota"]) + float(m["alto"]))
				else:
					_muro(g, misura, posto, colore, c.corpo(m["tinta"]), 0.05 if resta_pieno(m) else 0.0),
					resta_pieno(m))
			continue
		var meta := Vector3(misura.x, misura.y, misura.z * 0.5)
		for parte: Array in meta_del_muro(c, m):
			c.metti(m["nome"], [parte[0]], "muri", func(g: Giocattolo.Getto) -> void:
				_muro(g, meta, posto * Transform3D(Basis(), Vector3(0, 0, float(parte[1]) * meta.z * 0.5)),
						c.tinta(parte[0]), c.corpo(parte[0])))


## Il muro fra due posti, a metà: la parte che guarda il posto di `tinta_dietro` è sua. `[posto, da che
## parte]`, uno o meno uno lungo la z del muro.
static func meta_del_muro(c: Cantiere, m: Dictionary) -> Array:
	var misura := misura_del_muro(m)
	var posto := posto_del_muro(m)
	var dove := Vector2(posto.origin.x, posto.origin.z)
	var dietro := String(m["tinta_dietro"]).to_upper()
	var fuori := Vector2(posto.basis.z.x, posto.basis.z.z)
	var suo := 1.0
	if Geometry2D.is_point_in_polygon(dove + fuori * (misura.z * 0.5 + 0.4), c.confini.get(dietro, PackedVector2Array())) \
			or Geometry2D.is_point_in_polygon(dove - fuori * (misura.z * 0.5 + 0.4), c.confini[m["posto"]]):
		suo = -1.0
	return [[m["posto"], suo], [dietro, -suo]]


## Un muro che non si dirada: le gradinate, e il recinto (un muro che non ha un posto dall'altra parte,
## quindi senza `tinta_dietro`). Dietro il recinto c'è il deserto, e correndoci accanto mezzo schermo
## diventava sabbia.
static func resta_pieno(m: Dictionary) -> bool:
	return m["tipo"] == "gradinata" or (m["tipo"] in ["muro", "roccia"] and not m.has("tinta_dietro"))


## Un muro liscio: il corpo scuro e il cappello nel colore del posto, che sporge appena. Le teste
## del cappello restano in pari col muro: le ingoiano i piloni. Dove non ce n'è (le gradinate, i
## fianchi delle salite della GROTTA) sporgono anche loro, di `testa`.
static func _muro(g: Giocattolo.Getto, misura: Vector3, posto: Transform3D, colore: Color, corpo: Color,
		testa := 0.0) -> void:
	var cappello := minf(CAPPELLO, misura.y * 0.25)
	g.scatola(misura - Vector3(0, 0.05, 0), 0.03, corpo, posto * Giocattolo._su(-0.025), 1, 0.12)
	g.scatola(Vector3(misura.x + testa, cappello, misura.z + 0.05), 0.03, colore,
			posto * Giocattolo._su((misura.y - cappello) * 0.5), 1)


static func _pianta_del_muro(misura: Vector3, posto: Transform3D) -> PackedVector2Array:
	var fuori := PackedVector2Array()
	for v in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
		var p: Vector3 = posto * (v * misura * 0.5)
		fuori.append(Vector2(p.x, p.z))
	return fuori


static func _rocce(c: Cantiere) -> void:
	for r: Dictionary in c.pianta.get("rocce", []):
		c.metti(r["nome"], [r["posto"]], "muri", func(g: Giocattolo.Getto) -> void:
			_strati(g, contorno(r["poligono"]), float(r["base"]), float(r["cima"])), true)
	for s: Dictionary in c.pianta.get("soffitti", []):
		# Un gruppo suo: il tetto della GROTTA spunta sopra i muri, e da mezza mappa con lui si
		# disegnava tutto quello che sta sotto terra.
		var tetto := "tetto %s" % s["nome"]
		c.tinte[tetto.to_lower()] = c.tinta(s["posto"])
		c.metti(s["nome"], [tetto], "muri", func(g: Giocattolo.Getto) -> void:
			var colore := Giocattolo.corpo_calmo(c.tinta(tetto))
			_fianchi(g, contorno(s["poligono"]), float(s["quota"]), float(s["cima"]), colore)
			g.piatto(contorno(s["poligono"]), float(s["cima"]), Vector3.UP, colore.lightened(0.1)), true)
		c.metti(s["nome"], [tetto], "pavimento 1", func(g: Giocattolo.Getto) -> void:
			g.piatto(contorno(s["poligono"]), float(s["quota"]), Vector3.DOWN, Color.WHITE))


## Una roccia a fasce di colore, dritta: la forma è quella che ferma.
static func _strati(g: Giocattolo.Getto, poligono: PackedVector2Array, base: float, cima: float) -> void:
	var quanti := maxi(1, roundi((cima - base) / 1.7))
	for k in quanti:
		_fianchi(g, poligono, lerpf(base, cima, float(k) / quanti), lerpf(base, cima, float(k + 1) / quanti),
				Giocattolo.ROCCE[k % Giocattolo.ROCCE.size()])
	g.piatto(poligono, cima, Vector3.UP, Giocattolo.CIMA_ROCCIA)


## I fianchi dritti di un poligono fra due quote. Il fuori si prova, non si deduce dal verso.
static func _fianchi(g: Giocattolo.Getto, poligono: PackedVector2Array, basso: float, alto: float,
		colore: Color) -> void:
	for i in poligono.size():
		var p := poligono[i]
		var q := poligono[(i + 1) % poligono.size()]
		if p.distance_to(q) < 0.001:
			continue
		var fuori := (q - p).normalized().orthogonal()
		if Geometry2D.is_point_in_polygon((p + q) * 0.5 + fuori * 0.01, poligono):
			fuori = -fuori
		var primo := g.vertici.size()
		for v in [Vector3(p.x, basso, p.y), Vector3(q.x, basso, q.y), Vector3(q.x, alto, q.y), Vector3(p.x, alto, p.y)]:
			g.vertici.append(v)
			g.normali.append(Vector3(fuori.x, 0.0, fuori.y))
			g.colori.append(colore)
		g._quadro(primo, Vector3(fuori.x, 0.0, fuori.y))


## I ripari nella mesh del loro posto; i segni, che si vedono sopra i muri da mezza mappa, in un
## gruppo ciascuno: senza, chi vede una mongolfiera si disegna tutto quello che le sta sotto.
static func _in_campo(arena: Arena, c: Cantiere) -> void:
	var fatti := 0
	for voce in ["ripari", "segni"]:
		for o: Dictionary in c.pianta.get(voce, []):
			# Un gonfiabile a spigoli tondi costa come tre muri.
			fatti += 1
			if fatti % (VOCI_PER_FOTOGRAMMA / 3) == 0:
				await arena._respiro()
			var gruppo: String = o["posto"] if voce == "ripari" else "segno %s" % o["nome"]
			var colore := c.tinta(o.get("tinta", o["posto"]))
			# Le palle accese della GROTTA: chiare, che lì sotto sono loro a far vedere dove si va.
			if o["tipo"] == "lume":
				colore = colore.lightened(0.7)
			c.metti(o["nome"], [gruppo], "muri", func(g: Giocattolo.Getto) -> void:
				var posto := posto_della_cosa(o)
				if o.has("anello"):
					var in_piedi := posto * Transform3D(Basis(Vector3.RIGHT, PI * 0.5),
							Vector3(0, float(o["anello"]["centro"]), 0))
					g.tornio(Gonfiabile._anello(float(o["anello"]["grande"]), float(o["anello"]["piccolo"]), 8),
							Gonfiabile._normali_anello(8), colore, in_piedi, 28)
					return
				for s: Dictionary in o["solidi"]:
					_cosa(g, s, posto * Transform3D(Basis(), _punto3(s["centro"])), colore))


static func _cosa(g: Giocattolo.Getto, s: Dictionary, posto: Transform3D, colore: Color) -> void:
	match String(s["forma"]):
		"scatola":
			var misura := _punto3(s["misura"])
			g.scatola(misura, minf(0.3, minf(misura.x, minf(misura.y, misura.z)) * 0.3), colore, posto, 2, 0.25)
		"cilindro":
			var alto := float(s["alto"])
			g.tondo(float(s["raggio"]), alto, 0.25, colore, posto * Giocattolo._su(-alto * 0.5), 18)
		"sfera":
			var raggio := float(s["raggio"])
			g.tornio(Gonfiabile._cerchio(raggio, 9), Gonfiabile._normali_cerchio(9), colore, posto, 16)


static func _archi_e_strisce(arena: Arena, c: Cantiere) -> void:
	for a: Dictionary in c.pianta.get("aperture", []):
		for tubo: Dictionary in _archi(c.pianta, a):
			c.metti("arco %s" % a["nome"], a["fra"], "muri", func(g: Giocattolo.Getto) -> void:
				_tubo(g, tubo["punti"], tubo["raggio"], c.tinta(tubo["colore"])))
	var alzata := 0
	for s: Dictionary in c.pianta.get("cadute", []):
		var p := _punto2(s["da"])
		var q := _punto2(s["a"])
		# Agli angoli due strisce si accavallano: a sette millimetri una dall'altra, o lampeggiano.
		alzata = (alzata + 1) % 3
		var quota := float(s["quota"]) + 0.007 * alzata
		var dentro := _dentro_dal_bordo(arena, s)
		var mezzo := (p + q) * 0.5 + dentro * 0.2
		var giro := Basis(Vector3.UP, atan2(-(q - p).y, (q - p).x))
		# Bianca e blu a tratti: vuol dire «di qui ci si può buttare».
		c.metti(s["nome"], [posto_di(c.pianta, Vector3(mezzo.x, quota, mezzo.y))], "muri", func(g: Giocattolo.Getto) -> void:
			var quanti := maxi(1, roundi(p.distance_to(q) / 0.7))
			for k in quanti:
				var qui := p.lerp(q, (k + 0.5) / quanti) + dentro * 0.2
				g.scatola(Vector3(p.distance_to(q) / quanti, 0.05, 0.32), 0.01,
						Giocattolo.BIANCO if k % 2 == 0 else Giocattolo.BLU,
						Transform3D(giro, Vector3(qui.x, quota + 0.013, qui.y)), 1))


static func _tubo(g: Giocattolo.Getto, curva: PackedVector3Array, raggio: float, colore: Color) -> void:
	var lati := 12
	var anelli := _anelli(curva, raggio, lati)
	var primo := g.vertici.size()
	for anello: Array in anelli:
		for k in lati:
			g.vertici.append(anello[0][k])
			g.normali.append(anello[1][k])
			g.colori.append(colore)
	for i in anelli.size() - 1:
		for k in lati:
			var a := primo + i * lati + k
			var b := primo + i * lati + (k + 1) % lati
			var tre := [[a, a + lati, b + lati], [a, b + lati, b]]
			for t: Array in tre:
				var croce := (g.vertici[t[1]] - g.vertici[t[0]]).cross(g.vertici[t[2]] - g.vertici[t[0]])
				if croce.dot(g.normali[t[0]] + g.normali[t[2]]) > 0.0:
					t = [t[0], t[2], t[1]]
				g.indici.append_array(PackedInt32Array(t))


## Le sponde: la lastra e i quattro listelli, le misure di `Muratura.sponda`, unite per posto in
## due pezzi. Il lampo del rimbalzo è del dardo e degli anelli dell'arena, non della sponda:
## unirle non lo tocca.
static func _sponde(arena: Arena, c: Cantiere) -> void:
	for s: Dictionary in c.pianta["sponde"]:
		var dove := Vector3(float(s["centro"][0]), float(s["quota"]), float(s["centro"][1]))
		var posto := Transform3D(Basis.from_euler(arena._giro_sponda(s) * (PI / 180.0)), dove)
		var faccia := _punto2(s["faccia"])
		var gruppo := posto_di(c.pianta, dove)
		c.metti(s["nome"], [gruppo], "sponde", func(g: Giocattolo.Getto) -> void:
			_cubo(g, Vector3(faccia.x, faccia.y, Muratura.SPESSORE_SPONDA), posto))
		c.metti(s["nome"], [gruppo], "cornici", func(g: Giocattolo.Getto) -> void:
			for lato: Dictionary in Muratura.lati_della_cornice(faccia):
				_cubo(g, lato["mis"], posto * Transform3D(Basis(), lato["pos"])))


static func _cubo(g: Giocattolo.Getto, misura: Vector3, posto: Transform3D) -> void:
	var s := PackedVector3Array()
	for y in [0.5, -0.5]:
		for v in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
			s.append(posto * (Vector3(v.x, y, v.y) * misura))
	_solido_a_spigoli(g, s, Color.WHITE, Color.WHITE)


static func pavimento_di(colore: Color, fascia: int) -> Color:
	var calmo := Giocattolo.calmo(colore)
	return [calmo.darkened(0.25), calmo, calmo.lightened(0.3)][fascia]


## I getti diventano mesh, ognuna col suo gruppo.
static func _posa(arena: Arena, c: Cantiere) -> void:
	var moduli := Giocattolo._materiale_dei_moduli()
	var lastre := Muratura.lucido(Arena.SPONDA)
	var cornici := Muratura.acceso(Arena.NEON_SPONDA, 0.85)
	var tappeto: Texture2D = load(Giocattolo.TAPPETO)
	for g: String in c.getti:
		for strato: String in c.getti[g]:
			var getto: Giocattolo.Getto = c.getti[g][strato]
			var mesh := getto.mesh()
			if mesh == null:
				continue
			var materiale: Material = moduli
			if strato == "sponde":
				materiale = lastre
			elif strato == "cornici":
				materiale = cornici
			elif strato.begins_with("pavimento"):
				var fascia := strato.to_int()
				mesh = _col_tappeto(getto)
				materiale = Gonfiabile.pavimento(tappeto, pavimento_di(c.tinta(g), 1 if c.sotto_terra(g) else fascia), fascia == 2)
				# Le ombre cotte sono della palestra: qui, finché non si cuociono le sue, niente.
				(materiale as ShaderMaterial).set_shader_parameter("ombre", null)
			var pezzo := MeshInstance3D.new()
			pezzo.name = ("%s, %s" % [g, strato]).validate_node_name()
			pezzo.mesh = mesh
			pezzo.material_override = materiale
			pezzo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pezzo.add_to_group(Giocattolo.GRUPPO)
			pezzo.set_meta(GRUPPO, g)
			if getto.indici.size() > 3000:
				await arena._respiro()
			if not strato.begins_with("pavimento"):
				pezzo.set_meta(TRATTI, [getto, c.tratti[getto]])
			arena.add_child(pezzo)


## I pavimenti hanno il tappeto: quattro metri per giro, coordinate dal mondo (`Muratura._prisma`).
static func _col_tappeto(getto: Giocattolo.Getto) -> ArrayMesh:
	var dati := []
	dati.resize(Mesh.ARRAY_MAX)
	var uv := PackedVector2Array()
	for v in getto.vertici:
		uv.append(Vector2(v.x, v.z) * 0.25)
	dati[Mesh.ARRAY_VERTEX] = getto.vertici
	dati[Mesh.ARRAY_NORMAL] = getto.normali
	dati[Mesh.ARRAY_TEX_UV] = uv
	dati[Mesh.ARRAY_INDEX] = getto.indici
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
	return mesh


## Fuori: la sabbia fin dove finiscono i posti, e il canyon di sempre un po' più in là, senza i
## pali della luce della palestra. Fuori dalla tabella: è l'orizzonte. Se c'è il suo file cotto
## (`Vestito.FUORI`) esce da lì.
static func _fuori(arena: Arena, c: Cantiere) -> void:
	if c.cotti.has(Vestito.FUORI):
		return
	var getto := Giocattolo.Getto.new()
	for pezzo in terreno(c):
		getto.piatto(pezzo, -0.02, Vector3.UP, Apertura.SABBIA)
	var materiale := Giocattolo._materiale_dei_moduli()
	Giocattolo._posa(arena, getto.mesh(), materiale, "terreno")
	Giocattolo._fuori(arena, materiale, 18.0, false)


## Il terreno intorno ai posti, in quattro quarti: un poligono col buco in mezzo non si triangola.
static func terreno(c: Cantiere) -> Array[PackedVector2Array]:
	var dentro := PackedVector2Array()
	for nome: String in c.confini:
		var suo := Geometry2D.offset_polygon(c.confini[nome], 0.3)[0]
		if dentro.is_empty():
			dentro = suo
			continue
		for pezzo in Geometry2D.merge_polygons(dentro, suo):
			if not Geometry2D.is_polygon_clockwise(pezzo):
				dentro = pezzo
				break
	var pezzi: Array[PackedVector2Array] = []
	for x in [-320.0, 320.0]:
		for z in [-320.0, 320.0]:
			var quarto := PackedVector2Array([Vector2.ZERO, Vector2(x, 0), Vector2(x, z), Vector2(0, z)])
			pezzi.append_array(Geometry2D.clip_polygons(quarto, dentro))
	return pezzi


# ------------------------------------------------------------------ le cose da prendere

## Le cose che si vedono e non si uniscono — sfere, bersagli, dischi — ognuna nel suo gruppo:
## fra loro e la camera può esserci un muro anche quando il loro posto si vede.
static func segna_le_cose(sfere: Array, bersagli: Array, dischi: Array) -> void:
	for voce: Array in [["sfera", sfere], ["bersaglio", bersagli], ["disco", dischi]]:
		for i in (voce[1] as Array).size():
			(voce[1][i] as Node).set_meta(GRUPPO, "%s %d" % [voce[0], i])


## **Le cose da prendere oltre `LONTANO_COSE` non si disegnano**: un disco sono cinque pezzi e una sfera
## quattro, e dalla cima della TORRE se ne vedevano sei e sei insieme — cinquanta pezzi per figure da
## sei a dieci punti dello schermo. Un disco si colpisce da trenta metri (`Arena.PORTATA_BONUS`). Si fa
## entrando in campo e non prima: chi scalda gli shader dietro l'ingresso guarda da ottanta metri.
static func non_da_lontano(arena: Arena) -> void:
	for nodo in arena.find_children("*", "Node3D", true, false):
		var gruppo := String(nodo.get_meta(GRUPPO, ""))
		if not (gruppo.begins_with("sfera ") or gruppo.begins_with("disco ") or gruppo.begins_with("bersaglio ")):
			continue
		for pezzo: GeometryInstance3D in nodo.find_children("*", "GeometryInstance3D", true, false):
			pezzo.visibility_range_end = LONTANO_COSE


# ------------------------------------------------------------------ attrezzi

static func contorno(punti: Array) -> PackedVector2Array:
	var fuori := PackedVector2Array()
	for p in punti:
		fuori.append(_punto2(p))
	return fuori


static func _punto2(p: Array) -> Vector2:
	return Vector2(float(p[0]), float(p[1]))


static func _punto3(p: Array) -> Vector3:
	return Vector3(float(p[0]), float(p[1]), float(p[2]))
