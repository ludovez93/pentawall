class_name Visiera
extends RefCounted

## **I mattoni dell'interfaccia «La visiera»** (tappa 20, 26/12/2026). Qui stanno colori, caratteri, la
## sagoma e le immagini; si disegna con una `Penna`, i bottoni sono `BottoneVisiera`, il casco è
## `CascoVisiera`, e ogni schermata nuova estende `SchermataVisiera`.
##
## **Le misure sono in punti di uno schermo 874 × 402**, le stesse di `menu-2/misure-A.md`: di ogni scritta si
## dà la x e la riga di base, com'è scritto là, e la penna le porta sullo schermo vero. L'altezza è sempre
## 402; se lo schermo è più stretto o più largo cambia solo la larghezza (`largo`).

const LARGO := 874.0
const ALTO := 402.0

const FONDO := Color("0b0c10")
const BIANCO := Color("f4f2ec")
const TESTO := Color("e2e0d9")
const DESCRIZIONE := Color("c4c2be")
const SPENTA := Color("b4b2b0")
const CONTORNO := Color("8f8d8b")
const RIGA_SPENTA := Color("6b6864")
const SULL_ORO := Color("14110a")
const GOMMA := Color("08080a")
## Il fondo di quello che dice come va in partita, e non è di nessuna squadra: la vita, il segno di dove si combatte.
const NAVY := Color("0f1b3d")
## **L'unico colore acceso**: vuol dire «scelto» o «tocca qui».
const ORO := Color("ffbe1f")

## Gli stili delle scritte: peso, larghezza, quanto si stringono le lettere e quanto si allarga lo spazio
## fra le parole, in parti del corpo. Il titolo in maiuscolo ha lo spazio un poco più largo: a quello di serie si
## leggeva «TIHA COLPITO», a 0,12 «HAI  VINTO!».
const S_TITOLO := {"peso": 900, "largo": 125, "lettere": -0.02, "parole": 0.05}
const S_SCELTA := {"peso": 750, "largo": 112, "lettere": -0.025, "parole": 0.03}
const S_VOCE := {"peso": 550, "largo": 108, "lettere": -0.01, "parole": 0.02}
const S_NOME := {"peso": 720, "largo": 112, "lettere": -0.01, "parole": 0.03}
const S_PICCOLA := {"peso": 620, "largo": 100, "lettere": 0.0, "parole": 0.0}
const S_FORTE := {"peso": 760, "largo": 100, "lettere": 0.0, "parole": 0.0}
const S_DESCRIZIONE := {"peso": 480, "largo": 100, "lettere": 0.0, "parole": 0.0}

## Il titolo di una voce, e la parola d'oro in alto a destra.
const S_TITOLETTO := {"peso": 740, "largo": 112, "lettere": -0.01, "parole": 0.03}
const S_DI_FIANCO := {"peso": 740, "largo": 108, "lettere": 0.0, "parole": 0.0}

const CARATTERE := "res://assets/visiera/VisieraSans.ttf"
const IMMAGINI := "res://assets/visiera/%s.webp"
## I caschi grandi dei quattro in più del castello grande: nel suo pacchetto, e compressi come le sue fotografie. Con quelli di sempre in campo ce ne sono nove
## insieme, e aperti erano altri dodici megabyte (29/12/2026).
const COMPRESSE := "res://assets/castello24/castellone/%s.res"
const PESO := 0x77676874       ## «wght», come lo vuole il motore
const LARGHEZZA := 0x77647468  ## «wdth»

## La visiera di tre quarti, in un riquadro di 372 × 82: tonda verso il perno, tagliata verso il naso.
const RIQUADRO := Vector2(372, 82)
const VIA := [Vector2(5, 47),
	[Vector2(4, 27), Vector2(18, 14), Vector2(52, 10.5)], [Vector2(120, 4), Vector2(262, 3.5), Vector2(343, 7.5)],
	[Vector2(358, 8.3), Vector2(366.5, 14), Vector2(366, 27)], [Vector2(364.7, 38.7), Vector2(363.3, 50.3), Vector2(362, 62)],
	[Vector2(361, 72), Vector2(355, 76.5), Vector2(343, 77)], [Vector2(262, 79.5), Vector2(128, 79.5), Vector2(58, 75.5)],
	[Vector2(22, 73), Vector2(6, 66), Vector2(5, 47)]]

## Dove il nome del gioco si divide in due, attorno alle sbarre (`SegniVisiera.marchio`).
const STACCO_DEL_NOME := 5

static var _base: Font = null
static var _caratteri := {}
static var _immagini := {}
static var _sagoma := PackedVector2Array()


## **Il nome del gioco sta scritto in un posto solo**, `project.godot`: qui si legge. È provvisorio, e il giorno che
## cambia si cambia là (e `STACCO_DEL_NOME`).
static func nome() -> String:
	return String(ProjectSettings.get_setting("application/config/name"))


# ------------------------------------------------------------------ misure

## Quanti punti dello schermo vale un punto del disegno.
static func unita(schermo: Vector2) -> float:
	return schermo.y / ALTO


## Quanto è largo lo schermo, in punti del disegno (874 sull'iPhone).
static func largo(schermo: Vector2) -> float:
	return schermo.x / unita(schermo)


# ------------------------------------------------------------------ caratteri

## Il carattere di uno stile, per un corpo in punti dello schermo: lo stringere delle lettere dipende da lui.
static func carattere(stile: Dictionary, corpo: int) -> Font:
	var lettere := int(round(float(stile["lettere"]) * corpo))
	var parole := int(round(float(stile["parole"]) * corpo))
	var chiave := "%d %d %d %d" % [stile["peso"], stile["largo"], lettere, parole]
	if not _caratteri.has(chiave):
		if _base == null:
			_base = load(CARATTERE) if ResourceLoader.exists(CARATTERE) else ThemeDB.fallback_font
		var fatto := FontVariation.new()
		fatto.base_font = _base
		fatto.variation_opentype = {PESO: stile["peso"], LARGHEZZA: stile["largo"]}
		fatto.spacing_glyph = lettere
		fatto.spacing_space = parole
		_caratteri[chiave] = fatto
	return _caratteri[chiave]


# ------------------------------------------------------------------ la sagoma

## La sagoma larga e alta quanto serve, coi suoi punti già al posto giusto.
static func sagoma(posto: Rect2) -> PackedVector2Array:
	if _sagoma.is_empty():
		var da: Vector2 = VIA[0]
		for i in range(1, VIA.size()):
			var tratto: Array = VIA[i]
			for k in 10:
				_sagoma.append(da.bezier_interpolate(tratto[0], tratto[1], tratto[2], float(k) / 10.0) / RIQUADRO)
			da = tratto[2]
	var fuori := PackedVector2Array()
	for p in _sagoma:
		fuori.append(posto.position + p * posto.size)
	return fuori


# ------------------------------------------------------------------ immagini

## Un'immagine della Visiera per nome («casco_paese»), letta una volta; niente se non c'è.
static func immagine(nome: String) -> Texture2D:
	if not _immagini.has(nome):
		var percorso := IMMAGINI % nome
		var compressa := COMPRESSE % nome
		if ResourceLoader.exists(percorso):
			_immagini[nome] = load(percorso)
		elif ResourceLoader.exists(compressa):
			_immagini[nome] = ImageTexture.create_from_image(Superfici.apri((load(compressa) as Superfici).strati[0]))
		else:
			_immagini[nome] = null
	return _immagini[nome]


## Entrando in partita le immagini delle altre mappe non servono più, e il telefono ne tiene la memoria.
static func tieni_solo(mappa: String) -> void:
	for nome_ in _immagini.keys():
		if String(nome_).begins_with("schiera_"):
			_immagini.erase(nome_)
		for m in Mappe.elenco:
			if String(m["chiave"]) != mappa and String(nome_).ends_with("_" + String(m["chiave"])):
				_immagini.erase(nome_)


## Quella della mappa, o quella della mappa di serie se per questa non è stata ancora fatta.
static func della_mappa(cosa: String, mappa: String) -> Texture2D:
	var sua := immagine("%s_%s" % [cosa, mappa])
	return sua if sua != null else immagine("%s_%s" % [cosa, Mappe.DI_SERIE])
