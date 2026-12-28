class_name Schegge
extends Node3D

## **Il colpo sulla roba vera del castello** (tappa 23): dove il dardo batte sulla pietra saltano schegge e polvere chiara, sulla terra
## zolle e fili d'erba, sul legno schegge lunghe, sul fieno paglia. Tre cose per colpo:
## - una nuvola di polvere e una manciata di pezzetti (particelle, un decimo e mezzo secondo);
## - **cinque o sei pezzi veri**, che volano, rimbalzano una volta e restano per terra qualche secondo: hanno la materia della pietra
##   del castello, quindi il sole e l'ombra delle mura;
## - il segno dove ha battuto: la scalfittura, il foro, la buca.
##
## Tutto in riserva e costruito da `AltoLivello` prima del VIA. **Nessuno shader nuovo**: le particelle hanno la pelle del foglio delle
## `Scintille`, i segni quella dell'impronta, i pezzi sono «cose sparse» come i ciottoli.

const RESTA := 6.5               ## secondi per terra
const QUANTI := 20               ## pezzi in riserva per ogni materia
const PESO := 15.0
const SEGNI := 9
const FOGLIO := "res://assets/castello/colpi.png"
## Per ogni materia: lo strato della fotografia e la tinta dei pezzi, quanto sono allungati, quanti ne saltano e quanto grandi; la
## casella dei pezzetti (la prima di quattro), il colore dei pezzetti e della polvere, quanta polvere, la casella del segno.
const MATERIE := {
	"pietra": {"strato": 0, "tinta": Color(0.98, 0.93, 0.84), "forma": Vector3(1, 0.75, 1.1), "quanti": 7, "misura": Vector2(1.1, 3.0),
			"casella": 4, "colore": Color(0.86, 0.80, 0.69), "polvere": Color(0.82, 0.76, 0.66), "nuvola": 1.0, "segno": 0},
	"terra": {"strato": 4, "tinta": Color(0.72, 0.60, 0.46), "forma": Vector3(1, 0.8, 1), "quanti": 7, "misura": Vector2(1.2, 3.0),
			"casella": 12, "colore": Color(0.50, 0.39, 0.27), "polvere": Color(0.66, 0.55, 0.41), "nuvola": 1.15, "segno": 2},
	"legno": {"strato": 10, "tinta": Color(1.2, 0.98, 0.70), "forma": Vector3(0.22, 0.18, 2.7), "quanti": 7, "misura": Vector2(1.3, 2.6),
			"casella": 8, "colore": Color(0.86, 0.68, 0.43), "polvere": Color(0.70, 0.60, 0.46), "nuvola": 0.55, "segno": 1},
	"fieno": {"strato": 10, "tinta": Color(1.24, 1.02, 0.52), "forma": Vector3(0.09, 0.09, 3.0), "quanti": 7, "misura": Vector2(1.3, 2.4),
			"casella": 8, "colore": Color(0.90, 0.74, 0.36), "polvere": Color(0.80, 0.70, 0.46), "nuvola": 0.7, "segno": -1}}
const DI_LEGNO := ["palo", "divisorio", "steccato", "tavolato", "tribuna", "carro", "casse", "palco", "mantelletto", "panche", "rastrelliera",
		"quintana", "pennone", "mangiatoia", "bombarda", "la porta del ponte, la porta", "la porta del mastio, la porta"]
const DI_FIENO := ["fieno", "siepe", "orto"]
const DAVANTI_ALLA_PORTA := Vector2(-39.0, 4.0)     ## lì per terra ci sono i lastroni

static var attivo: Schegge = null

var _mucchi := {}
var _vivi: Array[Dictionary] = []
var _segni: Array[MeshInstance3D] = []
var _eta_segni: Array[float] = []
var _prossimo_segno := 0
var _nuvole: Array[CPUParticles3D] = []
var _manciate: Array[CPUParticles3D] = []
var _prossima := 0
var _da_accendere: Array[CPUParticles3D] = []
var _caso := RandomNumberGenerator.new()
var _da_spegnere := 0            ## fotogrammi che mancano a nascondere i mucchi accesi solo per scaldarli


func _enter_tree() -> void:
	attivo = self


func _exit_tree() -> void:
	if attivo == self:
		attivo = null


func prepara(seme: Mesh, pietra: Material, scintille: Scintille) -> void:
	for nome: String in MATERIE:
		var m: Dictionary = MATERIE[nome]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = _scheggia(seme, int(m["strato"]), m["tinta"], m["forma"])
		mm.instance_count = QUANTI
		mm.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
		for i in QUANTI:
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -3, 0)))
			mm.set_instance_color(i, Color.WHITE)
			# La luce del cielo, come la scrive la cottura (radice della metà), e un po' di sporco.
			mm.set_instance_custom_data(i, Color(0.50, 0.51, 0.53, 0.15))
		var p := MultiMeshInstance3D.new()
		p.multimesh = mm
		p.material_override = pietra
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.visible = false
		add_child(p)
		_mucchi[nome] = {"nodo": p, "prossimo": 0, "vivi": 0}
	var foglio := QuadMesh.new()
	var pelle := Scintille._pelle_di_particella(load(FOGLIO))
	pelle.particles_anim_h_frames = 4
	pelle.particles_anim_v_frames = 4
	pelle.particles_anim_loop = false
	foglio.material = pelle
	for i in Scintille.IN_RISERVA:
		_nuvole.append(_particelle(scintille, foglio, 6, 1.05, 0, Vector2(0.75, 1.35),
				[Vector2(0, 0.30), Vector2(0.18, 0.75), Vector2(1, 1.35)], Vector2(0.5, 2.3), 62.0, -0.25, 50.0, true))
		_manciate.append(_particelle(scintille, foglio, 9, 0.55, 4, Vector2(0.55, 1.05),
				[Vector2(0, 0.55), Vector2(0.15, 0.95), Vector2(1, 1.25)], Vector2(1.8, 5.6), 54.0, 11.0, 240.0, false))
	var forma := QuadMesh.new()
	for i in SEGNI:
		var suo := StandardMaterial3D.new()
		suo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		suo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		suo.albedo_texture = load("res://assets/castello/segni.png")
		suo.uv1_scale = Vector3(0.5, 0.5, 1)
		suo.disable_receive_shadows = true
		var pezzo := MeshInstance3D.new()
		pezzo.mesh = forma
		pezzo.material_override = suo
		pezzo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pezzo.visible = false
		add_child(pezzo)
		_segni.append(pezzo)
		_eta_segni.append(INF)


## Un ciottolo dei sparsi, tirato a scheggia e con la fotografia di un'altra materia. Lo strato e il codice stanno nell'alfa del colore.
static func _scheggia(seme: Mesh, strato: int, tinta: Color, forma: Vector3) -> ArrayMesh:
	var a := seme.surface_get_arrays(0)
	var punti: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var normali: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var colori: PackedColorArray = a[Mesh.ARRAY_COLOR]
	for i in punti.size():
		punti[i] *= forma
		normali[i] = (normali[i] / forma).normalized()
		colori[i] = Color(sqrt(tinta.r / 1.5625), sqrt(tinta.g / 1.5625), sqrt(tinta.b / 1.5625), float(strato * 8 + 5) / 255.0)
	a[Mesh.ARRAY_VERTEX] = punti
	a[Mesh.ARRAY_NORMAL] = normali
	a[Mesh.ARRAY_COLOR] = colori
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, AltoLivelloPrato.FORMATO)
	return m


func _particelle(scintille: Scintille, foglio: QuadMesh, quante: int, vita: float, casella: int, misura: Vector2, curva: Array,
		spinta: Vector2, apertura: float, peso: float, giri: float, sfuma: bool) -> CPUParticles3D:
	var p := scintille._dal_foglio(quante, vita, Vector2i(casella, casella + 3), misura, curva)
	p.mesh = foglio
	var quanto := Gradient.new()
	quanto.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.75 if sfuma else 1.0), Color(1, 1, 1, 0)])
	quanto.offsets = PackedFloat32Array([0.0, 0.25 if sfuma else 0.72, 1.0])
	p.color_ramp = quanto
	scintille._spinge(p, spinta.x, spinta.y, apertura, peso)
	scintille._gira(p, giri)
	if sfuma:
		p.damping_min = 1.0
		p.damping_max = 2.4
	p.one_shot = true
	p.emitting = false
	p.local_coords = false
	add_child(p)
	return p


# ------------------------------------------------------------------ il colpo

static func _nome_di(nodo: Node, pianta: Dictionary) -> String:
	if nodo.has_meta(&"muro") and pianta.has("muri"):
		return String((pianta["muri"] as Array)[int(nodo.get_meta(&"muro"))]["nome"]).to_lower()
	return String(nodo.name).to_lower()


## Di che cosa è fatto quello che il dardo ha preso: lo dicono i nomi della pianta. Vuoto: una cosa del gioco, solo polvere.
static func materia(corpo: Object, dove: Vector3, normale: Vector3, pianta: Dictionary) -> String:
	var nodo := corpo as Node
	if nodo == null or not (nodo is StaticBody3D):
		return ""
	var nome := _nome_di(nodo, pianta)
	if nome.contains("d'aria"):
		return ""
	for parola: String in DI_FIENO:
		if nome.contains(parola):
			return "fieno"
	for parola: String in DI_LEGNO:
		if nome.contains(parola):
			return "legno"
	if normale.y > 0.7 and dove.y < 0.12 and Vector2(dove.x, dove.z).distance_to(DAVANTI_ALLA_PORTA) > 7.5:
		return "terra"
	return "pietra"


func colpo(corpo: Object, dove: Vector3, normale: Vector3, pianta: Dictionary) -> void:
	var nome := materia(corpo, dove, normale, pianta)
	var m: Dictionary = MATERIE[nome if nome != "" else "pietra"]
	var spazio := get_world_3d().direct_space_state
	var fuori := dove + normale * 0.12
	# Le particelle e i segni non sanno del sole: lo si chiede una volta, e all'ombra sono più scuri e più freddi.
	var al_sole := normale.dot(AltoLivello.SOLE) > -0.05 and _vede_il_sole(spazio, fuori)
	var luce := Color(1, 1, 1) if al_sole else Color(0.52, 0.52, 0.55)
	var verso := (normale + Vector3.UP * 0.35).normalized()
	_accendi(_nuvole[_prossima], fuori, verso, Color(Color(m["polvere"]) * luce, 0.75), 0, float(m["nuvola"]))
	if nome != "":
		_accendi(_manciate[_prossima], fuori, verso, Color(Color(m["colore"]) * luce, 1.0), int(m["casella"]), 1.0)
	_prossima = (_prossima + 1) % _nuvole.size()
	if nome == "":
		return
	if int(m["segno"]) >= 0:
		_segna(dove, normale, int(m["segno"]), luce, al_sole)
	# Dove cadono: un raggio solo per tutta la manciata, un palmo davanti al colpo.
	var giu := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(fuori + normale * 0.35 + Vector3.UP * 0.1, fuori + normale * 0.35 + Vector3.DOWN * 30.0, Strati.SOLIDO))
	var suolo: float = giu["position"].y if not giu.is_empty() else dove.y - 1.0
	var mucchio: Dictionary = _mucchi[nome]
	for k in int(m["quanti"]):
		var quale := int(mucchio["prossimo"])
		mucchio["prossimo"] = (quale + 1) % QUANTI
		for v in _vivi:        # il posto era di un pezzo ancora per terra: se ne va lui
			if v["materia"] == nome and v["quale"] == quale:
				v["eta"] = INF
		var a := _caso.randf() * TAU
		var di_lato := normale.cross(Vector3.UP if absf(normale.y) < 0.9 else Vector3.RIGHT).normalized()
		var spinta := normale * _caso.randf_range(0.8, 3.0) + (di_lato * cos(a) + normale.cross(di_lato) * sin(a)) * _caso.randf_range(0.2, 1.7) + Vector3.UP * _caso.randf_range(0.6, 2.8)
		_vivi.append({"materia": nome, "quale": quale, "eta": 0.0, "dove": fuori, "vola": spinta, "suolo": suolo + 0.012,
				"giro": Basis(Vector3(_caso.randfn(), _caso.randfn(), _caso.randfn()).normalized(), _caso.randf() * TAU),
				"asse": Vector3(_caso.randfn(), _caso.randfn(), _caso.randfn()).normalized(), "gira": _caso.randf_range(6.0, 20.0),
				"misura": _caso.randf_range(m["misura"].x, m["misura"].y), "fermo": false, "resta": RESTA * _caso.randf_range(0.75, 1.15)})
	(mucchio["nodo"] as Node3D).visible = true


## I muri d'aria sopra i merli fermano il dardo ma non la luce.
func _vede_il_sole(spazio: PhysicsDirectSpaceState3D, da: Vector3) -> bool:
	var raggio := PhysicsRayQueryParameters3D.create(da, da + AltoLivello.SOLE * 60.0, Strati.SOLIDO)
	var fuori_conto: Array[RID] = []
	for giro in 4:
		raggio.exclude = fuori_conto
		var preso := spazio.intersect_ray(raggio)
		if preso.is_empty():
			return true
		if not _nome_di(preso["collider"], Scintille.attivo._pianta if Scintille.attivo != null else {}).contains("d'aria"):
			return false
		fuori_conto.append(preso["rid"])
	return false


func _accendi(p: CPUParticles3D, dove: Vector3, verso: Vector3, colore: Color, casella: int, quanto: float) -> void:
	p.global_position = dove
	p.direction = verso
	p.color = colore
	var cresce := clampf(attivo_dalla_camera(dove) / 9.0, 1.0, 1.8) * quanto
	if not p.has_meta(&"misura"):
		p.set_meta(&"misura", Vector2(p.scale_amount_min, p.scale_amount_max))
	var misura: Vector2 = p.get_meta(&"misura")
	p.scale_amount_min = misura.x * cresce
	p.scale_amount_max = misura.y * cresce
	p.anim_offset_min = (float(casella) + 0.05) / 16.0
	p.anim_offset_max = (float(casella) + 3.95) / 16.0
	_da_accendere.append(p)


func attivo_dalla_camera(dove: Vector3) -> float:
	var camera := get_viewport().get_camera_3d()
	return camera.global_position.distance_to(dove) if camera != null else 9.0


func _segna(dove: Vector3, normale: Vector3, casella: int, luce: Color, al_sole: bool) -> void:
	var quale := _prossimo_segno
	_prossimo_segno = (quale + 1) % SEGNI
	_eta_segni[quale] = 0.0
	var segno := _segni[quale]
	var su := Vector3.UP if absf(normale.y) < 0.9 else Vector3.RIGHT
	segno.look_at_from_position(dove + normale * 0.035, dove + normale, su, true)
	if casella != 1:        # il foro nel legno segue la vena, gli altri girano
		segno.rotate_object_local(Vector3.BACK, _caso.randf() * TAU)
	else:
		segno.rotate_object_local(Vector3.BACK, PI / 2.0)
	segno.scale = Vector3.ONE * _caso.randf_range(0.38, 0.56) * (1.25 if casella == 2 else 1.0)
	var pelle := segno.material_override as StandardMaterial3D
	pelle.uv1_offset = Vector3(0.5 * float(casella % 2), 0.5 * floorf(float(casella) / 2.0), 0)
	# Al sole la pietra fresca è chiara; di striscio meno.
	var quanto := 0.78 + 0.20 * maxf(normale.dot(AltoLivello.SOLE), 0.0) if al_sole else 0.80
	# La pietra appena rotta è più calda e più chiara di quella vecchia.
	pelle.albedo_color = Color(luce.r * quanto, luce.g * quanto * 0.94, luce.b * quanto * 0.81, 1.0) if casella == 0 else Color(luce.r * quanto, luce.g * quanto, luce.b * quanto, 1.0)
	segno.visible = true


func _process(delta: float) -> void:
	for p in _da_accendere:        # al giro dopo quello in cui si spostano, come le `Scintille`
		p.restart()
	_da_accendere.clear()
	for i in SEGNI:
		if _eta_segni[i] < INF:
			_eta_segni[i] += delta
			(_segni[i].material_override as StandardMaterial3D).albedo_color.a = 1.0 - smoothstep(RESTA - 1.2, RESTA, _eta_segni[i])
			if _eta_segni[i] > RESTA:
				_eta_segni[i] = INF
				_segni[i].visible = false
	if _vivi.is_empty():
		if _da_spegnere > 0:
			_da_spegnere -= 1
			if _da_spegnere == 0:
				for nome: String in _mucchi:
					(_mucchi[nome]["nodo"] as Node3D).visible = false
		return
	var restano: Array[Dictionary] = []
	var accesi := {}
	for v in _vivi:
		if v["eta"] == INF:
			continue
		v["eta"] += delta
		var resta := float(v["resta"]) - float(v["eta"])
		if not v["fermo"]:
			v["vola"] += Vector3.DOWN * PESO * delta
			v["dove"] += v["vola"] * delta
			v["giro"] = Basis(v["asse"], float(v["gira"]) * delta) * (v["giro"] as Basis)
			if v["dove"].y < v["suolo"]:
				v["dove"].y = v["suolo"]
				if v["vola"].y < -2.0:
					v["vola"] = Vector3(v["vola"].x * 0.45, -v["vola"].y * 0.28, v["vola"].z * 0.45)
					v["gira"] *= 0.5
				else:
					v["fermo"] = true
					# Per terra si sdraia: la cosa lunga non resta in piedi.
					var avanti: Vector3 = (v["giro"] as Basis).z
					avanti.y *= 0.12
					v["giro"] = Basis.looking_at(-avanti.normalized() if avanti.length() > 0.05 else Vector3.FORWARD, Vector3.UP)
		var misura := float(v["misura"]) * smoothstep(0.0, 0.5, resta)
		var mm: MultiMesh = (_mucchi[v["materia"]]["nodo"] as MultiMeshInstance3D).multimesh
		mm.set_instance_transform(v["quale"], Transform3D((v["giro"] as Basis).scaled_local(Vector3.ONE * maxf(misura, 0.0001)), v["dove"]))
		if resta > 0.0:
			restano.append(v)
			accesi[v["materia"]] = true
	_vivi = restano
	for nome: String in _mucchi:
		(_mucchi[nome]["nodo"] as Node3D).visible = accesi.has(nome)


## Un colpo di prova sotto i piedi del mondo, mentre si aspetta il VIA: ogni forma si disegna una volta e il primo colpo vero non ferma niente.
func scalda(camera: Camera3D) -> void:
	var dove := camera.global_position - camera.global_basis.z * 0.7
	for p in _nuvole + _manciate:
		p.global_position = dove
		p.color = Color(1, 1, 1, 0)
		_da_accendere.append(p)
	for nome: String in _mucchi:
		(_mucchi[nome]["nodo"] as Node3D).visible = true
	_da_spegnere = 4
	for i in SEGNI:
		_segni[i].global_transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.0005), dove)
		_segni[i].visible = true
		_eta_segni[i] = RESTA - 0.3


## Quanti pezzi ci sono in giro adesso: per i collaudi.
func quanti() -> int:
	return _vivi.size()
