class_name GradiniVisti
extends RefCounted

## **I gradini che si vedono** (tappa 19, passo S2, 26/12/2026). Una scala per la fisica è un piano inclinato; quella che si
## vede ha i gradini, e nel PAESE sta anche quaranta centimetri più in basso del piano. Il pupazzo, con le gambe corte e
## larghe, non lo faceva notare; una persona ci galleggia sopra. Qui c'è, per ogni scala di ogni mappa, a che altezza è
## il gradino che si vede: i piedi dell'umano si appoggiano lì (`Umano._cerca_il_suolo`). La fisica non cambia.
##
## Il profilo lo scrive `tools/cuoci_gradini.gd` guardando i triangoli della mappa: **si rifà quando cambiano le scale**.

const FILE := "res://assets/models/umani/gradini_visti.json"
## Quanto lontano dal piano si può essere ed essere ancora su quella scala (metri).
const SU_QUESTA := 1.1

static var _tutti := {}
static var _letto := false


## La quota del gradino sotto questo punto, o `INF` se qui non c'è una scala.
static func quota(mappa: String, dove: Vector3) -> float:
	if not _letto:
		_letto = true
		if FileAccess.file_exists(FILE):
			_tutti = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	for scala: Dictionary in _tutti.get(mappa, []):
		var da := Vector2(scala["da"][0], scala["da"][1])
		var verso := Vector2(scala["verso"][0], scala["verso"][1])
		var qui := Vector2(dove.x, dove.z) - da
		var lungo := qui.dot(verso)
		var quote: Array = scala["quote"]
		var passo := float(scala["passo"])
		if lungo < 0.0 or lungo > passo * (quote.size() - 1) or absf(qui.cross(verso)) > float(scala["mezza"]):
			continue
		var alto := float(quote[int(lungo / passo)])
		if absf(alto - dove.y) < SU_QUESTA:
			return alto
	return INF
