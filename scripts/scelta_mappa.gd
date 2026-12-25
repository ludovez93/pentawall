class_name SceltaMappa
extends Control

## **La scelta della mappa** (tappa 18, passo 6): si apre toccando la carta accanto a GIOCA, copre la Home e
## mostra tutte le mappe insieme, ognuna con la sua foto. Un tocco su una la sceglie e chiude; CHIUDI, o un
## tocco fuori dalle carte, lascia quella di prima.

signal scelta(chiave: String)
signal chiusa

const DURATA := 0.16
const FRA := 26.0
const ALTE := 440.0
const CIMA := 158.0
## **Da quattro mappe in su, due righe** (tappa 18, passo 8): in una sola, con quattro mappe la carta era larga
## duecento punti e i nomi si finivano addosso. Le due righe stanno nell'altezza che lascia libera la barra
## dell'iPhone in basso.
const IN_UNA_RIGA := 3
const ALTE_IN_DUE := 246.0
const FRA_LE_RIGHE := 24.0

var _carte: Array[CartaMappa] = []
var _aperta := false


## `margine`: la fascia sicura ai due lati.
func apri(margine: float) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var velo := ColorRect.new()
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo.color = Color(Comandi.NAVY, 0.78)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(velo)

	var titolo := Label.new()
	titolo.text = "SCEGLI LA MAPPA"
	titolo.position = Vector2(margine, 44)
	titolo.add_theme_font_override("font", Comandi.carattere_titolo())
	titolo.add_theme_font_size_override("font_size", 72)
	titolo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(titolo)

	var pronte := Mappe.pronte()
	var righe := 1 if pronte.size() <= IN_UNA_RIGA else 2
	var per_riga := ceili(pronte.size() / float(righe))
	var alte := ALTE if righe == 1 else ALTE_IN_DUE
	# Le carte pendono: la prima sporge a sinistra in basso, l'ultima a destra in alto.
	var sporge := alte * 0.5 * Comandi.OBLIQUO
	var largo := size.x - 2.0 * (margine + sporge)
	var una := minf((largo - FRA * (per_riga - 1)) / per_riga, 560.0)
	for i in pronte.size():
		var mappa := pronte[i]
		# In mezzo anche la riga che non è piena.
		var quante := mini(per_riga, pronte.size() - i / per_riga * per_riga)
		var x := margine + sporge + (largo - una * quante - FRA * (quante - 1)) * 0.5
		var carta := CartaMappa.new(Vector2(una, alte), 88 if righe == 1 else 64, 30 if righe == 1 else 25)
		var sua := mappa == Mappe.scelta()
		carta.mostra(mappa, "SCELTA" if sua else "", sua)
		carta.position = Vector2(x + i % per_riga * (una + FRA), CIMA + i / per_riga * (alte + FRA_LE_RIGHE))
		carta.pressed.connect(func() -> void: _tocca(mappa))
		add_child(carta)
		_carte.append(carta)

	var chiudi := Button.new()
	chiudi.text = "CHIUDI"
	chiudi.custom_minimum_size = Vector2(190, 76)
	chiudi.position = Vector2(size.x - margine - 200, 44)
	chiudi.add_theme_font_override("font", Comandi.carattere_titolo())
	chiudi.add_theme_font_size_override("font_size", 36)
	for stato in ["normal", "hover", "focus", "pressed"]:
		chiudi.add_theme_stylebox_override(stato, Comandi.lamella(Comandi.NAVY_CHIARO, 1.0))
	chiudi.pressed.connect(func() -> void: _tocca(""))
	add_child(chiudi)

	_aperta = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, DURATA)


func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.pressed:
		_tocca("")


func carte() -> Array[CartaMappa]:
	return _carte


## Un tocco solo conta: mentre svanisce, la scelta non sente più niente.
func _tocca(mappa: String) -> void:
	if not _aperta:
		return
	_aperta = false
	Suoni.tocco()
	if mappa != "":
		scelta.emit(mappa)
	chiusa.emit()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var via := create_tween()
	via.tween_property(self, "modulate:a", 0.0, DURATA)
	via.tween_callback(queue_free)
