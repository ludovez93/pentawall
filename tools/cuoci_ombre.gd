extends SceneTree

## Cuoce le ombre dei pavimenti del PARCO GONFIABILE (tappa 16, blocco B): per ogni punto,
## quanto sole arriva (quattro raggi verso il sole, appena sparsi) e quanto cielo (dodici
## raggi, fino a tre metri e mezzo). Una volta sola, sul PC: `assets/giocattolo/ombre.png`,
## rosso i piani a terra e il catino, verde i piani alti.
## **Va rilanciato quando cambia la pianta o un oggetto in campo** (`prova_aspetto` se ne
## accorge). Si divide in bande, una per processo, e poi si cuciono:
##   godot --headless --path . -s tools/cuoci_ombre.gd -- 0 3   (e 1 3, 2 3, insieme)
##   godot --headless --path . -s tools/cuoci_ombre.gd -- cuci 3
##   godot --headless --path . --import

const LATO := 1024
const METRI := Gonfiabile.OMBRE_METRI
const FUORI := Gonfiabile.OMBRE
const BANDA := "res://scatti/ombre-banda-%d.png"
const SOLE_LARGO := 0.045
const CIELO_LUNGO := 3.5


func _initialize() -> void:
	var argomenti := OS.get_cmdline_user_args()
	if argomenti.size() == 2 and argomenti[0] == "cuci":
		_cuci(int(argomenti[1]))
	elif argomenti.size() == 2:
		_lavora(int(argomenti[0]), int(argomenti[1]))
	else:
		_lavora(0, 1)


func _cuci(quante: int) -> void:
	var tutta := Image.create(LATO, LATO, false, Image.FORMAT_RGB8)
	for b in quante:
		var righe := _righe(b, quante)
		var pezzo := Image.load_from_file(BANDA % b)
		tutta.blit_rect(pezzo, Rect2i(0, righe.x, LATO, righe.y - righe.x), Vector2i(0, righe.x))
	tutta.save_png(FUORI)
	print("cucite ", quante, " bande in ", FUORI)
	quit()


func _righe(quale: int, quante: int) -> Vector2i:
	return Vector2i(LATO * quale / quante, LATO * (quale + 1) / quante)


func _lavora(quale: int, quante: int) -> void:
	# Senza `scegli`: scriverebbe la variante nelle preferenze del PC.
	Aspetto._scelta = Aspetto.GONFIABILE
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	for i in 6:
		await physics_frame
	var inizio := Time.get_ticks_msec()
	var righe := _righe(quale, quante)
	var spazio := arena.get_world_3d().direct_space_state
	var zone: Array = arena.pianta()["zone"]
	var contorni: Array[PackedVector2Array] = []
	for z in zone:
		contorni.append(Apertura._contorno(z["poligono"]))
	var sole := Gonfiabile.VERSO_IL_SOLE.normalized()
	var a := sole.cross(Vector3.UP).normalized()
	var b := a.cross(sole)
	var verso_sole: Array[Vector3] = []
	for k in 4:
		var t := TAU * (k + 0.5) / 4.0
		verso_sole.append((sole + (a * cos(t) + b * sin(t)) * SOLE_LARGO).normalized() * 40.0)
	var verso_cielo: Array[Vector3] = []
	for k in 12:
		var h := sqrt((k + 0.5) / 12.0)
		var t := k * 2.39996
		verso_cielo.append(Vector3(cos(t) * h, sqrt(1.0 - h * h), sin(t) * h) * CIELO_LUNGO)
	var q := PhysicsRayQueryParameters3D.new()
	q.collision_mask = Strati.SOLIDO
	q.hit_from_inside = true
	var immagine := Image.create(LATO, LATO, false, Image.FORMAT_RGB8)
	immagine.fill(Color.WHITE)
	var meta := LATO / 2
	for strato in 2:
		var cielo := PackedFloat32Array()
		cielo.resize(meta * meta)
		cielo.fill(1.0)
		for passata in 2:
			# Il cielo si calcola su una griglia larga il doppio, con una riga di margine
			# sopra e sotto la banda: serve a sfumarlo.
			var n := meta if passata == 0 else LATO
			var da := maxi(righe.x / 2 - 2, 0) if passata == 0 else righe.x
			var fino := mini(righe.y / 2 + 3, meta) if passata == 0 else righe.y
			for iy in range(da, fino):
				for ix in n:
					var p := Vector2((ix + 0.5) / n - 0.5, (iy + 0.5) / n - 0.5) * METRI
					var quota := NAN
					for z in contorni.size():
						var qz := float(zone[z]["quota"])
						if (qz > 0.5) == (strato == 1) and Geometry2D.is_point_in_polygon(p, contorni[z]):
							quota = qz
					if is_nan(quota):
						continue
					q.from = Vector3(p.x, quota + 0.03, p.y)
					if passata == 0:
						var chiuso := 0.0
						for v in verso_cielo:
							q.to = q.from + v
							var tocco := spazio.intersect_ray(q)
							if not tocco.is_empty():
								chiuso += 1.0 - q.from.distance_to(tocco["position"]) / CIELO_LUNGO
						cielo[iy * n + ix] = 1.0 - chiuso / 12.0
						continue
					var luce := 0.0
					for v in verso_sole:
						q.to = q.from + v
						if spazio.intersect_ray(q).is_empty():
							luce += 0.25
					# Il cielo si legge sfumato fra quattro punti della griglia larga.
					var fx := (ix + 0.5) * 0.5 - 0.5
					var fy := (iy + 0.5) * 0.5 - 0.5
					var x0 := clampi(floori(fx), 0, meta - 2)
					var y0 := clampi(floori(fy), 0, meta - 2)
					var ao := lerpf(
							lerpf(cielo[y0 * meta + x0], cielo[y0 * meta + x0 + 1], clampf(fx - x0, 0, 1)),
							lerpf(cielo[(y0 + 1) * meta + x0], cielo[(y0 + 1) * meta + x0 + 1], clampf(fx - x0, 0, 1)),
							clampf(fy - y0, 0, 1))
					var tutto := (0.42 + 0.58 * luce) * lerpf(0.25, 1.0, ao)
					var gia := immagine.get_pixel(ix, iy)
					if strato == 0:
						gia.r = tutto
					else:
						gia.g = tutto
					immagine.set_pixel(ix, iy, gia)
	immagine.save_png(BANDA % quale if quante > 1 else FUORI)
	print("banda ", quale, " di ", quante, " cotta in ", Time.get_ticks_msec() - inizio, " ms")
	quit()
