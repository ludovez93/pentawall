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


## Una fotografia cotta, pronta per la scheda. **Il formato va chiamato col suo nome** (29/12/2026): sul telefono Godot 4.7.2 apre quelle che hanno
## anche la trasparenza in ASTC, ma le segna «ad alta dinamica», che la pagina non sa usare; allora prima di darle alla scheda le apriva tutte, otto
## byte a punto invece di uno. Il castello grande chiedeva 757 MB invece di 95, e sull'iPhone la pagina moriva mentre si montava. I byte sono gli stessi.
static func apri(cotta: PackedByteArray) -> Image:
	var foto := Image.new()
	foto.load_ktx_from_buffer(cotta)
	if foto.get_format() == Image.FORMAT_ASTC_4x4_HDR:
		foto = Image.create_from_data(foto.get_width(), foto.get_height(), foto.has_mipmaps(), Image.FORMAT_ASTC_4x4, foto.get_data())
	return foto


## **Una fotografia per fotogramma** (26/12/2026): aprirle tutte insieme fermava la Home otto decimi di secondo sul PC, mentre si
## stava scegliendo la mappa. `respiro` è l'attesa di chi chiama (`Arena._respiro`): dietro l'ingresso lascia passare un
## fotogramma, in una scena aperta senza ingresso niente. Chi intanto se ne va lascia il blocco a metà, e si ricomincia.
static func prepara(percorso: String, respiro: Callable) -> void:
	if _blocco != null:
		return
	var sue := load(percorso) as Superfici
	await respiro.call()
	var immagini: Array[Image] = []
	for uno in sue.strati:
		immagini.append(apri(uno))
		await respiro.call()
	if _blocco == null:
		_blocco = Texture2DArray.new()
		_blocco.create_from_images(immagini)
		await respiro.call()


## Il blocco pronto per lo shader, fatto una volta.
static func blocco(percorso: String) -> Texture2DArray:
	if _blocco == null:
		var sue := load(percorso) as Superfici
		var immagini: Array[Image] = []
		for uno in sue.strati:
			immagini.append(apri(uno))
		_blocco = Texture2DArray.new()
		_blocco.create_from_images(immagini)
	return _blocco
