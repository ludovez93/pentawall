class_name VestitoArena
extends RefCounted

## **Il vestito cotto della mappa di oggi** (tappa 18, passo 3): le stesse forme gonfie, gli stessi materiali e la stessa
## luce fatta sul PC della PIANA (`Vestito`), sulla pianta della palestra. Vale per SCONTRO, GARA e PALLA.
##
## **Come nasce**, tre passi in fila (`vesti_arena.sh`, in `ricerca-grezza/stato-2026-12-25/tappa18/attrezzi-oggi`):
## `tools/esporta_arena.gd` dice che cosa si deve vedere, Blender modella e illumina la mappa **tutta insieme** sul
## processore, `tools/monta_vestito.gd` scrive `arene/vestiti/palestra_<parte>.res`. Se si sposta un muro, una sponda o
## un oggetto si rifà il giro: `impronta` se ne accorge, e `prova_aspetto` diventa rosso.
##
## **Perché a parti.** La mappa è aperta e da ogni punto se ne vede mezza: la tabella di vista delle mappe a posti qui
## non spegnerebbe niente. La scheda però salta da sola i pezzi fuori dall'inquadratura, e per questo la mappa è divisa
## in sei zone, ognuna col suo pavimento e la sua immagine della luce, e le zone pesanti in due pezzi.
##
## Le parti di una modalità sola (`PALLA`: porte e cannoni; `GARA`: le aste) le mettono `Palle` e `Bandiere`, che le
## accendono e le spengono con sé.

## Le parti che si vedono sempre.
const PARTI := ["OCRA", "MATTONE", "SUDEST", "TRIBUNA", "PORTICO", "CATINO", "SPALTI", "FUORI"]
const MAPPA := Mappe.DI_SERIE

## **I colori delle ali**: pieno, chiaro (cuciture, cappelli), pavimento. Sono quelli che si riconoscono da sempre — ocra a
## nord, rosso a est, blu a ovest, viola sotto il ballatoio — coi toni della PIANA. L'ocra è ambra: l'arancio pieno è del
## dardo. Li legge chi modella (`tools/esporta_arena.gd`) e chi fa schizzare i pezzetti di gomma (`Scintille`).
const COLORI := {
	"ocra": [Color("f8a41f"), Color("ffe3b0"), Color("f4b860")],
	"mattone": [Color("ee3145"), Color("ffd0cb"), Color("f08a86")],
	"tribuna": [Color("2b62f5"), Color("cfe0ff"), Color("6e97f2")],
	"moquette": [Color("7b3de8"), Color("d9c2ff"), Color("9a80ea")],
}
## Di che parte è il pavimento di ogni zona della pianta, e di che colore è ogni parte.
const ZONE := {"catino": "CATINO", "ala ocra": "OCRA", "piattaforma dell'ocra": "OCRA", "passerella nord": "OCRA",
		"angolo nord-ovest": "OCRA", "galleria nord-ovest": "OCRA", "ala mattone": "MATTONE", "angolo nord-est": "MATTONE",
		"terrazza nord-est": "MATTONE", "scala nord-est": "MATTONE", "angolo sud-est": "SUDEST", "terrazza sud-est": "SUDEST",
		"passaggio largo sud-est": "SUDEST", "ala tribuna": "TRIBUNA", "angolo sud-ovest": "TRIBUNA", "terrazza sud-ovest": "TRIBUNA",
		"finestra sud-ovest": "TRIBUNA", "portico": "PORTICO", "ballatoio": "PORTICO"}
const TINTE := {"OCRA": "ocra", "MATTONE": "mattone", "SUDEST": "mattone", "TRIBUNA": "tribuna", "PORTICO": "moquette",
		"CATINO": "moquette"}

## I nomi delle ali, dipinti a terra dove si entra: il mezzo della scritta (x, z), quanto è alta, da che parte si legge.
const NOMI := {"OCRA": [4.6, -17.35, 1.7, 0.0], "TURBO": [17.6, 3.1, 1.7, 90.0], "TRIBUNA": [-18.4, -1.6, 1.7, 270.0],
		"PORTICO": [0.0, 16.75, 1.6, 180.0]}

## **Quei nomi non si vedono più** (tappa 20, C1): «OCRA» o «PORTICO» sono parole nostre, di lavorazione, e chi gioca le
## leggeva a terra senza sapere che cosa fossero. Le lettere sono pezzi del pavimento, chiari: finché non si ricuoce
## prendono il colore di quello che hanno intorno. Il cerchio e le righe del campo restano.
const LETTERE := {"OCRA": "OCRA", "MATTONE": "TURBO", "TRIBUNA": "TRIBUNA", "PORTICO": "PORTICO"}


static func _senza_nome(parte: String, superficie: Dictionary) -> Dictionary:
	if not LETTERE.has(parte):
		return superficie
	var n: Array = NOMI[LETTERE[parte]]
	# La scritta è alta `n[2]` e larga al massimo sei volte tanto; girata di un quarto, i lati si scambiano.
	var mezza := Vector2(float(n[2]) * 3.2, float(n[2]) * 0.62)
	if absf(fmod(float(n[3]), 180.0)) > 45.0:
		mezza = Vector2(mezza.y, mezza.x)
	var quanti := int(superficie["vertex_count"])
	var dove: PackedByteArray = superficie["vertex_data"]
	var tinte: PackedByteArray = (superficie["attribute_data"] as PackedByteArray).duplicate()
	var passo := tinte.size() / quanti
	# Nell'alfa c'è quanto si vede il tappeto: poco sui segni dipinti, di più sul pavimento (`TRAMA_SEGNI`, `TRAMA`).
	var dipinti := PackedInt32Array()
	var sotto := -1
	for i in quanti:
		if absf(dove.decode_float(i * 12) - float(n[0])) > mezza.x or absf(dove.decode_float(i * 12 + 8) - float(n[1])) > mezza.y:
			continue
		if tinte[i * passo + 3] < 120:
			dipinti.append(i)
		elif sotto < 0:
			sotto = i
	if dipinti.is_empty() or sotto < 0:
		push_warning("a terra non c'è il nome di %s: se il vestito è stato ricotto senza, `LETTERE` si toglie" % parte)
		return superficie
	for i in dipinti:
		for k in 4:
			tinte[i * passo + k] = tinte[sotto * passo + k]
	var senza := superficie.duplicate()
	senza["attribute_data"] = tinte
	return senza


## Il cubo sopra la vasca: dove sta, e la misura di uno schermo.
const CUBO := Vector3(0.0, 9.4, 0.0)
const CUBO_LATO := 5.2


static func veste(arena: Arena) -> void:
	Gonfiabile.oggetti(arena)
	await arena._respiro()
	var tribune := Node3D.new()
	tribune.name = "tribune"
	arena.add_child(tribune)
	var gente := {}
	for parte: String in PARTI:
		var v := _leggi(parte)
		# **Uno alla volta**, non tutti e poi in scena: chi cambia mappa mentre questa si prepara ferma il giro
		# qui dentro, e i pezzi già fatti ma non ancora in scena non li liberava nessuno (25/12/2026).
		for i in v.pezzi.size() if v != null else 0:
			var pezzo := _pezzo(parte, v, i)
			# Il pubblico e i festoni si muovono (`Tribune.muovi`): stanno sotto il loro nodo, col loro nome.
			var gruppo := String(pezzo.get_meta(&"parte"))
			if gruppo.begins_with("pubblico") or gruppo.begins_with("festone"):
				pezzo.name = gruppo
				var sue: Dictionary = pezzo.get_meta(&"persone")
				for posto: String in sue:
					gente[posto] = int(gente.get(posto, 0)) + int(sue[posto])
				if gruppo.begins_with("festone"):
					pezzo.transform = Tribune.filo(gruppo.trim_prefix("festone_").to_int())
				tribune.add_child(pezzo)
			else:
				arena.add_child(pezzo)
				if gruppo == "palloni":
					pezzo.name = gruppo
			await arena._respiro()
	tribune.set_meta("persone", gente)
	for lato: int in Tribune.LATI:
		_tabellone(tribune, lato)


## I pezzi di una parte, da mettere in scena. Un vestito cotto su un'altra pianta si mette lo stesso — meglio un
## muro storto che nessun muro — e lo si dice.
static func pezzi(parte: String) -> Array[MeshInstance3D]:
	var fuori: Array[MeshInstance3D] = []
	var v := _leggi(parte)
	for i in v.pezzi.size() if v != null else 0:
		fuori.append(_pezzo(parte, v, i))
	return fuori


static func _leggi(parte: String) -> Vestito:
	var dove := Vestito.percorso(MAPPA, parte)
	if not ResourceLoader.exists(dove):
		push_warning("manca il vestito di %s: %s (si cuoce con vesti_arena.sh)" % [parte, dove])
		return null
	return load(dove) as Vestito


static func _pezzo(parte: String, v: Vestito, i: int) -> MeshInstance3D:
	var dati := v.pezzi[i]
	var mesh := ArrayMesh.new()
	mesh.set("_surfaces", [_senza_nome(parte, dati["superficie"]) if dati["strato"] == "pavimento" else dati["superficie"]])
	var pezzo := MeshInstance3D.new()
	pezzo.name = ("%s %s %d" % [parte, dati["strato"], i]).to_lower().replace(" ", "_")
	pezzo.mesh = mesh
	pezzo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pezzo.add_to_group(Giocattolo.GRUPPO)
	pezzo.set_meta(&"parte", dati["gruppo"])
	if dati["strato"] == "pavimento":
		pezzo.material_override = Vestito._pavimento(MAPPA, parte)
	else:
		pezzo.material_override = Vestito._materiale(Vestito.FORME)
		if (dati["tratti"] as PackedInt32Array).size() > 0:
			pezzo.set_meta(Vestito.COTTO, dati)
	# «persone spalti 163»: quante figurine ci sono, e dove. Le ha contate chi le ha sedute.
	var persone := {}
	for nome in dati["nomi"] as PackedStringArray:
		if nome.begins_with("persone "):
			persone[nome.get_slice(" ", 1)] = int(persone.get(nome.get_slice(" ", 1), 0)) + nome.get_slice(" ", 2).to_int()
	pezzo.set_meta(&"persone", persone)
	return pezzo


# ------------------------------------------------------------------ le scritte, che cambiano giocando

## **I primi tre e i loro punti** sui due tabelloni delle tribune, come su quello dello STADIO della PIANA: tre nomi e
## una colonna sola coi punti. La cornice è cotta. Ci scrive `Tribune.scrivi`.
static func _tabellone(radice: Node3D, lato: int) -> void:
	var nodo := Node3D.new()
	nodo.name = "tabellone_%d" % lato
	nodo.transform = Tribune.schermo(lato)
	radice.add_child(nodo)
	var misura := Tribune.TABELLONE
	var alta := misura.y * 0.27
	var colori: Array[Color] = [Comandi.ORO, Comandi.ARGENTO, Color(0.92, 0.62, 0.38), Color(0.96, 0.95, 0.92)]
	for k in 4:
		var riga := _scritta(alta / 128.0 * 0.86, colori[k])
		riga.name = "riga_%d" % (k + 1) if k < 3 else "punti"
		riga.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if k < 3 else HORIZONTAL_ALIGNMENT_RIGHT
		riga.position = Vector3((misura.x * 0.5 - 1.1) * (-1.0 if k < 3 else 1.0), alta * (1 - k) if k < 3 else 0.0, 0.0)
		if k == 3:
			# Le tre righe dei punti alla stessa altezza dei tre nomi.
			riga.line_spacing = alta / riga.pixel_size - riga.font.get_height(riga.font_size)
		nodo.add_child(riga)


## **Il cubo sopra la vasca**: il tempo e chi comanda, su quattro lati. Il cubo è cotto, qui ci sono le otto scritte.
## Torna il nodo da passare a `Vestizione.aggiorna_tabellone`.
static func cubo(arena: Node3D) -> Node3D:
	var radice := Node3D.new()
	radice.name = "tabellone"
	radice.position = CUBO
	arena.add_child(radice)
	for giro in 4:
		var lato := Node3D.new()
		lato.rotation_degrees.y = 90.0 * giro
		radice.add_child(lato)
		for k in 2:
			var riga := _scritta(0.0070 if k == 0 else 0.0044, Color.WHITE if k == 0 else Color(0.80, 0.86, 1.0))
			riga.name = "riga_%d" % k
			riga.position = Vector3(0, 0.30 if k == 0 else -0.58, CUBO_LATO * 0.5 + 0.03)
			lato.add_child(riga)
	return radice


## Lo stesso materiale del numero dei dischi (`BersaglioBonus`): per il telefono non è uno shader nuovo.
static func _scritta(grande: float, colore: Color) -> Label3D:
	var riga := Label3D.new()
	riga.font = Vestizione.carattere_insegne()
	riga.font_size = 128
	riga.text = Tribune.LETTERE
	riga.pixel_size = grande
	riga.modulate = colore
	riga.outline_size = 0
	riga.shaded = false
	riga.double_sided = true
	riga.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	return riga


# ------------------------------------------------------------------ di che pianta è

## **L'impronta di quello che si vede**: muri, sponde, pavimenti, rampe, oggetti in campo, porte e aste, coi numeri al
## centimetro. Non quella del file della pianta: le altezze le decide `Apertura`, e gli oggetti li posa il caso di
## `Gonfiabile`. Se cambia, il vestito non è più di questa mappa.
static func impronta(arena: Arena) -> String:
	var pianta := arena.pianta()
	var righe := PackedStringArray()
	for m: Dictionary in pianta["muri"]:
		righe.append("%s %s %s %.2f %.2f %.1f %s" % [m["nome"], _due(m["centro"]), _due(m["misura"]), _tondo(m["quota"]),
				_tondo(m["alto"]), _tondo(m.get("giro", 0.0), 10.0), m["tinta"]])
	for s: Dictionary in pianta["sponde"]:
		righe.append("%s %s %.2f %s %.1f" % [s["nome"], _due(s["centro"]), _tondo(s["quota"]), _due(s["faccia"]), _tondo(s.get("giro", 0.0), 10.0)])
	for z: Dictionary in pianta["zone"]:
		righe.append("%.2f %s" % [_tondo(z["quota"]), " ".join((z["poligono"] as Array).map(_due))])
	for r: Dictionary in pianta["rampe"]:
		righe.append("%s %s %.2f %.2f %.2f" % [_due(r["da"]), _due(r["a"]), _tondo(r["larghezza"]), _tondo(r["quota_da"]), _tondo(r["quota_a"])])
	for o in Gonfiabile.in_campo:
		var posto: Transform3D = o["posto"]
		righe.append("%s %.2f %.2f %.1f" % [o["tipo"], _tondo(posto.origin.x), _tondo(posto.origin.z), _tondo(rad_to_deg(posto.basis.get_euler().y), 10.0)])
	righe.append(FileAccess.get_sha256(Palle.PERCORSO) + FileAccess.get_sha256(Bandiere.PERCORSO))
	return "\n".join(righe).sha256_text()


static func _due(p: Array) -> String:
	return "%.2f;%.2f" % [_tondo(p[0]), _tondo(p[1])]


## Arrotonda qui, e non nella scrittura: a metà strada (3,625) Windows sale e Linux scende, e l'impronta cotta sul PC su
## GitHub risultava di un'altra pianta (25/12/2026).
static func _tondo(numero: Variant, parti := 100.0) -> float:
	return roundf(float(numero) * parti) / parti


## Se un pavimento passa sopra un muro alla quota della sua cima: si guarda in quindici punti dell'impronta, sui pezzi
## dei pavimenti già ritagliati dalle rampe. Lì il disegno si ferma sotto il pavimento.
static func sotto_un_piano(arena: Arena, pianta: Dictionary, m: Dictionary, posto: Transform3D) -> bool:
	var cima := float(m["quota"]) + float(m["alto"])
	var meta := Vector3(float(m["misura"][0]) * 0.5 - 0.05, 0.0, float(m["misura"][1]) * 0.5 - 0.05)
	var zone: Array = pianta["zone"]
	for z in zone.size():
		if absf(float(zone[z]["quota"]) - cima) > 0.01:
			continue
		for pezzo: PackedVector2Array in arena.pezzi_della_zona(z):
			for fx in [-1.0, -0.5, 0.0, 0.5, 1.0]:
				for fz in [-1.0, 0.0, 1.0]:
					var punto := posto * Vector3(meta.x * fx, 0.0, meta.z * fz)
					if Geometry2D.is_point_in_polygon(Vector2(punto.x, punto.z), pezzo):
						return true
	return false
