class_name Palloni
extends RefCounted

## **Nella PALLA i palloni da spiaggia d'arredo non ci sono** (tappa 20, C1, 26/12/2026). Sono sette, a spicchi come le
## palle che contano e più grandi: chi non sapeva le regole correva dietro a loro (`critica/CRITICA.md`). Spariscono il
## disegno, il solido e l'ombra a terra; nelle altre modalità tornano. Gli altri oggetti restano dove sono.
##
## Il vestito dell'arena è cotto (`VestitoArena`): il pallone è un tratto di vertici dentro un pezzo grande, e la sua
## ombra sta nell'immagine della luce del pavimento. Si spostano solo quei vertici, tutti in un punto, e sull'immagine
## si mette una toppa (`toppe_palloni.png`, fatta da `tappa20/partita-chiara/attrezzi/toppe_palloni.py`).

const TOPPE := "res://assets/giocattolo/toppe_palloni.png"
## Le toppe, nell'ordine del foglio: la parte del pavimento, e il punto della sua immagine dove il pallone tocca terra.
const OMBRE := [["OCRA", Vector2i(317, 323)], ["OCRA", Vector2i(224, 405)], ["MATTONE", Vector2i(500, 554)],
	["SUDEST", Vector2i(255, 402)], ["TRIBUNA", Vector2i(243, 630)], ["TRIBUNA", Vector2i(325, 620)],
	["TRIBUNA", Vector2i(462, 552)]]
const LATO := 60
## Dove sta quel punto dentro la toppa.
const APPOGGIO := Vector2i(22, 40)

var _arena: Arena
var _via := false
var _giro := 0
## I solidi, e i tratti di vertici: `{"mesh", "da", "vertici": PackedByteArray}`.
var _solidi: Array[StaticBody3D] = []
var _tratti: Array[Dictionary] = []
## Per parte: `{"pelle": ShaderMaterial, "vera": Texture2D, "rifatta": Texture2D}`.
var _pavimenti := {}


## Si fa appena l'arena è vestita, prima che i pezzi prendano il loro gemello diradato: dopo, i nomi non ci sono più.
func _init(arena: Arena) -> void:
	_arena = arena
	var nomi := {}
	for o in Gonfiabile.in_campo:
		if o["tipo"] == "palla":
			nomi[o["nome"]] = true
			_solidi.append(o["corpo"])
	for nodo in arena.find_children("*", "MeshInstance3D", true, false):
		var pezzo := nodo as MeshInstance3D
		if pezzo.has_meta(Vestito.COTTO) and pezzo.get_meta(Vestito.COTTO) is Dictionary:
			var dati: Dictionary = pezzo.get_meta(Vestito.COTTO)
			var suoi: PackedStringArray = dati["nomi"]
			for i in suoi.size():
				if nomi.has(suoi[i]):
					_tratti.append(_tratto(pezzo.mesh as ArrayMesh, dati, i))
		for ombra: Array in OMBRE:
			if String(pezzo.name).begins_with("%s_pavimento" % String(ombra[0]).to_lower()):
				var pelle := pezzo.material_override as ShaderMaterial
				_pavimenti[ombra[0]] = {"pelle": pelle, "vera": pelle.get_shader_parameter("luce"), "rifatta": null}


## Da che vertice a che vertice va un elemento, letto dai suoi indici, e le sue posizioni vere.
static func _tratto(mesh: ArrayMesh, dati: Dictionary, quale: int) -> Dictionary:
	var superficie: Dictionary = dati["superficie"]
	var indici: PackedByteArray = superficie["index_data"]
	var corti := int(superficie["vertex_count"]) <= 65536
	var da := 1 << 30
	var a := -1
	for i in range(int(dati["da"][quale]), int(dati["a"][quale])):
		var v := indici.decode_u16(i * 2) if corti else indici.decode_u32(i * 4)
		da = mini(da, v)
		a = maxi(a, v)
	return {"mesh": mesh, "da": da, "vertici": (superficie["vertex_data"] as PackedByteArray).slice(da * 12, (a + 1) * 12)}


func quanti() -> int:
	return _tratti.size()


func sono_via() -> bool:
	return _via


## Li toglie o li rimette. Le immagini rifatte si preparano una per fotogramma: quattro in uno solo si sentirebbero.
func togli(via: bool) -> void:
	if via == _via:
		return
	_via = via
	_giro += 1
	for corpo in _solidi:
		if is_instance_valid(corpo):
			corpo.collision_layer = 0 if via else Strati.OSTACOLO
	for t in _tratti:
		var vertici: PackedByteArray = t["vertici"]
		if via:
			vertici = vertici.duplicate()
			vertici.fill(0)
		var disegnato := false
		for tratti in Arena.i_tratti():
			if tratti.di(t["mesh"]):
				tratti.sostituisci(int(t["da"]), vertici)
				disegnato = true
		if not disegnato:
			(t["mesh"] as ArrayMesh).surface_update_vertex_region(0, int(t["da"]) * 12, vertici)
	var giro := _giro
	for parte: String in _pavimenti:
		var voce: Dictionary = _pavimenti[parte]
		if via and voce["rifatta"] == null:
			if _arena.is_inside_tree():
				await _arena.get_tree().process_frame
			voce["rifatta"] = _rifatta(parte, voce["vera"])
			if giro != _giro or not is_instance_valid(_arena):
				return
		if voce["rifatta"] != null or not via:
			(voce["pelle"] as ShaderMaterial).set_shader_parameter("luce", voce["rifatta"] if via else voce["vera"])


## L'immagine della luce con le toppe sopra le ombre; niente se la scheda non la rende (restano le ombre).
static func _rifatta(parte: String, vera: Texture2D) -> Texture2D:
	var foto := vera.get_image() if vera != null else null
	var foglio := (load(TOPPE) as Texture2D).get_image()
	if foto == null or foglio == null or foto.is_empty() or foglio.is_empty():
		push_warning("l'immagine della luce di %s non si rilegge: restano le ombre dei palloni" % parte)
		return null
	# Una copia: quella che il motore rende può essere la sua, e ritoccarla toglierebbe le ombre anche alle altre modalità.
	foto = foto.duplicate() as Image
	foto.convert(Image.FORMAT_RGB8)
	foglio = foglio.duplicate() as Image
	foglio.convert(Image.FORMAT_RGB8)
	for i in OMBRE.size():
		if OMBRE[i][0] == parte:
			foto.blit_rect(foglio, Rect2i(i * LATO, 0, LATO, LATO), (OMBRE[i][1] as Vector2i) - APPOGGIO)
	return ImageTexture.create_from_image(foto)
