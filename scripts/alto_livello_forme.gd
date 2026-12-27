class_name AltoLivelloForme
extends Resource

## Le forme cotte del castello (tappa 23), come le scrive `tools/monta_alto.gd`: un pezzo per isolato, coi suoi livelli di
## finezza dentro, e i semi delle cose sparse (ciuffi, ciottoli, paglia) coi posti dove vanno.

## Le superfici di ogni pezzo, strette (`stringi`): stanno a blocchi in `forme-1.res`, `forme-2.res`…, e si aprono una alla volta mentre
## l'arena si prepara (`forma`). In `forme.res` c'è tutto il resto, e quanti sono.
@export var mesh: Array[PackedByteArray] = []
@export var quanti := 0
@export var nomi: PackedStringArray = []
@export var fronde: Array[bool] = []
@export var semi := {}
@export var sparse: Array[Dictionary] = []
@export var quadri := {}
## Da ogni zona, quale elenco di ogni pezzo si disegna (`AltoLivelloVista`).
@export var zone := {}


static func stringi(cosa: Variant) -> PackedByteArray:
	var nudo := var_to_bytes(cosa)
	var fuori := PackedByteArray()
	fuori.resize(4)
	fuori.encode_u32(0, nudo.size())
	fuori.append_array(nudo.compress(FileAccess.COMPRESSION_ZSTD))
	return fuori


static func allarga(stretto: PackedByteArray) -> Variant:
	return bytes_to_var(stretto.slice(4).decompress(stretto.decode_u32(0), FileAccess.COMPRESSION_ZSTD))


func forma(i: int) -> ArrayMesh:
	var m := ArrayMesh.new()
	m.set("_surfaces", allarga(mesh[i]))
	return m
