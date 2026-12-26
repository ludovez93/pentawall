class_name Caduto
extends Node3D

## **Chi è eliminato cade** (tappa 19, passo S2, fermata 2; deciso il 26/12/2026): dov'era resta per un secondo il suo
## corpo che cede e finisce a terra, e poi scoppia in aria come i pupazzi. È **solo da guardare**: niente urti, niente
## colpi, e chi è uscito è già altrove da quando il colpo l'ha preso — regole e rientro non cambiano di un fotogramma.
##
## È un secondo `Umano`, uno per personaggio, preparato all'apertura e spento finché non serve.

const DURATA := 1.0
## Quanto posto serve per cadere sulla schiena, e a che altezza si guarda se c'è.
const DISTESO := 1.7
const GUARDA_A := 0.45
const GIRI: Array[float] = [0.0, 40.0, -40.0, 80.0, -80.0, 130.0, -130.0, 180.0]

signal finito(dove: Vector3)

var _corpo: Umano
var _vita := 0.0
var _cade := 0.0
var _terra := 0.0


static func crea(nome: String) -> Caduto:
	var caduto := Caduto.new()
	caduto.name = "Caduto" + nome
	caduto._corpo = Corpo.crea(nome) as Umano
	caduto.add_child(caduto._corpo)
	caduto.top_level = true
	caduto._spegni()
	return caduto


func _ready() -> void:
	Aspetto.ombra(self)


func cadi(vivo: Umano) -> void:
	var base := vivo.global_transform.basis.orthonormalized()
	global_transform = Transform3D(base, vivo.global_position)
	var spazio := get_world_3d().direct_space_state
	# Chi gioca cade **in avanti**: la camera gli sta dietro, e all'indietro il corpo le finiva sotto. Gli altri sulla schiena.
	var avanti := vivo.tiene_la_canna_in_su()
	var verso := -1.0 if avanti else 1.0
	# Col muro addosso non si cade dentro il muro: ci si gira dove c'è posto.
	for gradi in GIRI:
		var prova := base * Basis(Vector3.UP, deg_to_rad(gradi))
		var da := vivo.global_position + Vector3(0.0, GUARDA_A, 0.0)
		if spazio.intersect_ray(PhysicsRayQueryParameters3D.create(da, da + prova.z * verso * DISTESO, Strati.SOLIDO)).is_empty():
			global_transform.basis = prova
			break
	# Chi esce a mezz'aria cade anche in giù.
	var sotto := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(vivo.global_position + Vector3(0, 0.3, 0),
			vivo.global_position + Vector3(0, -8.0, 0), Strati.SOLIDO))
	_terra = (sotto["position"] as Vector3).y if not sotto.is_empty() else vivo.global_position.y
	_cade = 0.0
	_vita = DURATA
	_corpo.prendi_la_posa_di(vivo, avanti)
	visible = true
	process_mode = Node.PROCESS_MODE_INHERIT


func a_terra() -> bool:
	return visible


func _process(delta: float) -> void:
	_vita -= delta
	if _vita <= 0.0:
		var dove := _corpo.mezzo()
		_spegni()
		finito.emit(dove)
		return
	if global_position.y > _terra:
		_cade += Giocatore.GRAVITA * delta
		global_position.y = maxf(global_position.y - _cade * delta, _terra)
	_corpo.aggiorna(Vector3.ZERO, true, 0.0, delta)


func _spegni() -> void:
	_vita = 0.0
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED
