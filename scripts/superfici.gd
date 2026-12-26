class_name Superfici
extends Resource

## **Le fotografie di un posto vero, in un blocco solo a strati** (tappa 19, il paese simil-reale). Ogni strato è una
## fotografia da 1024 in KTX2 (Basis ETC1S): nel pacchetto pesa come una foto comune, e all'apertura diventa direttamente
## il formato compresso della scheda — ETC2 sul telefono, BC sul PC —, dieci millesimi l'una. Le strade di serie non
## bastavano: le compresse di Godot si portano dietro due copie (PC e telefono) da 0,7 MB a strato, le altre stanno
## in memoria aperte, 5,6 MB l'una.
##
## Gli strati, e l'ordine, li decide chi cuoce (`strati_s1.py`): il numero sta nel colore dei vertici.

@export var strati: Array[PackedByteArray] = []

static var _blocco: Texture2DArray


## Il blocco pronto per lo shader, fatto una volta.
static func blocco(percorso: String) -> Texture2DArray:
	if _blocco == null:
		var sue := load(percorso) as Superfici
		var immagini: Array[Image] = []
		for uno in sue.strati:
			var foto := Image.new()
			foto.load_ktx_from_buffer(uno)
			immagini.append(foto)
		_blocco = Texture2DArray.new()
		_blocco.create_from_images(immagini)
	return _blocco
