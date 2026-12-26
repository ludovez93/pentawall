class_name Pillole
extends Node3D

## **La pillola** (tappa 15, blocco C, 22/12/2026): chi esce al terzo colpo lascia a terra
## una capsula di punti, e vale di più quanto più era in alto in classifica. La prende
## chiunque ci passi sopra. È la rimonta del 1999 (`PointPickup`: 1000, 750, 500, 250, dieci
## secondi a terra), divisa per dieci come tutti i nostri punti; il numero sta scritto sopra,
## come là.
##
## Nascono tutte all'apertura dell'arena, spente: così l'ingresso ne scalda la pelle e la
## scritta con tutto il resto, e in partita si accendono e basta. La pelle è quella dei
## moduli dell'arena-giocattolo (colori sui vertici): niente shader nuovo.
##
## Forma e misure di Fable (`ricerca-grezza/stato-2026-12-22/fable-tre-scelte.md`).

signal presa(chi: Node3D, valore: int, dove: Vector3)

## Quanto vale, per posto in classifica di chi esce: primo, secondo, terzo, dal quarto in giù.
const VALORI := [100, 75, 50, 25]
const DURATA := 10.0
const RAGGIO_PRESA := 1.25
## Se in campo ce ne fossero già tante, la nuova prende il posto della più vecchia.
const IN_RISERVA := 6

const ALTA := 0.9
const GROSSA := 0.4
const PENDE := deg_to_rad(15.0)
const DA_TERRA := 0.7
const GIRO_AL_SECONDO := 0.5
const ONDA := 0.08
const FASCIA := 0.06
const ORO := Color("ffc42e")
const CHIARO := Color("f2f2f5")
const NAVY := Color("0f1b3d")
## Nasce con un saltello, e finché salta non si prende: chi esce è ancora lì sopra.
const SALTELLO := 1.0
const DURATA_SALTELLO := 0.3

## Dove sono quelle a terra: gli avversari ci passano, se gli viene comodo.
static var a_terra: Array[Vector3] = []

static var _forma: ArrayMesh = null

## Chi può raccoglierle: lo dà l'arena, come per le palle colorate.
var concorrenti: Callable = func() -> Array: return []

## `{"nodo", "corpo", "scritta", "valore", "dove", "eta"}`; `eta` < 0 vuol dire spenta.
var _pillole: Array[Dictionary] = []


func _ready() -> void:
	if _forma == null:
		_forma = _capsula()
	# Con la luce sui vertici, come i moduli dopo `Arena._luce_per_vertice`: lo stesso shader.
	var pelle := Giocattolo._materiale_dei_moduli()
	pelle.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	for i in IN_RISERVA:
		var nodo := Node3D.new()
		nodo.name = "pillola_%d" % i
		nodo.visible = false
		add_child(nodo)
		var corpo := MeshInstance3D.new()
		corpo.mesh = _forma
		corpo.material_override = pelle
		corpo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodo.add_child(corpo)
		var scritta := _numero()
		nodo.add_child(scritta)
		_pillole.append({"nodo": nodo, "corpo": corpo, "scritta": scritta, "valore": 0,
				"dove": Vector3.ZERO, "eta": -1.0})


func _exit_tree() -> void:
	a_terra = []


## Quanto vale la pillola di chi esce, dai suoi punti e da quelli degli altri. Conta chi ne
## ha **di più**, non l'ordine della classifica: a pari punti valgono uguale. Chi è a zero
## lascia la più piccola: primo a zero a zero non è un primato.
static func valore_di(suoi: int, di_tutti: Array) -> int:
	if suoi <= 0:
		return VALORI[VALORI.size() - 1]
	var davanti := 0
	for punti: int in di_tutti:
		if punti > suoi:
			davanti += 1
	return VALORI[mini(davanti, VALORI.size() - 1)]


## Una pillola dove stava chi è uscito, posata sul pavimento che aveva sotto: poteva essere
## a metà di un salto. Senza pavimento sotto, niente.
func lascia(dove: Vector3, valore: int) -> void:
	var urto := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			dove + Vector3(0, 0.5, 0), dove - Vector3(0, 30.0, 0), Strati.SOLIDO))
	if urto.is_empty():
		return
	var scelta := _pillole[0]
	for p in _pillole:
		if float(p["eta"]) < 0.0:
			scelta = p
			break
		if float(p["eta"]) > float(scelta["eta"]):
			scelta = p
	scelta["valore"] = valore
	scelta["dove"] = urto["position"]
	scelta["eta"] = 0.0
	(scelta["scritta"] as Label3D).text = "%d" % valore
	var nodo := scelta["nodo"] as Node3D
	nodo.global_position = scelta["dove"]
	nodo.visible = true
	_muovi(scelta)
	_aggiorna_a_terra()


## Via tutte: comincia o finisce una partita.
func svuota() -> void:
	for p in _pillole:
		_spegni(p)
	_aggiorna_a_terra()


## Quelle che ci sono adesso: `[{"dove", "valore"}]`. Le guardano il pilota e i collaudi.
func in_campo() -> Array:
	var fuori := []
	for p in _pillole:
		if float(p["eta"]) >= 0.0:
			fuori.append({"dove": p["dove"], "valore": p["valore"]})
	return fuori


func _process(_delta: float) -> void:
	for p in _pillole:
		if float(p["eta"]) >= 0.0:
			_muovi(p)


func _physics_process(delta: float) -> void:
	var cambiato := false
	for p in _pillole:
		if float(p["eta"]) < 0.0:
			continue
		p["eta"] = float(p["eta"]) + delta
		if float(p["eta"]) >= DURATA:
			_spegni(p)
			cambiato = true
			continue
		if float(p["eta"]) < DURATA_SALTELLO:
			continue
		var centro: Vector3 = p["dove"]
		for corpo in concorrenti.call():
			var qui := (corpo as Node3D).global_position
			if Vector2(qui.x - centro.x, qui.z - centro.z).length() <= RAGGIO_PRESA \
					and absf(qui.y - centro.y) < 2.0:
				_spegni(p)
				cambiato = true
				Scintille.presa(centro + Vector3(0, DA_TERRA, 0), ORO)
				presa.emit(corpo as Node3D, int(p["valore"]), centro)
				break
	if cambiato:
		_aggiorna_a_terra()


func _spegni(p: Dictionary) -> void:
	p["eta"] = -1.0
	(p["nodo"] as Node3D).visible = false


func _muovi(p: Dictionary) -> void:
	var eta := float(p["eta"])
	var su := DA_TERRA + ONDA * sin(eta * TAU * 0.5)
	if eta < DURATA_SALTELLO:
		var v := eta / DURATA_SALTELLO
		su += SALTELLO * 4.0 * v * (1.0 - v)
	var corpo := p["corpo"] as Node3D
	corpo.position = Vector3(0, su, 0)
	corpo.basis = Basis(Vector3.UP, eta * TAU * GIRO_AL_SECONDO) * Basis(Vector3.BACK, PENDE)
	(p["scritta"] as Node3D).position = Vector3(0, su + ALTA * 0.5 + 0.12, 0)


func _aggiorna_a_terra() -> void:
	var fuori: Array[Vector3] = []
	for p in _pillole:
		if float(p["eta"]) >= 0.0:
			fuori.append(p["dove"])
	a_terra = fuori


## Il valore sopra la capsula: misura fissa sullo schermo, come i nomi sopra le teste, con
## le cifre alte quattordici punti sul telefono.
func _numero() -> Label3D:
	var scritta := Label3D.new()
	scritta.font = Visiera.carattere(Visiera.S_FORTE, 80)
	scritta.font_size = 80
	scritta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	scritta.modulate = ORO
	scritta.outline_modulate = NAVY
	scritta.shaded = false
	scritta.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	scritta.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	Avversario.a_misura_fissa(scritta)
	return scritta


## La capsula, in un pezzo solo coi colori nei vertici: sotto chiara, sopra oro, in mezzo la
## fascia navy che sporge di un dito. Il centro sta nell'origine.
static func _capsula() -> ArrayMesh:
	var getto := Giocattolo.Getto.new()
	var r := GROSSA * 0.5
	var dritto := ALTA * 0.5 - r
	var profilo := PackedVector2Array()
	var normali := PackedVector2Array()
	for k in 7:
		var t := PI * 0.5 * float(k) / 6.0
		profilo.append(Vector2(r * sin(t), -dritto - r * cos(t)))
		normali.append(Vector2(sin(t), -cos(t)))
	profilo.append(Vector2(r, 0.0))
	normali.append(Vector2.RIGHT)
	getto.tornio(profilo, normali, CHIARO, Transform3D.IDENTITY, 20)
	var sopra := PackedVector2Array([Vector2(r, 0.0)])
	var normali_sopra := PackedVector2Array([Vector2.RIGHT])
	for k in 7:
		var t := PI * 0.5 * float(k) / 6.0
		sopra.append(Vector2(r * cos(t), dritto + r * sin(t)))
		normali_sopra.append(Vector2(cos(t), sin(t)))
	getto.tornio(sopra, normali_sopra, ORO, Transform3D.IDENTITY, 20)
	getto.tondo(r + 0.012, FASCIA, 0.01, NAVY,
			Transform3D(Basis(), Vector3(0, -FASCIA * 0.5, 0)), 20)
	return getto.mesh()
