class_name Colonna
extends Node3D

## **La colonna di luce sopra il posto dove devi andare**, quella che la GARA ha sulla prossima bandiera: un tubo largo
## e velato nel colore della cosa, e dentro un'anima stretta e chiara. Nella PALLA sta sulla palla da prendere, e poi
## sulla porta (tappa 20, C1). Lo stesso materiale del contorno dei corpi: nessuno shader nuovo.

##
## **Nel castello è un filo** (tappa 23): il tubo copriva mezza porta con un rettangolo colorato. Là restano un filo di diciassette
## centimetri con un alone che muore verso l'alto, girato verso chi guarda, e un anello per terra. La pelle è quella dell'impronta delle
## `Scintille`: nessuno shader nuovo. Oltre i trenta metri si allarga con la distanza, se no dall'altro capo del cortile non si trova.

const ALTA := 40.0
const FILO_LARGO := 0.95         ## tutto l'alone; il filo ne è il diciotto per cento
const FILO_ALTO := 15.0
const FILO_CRESCE_DA := 30.0
const ANELLO := 1.9

static var _sfuma: ImageTexture = null

var _velo: MeshInstance3D
var _anima: MeshInstance3D
var _filo: MeshInstance3D
var _piede: MeshInstance3D
var _da_quando := 0.0


func _init() -> void:
	_velo = _tubo(0.8)
	_anima = _tubo(0.22)
	visible = false


## Il filo e l'anello del castello, costruiti la prima volta che servono: li chiama `AltoLivello` prima del VIA.
func prepara_il_filo() -> void:
	if _filo != null:
		return
	_velo.visible = false
	_anima.visible = false
	_filo = _quadro(_alone(), Vector2(1, 1))
	_piede = _quadro(load("res://assets/castello/segni.png"), Vector2(0.5, 0.5))
	(_piede.material_override as StandardMaterial3D).uv1_offset = Vector3(0.5, 0.5, 0)
	_piede.rotation.x = -PI / 2.0
	_piede.position.y = 0.09


func _quadro(foto: Texture2D, quota: Vector2) -> MeshInstance3D:
	var pelle := StandardMaterial3D.new()
	pelle.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pelle.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pelle.albedo_texture = foto
	pelle.uv1_scale = Vector3(quota.x, quota.y, 1)
	pelle.disable_receive_shadows = true
	var pezzo := MeshInstance3D.new()
	pezzo.mesh = QuadMesh.new()
	pezzo.material_override = pelle
	pezzo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pezzo)
	return pezzo


## Di traverso un filo pieno e un alone leggero; dal basso in alto si spegne.
static func _alone() -> ImageTexture:
	if _sfuma == null:
		var foto := Image.create_empty(64, 128, true, Image.FORMAT_RGBA8)
		for y in 128:
			var su := 1.0 - (float(y) + 0.5) / 128.0
			var resta := pow(1.0 - su, 1.25) * smoothstep(0.0, 0.015, su)
			for x in 64:
				var u := absf((float(x) + 0.5) / 32.0 - 1.0)
				var quanto := (0.92 * (1.0 - smoothstep(0.12, 0.24, u)) + 0.26 * pow(1.0 - u, 2.2)) * resta
				foto.set_pixel(x, y, Color(1, 1, 1, Disegno.velo(Color(1, 1, 1, minf(quanto, 0.98)), 0.5).a))
		foto.generate_mipmaps()
		_sfuma = ImageTexture.create_from_image(foto)
	return _sfuma


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if _filo == null or not visible or camera == null:
		return
	_da_quando += delta
	var verso := camera.global_position - global_position
	verso.y = 0.0
	var lontano := maxf(verso.length(), 0.01)
	var largo := FILO_LARGO * clampf(lontano / FILO_CRESCE_DA, 1.0, 2.4)
	_filo.global_transform = Transform3D(Basis(Vector3.UP, atan2(verso.x, verso.z)).scaled_local(Vector3(largo, FILO_ALTO, 1)),
			global_position + Vector3.UP * FILO_ALTO * 0.5)
	# A ridosso l'alone riempirebbe lo schermo: si spegne, l'anello basta.
	(_filo.material_override as StandardMaterial3D).albedo_color.a = smoothstep(1.2, 4.5, lontano)
	var respiro := fmod(_da_quando, 1.4) / 1.4
	_piede.scale = Vector3.ONE * ANELLO * (0.92 + 0.16 * sin(respiro * TAU)) * clampf(lontano / 18.0, 1.0, 2.2)


func _tubo(raggio: float) -> MeshInstance3D:
	var tubo := MeshInstance3D.new()
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = raggio
	cilindro.bottom_radius = raggio
	cilindro.height = ALTA
	cilindro.radial_segments = 16
	cilindro.rings = 1
	# Senza tappi: quello di sotto starebbe in pari col pavimento, e due facce in pari lampeggiano.
	cilindro.cap_top = false
	cilindro.cap_bottom = false
	tubo.mesh = cilindro
	var pelle := Corpo.pelle_contorno(Color(1, 1, 1, 0.42))
	pelle.grow_amount = 0.0
	tubo.material_override = pelle
	tubo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tubo.position.y = ALTA * 0.5 + 0.02
	add_child(tubo)
	return tubo


## Accesa sul posto dato, coi piedi lì. `Vector3.INF` la spegne.
func segna(dove: Vector3, colore := Color.WHITE) -> void:
	visible = dove != Vector3.INF
	if not visible:
		return
	global_position = dove
	if _filo != null:
		(_filo.material_override as StandardMaterial3D).albedo_color = colore.lerp(Color.WHITE, 0.28)
		(_piede.material_override as StandardMaterial3D).albedo_color = Color(colore.lerp(Color.WHITE, 0.15), 0.9)
		return
	(_velo.material_override as StandardMaterial3D).albedo_color = Disegno.velo(Color(colore, 0.42))
	(_anima.material_override as StandardMaterial3D).albedo_color = Disegno.velo(Color(colore.lerp(Color.WHITE, 0.6), 0.8))
