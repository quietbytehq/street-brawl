extends Node2D
## Ambient life (rain, steam, embers, dust, neon flicker, lightning) plus hit sparks, bolts and debris.

var stage
var drops: Array = []
var motes: Array = []
var debris: Array = []
var glows: Array = []
var steams: Array = []
var flash := 0.0
var next_flash := 4.0
var last := 0.0

func _ready() -> void:
	var f: Array = stage.def.fx
	if f.has("rain"):
		for i in 150:
			drops.append(Vector2(randf() * (G.W + 300.0), randf() * G.H))
	var n_motes := (40 if f.has("embers") else 0) + (30 if f.has("dust") else 0)
	for i in n_motes:
		motes.append({"p": Vector2(randf() * G.W, randf() * G.H), "ember": f.has("embers") and i < 40, "s": randf_range(0.5, 1.5), "ph": randf() * TAU})
	if f.has("flicker"):
		for i in int(stage.length / 420.0):
			glows.append({"x": i * 420.0 + randf_range(60.0, 360.0), "y": randf_range(90.0, 330.0), "c": [Color(1.0, 0.25, 0.8), Color(0.2, 0.9, 1.0), Color(1.0, 0.6, 0.15)].pick_random(), "ph": randf() * 10.0, "r": randf_range(70.0, 130.0)})
	if f.has("steam"):
		for i in int(stage.length / 600.0):
			steams.append({"x": i * 600.0 + randf_range(100.0, 500.0), "y": randf_range(380.0, 450.0), "ph": randf() * 10.0})

func burst(at: Vector2, kind: String) -> void:
	var col := {"drum": Color(0.55, 0.22, 0.12), "crate": Color(0.6, 0.42, 0.22), "trashcan": Color(0.6, 0.62, 0.66), "tyres": Color(0.12, 0.12, 0.13), "vending": Color(0.8, 0.8, 0.78), "phonebooth": Color(0.5, 0.55, 0.6)}
	for i in 16:
		debris.append({"p": at, "v": Vector2(randf_range(-320.0, 320.0), randf_range(-620.0, -180.0)), "t": 0.0, "c": col.get(kind, Color.GRAY).lightened(randf() * 0.25), "s": randf_range(6.0, 16.0), "r": randf() * TAU})

func _draw() -> void:
	var t: float = stage.time
	var dt := clampf(t - last, 0.0, 0.05)
	last = t
	var cam: float = stage.cam_x
	# neon flicker pools on the walls
	for g in glows:
		var x: float = g.x - cam
		if x < -200.0 or x > G.W + 200.0: continue
		var k := 0.5 + 0.5 * sin(t * 2.3 + g.ph)
		if fmod(t + g.ph, 5.0) < 0.25: k *= 0.2 + 0.8 * float(int(t * 30.0) % 2)
		var c: Color = g.c
		for j in 4:
			draw_circle(Vector2(x, g.y), g.r * (1.0 - j * 0.22), Color(c.r, c.g, c.b, 0.035 * k))
	# steam vents
	for s in steams:
		var x: float = s.x - cam
		if x < -100.0 or x > G.W + 100.0: continue
		for j in 7:
			var k := fmod(t * 0.35 + s.ph + j / 7.0, 1.0)
			draw_circle(Vector2(x + sin(k * 6.0 + j) * 18.0, s.y - k * 190.0), 14.0 + k * 34.0, Color(0.8, 0.9, 0.95, 0.10 * (1.0 - k)))
	# debris from broken props (world space)
	for p in debris:
		p.t += dt
		p.v.y += 1500.0 * dt
		p.p += p.v * dt
		draw_set_transform(Vector2(p.p.x - cam, p.p.y), p.r + p.t * 9.0, Vector2.ONE)
		draw_rect(Rect2(-p.s * 0.5, -p.s * 0.5, p.s, p.s * 0.7), Color(p.c.r, p.c.g, p.c.b, clampf(1.4 - p.t * 1.6, 0.0, 1.0)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	debris = debris.filter(func(p): return p.t < 0.9)
	# crossbow bolts
	for b in stage.bolts:
		var q := Vector2(b.p.x - cam, b.p.y - 150.0)
		draw_line(q, q - Vector2(b.dir * 46.0, 0), Color(0.95, 0.9, 0.7), 4.0)
		draw_line(q, q - Vector2(b.dir * 14.0, 0), Color(1, 1, 1), 6.0)
	# hit sparks
	for s in stage.sparks:
		var k: float = s.t / 0.18
		var q := Vector2(s.p.x - cam, s.p.y)
		for j in 8:
			var a := j * TAU / 8.0 + 0.3
			var dir := Vector2(cos(a), sin(a))
			draw_line(q + dir * (8.0 + 40.0 * k), q + dir * (26.0 + 64.0 * k), Color(1.0, 0.95 - k * 0.4, 0.5, 1.0 - k), 5.0 * (1.0 - k) + 1.0)
		draw_circle(q, 16.0 * (1.0 - k), Color(1, 1, 0.85, 0.9 * (1.0 - k)))
	# comic impact words inside a jagged burst
	for w in stage.words:
		var k: float = w.t / 0.55
		var pop := 1.0 + 0.5 * sin(minf(k * 4.0, 1.0) * PI) * (1.0 - minf(k * 2.0, 1.0)) if k < 0.5 else 1.0
		var grow := minf(w.t / 0.07, 1.0) * pop * (1.25 if w.big else 0.95)
		var a := clampf((1.0 - k) * 3.0, 0.0, 1.0)
		var q := Vector2(w.p.x - cam, w.p.y - 40.0 * k)
		draw_set_transform(q, w.r, Vector2(grow, grow))
		var n: int = w.s.length()
		var rx := 34.0 + n * 13.0
		var star := PackedVector2Array()
		var edge := PackedVector2Array()
		for j in 20:
			var ang := j * TAU / 20.0
			var rr := 1.0 if j % 2 == 0 else 0.68
			star.append(Vector2(cos(ang) * rx * rr, sin(ang) * 46.0 * rr))
			edge.append(Vector2(cos(ang) * (rx + 7.0) * rr, sin(ang) * 53.0 * rr))
		draw_colored_polygon(edge, Color(0.05, 0.02, 0.08, a))
		draw_colored_polygon(star, Color(w.c.r, w.c.g, w.c.b, a))
		G.text(self, w.s, Vector2(-300, 17), 46, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, 600, 8)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# embers and dust
	for m in motes:
		if m.ember:
			m.p += Vector2(sin(t * 1.3 + m.ph) * 22.0, -46.0 * m.s) * dt
			if m.p.y < -10.0: m.p = Vector2(randf() * G.W, G.H + 10.0)
			draw_circle(m.p, 2.2 * m.s, Color(1.0, 0.55, 0.15, 0.55 + 0.35 * sin(t * 5.0 + m.ph)))
		else:
			m.p += Vector2(14.0 * m.s, sin(t * 0.8 + m.ph) * 6.0) * dt
			if m.p.x > G.W + 10.0: m.p.x = -10.0
			draw_circle(m.p, 1.8 * m.s, Color(0.9, 0.95, 1.0, 0.16))
	# rain
	for i in drops.size():
		var p: Vector2 = drops[i] + Vector2(-260.0, 980.0) * dt
		if p.y > G.H:
			p = Vector2(randf() * (G.W + 300.0), -20.0)
		drops[i] = p
		draw_line(p, p + Vector2(-6.0, 22.0), Color(0.7, 0.85, 1.0, 0.28), 1.5)
	# lightning
	if stage.def.fx.has("storm"):
		next_flash -= dt
		if next_flash <= 0.0:
			next_flash = randf_range(5.0, 11.0)
			flash = 0.45
			G.sfx("thunder", 1.0, -3.0)
	if flash > 0.0:
		flash -= dt
		draw_rect(Rect2(0, 0, G.W, G.H), Color(0.85, 0.9, 1.0, 0.5 * flash / 0.45 * (0.5 + 0.5 * float(int(flash * 40.0) % 2))))
