class_name Colonna
extends Node3D

## **La colonna di luce sopra il posto dove devi andare**, quella che la GARA ha sulla prossima bandiera: un tubo largo
## e velato nel colore della cosa, e dentro un'anima stretta e chiara. Nella PALLA sta sulla palla da prendere, e poi
## sulla porta (tappa 20, C1). Lo stesso materiale del contorno dei corpi: nessuno shader nuovo.

const ALTA := 40.0

var _velo: MeshInstance3D
var _anima: MeshInstance3D


func _init() -> void:
	_velo = _tubo(0.8)
	_anima = _tubo(0.22)
	visible = false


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
	(_velo.material_override as StandardMaterial3D).albedo_color = Disegno.velo(Color(colore, 0.42))
	(_anima.material_override as StandardMaterial3D).albedo_color = Disegno.velo(Color(colore.lerp(Color.WHITE, 0.6), 0.8))
