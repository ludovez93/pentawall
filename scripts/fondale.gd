class_name Fondale
extends RefCounted

## **Il fondo della Home è una foto della mappa scelta** (tappa 18, passo 6, 25/12/2026), stesa su un
## pavimento e una parete curva: il personaggio sta in piedi dentro la mappa in cui si va a giocare, e la
## camera che gli gira attorno piano trova il pavimento dove deve essere. L'arena vera costerebbe duecento
## disegni a fotogramma per una schermata ferma; questa ne costa uno.
##
## Le foto, il fondo e la carta di ogni mappa, le scatta `tools/foto_mappe.gd` dentro l'arena vera, con
## `OCCHIO`, `GUARDA` e `CAMPO_FOTO` di qui. **Se cambia il vestito di una mappa si rilancia l'attrezzo; se
## cambiano questi tre numeri si rilanciano tutte.**

const CARTELLA := "res://assets/home"

## La camera della Home, nello spazio della pedana: l'origine è il pavimento sotto i piedi, e la camera
## guarda a sinistra del personaggio, così lui sta a destra e la sinistra resta ai comandi.
const OCCHIO := Vector3(0.0, 1.45, 4.6)
const GUARDA := Vector3(-1.45, 1.05, 0.0)
const CAMPO := 40.0
## La foto è più larga dell'inquadratura: ci stanno il giro della camera e gli schermi più lunghi.
const CAMPO_FOTO := 48.0
const MISURA_FOTO := Vector2i(2160, 800)
## Fin dove la foto sta stesa a terra; oltre sta su una parete tonda, a questa distanza dalla camera.
const PARETE := 15.0
const PASSI := Vector2i(72, 40)

const ALTA_PEDANA := 0.21


static func foto(mappa: String) -> String:
	return "%s/%s_fondo.webp" % [CARTELLA, mappa]


static func carta(mappa: String) -> String:
	return "%s/%s_carta.webp" % [CARTELLA, mappa]


## Una foto di una mappa, o niente se nessuno l'ha ancora scattata: la Home si apre lo stesso.
static func leggi(percorso: String) -> Texture2D:
	return load(percorso) if ResourceLoader.exists(percorso) else null


## Il fondo, ancora senza foto: gliela dà `mostra`.
static func crea() -> MeshInstance3D:
	var materiale := StandardMaterial3D.new()
	materiale.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiale.texture_repeat = false
	var pezzo := MeshInstance3D.new()
	pezzo.name = "fondale"
	pezzo.mesh = _telo()
	pezzo.material_override = materiale
	pezzo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return pezzo


## La foto di una mappa sul fondo; senza foto, il navy dell'interfaccia.
static func mostra(telo: MeshInstance3D, mappa: String) -> void:
	var materiale := telo.material_override as StandardMaterial3D
	materiale.albedo_texture = leggi(foto(mappa))
	materiale.albedo_color = Color.WHITE if materiale.albedo_texture != null else Comandi.NAVY_CHIARO


## Il telo: una griglia sulla foto, e ogni nodo sta dove il suo raggio tocca il pavimento o la parete.
static func _telo() -> ArrayMesh:
	var verso := Transform3D(Basis(), OCCHIO).looking_at(GUARDA).basis
	var alto := tan(deg_to_rad(CAMPO_FOTO * 0.5))
	var largo := alto * MISURA_FOTO.x / MISURA_FOTO.y
	var vertici := PackedVector3Array()
	var foto := PackedVector2Array()
	var indici := PackedInt32Array()
	for j in PASSI.y + 1:
		for i in PASSI.x + 1:
			var uv := Vector2(float(i) / PASSI.x, float(j) / PASSI.y)
			var raggio := verso * Vector3((uv.x * 2.0 - 1.0) * largo, (1.0 - uv.y * 2.0) * alto, -1.0)
			var quanto := PARETE / Vector2(raggio.x, raggio.z).length()
			if raggio.y < 0.0:
				quanto = minf(quanto, -OCCHIO.y / raggio.y)
			vertici.append(OCCHIO + raggio * quanto)
			foto.append(uv)
	for j in PASSI.y:
		for i in PASSI.x:
			var a := j * (PASSI.x + 1) + i
			var b := a + PASSI.x + 1
			indici.append_array(PackedInt32Array([a, a + 1, b, a + 1, b + 1, b]))
	var dati := []
	dati.resize(Mesh.ARRAY_MAX)
	dati[Mesh.ARRAY_VERTEX] = vertici
	dati[Mesh.ARRAY_TEX_UV] = foto
	dati[Mesh.ARRAY_INDEX] = indici
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
	return mesh


## **La pedana**: un cuscino gonfio arancio dentro un tubo a strisce bianche e blu, come i bordi della
## PIAZZA. La pelle è quella dei gonfiabili: i colori dei vertici, col punto di luce verso il sole.
static func pedana() -> ArrayMesh:
	var getto := Giocattolo.Getto.new()
	var cuscino := PackedVector2Array([Vector2(1.14, 0.02), Vector2(1.12, 0.15), Vector2(1.0, 0.195),
			Vector2(0.8, 0.208), Vector2(0.4, ALTA_PEDANA), Vector2(0.0, ALTA_PEDANA)])
	var normali := PackedVector2Array([Vector2(1, 0), Vector2(0.8, 0.6), Vector2(0.35, 0.94),
			Vector2(0.12, 0.99), Vector2(0, 1), Vector2(0, 1)])
	getto.tornio(cuscino, normali, Giocattolo.ARANCIO, Transform3D(), 40)
	# La cucitura fra il cuscino e il tubo, più scura: è la piega che dà il gonfio.
	for v in getto.vertici.size():
		if v % cuscino.size() < 2:
			getto.colori[v] = Giocattolo.ARANCIO.darkened(0.35)
	var primo := getto.vertici.size()
	var strisce := 20
	for k in strisce:
		getto.tornio(Gonfiabile._anello(1.22, 0.125, 7), Gonfiabile._normali_anello(7),
				Giocattolo.BIANCO if k % 2 == 0 else Giocattolo.BLU, Giocattolo._su(0.125), 4, Color.BLACK, 0,
				TAU * k / strisce, TAU / strisce)
	Gonfiabile._lucido(getto, primo)
	return getto.mesh()
