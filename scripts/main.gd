extends Node
## Screen flow: splash -> hero select -> story -> stages 1..10 -> ending.

var screens: Control
var stage: Node2D

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	screens = preload("res://scripts/screens.gd").new()
	screens.set_anchors_preset(Control.PRESET_FULL_RECT)
	screens.picked.connect(_on_picked)
	layer.add_child(screens)
	screens.show_mode("splash")
	if OS.get_environment("SB_SCREEN") != "":           # dev helper: open a menu screen directly
		screens.show_mode(OS.get_environment("SB_SCREEN"))
	if OS.get_environment("SB_PLAYERS") == "2":         # dev helper: two-player test
		G.heroes = ["travis", "cherry"]
	var jump_to := OS.get_environment("SB_STAGE")      # dev helper: SB_STAGE=4 godot --path .
	if jump_to != "":
		G.stage_idx = clampi(int(jump_to) - 1, 0, G.STAGES.size() - 1)
		_start_stage()

func _on_picked(mode: String) -> void:
	match mode:
		"splash", "ending":
			screens.show_mode("splash" if mode == "ending" else "menu")
		"menu":
			screens.show_mode("select")
		"select":
			G.stage_idx = 0
			G.score = 0
			G.plives = [G.start_lives(), G.start_lives()]
			screens.show_mode("story")
		"story":
			_start_stage()
		"over":
			G.plives = [G.start_lives(), G.start_lives()]
			G.score = 0
			_start_stage()

func _start_stage() -> void:
	# the bonus round needs its car art; skip it quietly if that has not been imported yet
	while G.STAGES[G.stage_idx].get("bonus", false) and G.tex("props/car1.png") == null:
		G.stage_idx += 1
	screens.visible = false
	if stage != null:
		stage.queue_free()
	stage = preload("res://scripts/stage.gd").new()
	stage.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(stage)
	stage.build(G.stage_idx)
	stage.cleared.connect(_on_cleared)
	stage.game_over.connect(_on_game_over)

func _on_cleared() -> void:
	if OS.get_environment("SB_QA") != "":
		print("QA CLEAR stage=%d (%s) t=%.0fs score=%d lives=%s" % [G.stage_idx + 1, G.STAGES[G.stage_idx].name, _qa_stage_t, G.score, str(G.plives)])
		_qa_stage_t = 0.0
		_qa_seen.clear()
	G.stage_idx += 1
	if G.stage_idx >= G.STAGES.size():
		G.stage_idx = G.STAGES.size() - 1
		G.add_score()
		G.stage_idx = 0
		stage.queue_free()
		stage = null
		screens.show_mode("ending")
	else:
		_start_stage()

func _on_game_over() -> void:
	if OS.get_environment("SB_QA") != "":
		print("QA GAMEOVER stage=%d t=%.0fs" % [G.stage_idx + 1, _qa_stage_t])
	G.add_score()
	stage.queue_free()
	stage = null
	screens.show_mode("over")

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F11:
		G.fullscreen = not G.fullscreen
		G.apply_settings()
		G.save_settings()
	# Esc / Select, or Start on a gamepad, pauses during a stage
	var start_pad: bool = e is InputEventJoypadButton and e.is_action_pressed("start")
	if (e.is_action_pressed("pause") or start_pad) and stage != null and not screens.visible:
		get_tree().paused = not get_tree().paused
		stage.hud.queue_redraw()

# ---- dev helper: SB_SHOT=/tmp/prefix SB_SHOT_AT=3,9,16 plays on autopilot and saves screenshots ----
var _shot_t := 0.0
var _shot_i := 0

# ---- dev helper: SB_QA=1 (or SB_QA=god to keep players alive) logs anything that looks stuck ----
var _qa_stage_t := 0.0
var _qa_seen := {}          # fighter -> [state, real ms when it entered that state]
var _qa_slow_since := 0
var _qa_prog := ["", 0]     # last progress signature, real ms it last changed
var _qa_reported := {}

func _qa_note(key: String, msg: String) -> void:
	if not _qa_reported.has(key):
		_qa_reported[key] = true
		print("QA ", msg)

func _qa(delta: float) -> void:
	if stage == null or not is_instance_valid(stage) or screens.visible:
		return
	_qa_stage_t += delta
	var now := Time.get_ticks_msec()
	var tag := "s%d" % (G.stage_idx + 1)
	if OS.get_environment("SB_QA") == "god":
		for p in stage.players:
			if is_instance_valid(p) and not p.dead:
				p.hp = maxf(p.hp, 30.0)
	if Engine.time_scale < 1.0:
		if _qa_slow_since == 0:
			_qa_slow_since = now
		elif now - _qa_slow_since > 800 and not get_tree().paused:
			_qa_note(tag + "slow", "SLOWMO stuck %s time_scale=%.2f" % [tag, Engine.time_scale])
	else:
		_qa_slow_since = 0
	var all: Array = []
	all.append_array(stage.players)
	all.append_array(stage.enemies)
	for f in all:
		if not is_instance_valid(f):
			_qa_note(tag + "freed", "FREED fighter still listed in %s" % tag)
			continue
		var st: String = f.state
		var rec: Array = _qa_seen.get(f, ["", now])
		if rec[0] != st:
			_qa_seen[f] = [st, now]
		elif not st in ["idle", "walk", "dead"] and now - int(rec[1]) > 6000 and not (f.is_player and f.dead):
			_qa_note("%s%s%s" % [tag, f.cid, st], "STUCK %s %s in state '%s' for %.0fs (frame %s, hp %.0f, pos %s)" % [tag, f.cid, st, (now - int(rec[1])) / 1000.0, f.cur_frame, f.hp, str(f.position.round())])
		if not f.is_player and not f.dead and f.entered:
			if f.position.x < stage.cam_x - 200.0 or f.position.x > stage.cam_x + G.W + 200.0:
				var k := "%soff%s" % [tag, f.get_instance_id()]
				if not _qa_seen.has(k):
					_qa_seen[k] = now
				elif now - int(_qa_seen[k]) > 8000:
					_qa_note(k, "OFFSCREEN %s enemy %s stuck at %s (cam %.0f)" % [tag, f.cid, str(f.position.round()), stage.cam_x])
			else:
				_qa_seen.erase("%soff%s" % [tag, f.get_instance_id()])
		if f.position.y < 380.0 - 400.0 or f.position.y > 900.0:
			_qa_note("%sy%s" % [tag, f.get_instance_id()], "OUT-OF-BOUNDS %s %s at %s" % [tag, f.cid, str(f.position.round())])
	if OS.get_environment("SB_QA_V") != "" and int(_qa_stage_t * 60.0) % 600 == 0:
		var parts: Array = []
		for e in stage.enemies:
			if is_instance_valid(e):
				parts.append("%s:%s:%s:hp%.0f:%s" % [e.cid, e.state, str(e.position.round()), e.hp, "in" if e.entered else "out"])
		print("QA-V t=%.0f p1=%s %s | %s" % [_qa_stage_t, str(stage.player.position.round()), stage.player.state, ", ".join(parts)])
	var sig := "%d|%d|%d|%d" % [stage.wave_i, stage.enemies.size(), G.score, int(stage.cam_x)]
	if sig != _qa_prog[0]:
		_qa_prog = [sig, _qa_stage_t]
	elif _qa_stage_t - float(_qa_prog[1]) > 30.0:
		var parts: Array = []
		for e in stage.enemies:
			if is_instance_valid(e):
				parts.append("%s:%s:%s:z%.0f:hp%.0f:%s:held_by=%s" % [e.cid, e.state, str(e.position.round()), e.z, e.hp, "in" if e.entered else "out", str(e.holder != null)])
		for p in stage.players:
			parts.append("P%d:%s:%s:grab=%s" % [p.pad + 1, p.state, str(p.position.round()), str(p.grabbed != null)])
		_qa_note(tag + "stall" + sig, "STALL %s no progress for 30s game time (wave %d/%d, cam %.0f) %s" % [tag, stage.wave_i + 1, stage.waves.size(), stage.cam_x, " ".join(parts)])
	if _qa_stage_t > 300.0:
		_qa_note(tag + "timeout", "TIMEOUT %s took over 300s, skipping" % tag)
		_qa_stage_t = 0.0
		_on_cleared()

func _bot(pl: Fighter, pres: Array) -> void:
	# dev autopilot for one hero: walk up to the nearest enemy and punch/kick it
	var tgt := Vector2(pl.position.x + 300.0, 600.0)
	var close := false
	var best := 1e9
	for e in stage.enemies:
		if is_instance_valid(e) and e.entered and not e.dead and e.holder == null:
			var dd: float = absf(e.position.x - pl.position.x) + absf(e.position.y - pl.position.y) * 2.0
			if dd < best:
				best = dd
				tgt = e.position - Vector2(80.0 * signf(e.position.x - pl.position.x), 0.0)
				close = absf(e.position.x - pl.position.x) < 120.0 and absf(e.position.y - pl.position.y) < 24.0
				if close: pl.facing = 1 if e.position.x > pl.position.x else -1
	if OS.get_environment("SB_GRAB") != "" and not stage.enemies.is_empty():      # dev: walk in and grab
		var e0: Fighter = stage.enemies[0]
		tgt = e0.position - Vector2(30.0 * signf(e0.position.x - pl.position.x), 0.0)
		close = pl.state == "grab" and int(_shot_t * 3.0) % 2 == 0
	elif pl.state == "grab":
		close = true            # holding someone: stand still and knee them
	if stage.car != null and not stage.car_wrecked:      # bonus round: stand by the car and swing
		tgt = stage.car.position + Vector2(-330.0 + pl.pad * 60.0, 20.0 + pl.pad * 40.0)
		close = pl.position.distance_to(tgt) < 30.0
		if close: pl.facing = 1
	for pre in pres:
		for act in ["left", "right", "up", "down"]: Input.action_release(pre + act)
		if not close:
			if tgt.x > pl.position.x + 10.0: Input.action_press(pre + "right")
			elif tgt.x < pl.position.x - 10.0: Input.action_press(pre + "left")
			if tgt.y > pl.position.y + 8.0: Input.action_press(pre + "down")
			elif tgt.y < pl.position.y - 8.0: Input.action_press(pre + "up")
		var btn := "kick" if int(_shot_t * 0.5) % 2 == 1 and OS.get_environment("SB_WEAPON") == "" else "attack"
		Input.action_release(pre + ("attack" if btn == "kick" else "kick"))
		if close and int(_shot_t * 8.0) % 2 == 0: Input.action_press(pre + btn)
		else: Input.action_release(pre + btn)

func _process(delta: float) -> void:
	if OS.get_environment("SB_QA") != "":
		_qa(delta)
	var prefix := OS.get_environment("SB_SHOT")
	if prefix == "":
		return
	_shot_t += delta
	if stage != null and is_instance_valid(stage):
		for pl in stage.players:
			if is_instance_valid(pl):
				_bot(pl, ["", "p1_"] if pl.pad == 0 else ["p2_"])
		var pl: Fighter = stage.player
		if int(_shot_t * 60.0) % 300 == 0:
			print("t=%d stage=%d wave=%d/%d enemies=%d hp=%d lives=%d score=%d cam=%d" % [int(_shot_t), G.stage_idx + 1, stage.wave_i + 1, stage.waves.size(), stage.enemies.size(), int(pl.hp), G.plives[0], G.score, int(stage.cam_x)])
	var times := OS.get_environment("SB_SHOT_AT").split(",")
	if _shot_i < times.size() and _shot_t >= float(times[_shot_i]):
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [prefix, _shot_i])
		_shot_i += 1
		if _shot_i >= times.size():
			get_tree().quit()
