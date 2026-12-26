class_name Gonfiabile
extends RefCounted

## **A, PARCO GONFIABILE** (tappa 11, blocco C2, 11/10/2026): quello che sta in campo nella mappa di oggi — una trentina
## di oggetti di misura media, blocchi tondi, pouf, ciambelle in piedi, archi, palloni, che fanno da riparo — e le poche
## cose comuni a tutte le mappe: i colori, il verso del sole, i profili tondi, il tappeto delle mappe ancora grezze.
##
## **Qui nascono i solidi, non il disegno.** Dalla tappa 18 quello che si vede è cotto sul PC (`VestitoArena`):
## `tools/esporta_arena.gd` legge `in_campo` e dice a Blender che oggetto c'è, dove, e di che colore.

const ROSSO := Color(0.92, 0.20, 0.24)
const GIALLO := Color(1.0, 0.80, 0.16)
const BLU := Color(0.16, 0.36, 0.92)
const VIOLA := Color(0.56, 0.32, 0.92)
const BIANCO := Color(0.95, 0.95, 0.96)
const TINTE := [ROSSO, GIALLO, BLU, VIOLA]

const OGGETTI := 90
const SEME := 1105

## Quanto bianco prende la faccia che guarda il sole (`_lucido`: la pedana della Home).
const LUCIDO := 0.3
## La luce cotta nei vertici viene da qui (alta e da sud-ovest, la stessa direzione del sole di `Giocattolo.illumina`),
## al contrario, dalla superficie alla luce.
const VERSO_IL_SOLE := Vector3(-0.359, 0.829, 0.428)

const PAVIMENTO := "res://assets/giocattolo/pavimento.gdshader"

## Quello che `oggetti` ha messo nell'ultima arena: `{nome, tipo, posto, tinta, altra, corpo}`.
static var in_campo: Array[Dictionary] = []


# ------------------------------------------------------------------ i pavimenti grezzi

## Il tappetino a incastro in tinta unita, per una mappa a posti che non ha ancora il suo vestito (`Posti`). `alto`: i
## piani alti, che nell'immagine delle ombre hanno un canale loro (oggi nessuna mappa ne ha una).
static func pavimento(tessuto: Texture2D, colore: Color, alto: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(PAVIMENTO)
	m.set_shader_parameter("tappeto", tessuto)
	m.set_shader_parameter("tinta", colore)
	m.set_shader_parameter("alto", 1.0 if alto else 0.0)
	return m


# ------------------------------------------------------------------ la pelle

## **Il punto di luce**: sui vertici dal `primo` in poi, la faccia che guarda il sole
## prende del bianco. E il lucido del telone, e costa solo i colori dei vertici.
static func _lucido(getto: Giocattolo.Getto, primo: int, quanto := LUCIDO) -> void:
	for v in range(primo, getto.vertici.size()):
		var luce := maxf(0.0, getto.normali[v].dot(VERSO_IL_SOLE))
		getto.colori[v] = getto.colori[v].lerp(BIANCO, quanto * pow(luce, 5.0))


# ------------------------------------------------------------------ gli oggetti

## Una novantina di posti liberi (`Apertura.posti_liberi`), ognuno col suo solido. Quale oggetto e di che colore lo
## decide il caso, sempre lo stesso.
static func oggetti(arena: Arena) -> void:
	in_campo.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = SEME + 1
	var posti := Apertura.posti_liberi(arena, OGGETTI, 4.0, 1.3, 1.2, SEME)
	for i in posti.size():
		var p := posti[i]
		var giro := Basis(Vector3.UP, rng.randf() * TAU)
		var posto := Transform3D(giro, Vector3(p.x, 0.0, p.y))
		var tinta: Color = TINTE[rng.randi() % TINTE.size()]
		var altra: Color = TINTE[(TINTE.find(tinta) + 1 + rng.randi() % 3) % TINTE.size()]
		var nome := "oggetto %d" % i
		var tipo := rng.randi() % 6
		# Lontano da porte e cannoni della PALLA: si salta dopo aver tirato i suoi numeri, così
		# tutti gli altri oggetti restano quelli di prima.
		if Palle.ingombra(p, 1.3):
			continue
		var cosa: String = ["blocco", "blocco", "pouf", "ciambella", "arco", "palla"][tipo]
		var corpo := Apertura.solido(arena, posto, _forme(cosa), nome)
		# Il colore dei pezzetti che schizzano quando ci si tira (`Scintille`); il pallone è di tutti i colori.
		if cosa != "palla":
			corpo.set_meta(&"tinta", tinta)
		in_campo.append({"nome": nome, "tipo": cosa, "posto": posto, "tinta": tinta, "altra": altra, "corpo": corpo})


## I solidi di un oggetto, nel suo spazio: `[[forma, posto]]`.
static func _forme(cosa: String) -> Array:
	match cosa:
		# Un cuscino lungo coricato: riparo da accovacciati.
		"blocco": return [[Apertura.scatola(Vector3(2.4, 1.2, 1.2)), Giocattolo._su(0.6)]]
		"pouf": return [[Apertura.cilindro(1.0, 1.15), Giocattolo._su(0.575)]]
		# Una ciambella in piedi: si tira nel buco.
		"ciambella":
			var grande := 0.95
			var lato := 0.38 * 2.0
			var centro := grande + 0.38 + 0.01
			return [
				[Apertura.scatola(Vector3(lato, 2.0 * grande, lato)), Giocattolo._su(centro) * Transform3D(Basis(), Vector3(-grande, 0, 0))],
				[Apertura.scatola(Vector3(lato, 2.0 * grande, lato)), Giocattolo._su(centro) * Transform3D(Basis(), Vector3(grande, 0, 0))],
				[Apertura.scatola(Vector3(2.0 * grande, lato, lato)), Giocattolo._su(centro + grande)],
				[Apertura.scatola(Vector3(2.0 * grande, lato, lato)), Giocattolo._su(centro - grande)]]
		# Un arco da attraversare, a mezzo anello.
		"arco":
			var grande := 1.5
			var gamba := Vector3(0.8, 1.6, 0.8)
			return [
				[Apertura.scatola(gamba), Transform3D(Basis(), Vector3(-grande, 0.8, 0))],
				[Apertura.scatola(gamba), Transform3D(Basis(), Vector3(grande, 0.8, 0))],
				[Apertura.scatola(Vector3(2.0, 0.8, 0.8)), Giocattolo._su(grande + 0.02)]]
	# Il pallone da spiaggia.
	var forma := SphereShape3D.new()
	forma.radius = 0.85
	return [[forma, Giocattolo._su(0.85)]]


# ------------------------------------------------------------------ profili

## Il profilo di una sfera di raggio `r` per il tornio: dal polo sotto a quello sopra.
static func _cerchio(r: float, passi: int) -> PackedVector2Array:
	var fuori := PackedVector2Array()
	for k in passi + 1:
		var t := -PI * 0.5 + PI * float(k) / float(passi)
		fuori.append(Vector2(cos(t), sin(t)) * r)
	return fuori


static func _normali_cerchio(passi: int) -> PackedVector2Array:
	var fuori := PackedVector2Array()
	for k in passi + 1:
		var t := -PI * 0.5 + PI * float(k) / float(passi)
		fuori.append(Vector2(cos(t), sin(t)))
	return fuori


## Il profilo di un anello (una ciambella): il cerchio piccolo intero, a distanza
## `grande` dall'asse — la metà di fuori in salita, quella di dentro in discesa.
static func _anello(grande: float, piccolo: float, passi: int) -> PackedVector2Array:
	var fuori := PackedVector2Array()
	for k in 2 * passi + 1:
		var t := -PI * 0.5 + PI * float(k) / float(passi)
		fuori.append(Vector2(grande + piccolo * cos(t), piccolo * sin(t)))
	return fuori


static func _normali_anello(passi: int) -> PackedVector2Array:
	var fuori := PackedVector2Array()
	for k in 2 * passi + 1:
		var t := -PI * 0.5 + PI * float(k) / float(passi)
		fuori.append(Vector2(cos(t), sin(t)))
	return fuori
