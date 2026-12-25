class_name Vestito
extends Resource

## **Il vestito cotto di un posto** (tappa 18, 25/12/2026): le forme gonfie, i colori e la luce, fatti una
## volta sul PC e letti da un file. Sul telefono non si calcola niente: la luce sta già nei colori dei
## vertici, e per i pavimenti, che hanno facce di dieci metri, in un'immagine del posto.
##
## **Come nasce**, tre passi in fila (`vesti.sh`, in `ricerca-grezza/stato-2026-12-25/tappa18/attrezzi`):
## `tools/esporta_vestito.gd` dice che cosa si vede, Blender lo modella e lo illumina sul processore,
## `tools/monta_vestito.gd` scrive `arene/vestiti/<mappa>_<posto>.res`. Poi si ricuoce la tabella di vista.
##
## **Chi non ce l'ha resta grezzo** (`Posti`), e così un file cotto su un'altra pianta. Le cose sul confine
## — un pilone, un arco — stanno nel gruppo di tutti e due i posti: finché il vicino è grezzo, il suo pezzo
## di confine lo porta il file di qua.
##
## Due pezzi per posto, forme e pavimento, più un gemello che si dirada a ridosso della camera
## (`Posti.Tratti`) e un pezzo per ogni segno che si vede da lontano.

const CARTELLA := "res://arene/vestiti"
## Il metadato con cui un pezzo porta i suoi dati fino al diradato.
const COTTO := &"cotto"

const FORME := "res://assets/giocattolo/cotto.gdshader"
const FORME_RADE := "res://assets/giocattolo/cotto_rado.gdshader"
const PAVIMENTO := "res://assets/giocattolo/cotto_pavimento.gdshader"

## L'impronta della pianta da cui è nato.
@export var impronta := ""
@export var posto := ""
## I pezzi, uno per mesh: `gruppo`, `strato`, `superficie` (come sta in `ArrayMesh`), gli elementi con
## `nomi`, `gruppi`, `da` e `a` negli indici, e per il diradato `tratti`, `scatole`, `radi` (i vertici) e
## `quanti_indici_radi`.
@export var pezzi: Array[Dictionary] = []

static var _materiali := {}


static func percorso(mappa: String, nome: String) -> String:
	return "%s/%s_%s.res" % [CARTELLA, mappa, nome.to_lower()]


## I vestiti di una mappa, quelli della sua pianta di oggi.
static func della_mappa(mappa: String, posti: Array) -> Array[Vestito]:
	var fuori: Array[Vestito] = []
	var sua := ""
	for p: Dictionary in posti:
		var dove := percorso(mappa, p["nome"])
		if not ResourceLoader.exists(dove):
			continue
		if sua == "":
			sua = FileAccess.get_sha256(Mappe.pianta(mappa))
		var v := load(dove) as Vestito
		if v == null or v.impronta != sua:
			push_warning("il vestito di %s non è di questa pianta: resta grezzo. Si ricuoce (vedi Vestito)" % p["nome"])
			continue
		fuori.append(v)
	return fuori


## Mette in campo i posti già cotti, e segna al cantiere quello che non deve più disegnare.
static func metti_i_cotti(arena: Arena, c: Posti.Cantiere) -> void:
	var vestiti := della_mappa(arena.mappa_aperta(), c.pianta["posti"])
	var interi := vestiti.map(func(v: Vestito) -> String: return v.posto)
	for v in vestiti:
		for dati in v.pezzi:
			var gruppo: String = dati["gruppo"]
			# Il pezzo di confine di un vicino che ha già il suo vestito: ce l'ha lui.
			if gruppo != v.posto and gruppo in interi:
				continue
			var mesh := ArrayMesh.new()
			mesh.set("_surfaces", [dati["superficie"]])
			mesh.set_meta(COTTO, true)
			var pezzo := MeshInstance3D.new()
			pezzo.name = ("%s, %s" % [gruppo, dati["strato"]]).validate_node_name()
			pezzo.mesh = mesh
			pezzo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pezzo.add_to_group(Giocattolo.GRUPPO)
			pezzo.set_meta(Posti.GRUPPO, gruppo)
			if dati["strato"] == "pavimento":
				pezzo.material_override = _pavimento(arena.mappa_aperta(), v.posto)
			else:
				pezzo.material_override = _materiale(FORME)
				if (dati["tratti"] as PackedInt32Array).size() > 0:
					pezzo.set_meta(COTTO, dati)
			arena.add_child(pezzo)
			var nomi: PackedStringArray = dati["nomi"]
			if not c.cotti.has(gruppo):
				c.cotti[gruppo] = {}
			for nome in nomi:
				c.cotti[gruppo][nome] = true
			if Posti.registra:
				_registra(mesh, dati)
			await arena._respiro()


## Gli elementi per chi cuoce e chi collauda la tabella di vista, come li annota il cantiere: chi sta in
## più gruppi una volta sola, dal suo primo.
static func _registra(mesh: ArrayMesh, dati: Dictionary) -> void:
	var arrays := mesh.surface_get_arrays(0)
	var getto := Giocattolo.Getto.new()
	getto.vertici = arrays[Mesh.ARRAY_VERTEX]
	getto.indici = arrays[Mesh.ARRAY_INDEX]
	for i in (dati["nomi"] as PackedStringArray).size():
		var gruppi: Array = dati["gruppi"][i]
		if gruppi[0] == dati["gruppo"]:
			Posti.elementi.append({"nome": dati["nomi"][i], "gruppi": gruppi, "getto": getto,
					"da": dati["da"][i], "a": dati["a"][i]})


## Il gemello diradato di un pezzo: gli stessi vertici, tutti in un punto. Ci sta solo quello che si
## dirada, che nel pezzo viene per primo.
static func tratti(pezzo: MeshInstance3D) -> Posti.Tratti:
	var dati: Dictionary = pezzo.get_meta(COTTO)
	pezzo.remove_meta(COTTO)
	var piena: Dictionary = dati["superficie"]
	var quanti: int = piena["vertex_count"]
	var radi: int = dati["radi"]
	var vertici: PackedByteArray = piena["vertex_data"]
	var attributi: PackedByteArray = piena["attribute_data"]
	var normale := vertici.size() / quanti - 12
	var nudi := PackedByteArray()
	nudi.resize(radi * 12)
	nudi.fill(0)
	nudi.append_array(vertici.slice(quanti * 12, quanti * 12 + radi * normale))
	var rada := piena.duplicate()
	rada["vertex_data"] = nudi
	rada["attribute_data"] = attributi.slice(0, attributi.size() / quanti * radi)
	rada["vertex_count"] = radi
	rada["index_count"] = dati["quanti_indici_radi"]
	rada["index_data"] = _indici(piena["index_data"], quanti, radi, dati["quanti_indici_radi"])
	var mesh := ArrayMesh.new()
	mesh.set("_surfaces", [rada])
	var coppie: PackedInt32Array = dati["tratti"]
	var angoli: PackedVector3Array = dati["scatole"]
	var suoi := []
	var scatole: Array[AABB] = []
	for k in coppie.size() / 2:
		suoi.append(Vector2i(coppie[2 * k], coppie[2 * k + 1]))
		scatole.append(AABB(angoli[2 * k], angoli[2 * k + 1]))
	return Posti.Tratti.new(pezzo, mesh, vertici.slice(0, radi * 12), suoi, scatole, materiale_rado())


## I primi `quanti` indici di un pezzo da `vertici` vertici, per un pezzo che ne ha solo `suoi`. Il motore vuole
## indici da due byte fino a 65.536 vertici e da quattro oltre: quando si passa da quattro a due il lavoro lo fa
## l'immagine, che butta via due canali su quattro in un colpo solo. Un giro in GDScript sono trecentomila
## passi, e scriverli nel file due volte era un quarto del suo peso.
static func _indici(tutti: PackedByteArray, vertici: int, suoi: int, quanti: int) -> PackedByteArray:
	if vertici <= 65536:
		return tutti.slice(0, quanti * 2)
	if suoi > 65536:
		return tutti.slice(0, quanti * 4)
	var righe := ceili(quanti / 4096.0)
	var byte := tutti.slice(0, quanti * 4)
	byte.resize(righe * 4096 * 4)
	var foglio := Image.create_from_data(4096, righe, false, Image.FORMAT_RGBA8, byte)
	foglio.convert(Image.FORMAT_RG8)
	return foglio.get_data().slice(0, quanti * 2)


# ------------------------------------------------------------------ i materiali

static func materiale_rado() -> ShaderMaterial:
	return _materiale(FORME_RADE)


static func _materiale(shader: String) -> ShaderMaterial:
	if not _materiali.has(shader):
		var m := ShaderMaterial.new()
		m.shader = load(shader)
		_materiali[shader] = m
	return _materiali[shader]


## Il pavimento di un posto: il tappeto a incastro, il colore dai vertici, la luce dalla sua immagine.
static func _pavimento(mappa: String, nome: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(PAVIMENTO)
	m.set_shader_parameter("tappeto", load(Giocattolo.TAPPETO))
	m.set_shader_parameter("luce", load(percorso(mappa, nome).replace(".res", "_luce.png")))
	return m
