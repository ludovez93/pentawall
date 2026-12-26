class_name VestitoStampi
extends Resource

## **Il vestito a stampi** (tappa 19, IL PAESE GRANDE): una mappa cinque volte la piazza che nel pacchetto pesa come due. Lo
## cuociono gli script di `attrezzi-grande` (`impacca_grande.py`) e lo monta `tools/monta_stampi.gd`.
##
## - **Uno stampo** è la forma di un pezzo che si ripete — una finestra, una botte, un parapetto —: nel pacchetto sta una volta.
##   Una copia è una posa, più i suoi colori: la luce di ogni vertice è quella cotta lì, non una tinta per pezzo.
## - **Un isolato** è un quadrato di nove metri: una mesh sola, un pezzo solo per la scheda. Si mette insieme all'apertura con
##   operazioni già pronte del motore (una posa per un elenco di punti, un elenco in coda all'altro): nessun giro in GDScript
##   sui vertici. Disegnare gli stampi a istanze costava un pezzo per tipo e per isolato, e il tetto dei pezzi è duecento.
## - **Le versioni leggere** sono altri triangoli sugli stessi vertici: da undici, ventisei e cinquantadue metri. Le sceglie
##   Godot, da quanto è grande un punto dello schermo.
## - Le cose a ridosso della camera si diradano come sempre (`Posti.Tratti`): stanno in testa alla loro mesh.
##
## I numeri stanno a piani — tutti i primi byte, poi tutti i secondi —, che compressi pesano la metà; `_piani` li rimette in fila.

const CARTELLA := "res://arene/vestiti"
## Quanto sbaglia ogni versione leggera, in metri: un punto e mezzo dello schermo a 11, 26 e 52 metri. A 2622 punti di larghezza
## (l'iPhone) la scelta di Godot cade lì; con meno punti, più vicino, che è giusto.
const LIVELLI: Array[float] = [0.0105, 0.025, 0.05]

@export var impronta := ""
## I posti già vestiti: gli altri restano grezzi.
@export var posti := PackedStringArray()
## Le immagini della luce, una per fascia di mappa.
@export var luci := PackedStringArray()
## `blocco` è `[da, quanti, aperto, pezzi...]`: dove sta in `numeri`, quanto è largo aperto, e i pezzi in fila.
@export var stampi := PackedInt32Array()
@export var isolati: Array[Dictionary] = []
@export var numeri := PackedByteArray()


static func percorso(mappa: String) -> String:
	return "%s/%s_stampi.res" % [CARTELLA, mappa]


## Il vestito di una mappa, se ce n'è uno e se è della sua pianta di oggi.
static func della_mappa(mappa: String) -> VestitoStampi:
	var dove := percorso(mappa)
	if not ResourceLoader.exists(dove):
		return null
	var v := load(dove) as VestitoStampi
	if v == null or v.impronta != FileAccess.get_sha256(Mappe.pianta(mappa)):
		push_warning("il vestito a stampi di %s non è di questa pianta: resta grezzo. Si ricuoce (vedi VestitoStampi)" % mappa)
		return null
	return v


## Mette in campo gli isolati, uno per fotogramma dietro l'ingresso, e segna al cantiere quello che non deve più disegnare.
static func metti(arena: Arena, c: Posti.Cantiere) -> void:
	var v := della_mappa(arena.mappa_aperta())
	if v == null:
		return
	await Superfici.prepara(Vestito.FOTOGRAFIE, arena._respiro)
	var tenute: Array[Resource] = []  # restano in memoria finché le prende la pelle
	for luce in v.luci:
		tenute.append(load(luce))
		await arena._respiro()
	var parti := v._apri(v.stampi)
	var forme := {"punti": _punti(parti[0]), "uv": _coppie(parti[1])}
	await arena._respiro()
	for i in v.isolati.size():
		_un_isolato(arena, v, v.isolati[i], forme)
		if i % 3 == 2:
			await arena._respiro()
	for posto in v.posti:
		c.cotti[posto] = Tutti.new()
	if v.posti.size() == c.pianta["posti"].size():
		c.cotti[Vestito.FUORI] = {}
	Vestito._tabelloni(arena, c.pianta, Array(v.posti))


## Al cantiere: di un posto vestito a stampi è già cotto tutto, senza l'elenco dei nomi.
class Tutti:
	func has(_nome: String) -> bool:
		return true


static func _un_isolato(arena: Arena, v: VestitoStampi, isolato: Dictionary, forme: Dictionary) -> void:
	var parti := v._apri(isolato["blocco"])
	var sue := {"punti": _punti(parti[0]), "uv": _coppie(parti[1])}
	var colori := _colori(parti[2])
	var luce := _coppie(parti[3])
	var segmenti := parti[5].to_int32_array()
	var pose := parti[6].to_float32_array()
	# I vertici: pezzo per pezzo, i suoi o quelli dello stampo messi al loro posto.
	var punti := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var bianca := PackedVector2Array()
	for s in range(0, segmenti.size(), 5):
		var stampo := segmenti[s]
		var da := segmenti[s + 1] if stampo < 0 else stampo
		var quanti := segmenti[s + 2]
		var suoi: Dictionary = sue if stampo < 0 else forme
		punti.append_array(_posa(pose, segmenti[s + 3]) * (suoi["punti"] as PackedVector3Array).slice(da, da + quanti))
		uv.append_array((suoi["uv"] as PackedVector2Array).slice(da, da + quanti))
		if segmenti[s + 4] >= 0:
			uv2.append_array(luce.slice(segmenti[s + 4], segmenti[s + 4] + quanti))
		else:
			# La luce sta già nel colore: il punto bianco dell'immagine.
			if bianca.size() < quanti:
				bianca.resize(quanti)
				bianca.fill(Vector2.ONE * (2.0 / 2048.0))
			uv2.append_array(bianca.slice(0, quanti))
	# I triangoli, livello per livello: contati dal primo vertice del loro pezzo, che si somma tutto insieme.
	var facce := _facce(parti[4])
	var finestre := parti[7].to_int32_array()
	var indici: Array[PackedInt32Array] = []
	var f := 0
	for quante: int in isolato["livelli"]:
		var tre := PackedVector3Array()
		for k in quante:
			# Un quarto in più: il numero vero torna intero buttando via la virgola.
			var base := Vector3(finestre[f + 2] + 0.25, finestre[f + 3] + 0.25, finestre[f + 4] + 0.25)
			tre.append_array(Transform3D(Basis(), base) * facce.slice(finestre[f], finestre[f] + finestre[f + 1]))
			f += 5
		indici.append(PackedInt32Array(Array(tre.to_byte_array().to_float32_array())))
	var dati := []
	dati.resize(Mesh.ARRAY_MAX)
	dati[Mesh.ARRAY_VERTEX] = punti
	dati[Mesh.ARRAY_COLOR] = colori
	dati[Mesh.ARRAY_TEX_UV] = uv
	dati[Mesh.ARRAY_TEX_UV2] = uv2
	dati[Mesh.ARRAY_INDEX] = indici[0]
	# Una versione leggera deve essere più corta di quella piena, sennò Godot la rifiuta; vuota (da lì non si vede niente) è un
	# triangolo senza area.
	var leggere := {}
	for k in LIVELLI.size():
		var suoi := indici[k + 1] if indici[k + 1].size() > 0 else PackedInt32Array([0, 0, 0])
		if isolato["strato"] != "fronde" and suoi.size() < indici[0].size():
			leggere[LIVELLI[k]] = suoi
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati, [], leggere)
	mesh.set_meta(Vestito.COTTO, true)
	var pezzo := MeshInstance3D.new()
	pezzo.name = String(isolato["gruppo"]).validate_node_name()
	pezzo.mesh = mesh
	pezzo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pezzo.add_to_group(Giocattolo.GRUPPO)
	pezzo.set_meta(Posti.GRUPPO, isolato["gruppo"])
	var sua: String = v.luci[isolato["luce"]]
	pezzo.material_override = Vestito.pelle(Vestito.PAESE_FRONDE if isolato["strato"] == "fronde" else Vestito.PAESE, sua)
	if int(isolato["radi"]) > 0:
		pezzo.set_meta(Vestito.COTTO, {"isolato": isolato, "dati": dati})
	arena.add_child(pezzo)
	if Posti.registra:
		var getto := Giocattolo.Getto.new()
		getto.vertici = punti
		getto.indici = indici[0]
		Posti.elementi.append({"nome": isolato["gruppo"], "gruppi": [isolato["gruppo"]], "getto": getto, "da": 0, "a": indici[0].size()})


## Il gemello diradato di un isolato: le cose che si diradano, coi vertici tutti in un punto (`Posti.Tratti`).
static func tratti(pezzo: MeshInstance3D) -> Posti.Tratti:
	var sua: Dictionary = pezzo.get_meta(Vestito.COTTO)
	pezzo.remove_meta(Vestito.COTTO)
	var isolato: Dictionary = sua["isolato"]
	var tutti: Array = sua["dati"]
	var radi: int = isolato["radi"]
	var dati := []
	dati.resize(Mesh.ARRAY_MAX)
	var fermi := PackedVector3Array()
	fermi.resize(radi)
	dati[Mesh.ARRAY_VERTEX] = fermi
	for quale: int in [Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		dati[quale] = tutti[quale].slice(0, radi)
	dati[Mesh.ARRAY_INDEX] = (tutti[Mesh.ARRAY_INDEX] as PackedInt32Array).slice(0, 3 * int(isolato["tri_radi"]))
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
	# Senza i vertici veri il motore crede che stia tutto nell'origine, e lo salterebbe.
	mesh.custom_aabb = pezzo.get_aabb()
	var suoi := []
	var scatole: Array[AABB] = []
	var coppie: PackedInt32Array = isolato["tratti"]
	var angoli: PackedVector3Array = isolato["scatole"]
	for k in coppie.size() / 2:
		suoi.append(Vector2i(coppie[2 * k], coppie[2 * k + 1]))
		scatole.append(AABB(angoli[2 * k], angoli[2 * k + 1]))
	return Posti.Tratti.new(pezzo, mesh, (tutti[Mesh.ARRAY_VERTEX] as PackedVector3Array).slice(0, radi).to_byte_array(), suoi, scatole,
			Vestito.rado_di(pezzo))


# ------------------------------------------------------------------ i numeri

func _apri(blocco: PackedInt32Array) -> Array[PackedByteArray]:
	var aperto := numeri.slice(blocco[0], blocco[0] + blocco[1]).decompress(blocco[2], FileAccess.COMPRESSION_ZSTD)
	var fuori: Array[PackedByteArray] = []
	var da := 0
	for k in range(3, blocco.size()):
		fuori.append(aperto.slice(da, da + blocco[k]))
		da += blocco[k]
	return fuori


## Da «tutti i primi byte, poi tutti i secondi» a un numero dopo l'altro: è una tabella da girare, e a girarla è l'immagine.
static func _piani(byte: PackedByteArray, larghi: int) -> PackedByteArray:
	if byte.is_empty():
		return byte
	var tabella := Image.create_from_data(byte.size() / larghi, larghi, false, Image.FORMAT_L8, byte)
	tabella.rotate_90(CLOCKWISE)
	tabella.flip_x()
	return tabella.get_data()


static func _punti(byte: PackedByteArray) -> PackedVector3Array:
	return _piani(byte, 12).to_vector3_array()


static func _coppie(byte: PackedByteArray) -> PackedVector2Array:
	return _piani(byte, 8).to_vector2_array()


static func _colori(byte: PackedByteArray) -> PackedColorArray:
	var foglio := Image.create_from_data(1, byte.size() / 4, false, Image.FORMAT_RGBA8, _piani(byte, 4))
	foglio.convert(Image.FORMAT_RGBAF)
	return foglio.get_data().to_color_array()


## Un byte per angolo, tre numeri veri per triangolo.
static func _facce(byte: PackedByteArray) -> PackedVector3Array:
	var foglio := Image.create_from_data(3, byte.size() / 3, false, Image.FORMAT_L8, byte)
	foglio.convert(Image.FORMAT_RF)
	return Transform3D(Basis.from_scale(Vector3.ONE * 255.0), Vector3.ZERO) * foglio.get_data().to_vector3_array()


static func _posa(pose: PackedFloat32Array, quale: int) -> Transform3D:
	var k := quale * 12
	return Transform3D(Vector3(pose[k], pose[k + 4], pose[k + 8]), Vector3(pose[k + 1], pose[k + 5], pose[k + 9]),
			Vector3(pose[k + 2], pose[k + 6], pose[k + 10]), Vector3(pose[k + 3], pose[k + 7], pose[k + 11]))
