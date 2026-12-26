class_name Giocattolo
extends RefCounted

## **L'arena-giocattolo** (tappa 10, blocco D): quello che resta di lei e serve a tutte le mappe — il cielo e il sole, i
## colori, il materiale dei pezzi coi colori sui vertici, il canyon delle mappe ancora grezze, e l'attrezzo con cui si
## costruisce una mesh a mano (`Getto`).
##
## Il riferimento l'ha scelto Ludovico il 04/10/2026: NERF Superblast
## (`ricerca-grezza/riferimenti-2026/nerf-superblast/`). I suoi moduli imbottiti hanno vestito la mappa di oggi fino al
## 25/12/2026: adesso il vestito è cotto sul PC (`VestitoArena`).

const CIELO := "res://assets/cielo/cielo_giorno.jpg"
const TAPPETO := "res://assets/giocattolo/tappeto.png"

## I pezzi di un vestito: i collaudi li contano.
const GRUPPO := &"giocattolo"

const ARANCIO := Color(0.98, 0.50, 0.08)
const BLU := Color(0.12, 0.27, 0.82)
const ROSSO := Color(0.90, 0.19, 0.22)
const BIANCO := Color(0.93, 0.93, 0.92)
const VIOLA := Color(0.52, 0.30, 0.90)
const GIALLO := Color(1.0, 0.80, 0.15)

## Le rampe delle mappe ancora grezze: un ocra spento, lontano dall'oro dei punti (tappa 14).
const RAMPA := Color(0.88, 0.52, 0.24)

## **Il corpo dei pannelli è indaco scuro** (tappa 14): arancio, blu, rosso e viola pieni su
## superfici di dieci metri erano la cosa più satura dello schermo. Spegnerli non basta —
## un arancione spento è marrone, e l'arena sembrava di cartone. Il corpo va nella
## famiglia scura del campo della pubblicità di riferimento (blu-viola profondo), con un
## filo del colore dell'ala perché le ali si distinguano ancora; il colore pieno dell'ala
## sta sui bordi, sui cappelli e sulle cornici.
const INDACO := Color(0.17, 0.16, 0.42)
const QUOTA_ALA := 0.14


static func corpo_calmo(colore: Color) -> Color:
	return INDACO.lerp(colore, QUOTA_ALA)


## Un colore pieno un poco più spento: le maglie del pubblico, che riempie e non gareggia.
const CALMA_SATURAZIONE := 0.64
const CALMA_LUCE := 0.70


static func calmo(colore: Color) -> Color:
	return Color.from_hsv(colore.h, colore.s * CALMA_SATURAZIONE, colore.v * CALMA_LUCE, colore.a)

## Le rocce del canyon: strati di terracotta, la cima più chiara.
const ROCCE := [Color(0.86, 0.42, 0.22), Color(0.93, 0.54, 0.28), Color(0.80, 0.34, 0.20)]
const CIMA_ROCCIA := Color(0.97, 0.68, 0.42)
## **Il canyon sta dietro all'arena** (tappa 16, blocco B): le rocce avevano lo stesso arancio
## dei bordi dei muri, e l'arena ci si perdeva dentro. L'arancio schiarito con l'azzurro fa
## grigio: le vicine vanno verso un rosa di polvere, le lontane verso il lilla dell'orizzonte.
const ROCCE_VICINE := 0.48
const ROCCE_LONTANE := 0.74
const POLVERE := Color(0.96, 0.80, 0.84)
const ORIZZONTE := Color(0.78, 0.81, 0.97)

## Dopo le luci: il cielo e il sole.
## `sua`: la luce di una mappa che ne ha una (`Mappe.LUCE_PAESE`).
static func illumina(arena: Node3D, ambiente: Environment, sua := {}) -> void:
	var pelle := PanoramaSkyMaterial.new()
	pelle.panorama = load(sua.get("cielo", CIELO))
	# Le nuvole bianche restano sotto la soglia del bagliore, che è del dardo.
	var quanto := 0.92 if sua.is_empty() else 1.0
	# Nel disegno dell'app l'energia moltiplica la luce e non il colore: alla 2,2 è lo stesso cielo.
	pelle.energy_multiplier = pow(quanto, 2.2) if Disegno.lineare() else quanto
	var cielo := Sky.new()
	cielo.sky_material = pelle
	cielo.radiance_size = Sky.RADIANCE_SIZE_32
	ambiente.sky = cielo
	ambiente.background_mode = Environment.BG_SKY
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	# Molta luce dal cielo e poca dal sole: in Superblast l'arancio resta arancio anche
	# sul fianco in ombra. Con 0,70 di cielo e 0,62 di sole diventava marrone.
	ambiente.ambient_light_color = sua.get("colore_ombra", Color(0.90, 0.94, 1.0))
	# Le ombre a terra sono cotte (tappa 16, blocco B): un po' più di sole e di cielo che in
	# GIOCATTOLO, perché l'ombra scurisca lei e non tutta la scena.
	ambiente.ambient_light_energy = sua.get("forza_ombra", 0.87)
	ambiente.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	# Lineare: i colori escono come sono scritti, saturi, come in Superblast. Con ACES
	# l'arancio e il blu si spegnevano verso il grigio.
	ambiente.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	ambiente.fog_enabled = false
	# Il bagliore è del dardo, e glielo dà la soglia. Col fiorire a 0,12 ci finiva dentro
	# un ottavo dell'immagine intera, e tutto era un filo sfocato (`glow.glsl` di 4.7.2).
	ambiente.glow_bloom = 0.0
	for figlio in arena.get_children():
		if figlio is DirectionalLight3D:
			var sole := figlio as DirectionalLight3D
			sole.light_color = sua.get("colore_sole", Color(1.0, 0.95, 0.86))
			sole.light_energy = sua.get("forza_sole", 0.46)
			# Alto e da sud-ovest: le cime piene di luce, i fianchi a metà.
			sole.rotation_degrees = sua.get("sole", Vector3(-56.0, -40.0, 0.0))
			sole.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY


# ------------------------------------------------------------------ il materiale

static func _materiale_dei_moduli() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.55
	m.metallic_specular = 0.35
	return m


static func _su(y: float) -> Transform3D:
	return Transform3D(Basis(), Vector3(0, y, 0))


# ------------------------------------------------------------------ fuori

## **Fuori dai perimetri**: il canyon e i pali della luce. Sta tutto oltre i muri, più
## alto di loro: da dentro se ne vede la parte che spunta sopra i dodici metri, ed è
## lì che va l'orizzonte. Niente collisione e niente camera che ci arrivi.
##
## `piu_in_la` allontana il primo anello e `coi_pali` spegne i pali della luce, che stanno agli
## angoli della palestra: le mappe a posti sono più larghe (`Posti._fuori`).
static func _fuori(arena: Node3D, materiale: Material, piu_in_la := 0.0, coi_pali := true) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var getti: Array[Getto] = [Getto.new(), Getto.new(), Getto.new(), Getto.new()]
	# Le rocce: un anello di formazioni larghe e stratificate fra 68 e 87 metri dal
	# centro, che si toccano e fanno la parete del canyon; alte abbastanza da spuntare
	# sopra il perimetro anche guardando dall'altra parte dell'arena. Tutto il fuori è
	# cresciuto con l'arena (× 80/66, 06/10/2026): stessi tiri a caso, stessa figura.
	var quante := 14
	for k in quante:
		var angolo := TAU * float(k) / float(quante) + rng.randf_range(-0.08, 0.08)
		var distanza := rng.randf_range(68.0, 87.0)
		# Il canyon sta undici metri più in là (tappa 14): fuori dal perimetro ci sono le
		# tribune, e una roccia ci entrava dentro fino a coprire il tabellone. Gli stessi
		# tiri a caso, la stessa figura.
		distanza += 11.0 + piu_in_la
		var centro := Vector2(cos(angolo), sin(angolo)) * distanza
		_roccia(getti[_quadrante(centro)], centro, rng.randf_range(14.5, 20.6),
				rng.randf_range(26.7, 41.2), ROCCE_VICINE, rng)
	# Un secondo anello, più lontano e più chiaro: la profondità.
	for k in 12:
		var angolo := TAU * (float(k) + 0.5) / 12.0 + rng.randf_range(-0.1, 0.1)
		var distanza := rng.randf_range(127.0, 164.0)
		var centro := Vector2(cos(angolo), sin(angolo)) * distanza
		_roccia(getti[_quadrante(centro)], centro, rng.randf_range(21.8, 31.5),
				rng.randf_range(36.4, 55.8), ROCCE_LONTANE, rng)
	# I pali della luce: sugli angoli e a metà dei lati, appena fuori dal perimetro.
	for dove in [Vector2(-47, -47), Vector2(47, -47), Vector2(47, 47), Vector2(-47, 47),
			Vector2(0, -48.5), Vector2(48.5, 0), Vector2(0, 48.5), Vector2(-48.5, 0)] if coi_pali else []:
		_palo(getti[_quadrante(dove)], dove)
	for k in getti.size():
		_posa(arena, getti[k].mesh(), materiale, "fuori %d" % k)


static func _quadrante(dove: Vector2) -> int:
	return (1 if dove.x > 0.0 else 0) + (2 if dove.y > 0.0 else 0)


## Una formazione del canyon: strati di roccia uno sull'altro, ognuno più stretto in
## cima che alla base e un po' rientrato rispetto a quello sotto, a fasce di colore,
## su un contorno morbido e allungato. È la stratificazione che fa «canyon»: i prismi
## dritti del primo scatto (05/10/2026) sembravano una città di scatoloni marroni.
## `lontano` la sbianca verso il cielo.
static func _roccia(getto: Getto, centro: Vector2, raggio: float, alto: float, lontano: float,
		rng: RandomNumberGenerator) -> void:
	var lati := 14
	var grezzi: Array[float] = []
	for k in lati:
		grezzi.append(rng.randf_range(0.68, 1.14))
	var forma := PackedVector2Array()
	var giro := rng.randf() * TAU
	var allungo := rng.randf_range(1.1, 1.5)
	for k in lati:
		# Ogni raggio fa la media coi vicini: il contorno ondeggia invece di spezzarsi.
		var r := (grezzi[k] * 2.0 + grezzi[(k + 1) % lati] + grezzi[(k + lati - 1) % lati]) * 0.25
		var a := TAU * float(k) / float(lati)
		forma.append(Vector2(cos(a) * allungo, sin(a)).rotated(giro) * r)
	var aria := POLVERE if lontano < 0.6 else ORIZZONTE
	var strati := rng.randi_range(4, 7)
	var y := -2.0
	var scala := raggio
	var spostato := centro
	for s in strati:
		var h := (alto + 2.0) / float(strati) * rng.randf_range(0.75, 1.25)
		var stringe := rng.randf_range(0.84, 0.95)
		var sotto := PackedVector2Array()
		var sopra := PackedVector2Array()
		for punto in forma:
			sotto.append(spostato + punto * scala)
			sopra.append(spostato + punto * scala * stringe)
		# Gli strati bassi più scuri: il piede della roccia sta nella sua ombra.
		var fianco: Color = (ROCCE[s % ROCCE.size()] as Color).darkened(
				0.16 * (1.0 - float(s) / float(strati)))
		getto.tronco(sotto, sopra, y, y + h, fianco.lerp(aria, lontano),
				CIMA_ROCCIA.lerp(aria, lontano))
		y += h
		scala *= stringe * rng.randf_range(0.9, 1.0)
		spostato += Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * raggio * 0.04


## Un palo della luce da stadio-giocattolo: fusto arancio su una base blu, e in cima la
## batteria dei fari, bianca, girata verso il centro.
static func _palo(getto: Getto, dove: Vector2) -> void:
	var base := Transform3D(Basis(), Vector3(dove.x, -0.5, dove.y))
	getto.tondo(0.9, 1.6, 0.3, BLU, base)
	getto.tondo(0.36, 24.95, 0.12, ARANCIO, base * _su(0.05))
	var verso := -dove.normalized()
	var testa := Transform3D(Basis(Vector3.UP, atan2(verso.x, verso.y)), Vector3(dove.x, 24.0, dove.y))
	getto.scatola(Vector3(4.2, 0.5, 0.5), 0.2, ARANCIO, testa * _su(-1.6))
	getto.scatola(Vector3(3.8, 2.4, 0.6), 0.22, BIANCO, testa)
	for i in 3:
		for j in 2:
			getto.scatola(Vector3(0.9, 0.8, 0.16), 0.08, Color(1.0, 0.96, 0.78),
					testa * Transform3D(Basis(), Vector3(-1.2 + 1.2 * float(i), -0.5 + 1.0 * float(j), 0.32)))


# ------------------------------------------------------------------ che cosa c'è in un punto

static func _dentro_un_muro(p: Vector2, pianta: Dictionary, margine: float) -> bool:
	for m in pianta["muri"]:
		var c := Vector2(float(m["centro"][0]), float(m["centro"][1]))
		var locale := (p - c).rotated(deg_to_rad(float(m.get("giro", 0.0))))
		if absf(locale.x) < float(m["misura"][0]) * 0.5 + margine \
				and absf(locale.y) < float(m["misura"][1]) * 0.5 + margine:
			return true
	return false


static func _sopra_una_rampa(p: Vector2, pianta: Dictionary) -> bool:
	for r in pianta["rampe"]:
		var da := Vector2(float(r["da"][0]), float(r["da"][1]))
		var a := Vector2(float(r["a"][0]), float(r["a"][1]))
		var lungo := (a - da).normalized()
		var t := (p - da).dot(lungo)
		var lato := absf((p - da).dot(Vector2(-lungo.y, lungo.x)))
		if t > -1.5 and t < da.distance_to(a) + 1.5 and lato < float(r["larghezza"]) * 0.5 + 1.0:
			return true
	return false


## **I palloni dondolano** (tappa 14): le mongolfiere sopra la mappa di oggi oscillano
## piano attorno a un punto alto sopra l'arena. È il nodo intero che gira, di pochi
## millesimi di giro: nessun pezzo in più e nessuno shader.
const PERNO_PALLONI := Vector3(0.0, 85.0, 0.0)


static func dondola(arena: Node3D, tempo: float) -> void:
	var palloni := arena.get_node_or_null("palloni") as Node3D
	if palloni == null:
		return
	var giro := Basis(Vector3.RIGHT, 0.011 * sin(tempo * 0.9)) 			* Basis(Vector3.BACK, 0.008 * sin(tempo * 0.63 + 1.3))
	palloni.transform = Transform3D(giro, PERNO_PALLONI - giro * PERNO_PALLONI)


# ------------------------------------------------------------------ attrezzi

static func _posa(arena: Node3D, mesh: ArrayMesh, materiale: Material, nome: String) -> void:
	if mesh == null:
		return
	var pezzo := MeshInstance3D.new()
	pezzo.name = nome.replace(" ", "_")
	pezzo.mesh = mesh
	pezzo.material_override = materiale
	pezzo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pezzo.add_to_group(GRUPPO)
	arena.add_child(pezzo)


## **Il getto**: vertici, normali e colori di tanti pezzi messi insieme, che diventano
## una mesh sola. Ogni pezzo arriva già al suo posto e col suo colore: per la scheda,
## un settore intero di muri è una chiamata di disegno.
class Getto:
	var vertici := PackedVector3Array()
	var normali := PackedVector3Array()
	var colori := PackedColorArray()
	var indici := PackedInt32Array()

	func mesh() -> ArrayMesh:
		if indici.is_empty():
			return null
		var dati := []
		dati.resize(Mesh.ARRAY_MAX)
		dati[Mesh.ARRAY_VERTEX] = vertici
		dati[Mesh.ARRAY_NORMAL] = normali
		dati[Mesh.ARRAY_COLOR] = colori
		dati[Mesh.ARRAY_INDEX] = indici
		var fuori := ArrayMesh.new()
		fuori.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
		return fuori

	## Una scatola con gli spigoli arrotondati: ogni faccia è una griglia fitta sugli
	## spigoli, e ogni vertice si proietta sulla scatola più piccola gonfiata del raggio
	## (come `Muratura.scatola_smussata`). Il piano in mezzo è un quadrilatero solo: la
	## luce è un sole e il cielo, uguale su tutta la faccia, e non c'è nebbia. Con
	## `sfuma` il colore scurisce verso il basso, di quella frazione al piede: un'ombra
	## finta che costa niente, perché sta già nei colori dei vertici.
	func scatola(misura: Vector3, raggio: float, colore: Color, posto: Transform3D,
			segmenti := 2, sfuma := 0.0) -> void:
		var meta := misura * 0.5
		var r := minf(raggio, minf(meta.x, minf(meta.y, meta.z)) * 0.98)
		var interno := meta - Vector3.ONE * r
		var campioni := [Giocattolo._campioni(meta.x, r, segmenti),
				Giocattolo._campioni(meta.y, r, segmenti), Giocattolo._campioni(meta.z, r, segmenti)]
		var giro := posto.basis.orthonormalized()
		for asse in 3:
			for segno in [-1.0, 1.0]:
				var asse_u := (asse + 1) % 3
				var asse_v := (asse + 2) % 3
				var us: PackedFloat32Array = campioni[asse_u]
				var vs: PackedFloat32Array = campioni[asse_v]
				var fuori := Vector3.ZERO
				fuori[asse] = segno
				var primo := vertici.size()
				for i in us.size():
					for j in vs.size():
						var p := Vector3.ZERO
						p[asse] = meta[asse] * segno
						p[asse_u] = us[i]
						p[asse_v] = vs[j]
						var dentro := p.clamp(-interno, interno)
						var d := p - dentro
						var n := d.normalized() if d.length_squared() > 0.0000001 else fuori
						var punto := dentro + n * r
						vertici.append(posto * punto)
						normali.append(giro * n)
						colori.append(colore.darkened(sfuma * (0.5 - punto.y / misura.y))
								if sfuma > 0.0 else colore)
				# Godot disegna il senso orario visto da fuori: la griglia va da u a v,
				# e u × v è l'asse della faccia, quindi il verso dipende solo dal segno.
				var righe := vs.size()
				for i in us.size() - 1:
					for j in righe - 1:
						var a := primo + i * righe + j
						var b := a + righe
						var c := b + 1
						var e := a + 1
						if segno > 0.0:
							indici.append_array(PackedInt32Array([a, c, b, a, e, c]))
						else:
							indici.append_array(PackedInt32Array([a, b, c, a, c, e]))

	## Un cilindro coi bordi arrotondati, in piedi sulla base di `posto`.
	func tondo(raggio: float, alto: float, bordo: float, colore: Color, posto: Transform3D,
			lati := 20) -> void:
		var e := minf(bordo, minf(raggio, alto * 0.5) * 0.98)
		var punti := PackedVector2Array([Vector2(0.0, 0.0)])
		var normali_profilo := PackedVector2Array([Vector2(0.0, -1.0)])
		for k in 4:
			var t := -PI * 0.5 + PI * 0.5 * float(k) / 3.0
			punti.append(Vector2(raggio - e + e * cos(t), e + e * sin(t)))
			normali_profilo.append(Vector2(cos(t), sin(t)))
		for k in 4:
			var t := PI * 0.5 * float(k) / 3.0
			punti.append(Vector2(raggio - e + e * cos(t), alto - e + e * sin(t)))
			normali_profilo.append(Vector2(cos(t), sin(t)))
		punti.append(Vector2(0.0, alto))
		normali_profilo.append(Vector2(0.0, 1.0))
		tornio(punti, normali_profilo, colore, posto, lati)

	## Un solido di rotazione attorno all'asse verticale di `posto`: `profilo` va dal
	## basso in alto, in (distanza dall'asse, quota), con la normale di ogni punto. Gli
	## `ultimi` punti del profilo prendono `colore_cima` (la punta di un dardo).
	func tornio(profilo: PackedVector2Array, normali_profilo: PackedVector2Array, colore: Color,
			posto: Transform3D, lati := 20, colore_cima := Color.BLACK, ultimi := 0,
			da_angolo := 0.0, ampiezza := TAU) -> void:
		var giro := posto.basis.orthonormalized()
		var primo := vertici.size()
		for i in lati + 1:
			var a := da_angolo + ampiezza * float(i) / float(lati)
			var verso := Vector3(cos(a), 0.0, sin(a))
			for k in profilo.size():
				vertici.append(posto * (verso * profilo[k].x + Vector3(0.0, profilo[k].y, 0.0)))
				normali.append(giro * (verso * normali_profilo[k].x
						+ Vector3(0.0, normali_profilo[k].y, 0.0)).normalized())
				colori.append(colore_cima if k >= profilo.size() - ultimi else colore)
		var righe := profilo.size()
		for i in lati:
			for k in righe - 1:
				var a := primo + i * righe + k
				var b := a + righe
				# L'angolo cresce da x verso z e il profilo sale: visto da fuori, il
				# senso orario è a, b+1, a+1 (il prodotto dei lati punta dentro).
				indici.append_array(PackedInt32Array([a, b + 1, a + 1, a, b, b + 1]))

	## Un tronco di prisma in coordinate del mondo: il contorno `sotto` alla quota
	## `basso`, il contorno `sopra` (gli stessi punti, stretti attorno allo stesso
	## centro) alla quota `alto`. Fianchi piatti col loro colore, la cima del suo.
	func tronco(sotto: PackedVector2Array, sopra: PackedVector2Array, basso: float,
			alto: float, fianco: Color, cima: Color) -> void:
		var n := sotto.size()
		var mezzo := Vector2.ZERO
		for p in sotto:
			mezzo += p
		mezzo /= float(n)
		for k in n:
			var a := Vector3(sotto[k].x, basso, sotto[k].y)
			var b := Vector3(sotto[(k + 1) % n].x, basso, sotto[(k + 1) % n].y)
			var c := Vector3(sopra[(k + 1) % n].x, alto, sopra[(k + 1) % n].y)
			var d := Vector3(sopra[k].x, alto, sopra[k].y)
			var fuori := (b - a).cross(d - a).normalized()
			var dal_mezzo := (sotto[k] + sotto[(k + 1) % n]) * 0.5 - mezzo
			if fuori.dot(Vector3(dal_mezzo.x, 0.0, dal_mezzo.y)) < 0.0:
				fuori = -fuori
			var primo := vertici.size()
			for v in [a, b, c, d]:
				vertici.append(v)
				normali.append(fuori)
				colori.append(fianco)
			_quadro(primo, fuori)
		var triangoli := Geometry2D.triangulate_polygon(sopra)
		var primo := vertici.size()
		for p in sopra:
			vertici.append(Vector3(p.x, alto, p.y))
			normali.append(Vector3.UP)
			colori.append(cima)
		var i := 0
		while i < triangoli.size():
			var a := vertici[primo + triangoli[i]]
			var b := vertici[primo + triangoli[i + 1]]
			var c := vertici[primo + triangoli[i + 2]]
			var tre := PackedInt32Array([primo + triangoli[i], primo + triangoli[i + 1],
					primo + triangoli[i + 2]])
			if (b - a).cross(c - a).dot(Vector3.UP) > 0.0:
				tre = PackedInt32Array([tre[0], tre[2], tre[1]])
			indici.append_array(tre)
			i += 3

	## Un poligono piano orizzontale alla quota `y`, che guarda verso `verso` (su o giù).
	func piatto(poligono: PackedVector2Array, y: float, verso: Vector3, colore: Color) -> void:
		var triangoli := Geometry2D.triangulate_polygon(poligono)
		var primo := vertici.size()
		for p in poligono:
			vertici.append(Vector3(p.x, y, p.y))
			normali.append(verso)
			colori.append(colore)
		var i := 0
		while i < triangoli.size():
			var tre := PackedInt32Array([primo + triangoli[i], primo + triangoli[i + 1],
					primo + triangoli[i + 2]])
			var a := vertici[tre[0]]
			if (vertici[tre[1]] - a).cross(vertici[tre[2]] - a).dot(verso) > 0.0:
				tre = PackedInt32Array([tre[0], tre[2], tre[1]])
			indici.append_array(tre)
			i += 3

	## Un quadrilatero piano già nei vertici, da `primo`, girato verso `fuori`.
	func _quadro(primo: int, fuori: Vector3) -> void:
		var a := vertici[primo]
		var b := vertici[primo + 1]
		var c := vertici[primo + 2]
		if (b - a).cross(c - a).dot(fuori) > 0.0:
			indici.append_array(PackedInt32Array([primo, primo + 2, primo + 1, primo, primo + 3, primo + 2]))
		else:
			indici.append_array(PackedInt32Array([primo, primo + 1, primo + 2, primo, primo + 2, primo + 3]))


## Le coordinate lungo un lato di una scatola arrotondata: l'arco a un capo, l'arco
## all'altro capo.
static func _campioni(meta: float, raggio: float, segmenti: int) -> PackedFloat32Array:
	var fuori := PackedFloat32Array()
	for k in segmenti + 1:
		fuori.append(-meta + raggio - raggio * cos(float(k) / float(segmenti) * PI * 0.5))
	for k in range(segmenti, -1, -1):
		fuori.append(meta - raggio + raggio * cos(float(k) / float(segmenti) * PI * 0.5))
	return fuori
