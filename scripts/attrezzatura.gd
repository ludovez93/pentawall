class_name Attrezzatura
extends RefCounted

## **L'attrezzatura della gara** (tappa 19, passo S1): il bersaglio imbottito sul suo telaio, le sfere di vetro dei
## potenziamenti, la capsula del bottino. Prima erano dischi e palle di un colore solo, e in un paese vero sembravano di un
## altro gioco. Colori, misure e solidi sono quelli di prima: cambia di che cosa sono fatti. Valgono in tutte le mappe.
##
## Una pelle sola per tutto (`attrezzatura.gdshader`), col suo foglio: il bersaglio e la palla a specchio li ha resi Blender
## (`attrezzatura.py`), i simboli li disegna `foglio_attrezzatura.py`. Qui si fanno le forme, una volta, e si prestano.

const FOGLIO := "res://assets/attrezzatura/attrezzatura.png"
const PELLE := "res://assets/attrezzatura/attrezzatura.gdshader"
## Di che cosa è fatto un pezzo: sta nell'alfa del colore dei vertici.
const DIPINTO := 1.0
const METALLO := 0.75
const GOMMA := 0.5
const VETRO := 0.25
const VETRO_LUNGO := 0.0

const ALLUMINIO := Color(0.86, 0.88, 0.92)
const NERO := Color(0.16, 0.17, 0.22)
const NAVY := Color(0.14, 0.18, 0.40)
## Il posto dei simboli nel foglio, nell'ordine in cui ci sono disegnati.
const SIMBOLI := ["doppio", "turbo", "fantasma", "radar", "fulmine", "ladro", "capsula"]

static var _pelle: ShaderMaterial = null
static var _forme := {}


static func pelle() -> ShaderMaterial:
	if _pelle == null:
		_pelle = ShaderMaterial.new()
		_pelle.shader = load(PELLE)
		_pelle.set_shader_parameter("foglio", load(FOGLIO))
	return _pelle


static func pezzo(forma: ArrayMesh) -> MeshInstance3D:
	var fuori := MeshInstance3D.new()
	fuori.mesh = forma
	fuori.material_override = pelle()
	fuori.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return fuori


# ------------------------------------------------------------------ il bersaglio

## Mezzo disco, col cardine in x = 0 sul filo davanti: `lato` 1 la metà destra, -1 la sinistra. Aperte fanno il disco intero,
## chiuse stanno faccia contro faccia, e da davanti se ne vede il dorso.
static func mezzo_disco(raggio: float, spesso: float, lato: float) -> ArrayMesh:
	var chiave := "mezzo %.2f" % lato
	if _forme.has(chiave):
		return _forme[chiave]
	var g := Forma.new()
	var spicchi := 14
	# Davanti: imbottito, quindi un filo bombato. Il foglio porta già cuciture e ombre.
	var giri := [[0.0, 0.0], [0.42, -0.004], [0.90, -0.016], [1.0, -0.036]]
	for k in giri.size() - 1:
		for i in spicchi:
			var quattro: Array[Vector3] = []
			for c: Array in [[k, i], [k + 1, i], [k + 1, i + 1], [k, i + 1]]:
				var a := PI * (float(c[1]) / spicchi - 0.5)
				var r: float = giri[c[0]][0] * raggio
				quattro.append(Vector3(cos(a) * r * lato, sin(a) * r, giri[c[0]][1]))
			var uv: Array[Vector2] = []
			for p in quattro:
				uv.append(Vector2(320.0 + p.x / raggio * 318.0, 320.0 - p.y / raggio * 318.0) / 1024.0)
			g.quadro(quattro, Vector3.BACK, uv, Color(1, 1, 1, DIPINTO))
	# Il bordo di gomma e il dietro.
	for i in spicchi:
		var a := PI * (float(i) / spicchi - 0.5)
		var b := PI * (float(i + 1) / spicchi - 0.5)
		var da := Vector3(cos(a) * lato, sin(a), 0.0) * raggio
		var fino := Vector3(cos(b) * lato, sin(b), 0.0) * raggio
		var avanti := Vector3(0, 0, giri[3][1])
		var dietro := Vector3(0, 0, -spesso)
		g.quadro([da + avanti, da + dietro, fino + dietro, fino + avanti], (da + fino).normalized(), [], Color(NAVY, GOMMA))
		var uv: Array[Vector2] = []
		for p: Vector3 in [Vector3.ZERO, fino, da, Vector3.ZERO]:
			uv.append(Vector2(832.0 - p.x / raggio * 190.0, 192.0 - p.y / raggio * 190.0) / 1024.0)
		g.quadro([dietro, fino + dietro, da + dietro, dietro], Vector3.FORWARD, uv, Color(0.85, 0.85, 0.9, DIPINTO))
	_forme[chiave] = g.mesh()
	return _forme[chiave]


## Il telaio: un tubo tondo attorno al disco, i due perni e le staffe che lo tengono al muro.
static func telaio(raggio: float) -> ArrayMesh:
	if _forme.has("telaio"):
		return _forme["telaio"]
	var g := Forma.new()
	var dritto := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
	g.anello(raggio + 0.045, 0.028, 32, 5, Color(ALLUMINIO, METALLO), dritto)
	for su: float in [-1.0, 1.0]:
		g.tubo(Vector3(0, su * (raggio - 0.02), 0), Vector3(0, su * (raggio + 0.08), 0), 0.045, 8, Color(NERO, GOMMA))
		g.tubo(Vector3(0, su * (raggio + 0.045), 0), Vector3(0, su * (raggio - 0.12), -0.34), 0.024, 5, Color(ALLUMINIO, METALLO))
	_forme["telaio"] = g.mesh()
	return _forme["telaio"]


# ------------------------------------------------------------------ le sfere e la capsula

## Una sfera: la palla di vetro col simbolo dentro, stretta fra due ghiere di metallo.
static func sfera(tipo: String, colore: Color, raggio: float) -> ArrayMesh:
	if _forme.has(tipo):
		return _forme[tipo]
	var g := Forma.new()
	g.palla(raggio * 0.97, 22, 11, Color(colore, VETRO), _cella(tipo))
	# Due ghiere, sopra e sotto il simbolo, un po' storte: così si vede che gira.
	var storta := Basis(Vector3.BACK, deg_to_rad(9.0))
	for su: float in [-1.0, 1.0]:
		g.anello(raggio * 0.72, 0.024, 20, 4, Color(ALLUMINIO, METALLO), Transform3D(storta, storta * Vector3(0, su * raggio * 0.68, 0)))
	_forme[tipo] = g.mesh()
	return _forme[tipo]


## Quello che a terra dice «qui»: un tappetino di gomma con la riga del colore.
static func base(tipo: String, colore: Color, dentro: float, fuori: float) -> ArrayMesh:
	var chiave := "base " + tipo
	if _forme.has(chiave):
		return _forme[chiave]
	var g := Forma.new()
	var scuro := Color(NERO, GOMMA)
	var giri := [[dentro - 0.05, 0.0, scuro], [dentro - 0.02, 0.035, scuro], [dentro + 0.02, 0.040, Color(colore, GOMMA)],
			[fuori - 0.02, 0.040, scuro], [fuori + 0.02, 0.035, scuro], [fuori + 0.05, 0.0, scuro]]
	for k in giri.size() - 1:
		for i in 32:
			var quattro: Array[Vector3] = []
			for c: Array in [[k, i], [k, i + 1], [k + 1, i + 1], [k + 1, i]]:
				var a := TAU * float(c[1]) / 32
				quattro.append(Vector3(cos(a) * giri[c[0]][0], giri[c[0]][1], sin(a) * giri[c[0]][0]))
			g.quadro(quattro, Vector3.UP, [], giri[k][2])
	_forme[chiave] = g.mesh()
	return _forme[chiave]


## L'anello ai piedi di chi è potenziato: del suo colore, senza ombre, steso a terra.
static func aura(tipo: String, colore: Color) -> ArrayMesh:
	var chiave := "aura " + tipo
	if not _forme.has(chiave):
		var g := Forma.new()
		g.anello(0.615, 0.065, 32, 6, Color(colore, DIPINTO), Transform3D(Basis().scaled(Vector3(1.0, 0.25, 1.0)), Vector3.ZERO))
		_forme[chiave] = g.mesh()
	return _forme[chiave]


## La capsula del bottino: una fiala di vetro d'oro con la stella dentro, fra due tappi di metallo chiusi da un anello di gomma.
static func capsula(alta: float, grossa: float, oro: Color, chiaro: Color, scuro: Color) -> ArrayMesh:
	if _forme.has("capsula"):
		return _forme["capsula"]
	var g := Forma.new()
	var r := grossa * 0.5
	var dritto := alta * 0.5 - r
	var vetro := dritto * 0.80
	for su: float in [-1.0, 1.0]:
		var tappo := Color(chiaro if su < 0.0 else oro, METALLO)
		var prima := Vector2(r * 1.02, vetro + 0.045)
		for k in 6:
			var a := PI * 0.5 * float(k) / 5.0
			var poi := Vector2(r * 1.02 * cos(a), dritto + r * sin(a))
			g.fascia(prima, poi, su, 18, tappo)
			prima = poi
		g.fascia(Vector2(r * 1.07, vetro - 0.005), Vector2(r * 1.07, vetro + 0.045), su, 18, Color(scuro, GOMMA))
		g.fascia(Vector2(r * 0.95, vetro - 0.005), Vector2(r * 1.07, vetro - 0.005), su, 18, Color(scuro, GOMMA))
		g.fascia(Vector2(r * 1.07, vetro + 0.045), Vector2(r * 1.02, vetro + 0.045), su, 18, Color(scuro, GOMMA))
	var cella := _cella("capsula")
	for i in 18:
		var quattro: Array[Vector3] = []
		var norme: Array[Vector3] = []
		for c: Array in [[-1.0, i], [1.0, i], [1.0, i + 1], [-1.0, i + 1]]:
			var a := TAU * float(c[1]) / 18
			quattro.append(Vector3(cos(a) * r * 0.97, c[0] * vetro, sin(a) * r * 0.97))
			norme.append(Vector3(cos(a), 0, sin(a)))
		var alto := vetro / (r * 0.97)
		g.quadro(quattro, norme, [cella, cella, cella, cella], Color(oro, VETRO_LUNGO), [-alto, alto, alto, -alto])
	_forme["capsula"] = g.mesh()
	return _forme["capsula"]


static func _cella(tipo: String) -> Vector2:
	var k := maxi(SIMBOLI.find(tipo), 0)
	return Vector2((k % 5) * 192.0, 640.0 + (k / 5) * 192.0) / 1024.0


## Le forme si scrivono qui: quadrilateri coi loro colori. Il verso lo decide la normale, non chi scrive.
class Forma:
	var vertici := PackedVector3Array()
	var normali := PackedVector3Array()
	var colori := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var indici := PackedInt32Array()

	func mesh() -> ArrayMesh:
		var dati := []
		dati.resize(Mesh.ARRAY_MAX)
		dati[Mesh.ARRAY_VERTEX] = vertici
		dati[Mesh.ARRAY_NORMAL] = normali
		dati[Mesh.ARRAY_COLOR] = colori
		dati[Mesh.ARRAY_TEX_UV] = uv
		dati[Mesh.ARRAY_TEX_UV2] = uv2
		dati[Mesh.ARRAY_INDEX] = indici
		var fuori := ArrayMesh.new()
		fuori.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
		return fuori

	## Quattro punti in giro. `norma`: una per tutti, o una per punto.
	func quadro(punti: Array[Vector3], norma: Variant, posti: Array[Vector2], colore: Color, alti: Array = []) -> void:
		var primo := vertici.size()
		var media := Vector3.ZERO
		for i in 4:
			var n: Vector3 = norma[i] if norma is Array else norma
			media += n
			vertici.append(punti[i])
			normali.append(n)
			colori.append(colore)
			uv.append(posti[i] if posti.size() == 4 else Vector2(0.95, 0.5))
			uv2.append(Vector2(0.0, alti[i] if alti.size() == 4 else 0.0))
		for tre: Array in [[0, 1, 2], [0, 2, 3]]:
			var a := punti[tre[0]]
			var b := punti[tre[1]]
			var c := punti[tre[2]]
			var fuori := (b - a).cross(c - a)
			if fuori.length_squared() < 1e-12:
				continue
			# Godot disegna il senso orario visto da fuori.
			if fuori.dot(media) > 0.0:
				indici.append_array(PackedInt32Array([primo + tre[0], primo + tre[2], primo + tre[1]]))
			else:
				indici.append_array(PackedInt32Array([primo + tre[0], primo + tre[1], primo + tre[2]]))

	func palla(raggio: float, lati: int, fasce: int, colore: Color, cella: Vector2) -> void:
		for k in fasce:
			for i in lati:
				var quattro: Array[Vector3] = []
				var norme: Array[Vector3] = []
				for c: Array in [[k, i], [k + 1, i], [k + 1, i + 1], [k, i + 1]]:
					var su := PI * (float(c[0]) / fasce - 0.5)
					var a := TAU * float(c[1]) / lati
					var n := Vector3(cos(su) * cos(a), sin(su), cos(su) * sin(a))
					norme.append(n)
					quattro.append(n * raggio)
				quadro(quattro, norme, [cella, cella, cella, cella], colore)

	func anello(raggio: float, grosso: float, lati: int, giro: int, colore: Color, posto: Transform3D) -> void:
		for i in lati:
			for k in giro:
				var quattro: Array[Vector3] = []
				var norme: Array[Vector3] = []
				for c: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k + 1]]:
					var a := TAU * float(c[0]) / lati
					var b := TAU * float(c[1]) / giro
					var asse := Vector3(cos(a), 0, sin(a))
					var n := asse * cos(b) + Vector3.UP * sin(b)
					norme.append(posto.basis * n)
					quattro.append(posto * (asse * raggio + n * grosso))
				quadro(quattro, norme, [], colore)

	func tubo(da: Vector3, a: Vector3, grosso: float, lati: int, colore: Color) -> void:
		var asse := (a - da).normalized()
		var fianco := asse.cross(Vector3.RIGHT if absf(asse.x) < 0.9 else Vector3.UP).normalized()
		var altro := asse.cross(fianco)
		for i in lati:
			var uno := fianco * cos(TAU * i / lati) + altro * sin(TAU * i / lati)
			var due := fianco * cos(TAU * (i + 1) / lati) + altro * sin(TAU * (i + 1) / lati)
			quadro([da + uno * grosso, a + uno * grosso, a + due * grosso, da + due * grosso], [uno, uno, due, due], [], colore)

	## Una fascia tonda fra due punti del profilo (distanza dall'asse, altezza); `su` la ribalta sotto.
	func fascia(prima: Vector2, poi: Vector2, su: float, lati: int, colore: Color) -> void:
		var in_su := Vector2(poi.y - prima.y, prima.x - poi.x).normalized()
		for i in lati:
			var quattro: Array[Vector3] = []
			var norme: Array[Vector3] = []
			for c: Array in [[prima, i], [poi, i], [poi, i + 1], [prima, i + 1]]:
				var a := TAU * float(c[1]) / lati
				var asse := Vector3(cos(a), 0, sin(a))
				quattro.append(asse * c[0].x + Vector3.UP * c[0].y * su)
				norme.append((asse * in_su.x + Vector3.UP * in_su.y * su).normalized())
			quadro(quattro, norme, [], colore)
