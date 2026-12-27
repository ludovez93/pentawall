class_name Aspetto
extends RefCounted

## **L'aspetto del gioco: il PARCO GONFIABILE, e basta** (tappa 17, blocco 0, 25/12/2026).
##
## Dalla tappa 10 le direzioni visive si sceglievano sulla scena vera, con un interruttore
## nel banco di prova: sono state sette. Scelto il GONFIABILE, le altre sei (OGGI,
## PALAZZETTO, ORA BLU, SALA LASER, GIOCATTOLO, PISTA) se ne sono andate con le loro
## risorse: pesavano più di tutto il resto del gioco, e chi apre il link le scaricava.
##
## **Dal telefono non si legge più niente.** `user://aspetto.cfg`, dove stava la scelta,
## resta sui telefoni che l'avevano salvata, e nessuno lo apre: qualunque numero ci sia
## dentro si gioca nel GONFIABILE (`prova_aspetto`).

const NOME := "GONFIABILE"
## Il numero che la sonda manda (`aspetto=`): è quello che il GONFIABILE aveva fra le sette,
## e resta, così le partite già misurate si confrontano con quelle nuove.
const NUMERO := 5


## Nel castello (tappa 23) lo stesso campo dice quale dei due livelli era acceso: 51 base, 52 alto.
static func numero() -> int:
	return NUMERO if AltoLivello.acceso() < 0 else 51 + AltoLivello.acceso()


static var _ombra: StandardMaterial3D = null


## **L'ombra di contatto**: un cerchio sfumato sotto i piedi, senza luce. Senza, chi corre
## sembra incollato sullo schermo (Fable, sullo scatto 63). Costa un quadrato per corpo.
static func ombra(corpo: Node3D) -> void:
	if _ombra == null:
		var sfumatura := Gradient.new()
		sfumatura.set_color(0, Color(0, 0, 0, 0.68))
		sfumatura.set_color(1, Color(0, 0, 0, 0.0))
		if Disegno.lineare():
			# L'opacità ricalcolata non è più una riga dritta: servono i punti in mezzo.
			for i in 9:
				sfumatura.add_point(float(i + 1) / 10.0, Color(0, 0, 0, 0.68 * (1.0 - float(i + 1) / 10.0)))
			for i in sfumatura.get_point_count():
				sfumatura.set_color(i, Disegno.velo(sfumatura.get_color(i)))
		var tondo := GradientTexture2D.new()
		tondo.gradient = sfumatura
		tondo.fill = GradientTexture2D.FILL_RADIAL
		tondo.fill_from = Vector2(0.5, 0.5)
		tondo.fill_to = Vector2(0.5, 0.0)
		tondo.width = 64
		tondo.height = 64
		_ombra = StandardMaterial3D.new()
		_ombra.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ombra.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ombra.albedo_texture = tondo
		_ombra.disable_receive_shadows = true
	var pezzo := MeshInstance3D.new()
	var quadro := QuadMesh.new()
	quadro.size = Vector2(1.5, 1.5)
	quadro.orientation = PlaneMesh.FACE_Y
	pezzo.mesh = quadro
	pezzo.material_override = _ombra
	pezzo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pezzo.position = Vector3(0, 0.03, 0)
	corpo.add_child(pezzo)
