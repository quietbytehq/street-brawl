extends Control
## Splash, hero select, story, game over and ending screens.

signal picked(what: String)

var mode := "splash"
var t := 0.0
var sel := 0
var sel_t := 0.0        # time since the highlighted hero last changed
var menu_i := 0
var opt_i := 0
var n_players := 1
var picking := 0        # which player is choosing a hero
var picks: Array = []
const MENU := ["1 PLAYER", "2 PLAYERS", "OPTIONS", "HIGH SCORES", "QUIT"]
const OPTS := ["MUSIC", "SOUND FX", "VOICES", "FULLSCREEN", "DIFFICULTY", "BACK"]

func show_mode(m: String) -> void:
	mode = m
	t = 0.0
	sel_t = 0.0
	if m == "select":
		picking = 0
		picks = []
	G.music("" if m == "over" else "title")
	visible = true
	queue_redraw()

func _process(delta: float) -> void:
	if not visible:
		return
	t += delta
	sel_t += delta
	queue_redraw()
	if t < 0.4:
		return
	if mode == "select":
		if Input.is_action_just_pressed("left"):
			sel = (sel + 2) % 3
			sel_t = 0.0
			G.sfx("select")
		elif Input.is_action_just_pressed("right"):
			sel = (sel + 1) % 3
			sel_t = 0.0
			G.sfx("select")
	var ok := Input.is_action_just_pressed("start") or Input.is_action_just_pressed("attack")
	var back := Input.is_action_just_pressed("pause")
	var dy := int(Input.is_action_just_pressed("down")) - int(Input.is_action_just_pressed("up"))
	var dx := int(Input.is_action_just_pressed("right")) - int(Input.is_action_just_pressed("left"))
	if mode == "menu":
		if dy != 0:
			menu_i = (menu_i + dy + MENU.size()) % MENU.size()
			G.sfx("select")
		if ok:
			G.sfx("start")
			match menu_i:
				0, 1:
					n_players = menu_i + 1
					picked.emit("menu")
				2: show_mode("options")
				3: show_mode("scores")
				4: get_tree().quit()
		return
	if mode == "options":
		if dy != 0:
			opt_i = (opt_i + dy + OPTS.size()) % OPTS.size()
			G.sfx("select")
		if dx != 0 or (ok and opt_i in [3, 4]):
			var step := dx if dx != 0 else 1
			match opt_i:
				0: G.vol_music = clampf(snappedf(G.vol_music + step * 0.1, 0.1), 0.0, 1.0)
				1: G.vol_sfx = clampf(snappedf(G.vol_sfx + step * 0.1, 0.1), 0.0, 1.0)
				2: G.vol_voice = clampf(snappedf(G.vol_voice + step * 0.1, 0.1), 0.0, 1.0)
				3: G.fullscreen = not G.fullscreen
				4: G.difficulty = (G.difficulty + step + 3) % 3
			G.apply_settings()
			G.save_settings()
			G.sfx("hit1" if opt_i == 1 else "select")
			if opt_i == 2:
				G.voice("travis_pick", true)
		if back or (ok and opt_i == 5):
			show_mode("menu")
		return
	if mode == "scores":
		if ok or back:
			show_mode("menu")
		return
	if back and mode in ["select", "story", "over"]:
		show_mode("menu")
		return
	if ok:
		G.sfx("start")
		if mode == "select":
			picks.append(G.HERO_IDS[sel])
			G.voice(G.HERO_IDS[sel] + "_pick", true)
			if picks.size() < n_players:
				picking = picks.size()        # player 2's turn to choose
				sel = (sel + 1) % 3
				sel_t = 0.0
				return
			G.heroes = picks.duplicate()
		picked.emit(mode)

func _title(y: float, a := 1.0, base := 590.0) -> void:
	var logo := G.tex("ui/logo.png")
	if logo != null:
		var w := base * (1.0 + 0.012 * sin(t * 2.4))
		var h := w * logo.get_height() / logo.get_width()
		draw_texture_rect(logo, Rect2((G.W - w) * 0.5, y - h, w, h), false, Color(1, 1, 1, a))
		return
	draw_set_transform(Vector2(G.W * 0.5, y), -0.05, Vector2(1.0, 1.0))
	G.text(self, "STREET", Vector2(-640 + 8, -78 + 8), 120, Color(0.75, 0.05, 0.3, a), HORIZONTAL_ALIGNMENT_CENTER, G.W, 0)
	G.text(self, "STREET", Vector2(-640, -78), 120, Color(1.0, 0.82, 0.1, a), HORIZONTAL_ALIGNMENT_CENTER, G.W, 18)
	G.text(self, "BRAWL", Vector2(-640 + 8, 44 + 8), 168, Color(0.75, 0.05, 0.3, a), HORIZONTAL_ALIGNMENT_CENTER, G.W, 0)
	G.text(self, "BRAWL", Vector2(-640, 44), 168, Color(1.0, 0.45, 0.08, a), HORIZONTAL_ALIGNMENT_CENTER, G.W, 22)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw() -> void:
	_draw_mode()
	G.caption(self, 96.0)

func _draw_mode() -> void:
	match mode:
		"splash": _splash()
		"menu": _menu()
		"options": _options()
		"scores": _scores()
		"select": _select()
		"story": _story()
		"over": _over()
		"ending": _ending()

func _splash() -> void:
	var tx := G.tex("ui/splash.jpg")
	var k := 1.06 - 0.06 * minf(t / 6.0, 1.0)      # slow push-out
	var sz := Vector2(G.W, G.H) * k
	draw_texture_rect(tx, Rect2((Vector2(G.W, G.H) - sz) * 0.5, sz), false)
	draw_rect(Rect2(0, 0, G.W, G.H), Color(1, 1, 1, clampf(0.9 - t * 2.0, 0.0, 1.0)))
	for i in 6:
		draw_rect(Rect2(0, G.H - 60 * (i + 1), G.W, 60), Color(0, 0, 0, 0.5 - i * 0.08))
	var drop := clampf((t - 0.5) * 2.2, 0.0, 1.0)
	var ease := 1.0 - pow(1.0 - drop, 3.0)
	_title(G.H - 62 + (1.0 - ease) * -620.0, drop)
	if drop >= 1.0 and t < 1.25:
		draw_rect(Rect2(0, 0, G.W, G.H), Color(1, 1, 1, (1.25 - t) * 2.0))      # impact flash as the logo lands
	if t > 1.5:
		G.text(self, "PRESS ENTER", Vector2(0, G.H - 22), 40, Color(1.0, 0.95, 0.6, 0.55 + 0.45 * sin(t * 5.0)), HORIZONTAL_ALIGNMENT_CENTER, G.W, 8)

func _backdrop(dim: float) -> void:
	draw_texture_rect(G.tex("ui/splash.jpg"), Rect2(0, 0, G.W, G.H), false, Color(dim, dim, dim * 1.2))
	for i in 7:
		var x := fposmod(i * 260.0 + t * 120.0, G.W + 500.0) - 300.0
		draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + 70, 0), Vector2(x - 190, G.H), Vector2(x - 260, G.H)]), Color(1.0, 0.4, 0.8, 0.04))

func _menu() -> void:
	_backdrop(0.3)
	_title(268.0, 1.0, 470.0)
	for i in MENU.size():
		var on := i == menu_i
		var y := 330.0 + i * 68.0
		if on:
			var w := 420.0 + 14.0 * sin(t * 6.0)
			draw_colored_polygon(PackedVector2Array([Vector2(640 - w * 0.5 + 18, y - 46), Vector2(640 + w * 0.5 + 18, y - 46), Vector2(640 + w * 0.5 - 18, y + 14), Vector2(640 - w * 0.5 - 18, y + 14)]), Color(0.9, 0.2, 0.35, 0.85))
		G.text(self, MENU[i], Vector2(0, y), 54 if on else 44, Color(1.0, 0.92, 0.3) if on else Color(0.75, 0.75, 0.85), HORIZONTAL_ALIGNMENT_CENTER, G.W, 8)
	G.text(self, "UP / DOWN to choose     ENTER to select", Vector2(0, 700), 20, Color(0.6, 0.95, 1.0), HORIZONTAL_ALIGNMENT_CENTER, G.W)

func _options() -> void:
	_backdrop(0.2)
	G.text(self, "OPTIONS", Vector2(0, 110), 88, Color(1.0, 0.86, 0.15), HORIZONTAL_ALIGNMENT_CENTER, G.W, 12)
	var vals := [G.vol_music, G.vol_sfx, G.vol_voice]
	for i in OPTS.size():
		var on := i == opt_i
		var y := 210.0 + i * 76.0
		if on:
			draw_rect(Rect2(250, y - 44, 780, 60), Color(0.9, 0.2, 0.35, 0.5))
		G.text(self, OPTS[i], Vector2(280, y), 44, Color(1.0, 0.92, 0.3) if on else Color(0.8, 0.8, 0.88), HORIZONTAL_ALIGNMENT_LEFT, -1, 7)
		if i < 3:
			for q in 10:
				draw_rect(Rect2(640 + q * 36, y - 30, 28, 30), Color(1.0, 0.6, 0.1) if q < int(round(vals[i] * 10.0)) else Color(0.18, 0.19, 0.28))
		elif i == 3:
			G.text(self, "ON" if G.fullscreen else "OFF", Vector2(640, y), 44, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1, 7)
		elif i == 4:
			G.text(self, "<  %s  >" % G.DIFF_NAMES[G.difficulty], Vector2(640, y), 44, [Color(0.5, 1.0, 0.6), Color.WHITE, Color(1.0, 0.4, 0.3)][G.difficulty], HORIZONTAL_ALIGNMENT_LEFT, -1, 7)
	G.text(self, ["More lives, softer enemies.", "The way it was meant to be played.", "Fewer lives, tougher and harder-hitting enemies."][G.difficulty] if opt_i == 4 else "LEFT / RIGHT to change     ESC to go back     F11 toggles fullscreen any time", Vector2(0, 690), 20, Color(0.6, 0.95, 1.0), HORIZONTAL_ALIGNMENT_CENTER, G.W)

func _scores() -> void:
	_backdrop(0.2)
	G.text(self, "HIGH SCORES", Vector2(0, 110), 88, Color(1.0, 0.86, 0.15), HORIZONTAL_ALIGNMENT_CENTER, G.W, 12)
	if G.scores.is_empty():
		G.text(self, "No scores yet. Go start a fight.", Vector2(0, 360), 36, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, G.W)
	for i in G.scores.size():
		var row: Array = G.scores[i]
		var y := 200.0 + i * 58.0
		var col := Color(1.0, 0.92, 0.3) if i == 0 else Color(0.9, 0.9, 0.95)
		G.text(self, "%d." % (i + 1), Vector2(230, y), 40, col)
		G.text(self, "%07d" % row[0], Vector2(310, y), 40, col)
		G.text(self, str(row[1]), Vector2(540, y), 34, col)
		G.text(self, str(row[2]), Vector2(940, y), 34, Color(0.6, 0.95, 1.0))
	G.text(self, "ENTER to go back", Vector2(0, 700), 22, Color(0.6, 0.95, 1.0), HORIZONTAL_ALIGNMENT_CENTER, G.W)

func _hero_pose(cid: String, tt: float) -> Array:
	# showcase loop: breathing stance -> stride in place -> jab -> kick -> back to stance
	# returns [frame, x offset, vertical stretch]
	var c := fmod(tt, 4.6)
	if c < 1.5:
		return ["idle", 0.0, 1.0 + 0.016 * sin(tt * 3.6)]
	if c < 2.9:
		var n := G.walk_frames(cid)
		return ["walk%d" % (int((c - 1.5) * n * 1.5) % n + 1), 0.0, 1.0]
	if c < 3.2:
		return ["atk1", 14.0 * sin(minf((c - 2.9) / 0.12, 1.0) * PI * 0.5), 1.0]
	if c < 3.75:
		return ["atk3", 18.0, 1.0]
	var k := minf((c - 3.75) / 0.35, 1.0)
	return ["idle", 18.0 * (1.0 - k * k * (3.0 - 2.0 * k)), 1.0 + 0.016 * sin(tt * 3.6)]

func _select() -> void:
	var bg := G.tex("bg/bg5.jpg")
	var sx := fposmod(t * 30.0, G.W)
	draw_texture_rect(bg, Rect2(-sx, 0, G.W, G.H), false, Color(0.28, 0.26, 0.4))
	draw_texture_rect(bg, Rect2(G.W - sx, 0, G.W, G.H), false, Color(0.28, 0.26, 0.4))
	for i in 7:                                  # light streaks sweeping across the backdrop
		var x := fposmod(i * 260.0 + t * 140.0, G.W + 500.0) - 300.0
		draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + 70, 0), Vector2(x - 190, G.H), Vector2(x - 260, G.H)]), Color(1.0, 0.4, 0.8, 0.045))
	var pulse := 1.0 + 0.03 * sin(t * 3.0)
	draw_set_transform(Vector2(G.W * 0.5, 62), -0.02, Vector2(pulse, pulse))
	G.text(self, "CHOOSE YOUR FIGHTER" if n_players == 1 else "PLAYER %d - CHOOSE YOUR FIGHTER" % (picking + 1), Vector2(-640, 20), 62, Color(1.0, 0.86, 0.15) if picking == 0 else Color(0.45, 0.85, 1.0), HORIZONTAL_ALIGNMENT_CENTER, G.W, 12)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var labels := ["POWER", "SPEED", "TOUGH"]
	for i in 3:
		var cid: String = G.HERO_IDS[i]
		var d: Dictionary = G.CHARS[cid]
		var on := i == sel
		var pop := 1.0
		if on:
			var k := minf(sel_t / 0.22, 1.0)
			pop = 1.06 + 0.1 * sin(k * PI) * (1.0 - k * 0.5)       # quick overshoot when picked
		var c := Vector2(240.0 + i * 400.0, 385.0)
		draw_set_transform(c, 0.0, Vector2(pop, pop) if on else Vector2(0.94, 0.94))
		var hw := 172.0
		var panel := PackedVector2Array([Vector2(-hw + 26, -268), Vector2(hw + 26, -268), Vector2(hw - 26, 292), Vector2(-hw - 26, 292)])
		draw_colored_polygon(panel, Color(0.06, 0.05, 0.14, 0.9) if on else Color(0.04, 0.04, 0.09, 0.82))
		if on:
			for j in 5:                              # spotlight
				draw_colored_polygon(PackedVector2Array([Vector2(-30 - j * 6, -268), Vector2(60 + j * 6, -268), Vector2(150 - j * 14, 96), Vector2(-150 + j * 14, 96)]), Color(1.0, 0.9, 0.6, 0.035))
			var glow := 0.6 + 0.4 * sin(t * 6.0)
			draw_polyline(PackedVector2Array([panel[0], panel[1], panel[2], panel[3], panel[0]]), Color(1.0, 0.45, 0.1, 0.35 * glow), 16.0)
			draw_polyline(PackedVector2Array([panel[0], panel[1], panel[2], panel[3], panel[0]]), Color(1.0, 0.88, 0.2), 5.0)
		else:
			draw_polyline(PackedVector2Array([panel[0], panel[1], panel[2], panel[3], panel[0]]), Color(0.35, 0.38, 0.55), 2.0)
		# the fighter
		var pose: Array = _hero_pose(cid, sel_t) if on else ["idle", 0.0, 1.0 + 0.012 * sin(t * 3.0 + i * 2.0)]
		var tx := G.frame(cid, pose[0])
		var s: float = float(d.h) * 1.0 / G.frame(cid, "idle").get_height()
		var sz := Vector2(tx.get_width() * s, tx.get_height() * s * pose[2])
		var ax: float = G.anchor(cid, pose[0]).get("x", tx.get_width() * 0.5)
		var feet := Vector2(-18.0 + pose[1], 96.0)
		draw_set_transform(c + Vector2(0, 96.0 * (pop if on else 0.94)), 0.0, Vector2(pop if on else 0.94, 0.26 * (pop if on else 0.94)))
		draw_circle(Vector2(feet.x, 0), 74.0, Color(0, 0, 0, 0.5))
		draw_set_transform(c, 0.0, Vector2(pop, pop) if on else Vector2(0.94, 0.94))
		draw_texture_rect(tx, Rect2(Vector2(feet.x - ax * s, feet.y - sz.y), sz), false, Color.WHITE if on else Color(0.42, 0.42, 0.52))
		# name plate and stats
		var slide := minf(sel_t / 0.25, 1.0) if on else 1.0
		G.text(self, d.name, Vector2(-hw - 20.0 + (1.0 - slide) * -60.0, 150), 46, (Color(1.0, 0.86, 0.15) if on else Color(0.62, 0.62, 0.7)), HORIZONTAL_ALIGNMENT_CENTER, hw * 2.0, 8)
		for j in 3:
			G.text(self, labels[j], Vector2(-150, 184 + j * 24), 15, Color(0.6, 0.92, 1.0) if on else Color(0.5, 0.55, 0.6), HORIZONTAL_ALIGNMENT_LEFT, -1, 3)
			var fill: float = d.stats[j] * (minf(sel_t / 0.45, 1.0) if on else 1.0)
			for q in 5:
				var cell := Rect2(-72 + q * 42, 172 + j * 24, 36, 12)
				draw_rect(cell, Color(0.14, 0.15, 0.24))
				var part := clampf(fill - q, 0.0, 1.0)
				if part > 0.0:
					draw_rect(Rect2(cell.position, Vector2(cell.size.x * part, cell.size.y)), (Color(1.0, 0.55 + q * 0.07, 0.1) if on else Color(0.45, 0.4, 0.35)))
		if on:
			var lines: PackedStringArray = d.blurb.split("\n")
			for j in lines.size():
				G.text(self, lines[j], Vector2(-hw, 252 + j * 19), 15, Color(0.92, 0.9, 1.0, slide), HORIZONTAL_ALIGNMENT_CENTER, hw * 2.0, 3)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if n_players == 2:
		G.text(self, "P1: WASD move, F punch, G jump, H kick        P2: arrows move, , punch, . jump, / kick (or numpad 1 2 3)", Vector2(0, 30), 15, Color(0.6, 0.95, 1.0), HORIZONTAL_ALIGNMENT_CENTER, G.W, 3)
		if picks.size() == 1:
			G.text(self, "P1: " + G.CHARS[picks[0]].name, Vector2(40, 708), 26, Color(1.0, 0.86, 0.15))
	G.text(self, "<  LEFT / RIGHT  >     ENTER TO FIGHT", Vector2(0, 708), 30, Color(1, 1, 1, 0.6 + 0.4 * sin(t * 4.0)), HORIZONTAL_ALIGNMENT_CENTER, G.W, 6)

const STORY := [
	"Lowside is the last district the BLACK CROWN doesn't own.",
	"So tonight Baron Krone switched it off.",
	"No power. No phones. No witnesses.",
	"By sunrise his crews will have cleared every block.",
	"",
	"Three people are in his way.",
	"",
	"Take the city back - one street at a time.",
]

func _story() -> void:
	draw_texture_rect(G.tex("bg/bg8.jpg"), Rect2(0, 0, G.W, G.H), false, Color(0.25, 0.25, 0.35))
	G.text(self, "THE BLACKOUT", Vector2(0, 140), 96, Color(1.0, 0.85, 0.15), HORIZONTAL_ALIGNMENT_CENTER, G.W, 12)
	var budget := int(t * 42.0)                    # typewriter reveal
	for i in STORY.size():
		var line: String = STORY[i]
		if budget <= 0: break
		G.text(self, line.substr(0, budget), Vector2(0, 222 + i * 46), 34, Color(1, 1, 1) if i != 5 else Color(1.0, 0.5, 0.35), HORIZONTAL_ALIGNMENT_CENTER, G.W, 6)
		budget -= line.length() + 8
	G.text(self, "MOVE: arrows / WASD    PUNCH: J / Z (pad X)    KICK: L / C (pad B)    JUMP: K / X (pad A)    PUNCH+KICK: special", Vector2(0, 650), 20, Color(0.6, 0.95, 1.0), HORIZONTAL_ALIGNMENT_CENTER, G.W)
	if int(t * 2.2) % 2 == 0:
		G.text(self, "PRESS ENTER", Vector2(0, 700), 26, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, G.W)

func _over() -> void:
	draw_rect(Rect2(0, 0, G.W, G.H), Color(0.04, 0.02, 0.05))
	G.text(self, "GAME OVER", Vector2(0, 330), 120, Color(0.95, 0.15, 0.25), HORIZONTAL_ALIGNMENT_CENTER, G.W, 16)
	G.text(self, "SCORE  %07d" % G.score, Vector2(0, 420), 40, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, G.W)
	G.text(self, "ENTER to continue from %s" % G.stage_label(G.stage_idx).to_lower(), Vector2(0, 520), 28, Color(1.0, 0.85, 0.15), HORIZONTAL_ALIGNMENT_CENTER, G.W)

func _ending() -> void:
	draw_texture_rect(G.tex("bg/bg10.jpg"), Rect2(0, 0, G.W, G.H), false, Color(0.5, 0.5, 0.55))
	G.text(self, "THE CROWN HAS FALLEN", Vector2(0, 200), 72, Color(1.0, 0.85, 0.15), HORIZONTAL_ALIGNMENT_CENTER, G.W, 12)
	var lines := ["Baron Krone rolled out of his tower in handcuffs.", "Every light in Lowside is burning.", "", "FINAL SCORE  %07d" % G.score, "", "Thanks for playing STREET BRAWL."]
	for i in lines.size():
		G.text(self, lines[i], Vector2(0, 300 + i * 50), 32, Color(1, 1, 1, clampf(t - i * 0.6, 0.0, 1.0)), HORIZONTAL_ALIGNMENT_CENTER, G.W)
