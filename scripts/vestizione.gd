class_name Vestizione
extends RefCounted

## L'arredo dell'arena che non nasce dai muri: le linee del campo a terra nel catino e il
## tabellone sospeso sopra, più il carattere delle insegne.
##
## È quello che resta della vestizione da palestra (tappe 7 e 8: parquet, moquette, neon,
## striscioni, corpi umani): il resto se n'è andato con le varianti dell'aspetto (tappa 17,
## blocco 0). Il vestito dell'arena sta in `Giocattolo` e `Gonfiabile`. Tutto decoro: niente
## collisioni. Il materiale è libero (`assets/LICENZE.md`).

const LAMIERA := "res://assets/materials/ambientcg/MetalPlates006/"
const CARATTERE_INSEGNE := "res://assets/font/RussoOne-Regular.ttf"

## Il viola della cornice del tabellone. Non arancio (il dardo), non ciano (le sponde), non
## lime (gli avversari): i tre colori che parlano restano soltanto loro.
const NEON := Color(0.78, 0.36, 1.0)
const LISTELLO := 0.07

static var _carattere: Font = null


## Torna il tabellone, che l'arena tiene aggiornato (`aggiorna_tabellone`).
static func arreda_arena(arena: Node3D) -> Node3D:
	_campo_del_catino(arena)
	return _tabellone(arena)


## Le linee del campo nel catino: un cerchio attorno al box, le due linee di metà
## campo spezzate dal box, e il nome del gioco dipinto a terra, che si legge dal
## ballatoio. Bianco sporco, appena luminoso: è vernice, non neon. Posti e lunghezze
## cresciuti col catino (× 80/66, 06/10/2026); lo spessore della vernice no.
static func _campo_del_catino(arena: Node3D) -> void:
	var vernice := StandardMaterial3D.new()
	vernice.albedo_color = Color(0.93, 0.92, 0.98)
	vernice.roughness = 0.6
	vernice.emission_enabled = true
	vernice.emission = Color(0.93, 0.92, 0.98)
	vernice.emission_energy_multiplier = 0.25
	var quota := -2.0 + 0.012

	var cerchio := MeshInstance3D.new()
	var anello := TorusMesh.new()
	anello.inner_radius = 5.03
	anello.outer_radius = 5.2
	anello.rings = 64
	anello.ring_segments = 4
	cerchio.mesh = anello
	cerchio.scale = Vector3(1.0, 0.02, 1.0)
	cerchio.position = Vector3(0, quota, 0)
	cerchio.material_override = vernice
	cerchio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arena.add_child(cerchio)

	for tratto in [
		{"centro": Vector3(0, quota, -9.2), "misura": Vector3(0.16, 0.01, 7.5)},
		{"centro": Vector3(0, quota, 9.2), "misura": Vector3(0.16, 0.01, 7.5)},
		{"centro": Vector3(-9.2, quota, 0), "misura": Vector3(7.5, 0.01, 0.16)},
		{"centro": Vector3(9.2, quota, 0), "misura": Vector3(7.5, 0.01, 0.16)},
	]:
		var linea := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = tratto["misura"]
		linea.mesh = mesh
		linea.position = tratto["centro"]
		linea.material_override = vernice
		linea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arena.add_child(linea)

	var nome := Label3D.new()
	nome.text = "PENTAWALL"
	nome.font = carattere_insegne()
	nome.font_size = 160
	nome.pixel_size = 0.0056
	nome.position = Vector3(0, quota + 0.005, 10.4)
	nome.rotation_degrees = Vector3(-90, 0, 0)
	# Vernice consumata, non un'insegna: a piena luce si mangiava mezzo schermo. E
	# senza il contorno nero delle scritte, che a terra disegnava lettere vuote.
	# **La consuma il colore, non la trasparenza** (04/10/2026): la scritta è ritagliata
	# a soglia, e una trasparenza sotto la metà la ritaglia tutta — con 0,42 dalla
	# tappa 8 non si vedeva più. Piena, a metà strada fra il bianco e la moquette.
	nome.modulate = Color(0.86, 0.82, 1.0).lerp(Color(0.50, 0.28, 0.88), 0.45)
	nome.outline_size = 0
	nome.shaded = false
	# A due facce come tutte le scritte dell'arena (vedi `_insegna`): da sotto la
	# copre il pavimento.
	nome.double_sided = true
	nome.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	arena.add_child(nome)


## **Il tabellone** sopra il catino: un cubo sospeso con quattro schermi, uno per
## lato, appeso al soffitto con quattro cavi. Dice il tempo e chi comanda — è la cosa
## che in un palazzetto si guarda alzando gli occhi, e qui si vede da tutte e quattro
## le ali. Torna il nodo da passare ad `aggiorna_tabellone`.
static func _tabellone(arena: Node3D) -> Node3D:
	var radice := Node3D.new()
	radice.name = "tabellone"
	radice.position = Vector3(0, 9.4, 0)
	arena.add_child(radice)

	var corpo := MeshInstance3D.new()
	corpo.mesh = Muratura.scatola_smussata(Vector3(5.2, 2.6, 5.2), 0.18)
	var lamiera := _lamiera()
	corpo.material_override = lamiera
	radice.add_child(corpo)

	var schermo_pelle := StandardMaterial3D.new()
	schermo_pelle.albedo_color = Color(0.03, 0.03, 0.08)
	schermo_pelle.emission_enabled = true
	schermo_pelle.emission = Color(0.10, 0.08, 0.30)
	schermo_pelle.emission_energy_multiplier = 0.6
	schermo_pelle.roughness = 0.2
	for giro in [0.0, 90.0, 180.0, 270.0]:
		var lato := Node3D.new()
		lato.rotation_degrees.y = giro
		radice.add_child(lato)
		var schermo := MeshInstance3D.new()
		var vetro := QuadMesh.new()
		vetro.size = Vector2(4.5, 2.0)
		schermo.mesh = vetro
		schermo.position = Vector3(0, 0, 2.62)
		schermo.material_override = schermo_pelle
		lato.add_child(schermo)
		for k in 2:
			var riga := Label3D.new()
			riga.name = "riga_%d" % k
			riga.font = carattere_insegne()
			riga.font_size = 120
			riga.pixel_size = 0.0068 if k == 0 else 0.0042
			riga.position = Vector3(0, 0.32 if k == 0 else -0.5, 2.64)
			riga.modulate = Color(1.0, 1.0, 1.0) if k == 0 else Color(0.80, 0.86, 1.0)
			riga.shaded = false
			# A due facce (vedi `_insegna`): da dietro la copre lo schermo.
			riga.double_sided = true
			riga.alpha_cut = Label3D.ALPHA_CUT_DISCARD
			riga.text = "PENTAWALL" if k == 0 else "ARENA"
			lato.add_child(riga)
		# La cornice al neon attorno allo schermo.
		for bordo in [
			{"pos": Vector3(0, 1.04, 2.63), "mis": Vector3(4.6, LISTELLO, LISTELLO)},
			{"pos": Vector3(0, -1.04, 2.63), "mis": Vector3(4.6, LISTELLO, LISTELLO)},
		]:
			var pezzo := MeshInstance3D.new()
			var tubo := BoxMesh.new()
			tubo.size = bordo["mis"]
			pezzo.mesh = tubo
			pezzo.position = bordo["pos"]
			pezzo.material_override = Muratura.acceso(NEON, 0.9)
			pezzo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lato.add_child(pezzo)

	# I cavi: dal tabellone al soffitto del cuore, a dodici metri.
	for angolo in [Vector2(-2.2, -2.2), Vector2(2.2, -2.2), Vector2(2.2, 2.2), Vector2(-2.2, 2.2)]:
		var cavo := MeshInstance3D.new()
		var filo := CylinderMesh.new()
		filo.top_radius = 0.025
		filo.bottom_radius = 0.025
		filo.height = 1.4
		filo.radial_segments = 6
		cavo.mesh = filo
		cavo.position = Vector3(angolo.x, 2.0, angolo.y)
		cavo.material_override = lamiera
		cavo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		radice.add_child(cavo)
	return radice


## La lamiera scura del tabellone. Proiezione dal mondo, così la grana ha lo stesso passo su
## tutte le facce.
static func _lamiera() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.12, 0.11, 0.20)
	m.albedo_texture = load(LAMIERA + "Color.jpg")
	m.roughness_texture = load(LAMIERA + "Roughness.jpg")
	m.metallic = 0.35
	m.metallic_specular = 0.3
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / 3.2
	return m


## Scrive sul tabellone: la riga grande (il tempo) e quella piccola (chi comanda).
static func aggiorna_tabellone(tabellone: Node3D, grande: String, piccola: String) -> void:
	if tabellone == null:
		return
	for lato in tabellone.get_children():
		var r0 := lato.get_node_or_null("riga_0") as Label3D
		var r1 := lato.get_node_or_null("riga_1") as Label3D
		if r0 != null and r0.text != grande:
			r0.text = grande
		if r1 != null and r1.text != piccola:
			r1.text = piccola


static func carattere_insegne() -> Font:
	if _carattere != null:
		return _carattere
	var base: Font = load(CARATTERE_INSEGNE)
	if base is FontFile:
		var copia: FontFile = (base as FontFile).duplicate()
		copia.generate_mipmaps = true
		_carattere = copia
	else:
		_carattere = Muratura.carattere()
	return _carattere
