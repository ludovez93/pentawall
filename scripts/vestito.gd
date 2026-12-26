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
## Pochi pezzi per posto: le forme (due o tre, tagliate per il lungo, dove pesano) e il pavimento, più un
## gemello che si dirada a ridosso della camera (`Posti.Tratti`) e un pezzo per ogni segno che si vede da
## lontano.

const CARTELLA := "res://arene/vestiti"
## Il vestito di quello che sta intorno alla mappa — la sabbia e le rocce lontane —, che non è un posto:
## non ha un gruppo e si disegna sempre.
const FUORI := "FUORI"
## Il metadato con cui un pezzo porta i suoi dati fino al diradato.
const COTTO := &"cotto"

const FORME := "res://assets/giocattolo/cotto.gdshader"
const FORME_RADE := "res://assets/giocattolo/cotto_rado.gdshader"
const PAVIMENTO := "res://assets/giocattolo/cotto_pavimento.gdshader"

## **Un posto vero** (tappa 19, IL PAESE): case, tetti e alberi con le loro fotografie (`Superfici`) e la luce di tutta la mappa
## in un'immagine sola, accanto al vestito del primo posto. Lo strato del pezzo dice quale pelle prende: `paese` è pieno, i
## pavimenti compresi; `fronde` sono foglie, fiori ed erba. Chi gioca sulle altre mappe non carica niente di tutto questo.
const PAESE := "res://assets/paese/paese.gdshader"
const PAESE_RADO := "res://assets/paese/paese_rado.gdshader"
const PAESE_FRONDE := "res://assets/paese/paese_fronde.gdshader"
const FOTOGRAFIE := "res://assets/paese/superfici.res"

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
	for nome: String in posti.map(func(p: Dictionary) -> String: return p["nome"]) + [FUORI]:
		var dove := percorso(mappa, nome)
		if not ResourceLoader.exists(dove):
			continue
		if sua == "":
			sua = FileAccess.get_sha256(Mappe.pianta(mappa))
		var v := load(dove) as Vestito
		if v == null or v.impronta != sua:
			push_warning("il vestito di %s non è di questa pianta: resta grezzo. Si ricuoce (vedi Vestito)" % nome)
			continue
		fuori.append(v)
	return fuori


## Mette in campo i posti già cotti, e segna al cantiere quello che non deve più disegnare.
static func metti_i_cotti(arena: Arena, c: Posti.Cantiere) -> void:
	await VestitoStampi.metti(arena, c)
	var vestiti := della_mappa(arena.mappa_aperta(), c.pianta["posti"])
	var interi := vestiti.map(func(v: Vestito) -> String: return v.posto)
	var luce := ""
	if vestiti.any(func(v: Vestito) -> bool: return v.pezzi.any(func(d: Dictionary) -> bool: return d["strato"] == "paese")):
		await Superfici.prepara(FOTOGRAFIE, arena._respiro)
		luce = percorso(arena.mappa_aperta(), interi[0]).replace(".res", "_luce.png")
		var _tenuta := load(luce)  # resta in memoria finché la prende la pelle
		await arena._respiro()
	for v in vestiti:
		for i in v.pezzi.size():
			var dati := v.pezzi[i]
			var gruppo: String = dati["gruppo"]
			# Il pezzo di confine di un vicino che ha già il suo vestito: ce l'ha lui.
			if gruppo != v.posto and gruppo in interi:
				continue
			var mesh := ArrayMesh.new()
			mesh.set("_surfaces", [dati["superficie"]])
			mesh.set_meta(COTTO, true)
			var pezzo := MeshInstance3D.new()
			# Un posto pesante sta in due o tre pezzi, tagliato per il lungo: la scheda salta quello che chi
			# gioca ha alle spalle.
			pezzo.name = ("%s, %s %d" % [gruppo, dati["strato"], i]).validate_node_name()
			pezzo.mesh = mesh
			pezzo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pezzo.add_to_group(Giocattolo.GRUPPO)
			if gruppo != FUORI:
				pezzo.set_meta(Posti.GRUPPO, gruppo)
			if dati["strato"] == "pavimento":
				pezzo.material_override = _pavimento(arena.mappa_aperta(), v.posto)
			elif dati["strato"] == "fronde":
				pezzo.material_override = _materiale(PAESE_FRONDE, luce)
			else:
				pezzo.material_override = _materiale(PAESE, luce) if dati["strato"] == "paese" else _materiale(FORME)
				if (dati["tratti"] as PackedInt32Array).size() > 0:
					pezzo.set_meta(COTTO, dati)
			arena.add_child(pezzo)
			var nomi: PackedStringArray = dati["nomi"]
			if not c.cotti.has(gruppo):
				c.cotti[gruppo] = {}
			for nome in nomi:
				c.cotti[gruppo][nome] = true
			if Posti.registra and gruppo != FUORI:
				_registra(mesh, dati)
			await arena._respiro()
	_tabelloni(arena, c.pianta, interi)


## **I primi tre e i loro punti sul tabellone**, scritti dal gioco: la cornice è cotta, le scritte no. Ci scrive
## `Arena._scrivi_il_tabellone`, come su quelli delle tribune (`Tribune.scrivi`). Quattro
## scritte e non sei: i punti sono una sola, su tre righe. Lo stesso materiale del numero dei dischi (`BersaglioBonus`):
## per il telefono non è uno shader nuovo.
static func _tabelloni(arena: Arena, pianta: Dictionary, interi: Array) -> void:
	for o: Dictionary in pianta.get("segni", []):
		if o["tipo"] != "tabellone" or not interi.has(o["posto"]):
			continue
		var schermo: Dictionary = (o["solidi"] as Array).filter(func(s: Dictionary) -> bool: return s["forma"] == "scatola")[0]
		var misura := Posti._punto3(schermo["misura"])
		var posto := Posti.posto_della_cosa(o)
		var centro := Vector2.ZERO
		var confine := Posti.contorno(Posti._posto(pianta, o["posto"])["poligono"])
		for p in confine:
			centro += p / confine.size()
		# Guarda il campo.
		if posto.basis.z.dot(Vector3(centro.x, 0, centro.y) - Vector3(posto.origin.x, 0, posto.origin.z)) < 0.0:
			posto = posto * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
		var radice := Node3D.new()
		radice.name = "tabelloni"
		arena.add_child(radice)
		var nodo := Node3D.new()
		nodo.name = "tabellone_0"
		nodo.transform = posto * Transform3D(Basis(), Posti._punto3(schermo["centro"]) + Vector3(0, 0, misura.z * 0.5 + 0.03))
		nodo.set_meta(Posti.GRUPPO, "segno %s" % o["nome"])
		radice.add_child(nodo)
		var alta := misura.y * 0.27
		var colori: Array[Color] = [Comandi.ORO, Comandi.ARGENTO, Color(0.92, 0.62, 0.38), Color(0.96, 0.95, 0.92)]
		for k in 4:
			var riga := Label3D.new()
			riga.name = "riga_%d" % (k + 1) if k < 3 else "punti"
			riga.font = Vestizione.carattere_insegne()
			riga.font_size = 128
			riga.text = Tribune.LETTERE
			riga.pixel_size = alta / 128.0 * 0.86
			riga.modulate = colori[k]
			riga.outline_size = 0
			riga.shaded = false
			riga.double_sided = true
			riga.alpha_cut = Label3D.ALPHA_CUT_DISCARD
			riga.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if k < 3 else HORIZONTAL_ALIGNMENT_RIGHT
			riga.position = Vector3((misura.x * 0.5 - 1.1) * (-1.0 if k < 3 else 1.0), alta * (1 - k) if k < 3 else 0.0, 0.0)
			if k == 3:
				# Le tre righe dei punti alla stessa altezza dei tre nomi.
				riga.line_spacing = alta / riga.pixel_size - riga.font.get_height(riga.font_size)
			nodo.add_child(riga)


## Gli elementi per chi cuoce e chi collauda la tabella di vista, come li annota il cantiere: chi sta in
## più gruppi una volta sola, dal suo primo.
static func _registra(mesh: ArrayMesh, dati: Dictionary) -> void:
	var arrays := mesh.surface_get_arrays(0)
	var getto := Giocattolo.Getto.new()
	getto.vertici = arrays[Mesh.ARRAY_VERTEX]
	getto.indici = arrays[Mesh.ARRAY_INDEX]
	for i in (dati["nomi"] as PackedStringArray).size():
		var gruppi: Array = dati["gruppi"][i]
		# Un nome senza triangoli è una voce della pianta che si vede dentro un'altra forma (il muro di una casa).
		if gruppi[0] == dati["gruppo"] and dati["a"][i] > dati["da"][i]:
			Posti.elementi.append({"nome": dati["nomi"][i], "gruppi": gruppi, "getto": getto,
					"da": dati["da"][i], "a": dati["a"][i]})


## Il gemello diradato di un pezzo: gli stessi vertici, tutti in un punto. Ci sta solo quello che si
## dirada, che nel pezzo viene per primo.
static func tratti(pezzo: MeshInstance3D) -> Posti.Tratti:
	var dati: Dictionary = pezzo.get_meta(COTTO)
	if dati.has("isolato"):
		return VestitoStampi.tratti(pezzo)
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
	return Posti.Tratti.new(pezzo, mesh, vertici.slice(0, radi * 12), suoi, scatole, rado_di(pezzo))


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


## La pelle diradata che va con quella di un pezzo.
static func rado_di(pezzo: MeshInstance3D) -> ShaderMaterial:
	var piena := pezzo.material_override as ShaderMaterial
	if piena != null and piena.shader != null and piena.shader.resource_path == PAESE:
		return pelle(PAESE_RADO, (piena.get_shader_parameter("luce") as Texture2D).resource_path)
	return materiale_rado()


## La pelle di un posto vero, con la sua immagine della luce: una mappa grande ne ha tre, e lo shader è lo stesso.
static func pelle(shader: String, luce: String) -> ShaderMaterial:
	return _materiale(shader, luce)


static func _materiale(shader: String, luce := "") -> ShaderMaterial:
	var chiave := shader + luce
	if not _materiali.has(chiave):
		var m := ShaderMaterial.new()
		m.shader = load(shader)
		if shader in [PAESE, PAESE_RADO, PAESE_FRONDE]:
			m.set_shader_parameter("superfici", Superfici.blocco(FOTOGRAFIE))
			m.set_shader_parameter("superfici_dritte", Superfici.blocco(FOTOGRAFIE))
			m.set_shader_parameter("luce", load(luce))
		_materiali[chiave] = m
	return _materiali[chiave]


## Il pavimento di un posto: il tappeto a incastro, il colore dai vertici, la luce dalla sua immagine.
static func _pavimento(mappa: String, nome: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(PAVIMENTO)
	m.set_shader_parameter("tappeto", load(Giocattolo.TAPPETO))
	m.set_shader_parameter("luce", load(percorso(mappa, nome).replace(".res", "_luce.png")))
	return m
