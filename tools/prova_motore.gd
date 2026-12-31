extends SceneTree

## Il motore di fisica che gira è davvero Jolt (tappa 28, 31/12/2026)?
##
## Se la voce `physics/3d/physics_engine` ha un nome che il motore non conosce, Godot torna al suo di sempre senza dire niente, e il gioco
## va lo stesso: più lento, e coi gradini dell'altro. Qui si guarda che cosa risponde, non che cosa c'è scritto: un raggio su un triangolo
## con Godot Physics dice quale faccia ha toccato, con Jolt dice -1 (documentazione 4.7, «Ray-cast face index»).
##
## Uso:  godot --headless --path . -s tools/prova_motore.gd


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	await process_frame
	var chi := await adesso(root)
	var scritto := str(ProjectSettings.get_setting_with_override("physics/3d/physics_engine"))
	var bene := chi == "Jolt Physics" and scritto == chi
	print("  %s   il motore di fisica che gira è Jolt   (gira %s, in project.godot c'è «%s»)" % ["ok" if bene else "NO", chi, scritto])
	print("\n1 prove, %d errori" % (0 if bene else 1))
	quit(0 if bene else 1)


## Il nome del motore che risponde. `dove` è un nodo già in scena.
static func adesso(dove: Node) -> String:
	var corpo := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var triangolo := ConcavePolygonShape3D.new()
	triangolo.set_faces(PackedVector3Array([Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(0, 0, 1)]))
	forma.shape = triangolo
	corpo.add_child(forma)
	corpo.position = Vector3(0, -500, 0)
	dove.add_child(corpo)
	await dove.get_tree().physics_frame
	await dove.get_tree().physics_frame
	var urto := corpo.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0, -499, 0), Vector3(0, -501, 0)))
	corpo.queue_free()
	if urto.is_empty():
		return "nessuno"
	return "Jolt Physics" if int(urto["face_index"]) == -1 else "GodotPhysics3D"
