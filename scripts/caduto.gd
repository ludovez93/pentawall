class_name Caduto
extends Node3D

## **Chi è eliminato cade** (tappa 19, passo S2, fermata 2; deciso il 26/12/2026): dov'era resta per un secondo il suo
## corpo che cede e finisce a terra, e poi scoppia in aria. È **solo da guardare**: niente urti, niente
## colpi, e chi è uscito è già altrove da quando il colpo l'ha preso — regole e rientro non cambiano di un fotogramma.
##
## È un secondo `Umano`, uno per personaggio, preparato all'apertura e spento finché non serve.

const DURATA := 1.0
## Quanto posto serve per cadere sulla schiena, e a che altezza si guarda se c'è.
const DISTESO := 1.7
const GUARDA_A := 0.45
## Sdraiato su una scala il corpo sporgeva a mezz'aria, o di là dal muretto (critico, 27/12/2026): si cade dove il pavimento è più
## in piano, e fino a tanti metri di dislivello ci si appoggia. In piano sono `IN_PIANO` metri.
const IN_PIANO := 0.12
const SI_APPOGGIA := 1.1
const GIRI: Array[float] = [0.0, 40.0, -40.0, 80.0, -80.0, 130.0, -130.0, 180.0]

signal finito(dove: Vector3)

var _corpo: Umano
var _vita := 0.0
var _cade := 0.0
## Quanto pende il corpo steso, in radianti, e da che posa ci arriva.
var _pende := 0.0
var _dritto := Basis.IDENTITY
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
	# Chi esce a mezz'aria cade anche in giù.
	_terra = _pavimento(spazio, vivo.global_position + Vector3(0, 0.3, 0), 8.0, vivo.global_position.y)
	# Col muro addosso non si cade dentro il muro: ci si gira dove c'è posto. E dove è in piano, o quasi.
	var meno := INF
	_pende = 0.0
	for gradi in GIRI:
		var prova := base * Basis(Vector3.UP, deg_to_rad(gradi))
		var da := Vector3(vivo.global_position.x, _terra + GUARDA_A, vivo.global_position.z)
		var la := da + prova.z * verso * DISTESO
		var urto := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(da, la, Strati.SOLIDO))
		# Una scala che sale non è un muro: si guarda anche più in alto, dove finirebbe la testa.
		if not urto.is_empty() and not spazio.intersect_ray(PhysicsRayQueryParameters3D.create(da + Vector3(0, SI_APPOGGIA, 0),
				la + Vector3(0, SI_APPOGGIA, 0), Strati.SOLIDO)).is_empty():
			continue
		var gradino := _pavimento(spazio, la + Vector3(0, SI_APPOGGIA, 0), 9.0, _terra - 9.0) - _terra
		if not urto.is_empty() and gradino < GUARDA_A:
			continue
		if absf(gradino) < meno - 0.05:
			meno = absf(gradino)
			global_transform.basis = prova
			_pende = -atan2(gradino, DISTESO) * verso if absf(gradino) <= SI_APPOGGIA else 0.0
		if meno <= IN_PIANO:
			break
	_dritto = global_transform.basis
	_cade = 0.0
	_vita = DURATA
	_corpo.prendi_la_posa_di(vivo, avanti)
	visible = true
	process_mode = Node.PROCESS_MODE_INHERIT


static func _pavimento(spazio: PhysicsDirectSpaceState3D, da: Vector3, quanto: float, se_no: float) -> float:
	var sotto := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(da, da + Vector3(0, -quanto, 0), Strati.SOLIDO))
	return (sotto["position"] as Vector3).y if not sotto.is_empty() else se_no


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
	if _pende != 0.0:
		# Mentre cade si adagia sulla scala.
		global_basis = _dritto * Basis(Vector3.RIGHT, _pende * smoothstep(0.15, 0.6, DURATA - _vita))
	_corpo.aggiorna(Vector3.ZERO, true, 0.0, delta)
	# Dagli occhi, chi cade addosso alla camera non si disegna finché è in piedi (`Giocatore._consuma_chi_e_addosso`).
	var camera := get_viewport().get_camera_3d() if Scintille.dagli_occhi else null
	_corpo.visible = camera == null or _vita < DURATA * 0.4 or Vector2(camera.global_position.x - global_position.x,
			camera.global_position.z - global_position.z).length() > Giocatore.DENTRO


func _spegni() -> void:
	_vita = 0.0
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED
