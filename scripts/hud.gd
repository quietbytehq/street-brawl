extends Control
## In-game overlay: health, score, lives, enemy and boss bars, GO arrow, stage cards.

var stage

func _bar(pos: Vector2, w: float, h: float, k: float, col: Color) -> void:
	draw_rect(Rect2(pos - Vector2(3, 3), Vector2(w + 6, h + 6)), Color(0, 0, 0, 0.85))
	draw_rect(Rect2(pos, Vector2(w, h)), Color(0.45, 0.05, 0.08))
	draw_rect(Rect2(pos, Vector2(w * clampf(k, 0.0, 1.0), h)), col)
	draw_rect(Rect2(pos, Vector2(w * clampf(k, 0.0, 1.0), h * 0.35)), Color(1, 1, 1, 0.25))

func _portrait(cid: String, pos: Vector2, size: float) -> void:
	var tx := G.frame(cid, "idle")
	var w := tx.get_width()
	draw_rect(Rect2(pos - Vector2(3, 3), Vector2(size + 6, size + 6)), Color(0, 0, 0, 0.85))
	draw_rect(Rect2(pos, Vector2(size, size)), Color(0.14, 0.18, 0.26))
	var side := minf(w * 0.62, tx.get_height() * 0.3)
	draw_texture_rect_region(tx, Rect2(pos, Vector2(size, size)), Rect2(w * 0.5 - side * 0.5, 0, side, side))

func _draw() -> void:
	var two: bool = stage.players.size() > 1
	for p in stage.players:
		var ox := 0.0 if p.pad == 0 else G.W - 436.0
		var out: bool = p.dead and G.plives[p.pad] < 0
		_portrait(p.cid, Vector2(ox + 28, 24), 64)
		G.text(self, ("%dP  " % (p.pad + 1) if two else "") + p.d.name, Vector2(ox + 106, 44), 24, Color(1.0, 0.85, 0.2) if p.pad == 0 else Color(0.5, 0.85, 1.0))
		_bar(Vector2(ox + 106, 54), 300, 18, 0.0 if out else p.hp / p.max_hp, Color(1.0, 0.85, 0.1) if p.pad == 0 else Color(0.35, 0.8, 1.0))
		G.text(self, "OUT" if out else "x%d" % maxi(G.plives[p.pad], 0), Vector2(ox + 106, 102), 22, Color(1.0, 0.35, 0.3) if out else Color.WHITE)
		if p.weapon != "":
			G.text(self, "%s x%d" % [p.weapon.to_upper(), p.weapon_uses], Vector2(ox + 170, 102), 20, Color(0.6, 0.95, 1.0))
		if p.state == "grab":
			G.text(self, "PUNCH / KICK: knee    DIRECTION + PUNCH: throw", Vector2(ox + 28, 128), 15, Color(1.0, 0.95, 0.6), HORIZONTAL_ALIGNMENT_LEFT, -1, 3)
	G.text(self, "%07d" % G.score, Vector2(0, 46), 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, G.W)
	G.text(self, G.stage_label(stage.idx), Vector2(0, 74), 18, Color(0.7, 0.9, 1.0), HORIZONTAL_ALIGNMENT_CENTER, G.W)
	if stage.def.get("bonus", false) and not stage.done:
		G.text(self, "TIME  %d" % int(ceil(stage.bonus_t)), Vector2(0, 150), 64, Color(1.0, 0.9, 0.2) if stage.bonus_t > 8.0 else Color(1.0, 0.3, 0.25), HORIZONTAL_ALIGNMENT_CENTER, G.W, 10)
	if stage.focus != null and stage.focus_t > 0.0 and is_instance_valid(stage.focus):
		var e: Fighter = stage.focus
		if two:
			G.text(self, e.d.name, Vector2(0, 104), 18, Color(1.0, 0.5, 0.45), HORIZONTAL_ALIGNMENT_CENTER, G.W)
			_bar(Vector2(G.W * 0.5 - 130, 112), 260, 12, e.hp / e.max_hp, Color(1.0, 0.4, 0.2))
		else:
			_portrait(e.cid, Vector2(G.W - 92, 24), 64)
			G.text(self, e.d.name, Vector2(G.W - 406, 44), 22, Color(1.0, 0.5, 0.45), HORIZONTAL_ALIGNMENT_RIGHT, 300)
			_bar(Vector2(G.W - 406, 54), 300, 18, e.hp / e.max_hp, Color(1.0, 0.4, 0.2))
	var y := G.H - 40.0
	for b in stage.bosses:
		if not is_instance_valid(b): continue
		G.text(self, b.d.name, Vector2(240, y - 8), 22, Color(1.0, 0.3, 0.75))
		_bar(Vector2(240, y), 800, 16, b.hp / b.max_hp, Color(0.95, 0.2, 0.7))
		y -= 52.0
	if stage.go_t > 0.0 and int(stage.time * 4.0) % 2 == 0:
		G.text(self, "GO  >>", Vector2(G.W - 250, 170), 54, Color(1.0, 0.9, 0.1), HORIZONTAL_ALIGNMENT_LEFT, -1, 10)
	if stage.time < 3.0:
		var a := clampf(minf(stage.time * 2.0, (3.0 - stage.time) * 2.0), 0.0, 1.0)
		draw_rect(Rect2(0, 250, G.W, 200), Color(0, 0, 0, 0.6 * a))
		G.text(self, G.stage_label(stage.idx), Vector2(0, 310), 34, Color(0.4, 0.95, 1.0, a), HORIZONTAL_ALIGNMENT_CENTER, G.W)
		G.text(self, stage.def.name, Vector2(0, 380), 68, Color(1.0, 0.85, 0.15, a), HORIZONTAL_ALIGNMENT_CENTER, G.W, 12)
		G.text(self, stage.def.tag, Vector2(0, 425), 24, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, G.W)
	if stage.done and stage.def.get("bonus", false):
		G.text(self, "PERFECT!" if stage.car_wrecked else "TIME UP!", Vector2(0, 340), 96, Color(1.0, 0.9, 0.2), HORIZONTAL_ALIGNMENT_CENTER, G.W, 14)
		G.text(self, "+20000 bonus" if stage.car_wrecked else "The Baron's ride lives to drive another day.", Vector2(0, 392), 28, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, G.W)
	elif stage.done:
		G.text(self, "STAGE CLEAR!", Vector2(0, 340), 84, Color(1.0, 0.9, 0.2), HORIZONTAL_ALIGNMENT_CENTER, G.W, 14)
		G.text(self, "The lights come back on.", Vector2(0, 390), 26, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, G.W)
	if stage.over_t >= 0.0:
		draw_rect(Rect2(0, 0, G.W, G.H), Color(0, 0, 0, minf(stage.over_t * 0.4, 0.7)))
	G.caption(self, G.H - 150.0)
	if get_tree().paused:
		draw_rect(Rect2(0, 0, G.W, G.H), Color(0, 0, 0, 0.6))
		G.text(self, "PAUSED", Vector2(0, 370), 72, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, G.W, 12)
