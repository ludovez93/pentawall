class_name AltoLivello
extends Node3D

## **Il castello ad alto livello, in prova** (tappa 23, 26/12/2026): la porta del ponte e i trenta metri davanti fatti di pietra vera,
## col sole contato punto per punto. Il resto del castello è quello dei bozzetti, con la stessa luce. Vale solo per la mappa
## `castello`; le altre non caricano niente di tutto questo.
##
## **Due livelli della stessa cosa**, BASE e ALTO, che si cambiano dalla pausa senza ricaricare (`metti`): la scelta resta sul telefono
## (`Preferenze`, «dettagli») e la sonda dice quale era acceso (`Aspetto.numero`). C'era anche MASSIMO, per misurare il limite: costava un
## quarto in più e non si distingueva dall'ALTO.

const CARTELLA := "res://assets/castello/"
const NOMI: Array[String] = ["BASE", "ALTO"]
## Gli stessi due, come si salvano e come si leggono nella pausa.
const DETTAGLI: Array[String] = ["pochi", "tutti"]
## Per ogni livello: se l'erba e i ciottoli ci sono tutti, i punti dell'ombra di chi corre, i campioni per punto.
const LIVELLI: Array[Dictionary] = [
	{"tutta": false, "ombra": 512, "fin_qui": 20.0, "campioni": Viewport.MSAA_2X},
	{"tutta": true, "ombra": 1024, "fin_qui": 32.0, "campioni": Viewport.MSAA_2X}]
const SOLE := Vector3(0.45485528, 0.65808848, 0.60002185)
const SOLE_X := Vector3(0.79690463, 0.0, -0.60410513)
const SOLE_Y := Vector3(-0.39755463, 0.7529406, -0.52443376)
const BRACCIA := 11.0            ## mezza larghezza del quadro dove chi si muove fa ombra (metri)
const STRATO_OMBRA := 20
const PIEDI := 8                  ## quanti appoggi per terra si contano (`piedi` in `castello.gdshader`)

static var livello := 1
static var _acceso: AltoLivello = null
static var _a_meta := false
static var _shader := {}

var _arena: Arena
var _pietra := ShaderMaterial.new()
var _fronde := ShaderMaterial.new()
var _cuoio := ShaderMaterial.new()
var _fisse: Array[MeshInstance3D] = []
var _sparse: Array[MultiMeshInstance3D] = []
var _erba: Array[bool] = [] ## quali quadri sono ciuffi: si vedono un po' più da lontano di ciottoli e paglia
var _pochi := PackedInt32Array() ## di ogni quadro d'erba, quanti ciuffi restano nel livello BASE
var _elenchi := AltoLivelloVista.new()
var _viste: Array[SubViewport] = []
var _vista: SubViewport          ## quella che si disegna in questo fotogramma
var _occhio: Camera3D
var _rado: ShaderMaterial
var _ombre_ferme := false
var _quadro := Vector4.ZERO      ## dove guardava la camera del sole nel fotogramma prima
var _basso := 0.0
var _stava := {}
var _giro := 0
var _blocchi := {}
var _soglia: ImageTexture
var _prato := ShaderMaterial.new()
var _erbe: Node
static var in_piu := ""   ## righe messe davanti a tutti gli shader del castello (prototipi)


static func c_e(mappa: String) -> bool:
	return mappa == "castello" and ResourceLoader.exists(CARTELLA + "forme.res")


## Il livello acceso adesso, o −1 se si gioca altrove.
static func acceso() -> int:
	return livello if is_instance_valid(_acceso) else -1


## Il livello dopo, in tondo (dalla pausa). Resta quello anche la prossima volta.
static func prossimo() -> void:
	if is_instance_valid(_acceso):
		_acceso.metti((livello + 1) % NOMI.size())
		Preferenze.scrivi("dettagli", DETTAGLI[livello])


## **Se il telefono fatica i dettagli calano da soli** (`Resa`, al secondo gradino di nitidezza perso), una volta sola: chi li rimette a mano se
## li tiene. A partita in corso cambia solo quello che non fa compilare niente (erba, ombra di chi corre); gli shader più leggeri
## arrivano alla prima pausa o alla partita dopo (`completa`).
static func alleggerisci() -> void:
	if not is_instance_valid(_acceso) or livello == 0 or Preferenze.visto("dettagli_calati"):
		return
	livello = 0
	_a_meta = true
	_acceso._quantita()


## Quello che `alleggerisci` ha lasciato indietro: lo chiama chi apre la pausa, e chi comincia una partita.
static func completa() -> void:
	if not _a_meta:
		return
	_a_meta = false
	Preferenze.segna_visto("dettagli_calati")
	Preferenze.scrivi("dettagli", DETTAGLI[0])
	if is_instance_valid(_acceso):
		_acceso.metti(0)


static func veste(arena: Arena) -> void:
	var a := AltoLivello.new()
	a.name = "alto livello"
	a._arena = arena
	# Dopo chi corre: è lui che in questo fotogramma si dirada o si accende il contorno, e cambia la pelle che ha addosso.
	a.process_priority = 10
	arena.add_child(a)
	await a._costruisci()


## L'arena si prepara dietro l'ingresso e poi cambia posto: esce dall'albero e ci rientra, già fatta.
func _enter_tree() -> void:
	_acceso = self
	Arena.salta_fino_a = Arena.SFUMA_DA
	if _vista != null:
		_metti_le_pelli()


func _exit_tree() -> void:
	if _acceso == self:
		_acceso = null
		Arena.salta_fino_a = 0.0
		Umano.cambia_pelle(null, null)


func _costruisci() -> void:
	completa()
	livello = 0 if String(Preferenze.leggi("dettagli")) == DETTAGLI[0] else 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("livello="):
			livello = int(a.trim_prefix("livello="))
	var forme := load(CARTELLA + "forme.res") as AltoLivelloForme
	await _arena._respiro()
	var sole := {}
	for n: String in ["sole-vicino", "sole-tutto"]:
		var q: Array = forme.quadri[n]
		var punti: PackedByteArray = AltoLivelloForme.allarga((load(CARTELLA + n + ".res") as Superfici).strati[0])
		sole[n] = ImageTexture.create_from_image(Image.create_from_data(int(q[4]), int(q[5]), false, Image.FORMAT_RG8, punti))
		await _arena._respiro()
	var qs: Array = forme.quadri["sole-vicino"]
	var stretta: PackedByteArray = AltoLivelloForme.allarga((load(CARTELLA + "sole-soglia.res") as Superfici).strati[0])
	_soglia = ImageTexture.create_from_image(Image.create_from_data(int(qs[4]) / 2, int(qs[5]) / 2, false, Image.FORMAT_R8, stretta))
	for m: ShaderMaterial in [_pietra, _fronde, _prato]:
		m.set_shader_parameter("sole_soglia", _soglia)
		for n in ["sole-vicino", "sole-tutto"]:
			var q: Array = forme.quadri[n]
			m.set_shader_parameter(n.replace("-", "_"), sole[n])
			m.set_shader_parameter("quadro_" + n.trim_prefix("sole-"), Vector4(q[0], q[1], q[2], q[3]))
		m.set_shader_parameter("macchie", _immagine("macchie"))
	await _arena._respiro()
	var blocco: AltoLivelloForme = null
	var file := 0
	var primo := 0
	for i in forme.quanti:
		if blocco == null or i - primo >= blocco.mesh.size():
			primo = i
			file += 1
			blocco = load(CARTELLA + "forme-%d.res" % file)
		var p := MeshInstance3D.new()
		p.name = forme.nomi[i].validate_node_name()
		p.mesh = blocco.forma(i - primo)
		# Un paio di millesimi l'uno: ogni tanto si lascia passare un fotogramma.
		if i % 6 == 5:
			await _arena._respiro()
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.material_override = _fronde if forme.fronde[i] else _pietra
		add_child(p)
		_fisse.append(p)
	for s in forme.sparse:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		# Il colore serve anche se è bianco: nella pagina chi non ce l'ha moltiplica la tinta per quello che trova.
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = forme.semi[s["seme"]]
		mm.instance_count = s["quanti"]
		mm.buffer = s["dati"]
		var p := MultiMeshInstance3D.new()
		p.multimesh = mm
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.material_override = _fronde if s["fronde"] else _pietra
		add_child(p)
		_sparse.append(p)
		_pochi.append(s["pochi"])
		_erba.append(s["tipo"] == "erba")
	_elenchi.name = "vista"
	add_child(_elenchi)
	_elenchi.prepara(forme, _fisse, _sparse)
	_erbe = preload("res://scripts/prato.gd").new()
	_erbe.name = "erbe"
	add_child(_erbe)
	_erbe.call("prepara", forme.sparse, _sparse, forme.semi, _prato, _pietra, self)
	_vesti(_cuoio, "palle")
	_cuoio.set_shader_parameter("cielo", load(Umano.UMANI + "riflesso.png"))
	_tieni_caldi(forme)
	var attrezzi := Scintille.new() # le sue fabbriche di particelle; quelle vere nascono dopo
	var schegge := Schegge.new()
	schegge.name = "schegge"
	add_child(schegge)
	schegge.prepara(forme.semi["sassi0"], _pietra, attrezzi)
	attrezzi.free()
	_ombra_di_chi_corre()
	_bracieri()
	await metti(livello)


## **I bracieri sono alti il doppio del loro solido**: conca e fuoco stanno proprio dove si ferma la visuale, che ci finiva dentro. Ne hanno uno
## tutto loro, che sente solo lei.
func _bracieri() -> void:
	for o: Dictionary in _arena.pianta()["ripari"]:
		if String(o["tipo"]) != "braciere":
			continue
		var corpo := StaticBody3D.new()
		corpo.collision_layer = Strati.VISUALE
		corpo.collision_mask = 0
		corpo.transform = Posti.posto_della_cosa(o)
		var nodo := CollisionShape3D.new()
		nodo.shape = Apertura.cilindro(0.8, 3.0)
		nodo.position.y = 1.5
		corpo.add_child(nodo)
		add_child(corpo)


## **Le cose sparse sono un altro programma per la scheda**, e si vedono solo da vicino: chi parte dall'altro capo del castello lo farebbe
## compilare in corsa. Due granelli di un decimo di millimetro, sempre in vista, lo fanno compilare mentre si aspetta il VIA.
func _tieni_caldi(forme: AltoLivelloForme) -> void:
	for seme: String in ["erba0", "sassi0"]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = forme.semi[seme]
		mm.instance_count = 1
		mm.set_instance_transform(0, Transform3D(Basis().scaled(Vector3.ONE * 0.0001), Vector3(0, -3, 0)))
		mm.set_instance_color(0, Color.WHITE)
		mm.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
		var p := MultiMeshInstance3D.new()
		p.multimesh = mm
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.material_override = _fronde if seme == "erba0" else _pietra
		add_child(p)


func _immagine(nome: String) -> ImageTexture:
	return ImageTexture.create_from_image(load(CARTELLA + nome + ".res") as Image)


# ------------------------------------------------------------------ i due livelli

## **Una variante sola, per pesarla** (`tappa19/attrezzi-alto-livello`): i nomi delle tecniche da spegnere, separati da un più. «RILIEVO», «GRANA»,
## «LUCIDO», «SPORCO», «OMBRA», «MORBIDA», «VIVA», «POLVERE», «TERRE», «PELLICOLA» stanno negli shader; «sparse», «elenchi», «fronde» qui.
func varia(senza: String) -> void:
	var righe := ""
	var da_se := senza.split("+", false)
	for una in da_se:
		if una == una.to_upper():
			righe += "#define SENZA_%s\n" % una
	_pietra.shader = _variante("castello.gdshader", livello, righe)
	_fronde.shader = _variante("castello_fronde.gdshader", livello, righe)
	for p in _sparse:
		p.visible = not "sparse" in da_se
	_elenchi.accesa = not "elenchi" in da_se
	for p in _fisse:
		if p.material_override == _fronde:
			p.visible = not "fronde" in da_se
	_ombre_ferme = "VIVA" in da_se


var _visibili := BancoVisibili.new()


## Prima della prova delle cadute, a camera ferma.
func prepara_i_visibili() -> void:
	await _visibili.prepara(_elenchi, get_viewport().get_camera_3d(), get_tree())


## Una cosa sola in meno, per il banco della scheda (`BancoScheda`), senza far compilare niente.
func togli(che: String, via: bool) -> void:
	match che:
		"intero":
			_elenchi.accesa = not via
		"visibili": # i triangoli che dalla vista del banco servono davvero: le forme si preparano prima
			_visibili.metti(via)
		"disegno": # questa sì, fa compilare
			varia("RILIEVO+GRANA+LUCIDO+SPORCO+MORBIDA+VIVA+POLVERE" if via else "")
		"erba":
			for p in _sparse:
				p.visible = not via
		"pietra":
			for p in _fisse:
				p.visible = not via
		"soglia": # il prototipo: stessa ombra morbida, nove letture solo sull'orlo; su tutto, corpi compresi
			in_piu = "#define SOGLIA\n" if via else ""
			_rimetti()
		"prato": # il prototipo: intere da vicino, semplici da lontano
			_erbe.set("tutte_intere", false)
			_erbe.call("accendi", via)
		"pratotutto":
			_erbe.set("tutte_intere", via)
			_erbe.call("accendi", via)
		"morbida":
			varia("MORBIDA" if via else "")
		"senzasole":
			varia("OMBRA" if via else "")
		"rilievi":
			varia("RILIEVO+GRANA+LUCIDO" if via else "")
		"erbasenza": # i fili senza leggere nessuna ombra: quanto si può guadagnare al massimo cuocendola
			_fronde.shader = _variante("castello_fronde.gdshader", livello, "#define SENZA_OMBRA\n#define SENZA_VIVA\n" if via else "")
		"ombra": # la passata dell'ombra di chi corre: resta l'ultima foto
			_ombre_ferme = via
			if via:
				for v in _viste:
					v.render_target_update_mode = SubViewport.UPDATE_DISABLED
		"liscia": # come «disegno», e in più senza l'ombra del sole
			varia("RILIEVO+GRANA+LUCIDO+SPORCO+MORBIDA+VIVA+POLVERE+OMBRA+TERRE" if via else "")
		"unita": # la pietra di un colore solo: quello che resta è spostare i vertici e riempire i punti
			_pietra.shader = _tinta_unita() if via else _variante("castello.gdshader", livello)
		"fronde":
			for p in _fisse:
				if p.material_override == _fronde:
					p.visible = not via
		"sassi":
			for i in _sparse.size():
				if not _erba[i]:
					_sparse[i].visible = not via
		"ciuffi":
			for i in _sparse.size():
				if _erba[i]:
					_sparse[i].visible = not via


static func _tinta_unita() -> Shader:
	if not _shader.has("unita"):
		var s := Shader.new()
		s.code = "shader_type spatial;\nrender_mode unshaded, shadows_disabled, fog_disabled;\nvarying vec3 t;\nvoid vertex() { t = COLOR.rgb; }\nvoid fragment() { ALBEDO = t * 0.5; }"
		_shader["unita"] = s
	return _shader["unita"]


var _righe := PackedStringArray()


## Una riga davanti agli shader del castello: «-ARIA» fa `#define SENZA_ARIA`, «=NOME» fa `#define NOME`.
func riga(voce: String, metti_la: bool) -> void:
	var r := "#define %s%s\n" % ["SENZA_" if voce[0] == "-" else "", voce.substr(1)]
	if metti_la:
		_righe.append(r)
	else:
		_righe.remove_at(_righe.find(r))
	in_piu = "".join(_righe)
	_rimetti()


func _rimetti() -> void:
	_pietra.shader = _variante("castello.gdshader", livello)
	_fronde.shader = _variante("castello_fronde.gdshader", livello)
	_prato.shader = _variante("prato.gdshader", livello)
	_metti_le_pelli()


## Cambia livello mentre si gioca. Le fotografie sono le stesse nei due livelli: a 2048 punti, e coi rilievi meno compressi, sullo schermo
## del telefono non si distinguono (provato il 26/12/2026, 133 MB contro 15).
func metti(quale: int) -> void:
	quale = clampi(quale, 0, LIVELLI.size() - 1)
	livello = quale
	var l := LIVELLI[quale]
	get_viewport().msaa_3d = l["campioni"]
	for che in ["colori", "rilievi"]:
		if not _blocchi.has(che):
			_blocchi[che] = await _a_strati(che)
			_pietra.set_shader_parameter(che, _blocchi[che])
			_fronde.set_shader_parameter(che, _blocchi[che])
	_pietra.shader = _variante("castello.gdshader", quale)
	_fronde.shader = _variante("castello_fronde.gdshader", quale)
	_prato.shader = _variante("prato.gdshader", quale)
	_metti_le_pelli()
	_quantita()


## Quello che cambia fra i livelli senza far compilare niente.
func _quantita() -> void:
	var l := LIVELLI[livello]
	for i in _sparse.size():
		_sparse[i].multimesh.visible_instance_count = -1 if l["tutta"] else _pochi[i]
		_sparse[i].visibility_range_end = l["fin_qui"] * (1.0 if _erba[i] else 0.9)
	for v in _viste:
		v.size = Vector2i(l["ombra"], l["ombra"])


func _metti_le_pelli() -> void:
	_rado.shader = _variante("umano_castello.gdshader", livello, "#define RADO\n")
	Umano.cambia_pelle(_variante("umano_castello.gdshader", livello), _variante("umano_castello.gdshader", livello, "#define RADO\n"))
	_cuoio.shader = _variante("umano_castello.gdshader", livello)
	for m in _chi_si_muove():
		_dai_il_sole(m)
	for corpo in _corpi():
		for m: ShaderMaterial in corpo.copie():
			m.shader = (corpo.copie()[m] as ShaderMaterial).shader
			_dai_il_sole(m, corpo.copie()[m])


## Le materie di chi corre, più quella delle palle; e le copie che i corpi hanno addosso: chi ha il contorno ne ha una sua. Una copia
## dimenticata leggeva per sempre la stessa foto delle ombre, anche mentre la si disegnava: il browser scartava il disegno, e l'ombra di
## ogni avversario c'era un fotogramma sì e uno no.
func _chi_si_muove() -> Array:
	var tutte := Umano.pelli() + [_cuoio]
	for corpo in _corpi():
		tutte.append_array(corpo.copie(true).keys())
	return tutte


## Chi è in campo adesso (mentre l'arena si prepara ancora nessuno).
func _corpi() -> Array[Corpo]:
	var tutti: Array[Corpo] = []
	if _arena.giocatore() != null:
		tutti.append(_arena.giocatore().corpo())
	for chi in _arena.avversari():
		tutti.append(chi.corpo())
	return tutti


## **Le palle di cuoio cucito**, coi colori di sempre: una materia sola per tutte e sette (una riga a testa nella stessa immagine), con lo stesso
## shader di chi corre. Così prendono il sole e fanno ombra.
func _vesti_le_palle() -> void:
	if _arena.palle() == null:
		return
	_arena.palle()._colonna.prepara_il_filo()
	for p: Palla in _arena.palle().palle():
		if p._globo.material_override != _cuoio:
			p._globo.mesh = _palla_cucita(p.indice)
			p._globo.material_override = _cuoio
			p._globo.layers |= 1 << (STRATO_OMBRA - 1)


static func _palla_cucita(riga: int, spicchi := 32, anelli := 18) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in anelli + 1:
		var t := PI * float(r) / float(anelli)
		for s in spicchi + 1:
			var a := TAU * float(s) / float(spicchi)
			var n := Vector3(sin(t) * cos(a), cos(t), sin(t) * sin(a))
			st.set_normal(n)
			st.set_uv(Vector2(float(s) / float(spicchi), (float(riga) * 128.0 + 4.0 + 120.0 * float(r) / float(anelli)) / 1024.0))
			st.add_vertex(n * Palla.RAGGIO)
	for r in anelli:
		for s in spicchi:
			var i := r * (spicchi + 1) + s
			for q in [i, i + spicchi + 1, i + spicchi + 2, i, i + spicchi + 2, i + 1]:
				st.add_index(q)
	return st.commit()


func _a_strati(nome: String) -> Texture2DArray:
	var sue := load(CARTELLA + nome + ".res") as Superfici
	var immagini: Array[Image] = []
	for uno in sue.strati:
		var foto := Image.new()
		foto.load_ktx_from_buffer(uno)
		immagini.append(foto)
		await _arena._respiro()
	var blocco := Texture2DArray.new()
	blocco.create_from_images(immagini)
	return blocco


static func _variante(file: String, quale: int, sue := "") -> Shader:
	sue += in_piu
	var chiave := "%s %d %s" % [file, quale, sue]
	if not _shader.has(chiave):
		var s := Shader.new()
		s.code = (load(CARTELLA + file) as Shader).code.replace("shader_type spatial;", "shader_type spatial;\n#define LIVELLO %d\n%s" % [quale, sue])
		_shader[chiave] = s
	return _shader[chiave]


func _dai_il_sole(m: ShaderMaterial, di: Material = null) -> void:
	for n in ["sole_vicino", "sole_tutto", "quadro_vicino", "quadro_tutto", "sole_soglia"]:
		m.set_shader_parameter(n, _pietra.get_shader_parameter(n))
	var chi: Variant = Umano._pelli.find_key(m if di == null else di)
	if chi != null:
		_vesti(m, String(Umano.CHI[String(chi).trim_suffix("_rada")]).trim_prefix("umano-"))


## I colori consumati e la trama di uno (`pelli_castello.py`): pieghe della stoffa, graffi, polvere, sporco nelle fessure.
func _vesti(m: ShaderMaterial, chi: String) -> void:
	m.set_shader_parameter("pelle", load(CARTELLA + "corpo-%s.png" % chi))
	m.set_shader_parameter("trama", load(CARTELLA + "trama-%s.png" % chi))


# ------------------------------------------------------------------ l'ombra di chi si muove

## **Una camera piccola sta nel sole** e vede solo chi corre e le palle: quello che disegna — dove sono, e quanto in alto — è la loro
## ombra, che la pietra legge con una lettura sola. Le ombre di Godot qui non servono: la pietra non prende le sue luci, e nella
## pagina una luce con le ombre fa ridisegnare tutta la scena.
##
## **Le viste sono due e lavorano a turno**: chi corre si fa ombra anche addosso (il braccio sul petto, la testa sulle spalle), ma mentre si
## disegna in un'immagine non la si può leggere, e nella pagina il disegno salta. Quindi legge quella di un fotogramma fa, e il corpo si
## conta dov'era allora (`spostato`). Se ne disegna sempre una sola per fotogramma.
func _ombra_di_chi_corre() -> void:
	var nero := Environment.new()
	nero.background_mode = Environment.BG_COLOR
	nero.background_color = Color.BLACK
	for i in 2:
		var vista := SubViewport.new()
		vista.size = Vector2i(1024, 1024)
		# Poi le accende `_process`, una per volta; la prima lavora da subito, perché i suoi programmi si compilino mentre si aspetta il VIA.
		vista.render_target_update_mode = SubViewport.UPDATE_DISABLED if i > 0 else SubViewport.UPDATE_ALWAYS
		vista.positional_shadow_atlas_size = 0
		add_child(vista)
		var occhio := Camera3D.new()
		occhio.projection = Camera3D.PROJECTION_ORTHOGONAL
		occhio.size = BRACCIA * 2.0
		occhio.near = 0.1
		occhio.far = 60.0
		occhio.cull_mask = 1 << (STRATO_OMBRA - 1)
		occhio.environment = nero
		vista.add_child(occhio)
		occhio.make_current()
		_viste.append(vista)
	_vista = _viste[0]
	_occhio = _vista.get_child(0)
	# Per la scheda queste camere vogliono programmi suoi, e chi si dirada, il contorno di un avversario o la sagoma del radar ci passano davanti
	# la prima volta a partita cominciata: quattro granelli, come in `_tieni_caldi`, li fanno compilare prima.
	_rado = ShaderMaterial.new()
	for m: Material in [_cuoio, _rado, Corpo.pelle_contorno(Color.WHITE), Corpo.pelle_sagoma(Color.WHITE)]:
		var p := MeshInstance3D.new()
		p.mesh = BoxMesh.new()
		p.scale = Vector3.ONE * 0.0001
		p.position = Vector3(0, -3, 0)
		p.custom_aabb = AABB(Vector3.ONE * -5e6, Vector3.ONE * 1e7)
		p.layers = 1 << (STRATO_OMBRA - 1)
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.material_override = m
		add_child(p)


# ------------------------------------------------------------------ il banco: `?banco=1`, solo nell'esportazione «Web di prova»

## Dove si guarda, per gli scatti e le misure nella pagina: posto di TU, giro, pendenza, avversario, palle.
const VISTE := {
	"porta": [Vector3(-23.6, 0, 3.4), 92.0, 5.0, Vector3(-31.6, 0, 7.2), -70.0, Vector3(-30.6, 2.7, 3.9), Vector3(-28.4, 0.4, 1.2)],
	"muro": [Vector3(-23.6, 0, -4.4), 80.0, 7.0, Vector3(-32.6, 0, -3.4), -80.0, Vector3(-33.6, 2.2, 1.0), Vector3(-30.0, 0.4, -4.4)],
	"vicino": [Vector3(-27.2, 0, 8.0), 112.0, 1.0, Vector3(-33.4, 0, 7.4), -70.0, Vector3(-32.4, 2.6, 5.6), Vector3(-31.0, 0.4, 7.2)],
	"corpi": [Vector3(-27.2, 0, 8.0), 106.0, 1.0, Vector3(-31.0, 0, 7.0), -70.0, Vector3(-29.9, 0.4, 5.7), Vector3(-33.4, 2.4, 5.4)],
	"pannello": [Vector3(-26.0, 0, -1.4), 34.0, 2.0, Vector3(-28.4, 0, -4.6), -150.0, Vector3(-26.6, 0.4, -4.4), Vector3(-29.8, 2.0, -5.0)],
	"retro": [Vector3(-31.4, 0, 7.6), -60.0, 3.0, Vector3(-27.0, 0, 5.2), 100.0, Vector3(-28.6, 2.4, 3.6), Vector3(-29.6, 0.4, 6.4)],
	"dentro": [Vector3(-33.4, 0, 1.2), 96.0, 6.0, Vector3(-36.6, 0, 6.4), -80.0, Vector3(-36.4, 1.9, 3.6), Vector3(-35.4, 0.4, 5.8)],
	"spalle": [Vector3(-34.5, 0, 4.2), -80.0, 2.0, Vector3(-25.0, 0, 2.2), 110.0, Vector3(-22.0, 2.6, 1.4), Vector3(-28.0, 0.4, 5.6)],
	"mastio": [Vector3(21.4, 0, -10.6), -14.0, 11.0, Vector3(28.4, 3.6, -22.4), 170.0, Vector3(24.0, 5.6, -19.0), Vector3(25.6, 0.4, -13.2)],
	"lizza": [Vector3(11.4, 0, 3.0), -22.0, 7.0, Vector3(16.4, 0, -7.0), 150.0, Vector3(8.7, 3.3, -9.4), Vector3(21.2, 0.4, -9.6)],
	"ronda": [Vector3(4.0, 5.0, -31.5), 200.0, 8.0, Vector3(1.0, 5.0, -31.5), 90.0, Vector3(6.0, 7.6, -28.0), Vector3(2.0, 5.4, -30.6)],
	"cappella": [Vector3(38.0, 0, 17.4), 80.0, 5.0, Vector3(28.8, 0, 15.4), -80.0, Vector3(33.0, 0.4, 16.8), Vector3(22.4, 1.5, 15.0)]}
var _banco := -1
var _comando := ""


## La pagina di prova si guida da fuori: `window.__pw_alto = "vista|livello|senza|nitidezza"`. In partita non c'è.
func _ascolta_il_banco() -> void:
	if _banco < 0:
		_banco = int(OS.has_feature("web") and OS.has_feature("banco") and bool(JavaScriptBridge.eval("/[?&]banco=1/.test(window.location.search)", true)))
	if _banco == 0 or _giro % 6 != 0:
		return
	# Dove guarda chi gioca e quanti colpi ha tirato: le dita finte della prova si leggono da qui.
	JavaScriptBridge.eval("window.__pw_tu = [%.2f, %.2f, %d]" % [rad_to_deg(_arena.giocatore().rotation.y),
			rad_to_deg(float(_arena.giocatore().get("_pendenza"))), int(_arena.get("_tiri"))], true)
	var detto := str(JavaScriptBridge.eval("String(window.__pw_alto || '')", true))
	if detto == _comando or detto == "":
		return
	_comando = detto
	await mostra(detto.get_slice("|", 0), int(detto.get_slice("|", 1)), detto.get_slice("|", 2))
	if detto.get_slice_count("|") > 3:
		get_viewport().scaling_3d_scale = float(detto.get_slice("|", 3))
	JavaScriptBridge.eval("window.__pw_mem = 'immagini %.0f MB, forme %.0f MB'; window.__pw_fatto = '%s';" % [
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1e6,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1e6, detto])


func mostra(quale: String, a_livello: int, senza := "") -> void:
	if a_livello != livello:
		await metti(a_livello)
	varia(senza)
	var v: Array = VISTE[quale]
	(_arena.get("_comandi") as Comandi).consiglio_fatto()
	var altri := _arena.avversari()
	for i in altri.size():
		altri[i].process_mode = Node.PROCESS_MODE_DISABLED
		altri[i].global_position = v[3] + Vector3(0, 0.03, 0) if i == 0 else Vector3(0, -80, 0)
		altri[i].rotation.y = deg_to_rad(v[4])
	var tu := _arena.giocatore()
	tu.global_position = v[0] + Vector3(0, 0.05, 0)
	tu.ferma()
	tu.punta(v[1], v[2])
	tu.reset_physics_interpolation()
	for i in 2:
		var p: RigidBody3D = _arena.palle().palle()[3 * i]
		p.call("in_campo_da", v[5 + i], Vector3.ZERO, null, 0.0)
		p.freeze = true


func _process(_delta: float) -> void:
	if _vista == null or _arena.giocatore() == null:
		return
	if _banco != 0:
		_ascolta_il_banco()
	if _giro % 30 == 0:
		_segna_chi_fa_ombra()
	_giro += 1
	if _ombre_ferme:
		return
	var ieri := _vista
	_vista = _viste[_giro % 2]
	_occhio = _vista.get_child(0)
	# Quella di ieri si spegne sempre: se un fotogramma non è stato disegnato, accese tutte e due una si leggerebbe mentre si scrive.
	ieri.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vista.render_target_update_mode = SubViewport.UPDATE_ONCE
	var tu := _arena.giocatore().global_position + Vector3.UP - _arena.giocatore().global_basis.z * 5.0
	# A scatti di un punto dell'ombra: se no i bordi tremano mentre si corre.
	var punto := BRACCIA * 2.0 / _vista.size.x
	var x := snappedf(tu.dot(SOLE_X), punto)
	var y := snappedf(tu.dot(SOLE_Y), punto)
	var z := tu.dot(SOLE)
	_occhio.global_transform = Transform3D(Basis(SOLE_X, SOLE_Y, SOLE), SOLE_X * x + SOLE_Y * y + SOLE * (z + 30.0))
	var quadro := Vector4(x - BRACCIA, y - BRACCIA, 0.5 / BRACCIA, 0.5 / BRACCIA)
	var foto := _vista.get_texture()
	for m: ShaderMaterial in [_pietra, _fronde, _prato]:
		m.set_shader_parameter("ombre_vive", foto)
		m.set_shader_parameter("quadro_vivo", quadro)
		m.set_shader_parameter("vivo_basso", z - 10.0)
	var foto_ieri := ieri.get_texture()
	for m: ShaderMaterial in _chi_si_muove():
		m.set_shader_parameter("ombre_vive", foto_ieri)
		m.set_shader_parameter("quadro_vivo", _quadro)
		m.set_shader_parameter("vivo_basso", _basso)
		m.set_shader_parameter("basso_adesso", z - 10.0)
	_quadro = quadro
	_basso = z - 10.0
	_segna_quanto_si_sposta()
	_segna_i_piedi()


## Di quanto ognuno si è mosso dal fotogramma prima: la sua ombra addosso sta dov'era allora.
func _segna_quanto_si_sposta() -> void:
	var tutti: Array = [_arena.giocatore()]
	tutti.append_array(_arena.avversari())
	for chi: Node3D in tutti:
		var corpo: Corpo = chi.corpo()
		var qui := chi.get_global_transform_interpolated().origin # dov'è disegnato, non dove lo mette la fisica
		var passo: Vector3 = qui - _stava.get(chi, qui)
		_stava[chi] = qui
		for coda in ["", "_rada"]:
			var m: ShaderMaterial = Umano._pelli.get(corpo.chi + coda)
			if m != null:
				m.set_shader_parameter("spostato", passo if passo.length_squared() < 1.0 else Vector3.ZERO)
		for m: ShaderMaterial in corpo.copie(true):
			m.set_shader_parameter("spostato", passo if passo.length_squared() < 1.0 else Vector3.ZERO)


func _segna_chi_fa_ombra() -> void:
	_vesti_le_palle()
	for m: ShaderMaterial in Umano.pelli():
		# Una pelle nata a partita aperta (chi si dirada, un personaggio nuovo) non ha ancora la mappa del sole.
		if m.get_shader_parameter("sole_vicino") == null:
			_dai_il_sole(m)
	for corpo in _corpi():
		for m: ShaderMaterial in corpo.copie():
			if m.get_shader_parameter("sole_vicino") == null:
				_dai_il_sole(m, corpo.copie()[m])
	var tutti: Array = [_arena.giocatore()]
	tutti.append_array(_arena.avversari())
	for chi: Node in tutti:
		for p: MeshInstance3D in chi.find_children("*", "MeshInstance3D", true, false):
			var m := p.get_surface_override_material(0) if p.mesh != null and p.get_surface_override_material_count() > 0 else null
			if m in Umano.pelli() or p.material_override in Umano.pelli():
				p.layers |= 1 << (STRATO_OMBRA - 1)


## **Dove i piedi toccano terra la luce del cielo non arriva**: due piedi di TU, quattro dei due avversari più vicini, due palle. L'ombra del sole da
## sola non basta, all'ombra delle mura non c'è e i corpi galleggiavano. Il quarto numero è il raggio, zero è spento.
func _segna_i_piedi() -> void:
	var tu := _arena.giocatore().global_position
	var corpi: Array[Node3D] = []
	for b in _arena.avversari():
		if b.global_position.distance_squared_to(tu) < 256.0:
			corpi.append(b)
	corpi.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_squared_to(tu) < b.global_position.distance_squared_to(tu))
	corpi.push_front(_arena.giocatore())
	var dove := PackedVector4Array()
	for i in mini(corpi.size(), 3):
		var corpo: Corpo = corpi[i].call("corpo")
		if corpo is Umano and corpo.is_visible_in_tree():
			for p: Vector3 in (corpo as Umano).piedi():
				dove.append(Vector4(p.x, p.y, p.z, 0.17))
	if _arena.palle() != null:
		for p: Palla in _arena.palle().palle():
			if dove.size() < PIEDI and p.visible and p.global_position.distance_squared_to(tu) < 144.0:
				dove.append(Vector4(p.global_position.x, p.global_position.y - Palla.RAGGIO * 0.95, p.global_position.z, 0.20))
	dove.resize(PIEDI)
	_pietra.set_shader_parameter("piedi", dove)
	var a := Vector3.INF
	var b := -Vector3.INF
	for q in dove:
		if q.w > 0.0:
			a = a.min(Vector3(q.x, q.y, q.z))
			b = b.max(Vector3(q.x, q.y, q.z))
	var m := (a + b) * 0.5
	_pietra.set_shader_parameter("tutti_i_piedi", Vector4(m.x, m.y, m.z, pow((b - a).length() * 0.5 + 1.1, 2.0)) if a.x < b.x else Vector4.ZERO)
