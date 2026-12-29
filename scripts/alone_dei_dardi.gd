class_name AloneDeiDardi
extends MultiMeshInstance3D

## **L'alone dei dardi senza il bagliore** (tappa 24, mandata 2): nel castello grande la passata a schermo intero è spenta, perché costa un quinto del
## fotogramma, e il dardo restava una pallina. Qui ogni dardo in volo, e ogni scoppio appena fatto, ha un quadretto che aggiunge luce: **uno solo per tutti**,
## un disegno in più e basta. Il suo programma si compila mentre si aspetta il VIA: finché non ci sono dardi se ne disegna uno invisibile davanti alla camera.

const QUANTI := 32
## Metri, da un bordo all'altro: attorno a un dardo, e attorno a uno scoppio.
const LARGO_DARDO := 1.25
const LARGO_SCOPPIO := 2.3


func _init() -> void:
	var quadro := QuadMesh.new()
	quadro.size = Vector2.ONE
	var pelle := ShaderMaterial.new()
	pelle.shader = load("res://assets/castello/alone.gdshader")
	quadro.material = pelle
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = quadro
	multimesh.instance_count = QUANTI
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Le ombre di chi corre le disegna una camera sua, che guarda solo il suo strato: questo sta nel primo, come i dardi.
	custom_aabb = AABB(Vector3(-200, -50, -200), Vector3(400, 150, 400))
	process_priority = 100 # dopo i dardi, che si spostano nello stesso fotogramma


func _process(_delta: float) -> void:
	var n := 0
	for dardo: Proiettile in get_tree().get_nodes_in_group(Proiettile.GRUPPO):
		for alone in dardo.aloni():
			if n < QUANTI:
				_metti(n, alone["dove"], alone["largo"], alone["luce"])
				n += 1
	if n == 0:
		var camera := get_viewport().get_camera_3d()
		if camera != null:
			_metti(0, camera.global_position - camera.global_basis.z * 0.5, 0.002, Color(0.004, 0.004, 0.004))
			n = 1
	multimesh.visible_instance_count = n


func _metti(i: int, dove: Vector3, largo: float, luce: Color) -> void:
	multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * largo), dove))
	multimesh.set_instance_color(i, luce)
