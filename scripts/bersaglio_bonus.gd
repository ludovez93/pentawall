class_name BersaglioBonus
extends StaticBody3D

## **Un bersaglio bonus** (tappa 11, blocco F). Dal telefono, il 06/10/2026: *«manca dove
## sparare per prendere bonus come nel gioco originale»*.
##
## Nel 1999 erano i `winky_target` (`RICERCA-ORIGINALE.md` § 2, letti nelle otto mappe
## dello scontro): un disco appeso dove lo metteva chi disegnava la mappa, che colpito
## con qualunque arma dava i suoi punti a chi sparava, girava mostrando il valore e poi
## restava spento per un tempo che cresceva col valore. Questo è lo stesso, con due
## differenze nostre:
##
## - **i numeri**: 100, 200 e 400 invece di 250, 500 e 1.000. Là un'eliminazione voleva
##   più colpi e lasciava a terra una pillola da 250-1.000; da noi ogni colpo vale 25, e
##   un bersaglio da 1.000 varrebbe la partita.
## - **il tempo da spento** è tarato sulla partita da tre minuti (misura F0, `PLAN.md`):
##   chi resta fermo davanti a un bersaglio per tutta la partita non arriva ai punti di
##   chi gioca, e quello da 400 si accende una volta sola.
##
## Si prende dritto o di sponda, e vale il numero che porta scritto: qui la sponda non
## raddoppia (`DECISIONI.md` § 20). Lo prendono anche gli avversari, quando non hanno
## nessuno da attaccare (`Avversario.bonus`) — a «medio» e «duro», non a «facile» (tappa 12,
## A2). Al via della partita è spento, e si accende la prima volta più tardi (A1,
## `accendi_fra`).

## Colpito: chi l'ha preso e quanto vale. I punti doppi li conta l'arena.
signal preso(chi: Object, punti: int)

## Un metro e sessanta di disco. Da un metro, negli scatti da dodici metri era una moneta di
## venti pixel e il numero non si leggeva; nel 1999 chi disegnava la mappa li faceva spesso
## una volta e mezzo o due la misura normale (`DrawScale` 1,5-2).
const RAGGIO := 0.8
const SPESSORE := 0.1
## Quanto gira dopo il colpo, ancora aperto: poi si chiude.
const GIRA := 1.2
const VELOCITA_GIRO := 14.0
## **Spento è chiuso** (tappa 19): le due metà del disco girano sul cardine e stanno faccia contro faccia, come i bersagli
## girevoli di un poligono vero. Da davanti resta un filo dentro al telaio; prima era un disco grigio appeso ai tetti.
const CHIUSO := deg_to_rad(90.0)
const APRE := 0.22  ## secondi per aprirsi o chiudersi

## I colori del disco, che stanno nel foglio (`Attrezzatura`): li usano le scintille.
const ORO := Color(1.0, 0.74, 0.16)
const NUMERO := Color(0.08, 0.10, 0.26)

var valore := 100
## Secondi di buio dopo il colpo, giro compreso.
var spento_per := 60.0
## Chi decide se un colpo adesso conta: prima del via e a partita finita no. Senza,
## conta sempre (il banco di prova).
var conta := Callable()

var _spento := 0.0
var _gira := 0.0
var _faccia: Node3D
var _meta: Array[MeshInstance3D] = []
var _numero: Label3D
## Quanto è aperto, da 0 a 1, e dove sta andando.
var _aperto := 1.0
var _voluto := 1.0


## `giro`: in gradi, dove guarda il disco — 0 verso sud (+z), 90 verso est (+x).
static func crea(genitore: Node, dove: Vector3, giro: float, punti: int,
		spento: float) -> BersaglioBonus:
	var bersaglio := BersaglioBonus.new()
	bersaglio.valore = punti
	bersaglio.spento_per = spento
	genitore.add_child(bersaglio)
	bersaglio.global_position = dove
	bersaglio.rotation_degrees.y = giro
	return bersaglio


func _ready() -> void:
	collision_layer = Strati.BERSAGLIO
	collision_mask = 0
	_costruisci()


func acceso() -> bool:
	return _spento <= 0.0


## Il centro del disco, dove mira chi gli spara.
func centro() -> Vector3:
	return global_position


## La stessa firma di chiunque si possa colpire (`Avversario.incassa`): vero se il colpo
## è valso punti.
func incassa(_muri: int, da: Object = null) -> bool:
	if _spento > 0.0:
		return false
	if conta.is_valid() and not bool(conta.call()):
		return false
	_spento = spento_per
	_gira = GIRA
	collision_layer = 0
	Suoni.bersaglio_preso(global_position)
	preso.emit(da, valore)
	return true


## Di nuovo acceso, fermo e di faccia: si riparte da zero.
func riparti() -> void:
	_spento = 0.0
	_gira = 0.0
	_faccia.rotation = Vector3.ZERO
	_voluto = 1.0
	collision_layer = Strati.BERSAGLIO


## Spento adesso, senza il giro, e di nuovo acceso fra `secondi`: si sente accendersi come
## dopo un colpo. È il via della partita (tappa 12, A1): acceso dal secondo zero, con sei
## tiratori fermi alle partenze, lo prendeva chi ci stava davanti — e chi gioca le prime
## partite non sa dov'è.
func accendi_fra(secondi: float) -> void:
	riparti()
	_spento = secondi
	_voluto = 0.0
	_metti(0.0)
	collision_layer = 0


## Fuori dalla partita (in GARA, tappa 11, blocco D1: i bersagli parlano di punti, e lì non
## ce ne sono) o di nuovo dentro, acceso. Da parte non si vede e non si colpisce.
func metti_da_parte(fuori: bool) -> void:
	visible = not fuori
	process_mode = Node.PROCESS_MODE_DISABLED if fuori else Node.PROCESS_MODE_INHERIT
	riparti()
	if fuori:
		_spento = INF
		collision_layer = 0


func _process(delta: float) -> void:
	if _gira > 0.0:
		_gira -= delta
		_faccia.rotate_y(VELOCITA_GIRO * delta)
		if _gira <= 0.0:
			_faccia.rotation = Vector3.ZERO
			_voluto = 0.0
	if _spento > 0.0:
		_spento -= delta
		if _spento <= 0.0:
			riparti()
			Suoni.bersaglio_acceso(global_position)
	if _aperto != _voluto:
		_metti(move_toward(_aperto, _voluto, delta / APRE))


func _metti(aperto: float) -> void:
	_aperto = aperto
	var giro := CHIUSO * (1.0 - smoothstep(0.0, 1.0, aperto))
	_meta[0].rotation.y = -giro
	_meta[1].rotation.y = giro
	_numero.visible = aperto > 0.98


func _costruisci() -> void:
	# La forma che si colpisce: il disco intero, fermo anche quando la faccia gira.
	var forma := CollisionShape3D.new()
	var cilindro := CylinderShape3D.new()
	cilindro.radius = RAGGIO
	cilindro.height = SPESSORE
	forma.shape = cilindro
	forma.rotation_degrees = Vector3(90, 0, 0)
	add_child(forma)

	_faccia = Node3D.new()
	add_child(_faccia)
	# Le due metà col cardine sul filo davanti, e il telaio, che resta fermo quando la faccia gira.
	for lato: float in [1.0, -1.0]:
		var meta := Attrezzatura.pezzo(Attrezzatura.mezzo_disco(RAGGIO, SPESSORE, lato))
		meta.position.z = SPESSORE * 0.5 + 0.01
		_faccia.add_child(meta)
		_meta.append(meta)
	add_child(Attrezzatura.pezzo(Attrezzatura.telaio(RAGGIO)))

	# Il numero, scritto come le scritte dell'arena (`Vestizione._campo_del_catino`):
	# stesso carattere e stesse impostazioni, così sul telefono non nasce uno shader nuovo.
	_numero = Label3D.new()
	_numero.text = str(valore)
	_numero.font = Vestizione.carattere_insegne()
	_numero.font_size = 160
	_numero.pixel_size = 0.0038
	_numero.position = Vector3(0, 0, SPESSORE * 0.5 + 0.032)
	_numero.modulate = NUMERO
	_numero.outline_size = 0
	_numero.shaded = false
	_numero.double_sided = true
	_numero.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	_faccia.add_child(_numero)
