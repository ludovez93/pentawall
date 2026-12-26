extends SceneTree

## Attrezzo di lavorazione: **il banco dell'umano** (tappa 19, passo S2).
##
## Una scena vuota col pavimento a quadri di mezzo metro, e chi gioca **vero** (`Giocatore`: la sua corsa, la sua gravità,
## la sua schivata, la sua camera) che segue un copione. A ogni passo misura **di quanto scivola il piede d'appoggio**:
## la strada che fa sul pavimento il punto del piede che lo tocca, da quando si appoggia a quando si stacca.
##
##   godot --path . --rendering-method mobile --rendering-driver vulkan --gpu-index 1 --fixed-fps 60 \
##       --resolution 1280x720 -s tools/banco_umano.gd -- [solo=corsa,ferma,...] [vista=lato|dietro|gioco|tre]
##       [foto=cartella] [ogni=1] [parla=1]
##
## Con `--write-movie file.avi` registra; con `--headless` misura e basta.

const PASSO := 1.0 / 60.0

## Il copione: nome, secondi, leva (x a destra, y in avanti), e cosa succede a che secondo.
## giro: gradi al secondo; su: la mira in gradi, da-a.
const COPIONE := [
	{"nome": "fermo", "dura": 2.0},
	{"nome": "avanti", "dura": 1.8, "leva": Vector2(0, 1)},
	{"nome": "si_ferma", "dura": 1.2},
	{"nome": "sinistra", "dura": 1.6, "leva": Vector2(-1, 0)},
	{"nome": "destra", "dura": 1.8, "leva": Vector2(1, 0)},
	{"nome": "indietro", "dura": 1.6, "leva": Vector2(0, -1)},
	{"nome": "avanti_sinistra", "dura": 1.4, "leva": Vector2(-0.707, 0.707)},
	{"nome": "indietro_destra", "dura": 1.4, "leva": Vector2(0.707, -0.707)},
	{"nome": "avanti_destra", "dura": 1.4, "leva": Vector2(0.707, 0.707)},
	{"nome": "indietro_sinistra", "dura": 1.4, "leva": Vector2(-0.707, -0.707)},
	{"nome": "si_ferma_2", "dura": 1.0},
	{"nome": "piano_avanti", "dura": 1.8, "leva": Vector2(0, 0.28)},
	{"nome": "piano_di_lato", "dura": 1.8, "leva": Vector2(-0.28, 0)},
	{"nome": "piano_indietro", "dura": 1.8, "leva": Vector2(0, -0.28)},
	{"nome": "mezza_avanti", "dura": 1.5, "leva": Vector2(0, 0.6)},
	{"nome": "mezza_di_lato", "dura": 1.5, "leva": Vector2(0.6, 0)},
	{"nome": "si_ferma_3", "dura": 0.8},
	{"nome": "curva", "dura": 2.0, "leva": Vector2(0, 1), "giro": 110.0},
	{"nome": "gira_sul_posto", "dura": 2.0, "giro": 100.0},
	{"nome": "salto_fermo", "dura": 1.3, "salta": 0.2},
	{"nome": "salto_corsa", "dura": 2.0, "leva": Vector2(0, 1), "salta": 0.8},
	{"nome": "schiva_sinistra", "dura": 1.2, "schiva": 0.2, "leva": Vector2(-1, 0), "leva_fino": 0.45},
	{"nome": "schiva_destra", "dura": 1.6, "schiva": 0.5, "leva": Vector2(1, 0), "leva_da": 0.45, "leva_fino": 0.75},
	{"nome": "schiva_avanti", "dura": 1.6, "schiva": 0.5, "leva": Vector2(0, 1), "leva_da": 0.45, "leva_fino": 0.75},
	{"nome": "schiva_indietro", "dura": 1.6, "schiva": 0.5, "leva": Vector2(0, -1), "leva_da": 0.45, "leva_fino": 0.75},
	{"nome": "mira_su_giu", "dura": 3.0, "su": [0.0, 45.0, -40.0, 0.0], "spara": [0.1, 0.55, 1.0, 1.45, 1.9, 2.35, 2.75]},
	{"nome": "spara_fermo", "dura": 1.6, "spara": [0.2, 0.65, 1.1]},
	{"nome": "spara_di_corsa", "dura": 1.8, "leva": Vector2(-1, 0), "spara": [0.4, 0.85, 1.3]},
	{"nome": "turbo_avanti", "dura": 1.4, "leva": Vector2(0, 1), "turbo": 1.6},
	{"nome": "turbo_di_lato", "dura": 1.4, "leva": Vector2(1, 0), "turbo": 1.6},
	{"nome": "turbo_indietro", "dura": 1.4, "leva": Vector2(0, -1), "turbo": 1.6},
	{"nome": "si_ferma_4", "dura": 1.1},
	{"nome": "colpo_davanti", "dura": 1.2, "colpo": 0.15, "da": Vector3(0, 0, -6)},
	{"nome": "colpo_dietro", "dura": 1.2, "colpo": 0.15, "da": Vector3(0, 0, 6)},
	{"nome": "colpo_in_corsa", "dura": 1.4, "leva": Vector2(0, 1), "colpo": 0.6, "da": Vector3(-5, 0, -30)},
	{"nome": "si_ferma_5", "dura": 1.1},
	{"nome": "esulta", "dura": 3.2, "dista": 6.6, "alta": 1.35, "gesto": &"esulta"},
	{"nome": "torna", "dura": 0.7},
	{"nome": "eliminazione", "dura": 1.9, "dista": 6.6, "alta": 0.75, "gesto": &"eliminazione"},
]

var _chi: Giocatore
var _leva := Vector2.ZERO
var _finti: Finti
var _camera: Camera3D
var _vista := "lato"
var _foto := ""
var _ogni := 1
var _titolo: Label = null  ## il nome della scena scritto nel video
var _dista := 4.6
var _alta := 0.95
var _qui_dista := 4.6
var _qui_alta := 0.95
var _sta_misurando := ""
var _diario := false      ## stampa ogni piede che scivola piu' di 4 millimetri in un fotogramma
var _passi := {}          ## {nome: [scivolate dei passi, in metri]}
var _piede := [{}, {}]
var _coperti := 0
var _fotogrammi := 0


## I comandi per il pollice, finti: dicono la leva del copione.
class Finti extends Node:
	var leva := Vector2.ZERO
	func movimento() -> Vector2:
		return Vector2(leva.x, -leva.y)


## Misura per ultimo, quando corpo e scheletro hanno finito il loro giro: è quello che si disegna.
class Ultimo extends Node:
	var chiama: Callable
	func _process(_delta: float) -> void:
		# In coda: `Skeleton3D.advance` applica i modificatori in differita, e la posa disegnata è quella.
		chiama.call_deferred()


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	var solo := PackedStringArray()
	for q in OS.get_cmdline_user_args():
		if q.begins_with("solo="): solo = q.trim_prefix("solo=").split(",")
		if q.begins_with("vista="): _vista = q.trim_prefix("vista=")
		if q.begins_with("foto="): _foto = q.trim_prefix("foto=")
		if q.begins_with("ogni="): _ogni = int(q.trim_prefix("ogni="))
		if q == "diario": _diario = true
		if q == "titoli": _titolo = Label.new()
		if q.begins_with("dista="): _dista = float(q.trim_prefix("dista="))
		if q.begins_with("alta="): _alta = float(q.trim_prefix("alta="))
	await process_frame
	var palco := Node3D.new()
	root.add_child(palco)
	palco.add_child(_luci())
	palco.add_child(_pavimento())
	_chi = Giocatore.new()
	palco.add_child(_chi)
	var ultimo := Ultimo.new()
	ultimo.process_priority = 1000
	ultimo.chiama = func() -> void:
		if _sta_misurando != "":
			_misura(_sta_misurando)
	palco.add_child(ultimo)
	_finti = Finti.new()
	palco.add_child(_finti)
	_chi.comandi = _finti
	(_chi.get("_linea") as Node3D).visible = false
	# L'anello del gioco copre i piedi, che qui sono la cosa da guardare.
	(_chi.get("_anello_a_terra") as Node3D).scale = Vector3.ONE * 0.001
	_camera = Camera3D.new()
	palco.add_child(_camera)
	if _titolo != null:
		_titolo.position = Vector2(344, 18)
		_titolo.add_theme_font_size_override("font_size", 38)
		_titolo.add_theme_color_override("font_color", Color.WHITE)
		_titolo.add_theme_color_override("font_outline_color", Color(0.06, 0.10, 0.24))
		_titolo.add_theme_constant_override("outline_size", 12)
		palco.add_child(_titolo)
	if _vista != "gioco":
		_camera.current = true
	for i in 20:
		await _passo("prologo", false)
	for scena: Dictionary in COPIONE:
		if not solo.is_empty() and not solo.has(String(scena["nome"])):
			continue
		await _gira(scena)
	_resoconto()
	quit()


func _gira(scena: Dictionary) -> void:
	var nome := String(scena["nome"])
	var dura := float(scena["dura"])
	var corpo := _chi.corpo()
	_qui_dista = float(scena.get("dista", _dista))
	_qui_alta = float(scena.get("alta", _alta))
	var su: Array = scena.get("su", [0.0])
	var spari: Array = (scena.get("spara", []) as Array).duplicate()
	_chi.spinta = float(scena.get("turbo", 1.0))
	var fatto := {}
	print("SCENA %s da %d a %d" % [nome, _fotogrammi, _fotogrammi + roundi(dura / PASSO)])
	if _titolo != null:
		_titolo.text = nome.replace("_", " ").to_upper()
	if corpo.has_method("gesto"):
		corpo.call("gesto", scena.get("gesto", &""))
	var t := 0.0
	while t < dura:
		var attiva: bool = t >= float(scena.get("leva_da", 0.0)) and t < float(scena.get("leva_fino", INF))
		_finti.leva = scena.get("leva", Vector2.ZERO) if attiva else Vector2.ZERO
		if scena.has("giro"):
			_chi.gira(deg_to_rad(float(scena["giro"])) * PASSO, 0.0)
		if su.size() > 1:
			var x := t / dura * (su.size() - 1)
			var k := mini(int(x), su.size() - 2)
			_chi.punta(_chi.rotation_degrees.y, lerpf(su[k], su[k + 1], smoothstep(0.0, 1.0, x - k)))
		for voce in ["salta", "schiva", "colpo"]:
			if scena.has(voce) and t >= float(scena[voce]) and not fatto.has(voce):
				fatto[voce] = true
				if voce == "salta": _chi.salta()
				elif voce == "schiva":
					_chi.set("_ricarica_schivata", 0.0)
					_chi.schiva()
				else:
					var chi_tira := Node3D.new()
					_chi.get_parent().add_child(chi_tira)
					chi_tira.global_position = _chi.global_transform * (scena["da"] as Vector3)
					_chi.incassa(0, chi_tira)
					_chi.set("_immunita", 0.0)
					chi_tira.queue_free()
		if not spari.is_empty() and t >= float(spari[0]):
			spari.pop_front()
			_chi.set("_ricarica", 0.0)
			_chi.spara()
		await _passo(nome, not scena.has("gesto"))
		t += PASSO


func _passo(nome: String, misura: bool) -> void:
	_sta_misurando = nome if misura else ""
	if not misura:
		_piede = [{}, {}]
	await process_frame
	_fotogrammi += 1
	if _vista != "gioco":
		var viste := {"lato": Vector3(1, 0.10, 0), "sinistra": Vector3(-1, 0.10, 0), "dietro": Vector3(0, 0.16, 1), "tre": Vector3(0.8, 0.14, -0.9), "fronte": Vector3(0, 0.1, -1)}
		var verso: Vector3 = _chi.global_transform.basis * (viste[_vista] as Vector3).normalized()
		var mira := _chi.global_position + Vector3(0, _qui_alta, 0)
		_camera.fov = 30.0
		_camera.look_at_from_position(mira + verso * _qui_dista, mira)
	if _foto != "" and _fotogrammi % _ogni == 0 and nome != "prologo":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%s-%s-%04d.jpg" % [_foto, nome, _vista, _fotogrammi], 0.92)


## I due punti del piede che possono toccare: avampiede e tallone. A terra è quello sotto i 12 millimetri. Un passo comincia
## quando uno tocca e finisce quando non tocca più nessuno; lo scivolo è la strada fatta dal punto che tocca.
func _misura(nome: String) -> void:
	var s := _chi.corpo().get("_scheletro") as Skeleton3D
	if s.find_bone("foot_l") < 0:
		return
	var mondo := s.global_transform
	for lato in 2:
		var v := "l" if lato == 0 else "r"
		var piede := mondo * _posa(s, "foot_" + v)
		var punta := mondo * _posa(s, "ball_" + v)
		var punti := [punta * Vector3(0, -0.027, 0.0), piede * Vector3(0.0, -0.092, -0.088)]
		var p: Dictionary = _piede[lato]
		var a_terra := false
		for k in 2:
			var qui: Vector3 = punti[k]
			var tocca := qui.y - _chi.global_position.y < 0.012 and _chi.is_on_floor()
			if tocca:
				a_terra = true
				if p.has("ultimo%d" % k):
					var prima: Vector3 = p["ultimo%d" % k]
					var fatto := Vector2(qui.x - prima.x, qui.z - prima.z).length()
					p["scivola%d" % k] = float(p.get("scivola%d" % k, 0.0)) + fatto
					if _diario and fatto > 0.004:
						var a = _chi.corpo().get("_assetto")
						print("  %s f%d %s %s: %.1f cm, alto %.1f cm, inchiodato %s, scarto %.1f cm, passetto %.2f, muove %.2f, aria %.2f, balzo %.2f, giro %.2f" % [
								nome, _fotogrammi, v, ["punta", "tallone"][k], fatto * 100.0, (qui.y - _chi.global_position.y) * 100.0,
								a.get("_inchiodato")[lato], (a.get("_scarto")[lato] as Vector3).length() * 100.0, a.get("_passetto")[lato],
								_chi.corpo().get("_muove"), _chi.corpo().get("_in_aria"), _chi.corpo().get("_in_balzo"), _chi.corpo().get("_giro")])
				p["ultimo%d" % k] = qui
			else:
				p.erase("ultimo%d" % k)
		if a_terra:
			p["dura"] = int(p.get("dura", 0)) + 1
			p["scena"] = p.get("scena", nome)
		elif p.has("dura"):
			_chiudi_il_passo(p)
			_piede[lato] = {}


func _chiudi_il_passo(p: Dictionary) -> void:
	if int(p["dura"]) < 3:
		return
	var quanto := maxf(float(p.get("scivola0", 0.0)), float(p.get("scivola1", 0.0)))
	if not _passi.has(p["scena"]):
		_passi[p["scena"]] = []
	(_passi[p["scena"]] as Array).append(quanto)


## La posa disegnata, cioè dopo i modificatori: la dà chi segue l'osso, non lo scheletro.
var _legati := {}
func _posa(s: Skeleton3D, osso: String) -> Transform3D:
	if not _legati.has(osso):
		var a := BoneAttachment3D.new()
		a.bone_name = osso
		s.add_child(a)
		_legati[osso] = a
	return (_legati[osso] as BoneAttachment3D).transform


func _resoconto() -> void:
	for p in _piede:
		if p.has("dura"):
			_chiudi_il_passo(p)
	print("PATTINAMENTO: centimetri fatti sul pavimento dal piede d'appoggio, passo per passo")
	for nome: String in _passi:
		var l: Array = _passi[nome]
		l.sort()
		var somma := 0.0
		for q in l: somma += q
		print("PATTINA %-20s %2d passi  medio %.1f cm  mediano %.1f  peggiore %.1f" % [nome, l.size(),
				somma / l.size() * 100.0, float(l[l.size() / 2]) * 100.0, float(l[-1]) * 100.0])


func _luci() -> Node3D:
	var n := Node3D.new()
	var sole := DirectionalLight3D.new()
	sole.rotation_degrees = Vector3(-52, 38, 0)
	sole.light_energy = 1.4
	sole.shadow_enabled = true
	sole.directional_shadow_max_distance = 30.0
	n.add_child(sole)
	var riempi := DirectionalLight3D.new()
	riempi.rotation_degrees = Vector3(-20, -140, 0)
	riempi.light_energy = 0.4
	n.add_child(riempi)
	var w := WorldEnvironment.new()
	var e := Environment.new()
	var cielo := Sky.new()
	var p := ProceduralSkyMaterial.new()
	p.sky_top_color = Color(0.45, 0.60, 0.85)
	p.sky_horizon_color = Color(0.80, 0.84, 0.90)
	p.ground_horizon_color = Color(0.80, 0.84, 0.90)
	p.ground_bottom_color = Color(0.45, 0.45, 0.50)
	cielo.sky_material = p
	e.sky = cielo
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.74, 0.78, 0.86)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.80, 0.84, 0.95)
	e.ambient_light_energy = 0.65
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	w.environment = e
	n.add_child(w)
	return n


## Quadri di mezzo metro.
func _pavimento() -> StaticBody3D:
	var im := Image.create(128, 128, true, Image.FORMAT_RGB8)
	for y in 128:
		for x in 128:
			var c := 0.62 if (x / 64 + y / 64) % 2 == 0 else 0.46
			im.set_pixel(x, y, Color(c, c, c * 1.05))
	im.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(im)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.uv1_scale = Vector3(200, 200, 1)
	m.roughness = 0.95
	var q := PlaneMesh.new()
	q.size = Vector2(200, 200)
	var p := MeshInstance3D.new()
	p.mesh = q
	p.material_override = m
	var corpo := StaticBody3D.new()
	corpo.collision_layer = Strati.OSTACOLO | Strati.MONDO
	var forma := CollisionShape3D.new()
	var scatola := BoxShape3D.new()
	scatola.size = Vector3(200, 1, 200)
	forma.shape = scatola
	forma.position.y = -0.5
	corpo.add_child(forma)
	corpo.add_child(p)
	return corpo
