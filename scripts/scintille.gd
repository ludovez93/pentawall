class_name Scintille
extends Node3D

## **Il colpo si vede** (tappa 8, blocco G; rifatto nella tappa 18, passo 5: gomma, aria e palline).
##
## Tutto quello che schizza, sbuffa o scoppia nel gioco sta qui, e ogni cosa dice un fatto:
## - **lo sparo**: uno sbuffo d'aria alla bocca del blaster;
## - **il dardo che rimbalza** su una sponda: gocce ciano (insieme all'anello dell'arena);
## - **il dardo che si ferma**: pezzi di gomma del colore di quello che ha preso, e la gomma che cede
##   e torna (l'impronta). Nella vasca saltano le palline;
## - **il colpo su un concorrente**: lo schizzo ha i colori di chi l'ha preso, lo scoppio quelli di
##   chi l'ha tirato. Così anche da lontano si legge chi ha preso chi;
## - **l'uscita**: il concorrente cade (`Caduto`), e scoppia in palline e pezzi di gomma dei suoi colori;
## - la ricomparsa e la presa di un potenziamento, come prima.
##
## Tutto **in riserva**, costruito all'apertura della scena e prestato a giro: niente nasce durante la
## partita (`LEARNED.md` § 25). Un tipo acceso è un pezzo disegnato, quante che siano le particelle, e
## il materiale è uno per tutti: le forme stanno in sedici caselle di un foglio solo
## (`tools/prepara_colpi.py`). E uno shader solo per tutte le particelle del gioco, com'era prima.
## Una sola istanza per scena, che si registra in `attivo`, come `Suoni`.

const IN_RISERVA := 6

## Le scintille delle sponde: lo stesso ciano dei neon delle sponde (`Arena`).
const CIANO := Color(0.30, 0.99, 0.95)
const ARIA := Color(0.94, 0.95, 1.0)

const FOGLIO := "res://assets/effetti/colpi.png"
const CASELLE := 4
## Le caselle del foglio: dalla prima all'ultima, estremi compresi.
const GOMMA := Vector2i(0, 3)
const PALLINE := Vector2i(4, 5)
const GOMMA_E_PALLINE := Vector2i(0, 5)
const SBUFFI := Vector2i(6, 7)
const SCOPPI := {"TU": 8, "BRACE": 9, "QUARZO": 10, "LAMPO": 11, "NEBBIA": 12, "TORO": 13, "CORVO": 13, "GELO": 8, "DUNA": 11, "MOSTO": 12}
const SCOPPIO_DEL_DARDO := 14
const SCOPPIO_DI_SPONDA := 15

## Lo scoppio di un colpo si misura sullo schermo: in quota della sua altezza, a qualunque distanza.
## Resta più piccolo di un corpo a otto metri: il colpito non deve sparire dietro il suo colpo.
const SCOPPIO_COLPO := 1.75
const QUOTA_COLPO := Vector2(0.085, 0.15)
const SCOPPIO_USCITA := 3.1
const QUOTA_USCITA := Vector2(0.17, 0.36)
## Oltre questa distanza i pezzi crescono, o a venti metri sono di due pixel.
const PIENI_FINO_A := 9.0
const CRESCITA_MASSIMA := 2.1
const SBUFFI_FINO_A := 18.0

static var attivo: Scintille = null
## Chi gioca guarda dagli occhi (`Giocatore`, tappa 25): quello che gli scoppia addosso è a mezzo metro dalla camera, non a quattro.
static var dagli_occhi := false
const PIU_PICCOLA := 0.12       ## la sfera presa, vista da lì
const SCHEGGE_ADDOSSO := 0.05   ## e i pezzi del colpo preso

## Le riserve: `{nome: {"nodi": Array[CPUParticles3D], "prossimo": int, ...misure di partenza}}`.
var _riserve := {}
var _da_accendere: Array[CPUParticles3D] = []
## Le vasche di palline della pianta: `[[contorno, quota del fondo]]`.
var _vasche := []
var _pianta := {}
## Il colore di quello che sta in campo, per nome del solido (mappe a posti).
var _tinte := {}


## Qui e non in `_ready`, che passa una volta sola: l'arena nasce nella vetrina dell'ingresso, ne esce al
## GIOCA e rientra sullo schermo. Fino al 25/12/2026 uscendo si toglieva da `attivo` e rientrando non ci
## tornava: entrando dalla Home non si è mai vista una particella, dal giorno che c'è la vetrina.
func _enter_tree() -> void:
	attivo = self


func _ready() -> void:
	_leggi_la_pianta()
	_riserva("colpo", _fai_colpo)
	_riserva("scoppio", _fai_scoppio)
	_riserva("rimbalzo", _fai_rimbalzo)
	_riserva("gomma", _fai_gomma)
	_riserva("spento", _fai_spento)
	_riserva("sparo", _fai_sparo)
	_riserva("palline", _fai_palline)
	_riserva("botto", _fai_botto)
	_riserva("aria", _fai_aria)
	_riserva("ricomparsa", _fai_ricomparsa)
	_riserva("presa", _fai_presa)
	_prepara_le_impronte()
	_prepara_i_caduti()


func _exit_tree() -> void:
	if attivo == self:
		attivo = null


## **Si accendono al giro dopo** quello in cui si spostano: accese subito, per un fotogramma si vedevano
## ancora dov'erano state l'ultima volta, cioè in un punto qualunque dell'arena (scatti del
## 25/12/2026). Nel posto giusto arrivavano comunque un fotogramma dopo.
func _process(delta: float) -> void:
	for particelle in _da_accendere:
		particelle.restart()
	_da_accendere.clear()
	_muovi_le_impronte(delta)
	_spegni_chi_si_scalda()


# ------------------------------------------------------------------ chi le chiama

## Lo sbuffo alla bocca del blaster: l'aria che spinge fuori il dardo. Di lontano sono pochi pixel e il
## dardo dice già chi ha tirato: si risparmia il pezzo.
static func sparo(bocca: Vector3, verso: Vector3, cresce := 0.0) -> void:
	if attivo != null and attivo._dalla_camera(bocca) < SBUFFI_FINO_A:
		attivo._accendi("sparo", bocca + verso * 0.18, verso, ARIA, PackedColorArray(), cresce)


## Uno schizzo di pezzi di gomma di un colore, da un punto.
static func colpo(dove: Vector3, normale: Vector3, colore: Color) -> void:
	if attivo != null:
		attivo._accendi("colpo", dove, normale, colore)


## Il dardo ha preso `corpo`, e il colpo è valso. Lo schizzo ha i colori di chi l'ha preso, e gli va
## tutt'intorno: in avanti, col dardo, spariva dietro il corpo. Lo scoppio è di chi ha tirato.
static func preso(corpo: Object, dove: Vector3, chi_spara: Object) -> void:
	if attivo == null:
		return
	# Chi guarda dagli occhi (tappa 25) ce li ha a mezzo metro: pezzi grandi come da dietro, che gli scappano via dai lati, e niente scoppio sul mirino.
	if dagli_occhi and corpo != null and corpo.has_method("dagli_occhi"):
		attivo._di_faccia(attivo._accendi("colpo", dove, Vector3.UP, Color.WHITE, attivo._colori_di_chi(corpo), SCHEGGE_ADDOSSO))
		return
	# Addosso a chi gioca, a due passi dalla camera, i pezzi si dimezzano: pieni coprivano il mirino.
	attivo._di_faccia(attivo._accendi("colpo", dove, Vector3.UP, Color.WHITE, attivo._colori_di_chi(corpo),
			attivo._crescita(dove, 0.4)))
	attivo._scoppia(dove, _scoppio_di(_nome_di(chi_spara)), SCOPPIO_COLPO, QUOTA_COLPO)


## Il dardo si ferma su quello che non rimbalza: ne schizza un pezzo, e la gomma cede e torna.
static func fermato(corpo: Object, dove: Vector3, normale: Vector3) -> void:
	if attivo == null:
		return
	if normale.y > 0.5 and attivo.nella_vasca(dove):
		attivo._accendi("palline", dove, Vector3.UP, Color.WHITE)
		return
	if Schegge.attivo != null and not (corpo is Node and (corpo as Node).is_in_group(Muratura.GRUPPO_SPONDE)):
		# Sulla roba vera del castello (tappa 23) non salta gomma.
		Schegge.attivo.colpo(corpo, dove, normale, attivo._pianta)
		return
	var colori := attivo._colori_della_superficie(corpo, dove)
	attivo._accendi("gomma", dove, normale, Color.WHITE, colori)
	attivo._imprimi(dove, normale, colori[0])


static func rimbalzo(dove: Vector3, normale: Vector3) -> void:
	if attivo != null:
		attivo._accendi("rimbalzo", dove, normale, CIANO)


static func spento(dove: Vector3, normale: Vector3) -> void:
	if attivo != null:
		attivo._accendi("spento", dove, normale, ARIA)


## **L'uscita**: dov'era il corpo ne resta uno uguale che cade e poi scoppia. Quello vero intanto è già altrove.
## Si cerca col nome del concorrente: a squadre due hanno lo stesso corpo (`Corpo.PRESTATI`), e chi cadeva per secondo si prendeva quello del primo.
static func uscita(corpo: Corpo, nome: String) -> void:
	if attivo != null and corpo != null:
		(attivo._caduti[nome] as Caduto).cadi(corpo as Umano)


## Qualcuno tocca terra dopo un volo: nella vasca saltano le palline, altrove niente.
static func tonfo(dove: Vector3) -> void:
	if attivo != null and attivo.nella_vasca(dove):
		attivo._accendi("palline", dove, Vector3.UP, Color.WHITE)


static func ricomparsa(dove: Vector3, colore: Color) -> void:
	if attivo != null:
		attivo._accendi("ricomparsa", dove, Vector3.UP, colore)


static func presa(dove: Vector3, colore: Color) -> void:
	if attivo != null:
		# A ventaglio di faccia: quelli che partivano verso la camera riempivano lo schermo. E addosso a chi gioca più piccoli.
		attivo._di_faccia(attivo._accendi("presa", dove, Vector3.UP, colore, PackedColorArray(), attivo._crescita(dove, PIU_PICCOLA if dagli_occhi else 0.75)))


## **Scalda tutto** all'apertura della scena: la prima volta che una cosa si disegna il motore
## prepara il suo shader e la sua forma, ed è un fotogramma lento proprio sul primo colpo
## (`LEARNED.md` § 26 e 27). Se ne accende uno per tipo davanti alla camera, **trasparente**; le
## impronte grandi meno di un pixel.
func scalda(camera: Camera3D) -> void:
	if camera == null:
		return
	var dove := camera.global_position - camera.global_transform.basis.z * 0.6
	for nome in _riserve:
		_accendi(String(nome), dove, Vector3.UP, Color(1, 1, 1, 0))
	for pezzo: MeshInstance3D in _impronte:
		pezzo.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.0005), dove)
		pezzo.visible = true
	_da_spegnere = 4
	if Schegge.attivo != null:
		Schegge.attivo.scalda(camera)


## Quante particelle sono accese adesso: serve al collaudo, che deve poter dire se
## un colpo ha fatto schizzare qualcosa senza guardare lo schermo.
func accese(nome: String) -> int:
	var conta := 0
	for nodo in (_riserve[nome]["nodi"] as Array):
		if (nodo as CPUParticles3D).emitting or _da_accendere.has(nodo):
			conta += 1
	return conta


## Se un punto sta nella vasca di palline, a filo del suo fondo.
func nella_vasca(dove: Vector3) -> bool:
	for vasca: Array in _vasche:
		if absf(dove.y - float(vasca[1])) < 0.4 \
				and Geometry2D.is_point_in_polygon(Vector2(dove.x, dove.z), vasca[0]):
			return true
	return false


# ------------------------------------------------------------------ meccanica

func _accendi(nome: String, dove: Vector3, normale: Vector3, colore: Color,
		colori := PackedColorArray(), cresce := 0.0, casella := -1) -> CPUParticles3D:
	var riserva: Dictionary = _riserve[nome]
	var nodi: Array = riserva["nodi"]
	var quale := int(riserva["prossimo"])
	riserva["prossimo"] = (quale + 1) % nodi.size()
	var particelle := nodi[quale] as CPUParticles3D
	particelle.global_position = dove + normale * 0.04
	if normale.length_squared() > 0.001:
		particelle.direction = normale.normalized()
	particelle.color = colore
	if particelle.color_initial_ramp != null and not colori.is_empty():
		particelle.color_initial_ramp.colors = colori
	var quanto := cresce if cresce > 0.0 else _crescita(dove)
	var misura: Vector2 = riserva["misura"]
	particelle.scale_amount_min = misura.x * quanto
	particelle.scale_amount_max = misura.y * quanto
	# La spinta cresce meno dei pezzi: di lontano lo schizzo è più grosso, non più largo di tanto.
	var forza := lerpf(1.0, quanto, 0.45)
	var spinta: Vector2 = riserva["spinta"]
	particelle.initial_velocity_min = spinta.x * forza
	particelle.initial_velocity_max = spinta.y * forza
	if casella >= 0:
		_scegli_le_caselle(particelle, Vector2i(casella, casella))
	_da_accendere.append(particelle)
	return particelle


## **I pezzi si aprono a ventaglio di faccia a chi guarda**, non a palla: quelli che partivano verso la
## camera o via da lei restavano davanti a chi stava dietro, e per mezzo secondo non lo si vedeva più. Il
## ventaglio del motore (`flatness`) sta sul piano YZ del nodo: qui la sua X si gira verso la camera.
func _di_faccia(particelle: CPUParticles3D) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		var verso := camera.global_position - particelle.global_position
		particelle.rotation = Vector3(0.0, atan2(-verso.z, verso.x), 0.0)


## Uno scoppio a punte: una particella sola, girata a caso, un passo verso la camera (dentro il corpo
## colpito se ne vedevano solo le punte).
func _scoppia(dove: Vector3, casella: int, metri: float, quota: Vector2) -> void:
	var camera := get_viewport().get_camera_3d()
	var grande := metri
	if camera != null:
		var verso := camera.global_position - dove
		var distanza := maxf(verso.length(), 0.5)
		var schermo := 2.0 * distanza * tan(deg_to_rad(camera.fov) * 0.5)
		grande = clampf(metri, quota.x * schermo, quota.y * schermo)
		dove += verso / distanza * minf(0.55, distanza * 0.3)
	_accendi("scoppio", dove, Vector3.ZERO, Color.WHITE, PackedColorArray(), grande, casella)


## Quanto crescono i pezzi con la distanza da chi guarda.
func _crescita(dove: Vector3, minima := 1.0) -> float:
	return clampf(_dalla_camera(dove) / PIENI_FINO_A, minima, CRESCITA_MASSIMA)


func _dalla_camera(dove: Vector3) -> float:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	return camera.global_position.distance_to(dove) if camera != null else PIENI_FINO_A


func _riserva(nome: String, fabbrica: Callable) -> void:
	var nodi: Array = []
	for i in IN_RISERVA:
		var particelle: CPUParticles3D = fabbrica.call()
		particelle.one_shot = true
		particelle.emitting = false
		particelle.local_coords = false
		particelle.name = "%s_%d" % [nome, i]
		add_child(particelle)
		nodi.append(particelle)
	var prima := nodi[0] as CPUParticles3D
	_riserve[nome] = {"nodi": nodi, "prossimo": 0,
			"misura": Vector2(prima.scale_amount_min, prima.scale_amount_max),
			"spinta": Vector2(prima.initial_velocity_min, prima.initial_velocity_max)}


# ------------------------------------------------------------------ i colori

## Chi è un corpo colpibile: il nome del concorrente («TU» è chi gioca, qualunque corpo abbia), o niente.
static func _nome_di(chi: Object) -> String:
	if chi != null and chi.has_method("corpo"):
		var corpo: Variant = chi.call("corpo")
		if corpo is Corpo:
			return (corpo as Corpo).concorrente
	return ""


## La casella dello scoppio di un concorrente; a squadre quella blu o quella arancio.
static func _scoppio_di(nome: String) -> int:
	if nome != "" and Mappe.a_squadre(Arena.mappa):
		return SCOPPI["TU"] if Corpo.squadra_di(nome) == 0 else SCOPPIO_DEL_DARDO
	return SCOPPI[Corpo.corpo_di(nome)] if nome != "" else SCOPPIO_DEL_DARDO


## I colori della divisa. Un bersaglio non ne ha una: schizza oro e bianco.
func _colori_di_chi(chi: Object) -> PackedColorArray:
	var nome := _nome_di(chi)
	if nome == "":
		return PackedColorArray([BersaglioBonus.ORO, BersaglioBonus.ORO, Color.WHITE, BersaglioBonus.ORO])
	return _colori_della_divisa(nome)


static func _colori_della_divisa(nome: String) -> PackedColorArray:
	if Mappe.a_squadre(Arena.mappa):
		# A squadre volano pezzi del colore della squadra, qualcuno bianco: dicono chi è stato preso.
		var suo := Corpo.colore_di(nome) if Corpo.squadra_di(nome) == 1 else Corpo.SQUADRE[0]
		return PackedColorArray([suo, suo, Color("f4f2ec"), suo.lightened(0.25)])
	var dati: Dictionary = Corpo.PERSONAGGI[Corpo.corpo_di(nome)]
	var primo: Color = dati["tuta"]
	var secondo: Color = dati["secondo"]
	# Il colore del casco comanda. Il nero no: in nero uno schizzo è fuliggine, non gomma. Chi ha il
	# secondo colore nero (BRACE, LAMPO) schizza del primo e del suo chiaro; TORO, che è nero, del suo osso.
	if primo.get_luminance() < 0.2:
		return PackedColorArray([secondo, secondo, primo.lightened(0.18), secondo])
	if secondo.get_luminance() < 0.2:
		return PackedColorArray([primo, primo, primo.lightened(0.45), primo])
	return PackedColorArray([primo, primo, secondo, primo])


## Di che colore è quello che il dardo ha preso. Lo dice la pianta, dal segno che ogni solido porta
## addosso: leggerlo dalla mesh vorrebbe dire cercarlo fra centomila vertici a ogni colpo.
func _colori_della_superficie(corpo: Object, dove: Vector3) -> PackedColorArray:
	var nodo := corpo as Node
	if nodo == null or _pianta.is_empty():
		return _quattro(Giocattolo.BLU, Giocattolo.BIANCO)
	if nodo.is_in_group(Muratura.GRUPPO_SPONDE):
		return _quattro(CIANO, Color.WHITE)
	if nodo.has_meta(&"tinta"):
		return _quattro(nodo.get_meta(&"tinta"), Giocattolo.BIANCO)
	if nodo.has_meta(&"rocce"):
		return PackedColorArray(Giocattolo.ROCCE + [Giocattolo.CIMA_ROCCIA])
	if not _pianta.has("posti"):
		return _colori_della_palestra(nodo)
	var tinta: Color = _tinte.get("", Giocattolo.BLU)
	if _tinte.has(String(nodo.name)):
		tinta = _tinte[String(nodo.name)]
	else:
		var voce := {}
		for segno in ["muro", "zona", "rampe", "scivoli"]:
			if nodo.has_meta(segno):
				voce = _pianta["muri" if segno == "muro" else ("zone" if segno == "zona" else segno)][int(nodo.get_meta(segno))]
		tinta = _tinte.get(String(voce.get("tinta", Posti.posto_di(_pianta, dove))).to_lower(), tinta)
	return _quattro(tinta, tinta.lightened(0.45))


func _colori_della_palestra(nodo: Node) -> PackedColorArray:
	if nodo.has_meta(&"muro"):
		var ala: Array = VestitoArena.COLORI.get(
				String((_pianta["muri"] as Array)[int(nodo.get_meta(&"muro"))]["tinta"]), VestitoArena.COLORI["ocra"])
		return _quattro(ala[0], ala[1])
	if nodo.has_meta(&"zona"):
		var zona := String((_pianta["zone"] as Array)[int(nodo.get_meta(&"zona"))]["nome"])
		var terra: Color = VestitoArena.COLORI[VestitoArena.TINTE[VestitoArena.ZONE.get(zona, "OCRA")]][2]
		return _quattro(terra, terra.lightened(0.3))
	if nodo.is_in_group(Arena.GRUPPO_RAMPE):
		return _quattro(Giocattolo.BLU, Giocattolo.BIANCO)
	return PackedColorArray(Gonfiabile.TINTE)


static func _quattro(primo: Color, secondo: Color) -> PackedColorArray:
	return PackedColorArray([primo, primo.darkened(0.14), primo, secondo])


## Vasche e colori, una volta sola: la pianta è già letta quando le scintille nascono.
func _leggi_la_pianta() -> void:
	if not get_parent().has_method("pianta"):
		return
	_pianta = get_parent().call("pianta")
	for zona: Dictionary in _pianta.get("zone", []):
		var nome := String(zona.get("nome", ""))
		if nome.contains("vasca") or nome == "catino":
			_vasche.append([Posti.contorno(zona["poligono"]), float(zona["quota"])])
	for posto: Dictionary in _pianta.get("posti", []):
		_tinte[String(posto["nome"]).to_lower()] = Color.html(posto["colore"])
	for voce in ["ripari", "segni"]:
		for o: Dictionary in _pianta.get(voce, []):
			if o.has("posto"):
				_tinte[String(o["nome"]).validate_node_name()] = _tinte.get(
						String(o.get("tinta", o["posto"])).to_lower(), Giocattolo.BLU)


# ------------------------------------------------------------------ l'impronta

const VITA_IMPRONTA := 0.24
const LARGA_IMPRONTA := 1.0
var _impronte: Array[MeshInstance3D] = []
var _vita_impronte: Array[float] = []
var _prossima_impronta := 0


## La gomma che cede: una conca col bordo chiaro, che si apre di colpo e si richiude molleggiando.
## Stesso tipo di pelle degli anelli del rimbalzo e dell'anello a terra.
func _prepara_le_impronte() -> void:
	var sfumatura := Gradient.new()
	sfumatura.offsets = PackedFloat32Array([0.0, 0.50, 0.62, 0.80, 0.93])
	sfumatura.colors = PackedColorArray([Color(0.22, 0.22, 0.30, 0.75), Color(0.35, 0.35, 0.42, 0.55),
			Color(1, 1, 1, 0.95), Color(1, 1, 1, 0.90), Color(1, 1, 1, 0.0)])
	for i in sfumatura.get_point_count():
		sfumatura.set_color(i, Disegno.velo(sfumatura.get_color(i)))
	var conca := GradientTexture2D.new()
	conca.width = 64
	conca.height = 64
	conca.fill = GradientTexture2D.FILL_RADIAL
	conca.fill_from = Vector2(0.5, 0.5)
	conca.fill_to = Vector2(1.0, 0.5)
	conca.gradient = sfumatura
	var forma := QuadMesh.new()
	for i in IN_RISERVA:
		var pelle := StandardMaterial3D.new()
		pelle.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pelle.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pelle.albedo_texture = conca
		pelle.disable_receive_shadows = true
		_impronte.append(_pezzo(forma, pelle))
		_vita_impronte.append(0.0)


func _imprimi(dove: Vector3, normale: Vector3, colore: Color) -> void:
	if normale.length_squared() < 0.5:
		return
	var quale := _prossima_impronta
	_prossima_impronta = (quale + 1) % IN_RISERVA
	_vita_impronte[quale] = VITA_IMPRONTA
	var impronta := _impronte[quale]
	var su := Vector3.UP if absf(normale.y) < 0.9 else Vector3.RIGHT
	impronta.look_at_from_position(dove + normale * 0.06, dove + normale, su, true)
	impronta.scale = Vector3.ONE * 0.2
	(impronta.material_override as StandardMaterial3D).albedo_color = colore.lightened(0.35)
	impronta.visible = true


func _muovi_le_impronte(delta: float) -> void:
	for i in _impronte.size():
		if _vita_impronte[i] <= 0.0:
			continue
		_vita_impronte[i] -= delta
		var impronta := _impronte[i]
		impronta.visible = _vita_impronte[i] > 0.0
		var t := 1.0 - _vita_impronte[i] / VITA_IMPRONTA
		var larga := LARGA_IMPRONTA * _crescita(impronta.global_position) \
				* (smoothstep(-0.12, 0.2, t) - 0.30 * smoothstep(0.2, 0.55, t) + 0.14 * smoothstep(0.55, 0.85, t))
		impronta.scale = Vector3.ONE * maxf(larga, 0.01)
		(impronta.material_override as StandardMaterial3D).albedo_color.a = Disegno.velo(Color(1, 1, 1, 1.0 - smoothstep(0.55, 1.0, t))).a


# ------------------------------------------------------------------ l'uscita

## Chi è fuori cade dov'era (`Caduto`), e poi scoppia in aria: uno per concorrente, preparato all'apertura.
var _caduti := {}
## Fotogrammi che mancano a spegnere quello che si è acceso solo per scaldarlo.
var _da_spegnere := 0


func _prepara_i_caduti() -> void:
	# Uno a testa per chi è in campo: due che cadono insieme non si tolgono il corpo a vicenda.
	for nome: String in ["TU"] + Arena.nomi_per(Arena.mappa):
		var caduto := Caduto.crea(nome)
		add_child(caduto)
		caduto.finito.connect(func(dove: Vector3) -> void: _scoppia_chi_e_fuori(nome, dove))
		_caduti[nome] = caduto


func _spegni_chi_si_scalda() -> void:
	if _da_spegnere > 0:
		_da_spegnere -= 1
		if _da_spegnere == 0:
			for pezzo: MeshInstance3D in _impronte:
				pezzo.visible = false


func _scoppia_chi_e_fuori(nome: String, dove: Vector3) -> void:
	_di_faccia(_accendi("botto", dove, Vector3.UP, Color.WHITE, _colori_della_divisa(nome)))
	_accendi("aria", dove, Vector3.UP, ARIA)
	_scoppia(dove, _scoppio_di(nome), SCOPPIO_USCITA, QUOTA_USCITA)


func _pezzo(forma: Mesh, pelle: Material) -> MeshInstance3D:
	var pezzo := MeshInstance3D.new()
	pezzo.mesh = forma
	pezzo.material_override = pelle
	pezzo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pezzo.top_level = true
	pezzo.visible = false
	add_child(pezzo)
	return pezzo


# ------------------------------------------------------------------ le forme

## Un quadratino di un metro sempre girato verso la camera; la misura la dà la particella. Una forma
## e un materiale per tutte quelle del foglio.
static var _quadro_del_foglio: QuadMesh = null


static func _foglio() -> QuadMesh:
	if _quadro_del_foglio == null:
		_quadro_del_foglio = QuadMesh.new()
		var pelle := _pelle_di_particella(load(FOGLIO))
		pelle.particles_anim_h_frames = CASELLE
		pelle.particles_anim_v_frames = CASELLE
		pelle.particles_anim_loop = false
		_quadro_del_foglio.material = pelle
	return _quadro_del_foglio


## Un granello: un tondo sempre girato verso la camera, del colore della
## particella, che sfuma verso la fine. Una forma e un materiale per tipo. `morbido`: tutto sfumato, come una luce; se no
## pieno col bordo morbido (`bollo`).
func _granello(misura: float, morbido: bool) -> QuadMesh:
	var forma := QuadMesh.new()
	forma.size = Vector2(misura, misura)
	forma.material = _pelle_di_particella(_disco() if morbido else bollo())
	return forma


static func _pelle_di_particella(trama: Texture2D) -> StandardMaterial3D:
	var pelle := StandardMaterial3D.new()
	pelle.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pelle.vertex_color_use_as_albedo = true
	# I colori delle particelle sono scritti come si vedono; in Compatibility l'interruttore farebbe solo uno shader diverso.
	pelle.vertex_color_is_srgb = Disegno.lineare()
	pelle.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pelle.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	# Senza questo interruttore la misura delle particelle non conta: ogni quadrato resta grande come la
	# sua forma, e niente può crescere o calare. È uno shader diverso da quello di prima della tappa 18,
	# al suo posto e non in più: lo portano tutte le particelle del gioco, che di shader ne hanno uno.
	pelle.billboard_keep_scale = true
	pelle.disable_receive_shadows = true
	pelle.albedo_texture = trama
	return pelle


static var _tondo: GradientTexture2D = null
static var _pieno: GradientTexture2D = null


static func _disco() -> GradientTexture2D:
	if _tondo == null:
		_tondo = _sfumato(0.0, 32)
	return _tondo


## Un tondo pieno col bordo morbido: i coriandoli di una presa, e il punto dove batte il colpo (`LineaMira`). Fino al
## 27/12/2026 erano quadrati senza immagine, e da vicino sembravano un effetto non finito.
static func bollo() -> GradientTexture2D:
	if _pieno == null:
		_pieno = _sfumato(0.62, 64)
	return _pieno


## Pieno fino a `nocciolo` (da zero a uno), poi sfuma fino al bordo.
static func _sfumato(nocciolo: float, punti: int) -> GradientTexture2D:
	var sfumatura := Gradient.new()
	sfumatura.set_color(0, Color(1, 1, 1, 1))
	sfumatura.set_color(1, Color(1, 1, 1, 0))
	if nocciolo > 0.0:
		sfumatura.add_point(nocciolo, Color(1, 1, 1, 1))
		sfumatura.set_offset(sfumatura.get_point_count() - 1, 0.96)
	var fatto := GradientTexture2D.new()
	fatto.width = punti
	fatto.height = punti
	fatto.fill = GradientTexture2D.FILL_RADIAL
	fatto.fill_from = Vector2(0.5, 0.5)
	fatto.fill_to = Vector2(1.0, 0.5)
	fatto.gradient = sfumatura
	return fatto


## La sfumatura nel tempo: piena per i primi due terzi, poi sparisce.
func _sfuma() -> Gradient:
	var sfumatura := Gradient.new()
	sfumatura.set_color(0, Color(1, 1, 1, 1))
	sfumatura.add_point(0.6, Color(1, 1, 1, 0.9))
	sfumatura.set_color(sfumatura.get_point_count() - 1, Color(1, 1, 1, 0))
	return sfumatura


func _base(quante: int, vita: float, forma: QuadMesh) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = quante
	p.lifetime = vita
	p.explosiveness = 1.0
	p.mesh = forma
	p.color_ramp = _sfuma()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## Una particella del foglio: di quali caselle, quanto grande in metri, e come cresce e cala nella sua
## vita. I pezzi non sfumano, si rimpiccioliscono: la gomma non è fumo.
func _dal_foglio(quante: int, vita: float, caselle: Vector2i, misura: Vector2, curva: Array) -> CPUParticles3D:
	var p := _base(quante, vita, _foglio())
	p.color_ramp = null
	p.scale_amount_min = misura.x
	p.scale_amount_max = misura.y
	var andamento := Curve.new()
	for punto: Vector2 in curva:
		andamento.add_point(punto)
	p.scale_amount_curve = andamento
	_scegli_le_caselle(p, caselle)
	return p


func _scegli_le_caselle(p: CPUParticles3D, caselle: Vector2i) -> void:
	p.anim_offset_min = (float(caselle.x) + 0.05) / float(CASELLE * CASELLE)
	p.anim_offset_max = (float(caselle.y) + 0.95) / float(CASELLE * CASELLE)


## Quattro colori netti, uno per quarto delle particelle.
func _a_quarti(p: CPUParticles3D, colori: Array) -> void:
	var quarti := Gradient.new()
	quarti.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	quarti.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75])
	quarti.colors = PackedColorArray(colori)
	p.color_initial_ramp = quarti


func _gira(p: CPUParticles3D, giri: float) -> void:
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.angular_velocity_min = -giri
	p.angular_velocity_max = giri


func _spinge(p: CPUParticles3D, minima: float, massima: float, apertura: float, peso: float) -> void:
	p.initial_velocity_min = minima
	p.initial_velocity_max = massima
	p.spread = apertura
	p.gravity = Vector3(0, -peso, 0)


func _fai_colpo() -> CPUParticles3D:
	var p := _dal_foglio(13, 0.50, GOMMA_E_PALLINE, Vector2(0.40, 0.72),
			[Vector2(0, 0.7), Vector2(0.12, 1.0), Vector2(0.6, 0.9), Vector2(1, 0)])
	_spinge(p, 3.4, 7.4, 105.0, 13.0)
	p.flatness = 0.7
	p.damping_min = 2.0
	p.damping_max = 5.0
	_gira(p, 420.0)
	_a_quarti(p, [Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
	return p


## Lo scoppio a punte: si apre in due fotogrammi, regge meno di un decimo, si chiude.
func _fai_scoppio() -> CPUParticles3D:
	var p := _dal_foglio(1, 0.13, Vector2i(SCOPPIO_DEL_DARDO, SCOPPIO_DEL_DARDO), Vector2.ONE,
			[Vector2(0, 0.62), Vector2(0.18, 1.0), Vector2(0.7, 0.92), Vector2(1, 0)])
	_spinge(p, 0.0, 0.0, 0.0, 0.0)
	_gira(p, 0.0)
	# Sempre davanti ai suoi pezzi: chi sta prima lo decideva la distanza, cioè il caso.
	p.sorting_offset = 1.0
	return p


func _fai_rimbalzo() -> CPUParticles3D:
	var p := _dal_foglio(8, 0.30, PALLINE, Vector2(0.16, 0.30), [Vector2(0, 1), Vector2(0.5, 0.8), Vector2(1, 0)])
	_spinge(p, 2.4, 5.0, 50.0, 5.0)
	p.damping_min = 4.0
	p.damping_max = 6.0
	return p


func _fai_gomma() -> CPUParticles3D:
	var p := _dal_foglio(9, 0.52, GOMMA, Vector2(0.28, 0.52),
			[Vector2(0, 0.7), Vector2(0.12, 1.0), Vector2(0.65, 0.9), Vector2(1, 0)])
	_spinge(p, 2.4, 5.4, 60.0, 12.0)
	p.damping_min = 0.5
	p.damping_max = 2.0
	_gira(p, 400.0)
	_a_quarti(p, [Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
	return p


func _fai_spento() -> CPUParticles3D:
	var p := _dal_foglio(5, 0.32, SBUFFI, Vector2(0.24, 0.42),
			[Vector2(0, 0.5), Vector2(0.25, 1.0), Vector2(1, 0)])
	_spinge(p, 0.7, 1.7, 65.0, -0.6)
	_gira(p, 60.0)
	return p


## Lo sbuffo dello sparo: poca aria, che corre avanti e si ferma subito. Sta lontano dal mirino.
func _fai_sparo() -> CPUParticles3D:
	var p := _dal_foglio(6, 0.18, SBUFFI, Vector2(0.34, 0.62),
			[Vector2(0, 0.75), Vector2(0.25, 1.0), Vector2(1, 0)])
	_spinge(p, 1.6, 4.4, 72.0, -1.5)
	p.damping_min = 8.0
	p.damping_max = 12.0
	_gira(p, 90.0)
	return p


## Le palline della vasca, quelle che saltano fuori a chi ci atterra o ci tira.
func _fai_palline() -> CPUParticles3D:
	var p := _dal_foglio(14, 0.72, PALLINE, Vector2(0.28, 0.40),
			[Vector2(0, 0.9), Vector2(0.75, 1.0), Vector2(1, 0)])
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 0.85
	p.emission_ring_inner_radius = 0.40
	p.emission_ring_height = 0.1
	_spinge(p, 3.2, 6.6, 36.0, 14.0)
	_gira(p, 200.0)
	_a_quarti(p, [Gonfiabile.ROSSO, Gonfiabile.GIALLO, Gonfiabile.BLU, Gonfiabile.VIOLA])
	return p


## Il botto dell'uscita: il momento più grosso del gioco.
func _fai_botto() -> CPUParticles3D:
	var p := _dal_foglio(26, 0.70, GOMMA_E_PALLINE, Vector2(0.42, 0.80),
			[Vector2(0, 0.7), Vector2(0.08, 1.0), Vector2(0.65, 0.95), Vector2(1, 0)])
	# Partono in fretta e lontano dal mezzo: chi stava dietro a chi esce si deve rivedere entro due
	# decimi (`tools/scatti_colpi.gd`, il momento «dietro»).
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	p.emission_sphere_radius = 0.55
	_spinge(p, 11.0, 16.0, 125.0, 14.0)
	p.flatness = 0.8
	p.damping_min = 13.0
	p.damping_max = 17.0
	_gira(p, 480.0)
	_a_quarti(p, [Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
	return p


## E l'aria che ne esce: sbuffi che si allargano dov'era il corpo, e spariscono per primi.
func _fai_aria() -> CPUParticles3D:
	var p := _dal_foglio(8, 0.17, SBUFFI, Vector2(0.65, 1.05),
			[Vector2(0, 0.55), Vector2(0.25, 1.0), Vector2(1, 0)])
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.4
	_spinge(p, 5.0, 8.0, 120.0, 0.0)
	p.damping_min = 8.0
	p.damping_max = 12.0
	_gira(p, 50.0)
	return p


func _fai_ricomparsa() -> CPUParticles3D:
	var p := _base(36, 0.75, _granello(0.14, true))
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 0.55
	p.emission_ring_inner_radius = 0.35
	p.emission_ring_height = 0.1
	p.spread = 8.0
	p.initial_velocity_min = 2.2
	p.initial_velocity_max = 4.2
	p.gravity = Vector3.ZERO
	p.damping_min = 1.5
	p.damping_max = 2.5
	p.explosiveness = 0.7
	return p


func _fai_presa() -> CPUParticles3D:
	# Venti coriandoli nel colore del potenziamento: tondi che schizzano in su e ricadono, in meno di mezzo secondo. Calano
	# mentre sfumano, e si aprono a ventaglio di faccia (`presa`).
	var p := _base(20, 0.48, _granello(0.24, false))
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.3
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 3.5
	p.initial_velocity_max = 6.0
	p.gravity = Vector3(0, -9.0, 0)
	p.flatness = 0.8
	p.damping_min = 2.0
	p.damping_max = 3.0
	p.scale_amount_min = 0.55
	p.scale_amount_max = 1.15
	var andamento := Curve.new()
	for punto: Vector2 in [Vector2(0, 0.7), Vector2(0.15, 1.0), Vector2(1, 0.35)]:
		andamento.add_point(punto)
	p.scale_amount_curve = andamento
	return p
