extends Node2D
## One belt-scroll stage: background, camera, waves, props, pickups, effects and HUD.

signal cleared
signal game_over

const PROP_H := {"drum": 150.0, "crate": 128.0, "trashcan": 136.0, "tyres": 140.0, "vending": 250.0, "phonebooth": 285.0, "car": 215.0}
const PROP_HP := {"drum": 2, "crate": 1, "trashcan": 1, "tyres": 2, "vending": 3, "phonebooth": 3, "car": 48}
const STREET_PROPS := ["drum", "crate", "trashcan", "tyres", "vending", "phonebooth"]
const PICK_H := {"burger": 50.0, "chicken": 54.0, "soda": 48.0, "pipe": 30.0, "knife": 22.0, "cash": 42.0}

var idx := 0
var def := {}
var cam_x := 0.0
var length := 0.0
var world: Node2D
var ents: Node2D
var player: Fighter           # the lead hero (first one still standing)
var players: Array = []
var lvl := 0                  # difficulty level: real stages before this one
var bonus_t := 0.0
var car: Node2D
var car_wrecked := false
var enemies: Array = []
var props: Array = []
var pickups: Array = []
var bolts: Array = []
var sparks: Array = []
var words: Array = []      # comic impact lettering: POW! BAM! ...
var waves: Array = []
var wave_i := -1
var wave_active := false
var queue: Array = []
var spawn_t := 0.0
var max_alive := 3
var bosses: Array = []
var shake_amt := 0.0
var go_t := 0.0
var reinforce_t := 5.0
var time := 0.0
var done := false
var done_t := 0.0
var over_t := -1.0
var focus: Fighter
var focus_t := 0.0
var fx: Node2D
var hud: Control

func build(p_idx: int) -> void:
	idx = p_idx
	def = G.STAGES[idx]
	lvl = G.level(idx)
	var two := G.heroes.size() > 1
	var single: bool = def.get("single", false)       # one fixed screen, e.g. the elevator
	var bonus: bool = def.get("bonus", false)
	var n_waves := 0 if bonus else (3 if single else 3 + lvl / 3)
	length = G.W if (single or bonus) else n_waves * 900.0 + G.W
	max_alive = 3 + lvl / 4 + (1 if two else 0)
	world = Node2D.new()
	add_child(world)
	if def.fx.has("train"):
		var tunnel: Node2D = preload("res://scripts/tunnel.gd").new()
		tunnel.stage = self
		add_child(tunnel)
		move_child(tunnel, 0)
	if def.fx.has("shaft"):
		var shaft: Node2D = preload("res://scripts/shaft.gd").new()
		shaft.stage = self
		add_child(shaft)
		move_child(shaft, 0)
	var bg := G.tex("bg/" + def.get("file", "bg%d.jpg" % def.bg))
	if bg == null:
		bg = G.tex("bg/bg9.jpg")
	for i in int(ceil(length / G.W)):
		var s := Sprite2D.new()
		s.texture = bg
		s.centered = false
		s.scale = Vector2(G.W / bg.get_width(), G.H / bg.get_height())
		s.flip_h = i % 2 == 1
		s.position = Vector2(i * G.W, 0)
		world.add_child(s)
	ents = Node2D.new()
	ents.y_sort_enabled = true
	world.add_child(ents)
	# waves
	var regular: Array = def.pool.duplicate()
	if def.get("newcomer", false):
		regular.erase(def.boss[0])     # the newcomer shows up as this stage's boss first
	for k in n_waves:
		var list: Array = []
		for j in mini(3 + lvl / 2 + k, 9) + (2 if two else 0):
			list.append({"id": regular.pick_random(), "boss": false})
		if k == n_waves - 1:
			for b in def.boss:
				list.append({"id": b, "boss": true})
		waves.append({"cam": 0.0 if single else (k + 1) * 900.0, "list": list})
	if OS.get_environment("SB_BOSS") != "":     # dev helper: jump straight to the boss wave
		waves = [{"cam": 300.0, "list": waves[-1].list.filter(func(e): return e.boss)}]
	# breakable street furniture
	var kinds: Array = def.get("props", STREET_PROPS).duplicate()
	for k in (0 if (kinds.is_empty() or bonus) else (1 if single else n_waves + 1)):
		var slots := [300.0, 520.0, 740.0]
		slots.shuffle()
		kinds.shuffle()
		for j in randi_range(2, 3):
			_add_prop(kinds[j % kinds.size()], Vector2(k * 900.0 + slots[j] + randf_range(-50.0, 50.0), randf_range(G.FLOOR_TOP + 6.0, G.FLOOR_TOP + 60.0)))
	if bonus:
		_add_prop("car", Vector2(G.W * 0.56, G.FLOOR_TOP + 86.0))
		car = props[-1]
		bonus_t = 25.0
	for i in G.heroes.size():
		var pl := Fighter.new()
		pl.pad = i
		ents.add_child(pl)
		pl.setup(self, G.heroes[i], true)
		pl.position = Vector2(180.0 - i * 80.0, 590.0 + i * 70.0)
		if i > 0 and G.heroes[i] == G.heroes[0]:
			pl.base_mod = Color(0.72, 0.86, 1.3)        # same hero twice: player 2 wears blue
		players.append(pl)
		if G.plives[i] < 0:
			# out of lives in an earlier stage: stays out (sit this one out instead of coming back free)
			pl.dead = true
			pl.visible = false
	player = players[0]
	var dev_weapon := OS.get_environment("SB_WEAPON")      # dev helper: start armed
	if G.WEAPONS.has(dev_weapon):
		player.weapon = dev_weapon
		player.weapon_uses = 99
	G.music("stage_a" if lvl < 5 else "stage_b")
	fx = preload("res://scripts/fx.gd").new()
	fx.stage = self
	add_child(fx)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = preload("res://scripts/hud.gd").new()
	hud.stage = self
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(hud)

func _add_prop(kind: String, at: Vector2) -> void:
	var p := Node2D.new()
	var s := Sprite2D.new()
	var tx := G.tex("props/%s.png" % ("car1" if kind == "car" else kind))
	s.texture = tx
	s.centered = false
	s.offset = Vector2(-tx.get_width() * 0.5, -tx.get_height())
	var k: float = PROP_H[kind] / tx.get_height()
	s.scale = Vector2(k, k)
	p.add_child(s)
	p.position = at
	p.set_meta("kind", kind)
	p.set_meta("hp", PROP_HP[kind])
	p.set_meta("half", tx.get_width() * k * 0.5)
	ents.add_child(p)
	props.append(p)

func _physics_process(delta: float) -> void:
	time += delta
	# camera only scrolls forward and locks while a wave is on screen
	var limit := length - G.W
	if wave_active:
		limit = cam_x
	elif wave_i + 1 < waves.size():
		limit = minf(limit, waves[wave_i + 1].cam)
	var alive := players.filter(func(p): return not p.dead)
	var cx := cam_x + G.W * 0.42
	if not alive.is_empty():
		player = alive[0]
		cx = 0.0
		for p in alive:
			cx += p.position.x
		cx /= alive.size()
	var target := clampf(cx - G.W * 0.42, cam_x, maxf(cam_x, limit))
	cam_x = move_toward(cam_x, target, 620.0 * delta)
	if not wave_active and not done and wave_i + 1 < waves.size() and cam_x >= waves[wave_i + 1].cam - 1.0:
		wave_i += 1
		wave_active = true
		queue = waves[wave_i].list.duplicate()
		spawn_t = 0.3
		go_t = 0.0
	if wave_active:
		spawn_t -= delta
		if not queue.is_empty() and enemies.size() < max_alive and spawn_t <= 0.0:
			var e: Dictionary = queue.pop_front()
			if e.boss and enemies.size() > 1:
				queue.push_front(e)       # bosses wait until the floor thins out
			else:
				_spawn(e)
			spawn_t = 0.7
		# the Baron keeps calling for backup while he is still rolling
		if not bosses.is_empty() and bosses[0].cid == "krone" and queue.is_empty() and enemies.size() < 3:
			reinforce_t -= delta
			if reinforce_t <= 0.0:
				reinforce_t = 7.0
				queue.append({"id": def.pool.pick_random(), "boss": false})
		if queue.is_empty() and enemies.is_empty():
			wave_active = false
			if wave_i == waves.size() - 1:
				done = true
				G.music("")
				G.sfx("start")
			else:
				go_t = 0.0 if def.get("single", false) else 4.0
	if bonus_t > 0.0 and not done:
		bonus_t -= delta
		if bonus_t <= 0.0 or car_wrecked:
			bonus_t = maxf(bonus_t, 0.01)
			done = true
			if car_wrecked:
				G.score += 20000
			G.music("")
			G.sfx("start")
	if done:
		done_t += delta
		if done_t > 3.2:
			set_physics_process(false)
			cleared.emit()
			return
	if over_t >= 0.0:
		over_t += delta
		if over_t > 2.5:
			set_physics_process(false)
			game_over.emit()
	go_t = maxf(0.0, go_t - delta)
	focus_t = maxf(0.0, focus_t - delta)
	shake_amt = move_toward(shake_amt, 0.0, 40.0 * delta)
	world.position = Vector2(-cam_x + randf_range(-shake_amt, shake_amt), randf_range(-shake_amt, shake_amt) * 0.6)
	if def.fx.has("shaft"):
		world.position.y += sin(time * 29.0) * 1.2 + sin(time * 5.1) * 1.4      # elevator shudder
	if def.fx.has("train"):
		world.position.y += sin(time * 34.0) * 1.3 + sin(time * 7.3) * 1.0      # carriage rattle
		if fmod(time, 5.3) < delta:
			shake(5.0)                                                         # points on the track
			G.sfx("clang", 0.5, -10.0)
	_update_pickups(delta)
	_update_bolts(delta)
	for s in sparks:
		s.t += delta
	sparks = sparks.filter(func(s): return s.t < 0.18)
	for w in words:
		w.t += delta
	words = words.filter(func(w): return w.t < 0.55)
	fx.queue_redraw()
	hud.queue_redraw()

func _spawn(e: Dictionary) -> void:
	var f := Fighter.new()
	ents.add_child(f)
	f.setup(self, e.id, false, e.boss, def.get("elite", false))
	var from_left: bool = cam_x > 200.0 and randf() < 0.3 and not e.boss
	f.position = Vector2(cam_x - 110.0 if from_left else cam_x + G.W + 110.0, randf_range(G.FLOOR_TOP + 30.0, G.FLOOR_BOT - 10.0))
	if def.get("single", false):
		# nowhere to walk in from: they drop onto the platform from above
		f.position = Vector2(cam_x + randf_range(170.0, G.W - 170.0), randf_range(G.FLOOR_TOP + 40.0, G.FLOOR_BOT - 20.0))
		f.z = 660.0
		f.entered = true
		f.go("jump", "jump")
	f.ai_goal = f.position
	enemies.append(f)
	if e.boss:
		bosses.append(f)
		G.music("boss")
		G.voice(e.id, true)
	elif randf() < 0.22:
		G.voice(e.id)
		G.sfx("thunder", 1.2, -6.0)

func shake(a: float) -> void:
	shake_amt = maxf(shake_amt, a)

func strike(att: Fighter, reach: float, dmg: float, knock: bool, both: bool, snd := "") -> int:
	var n := 0
	var targets: Array = enemies.duplicate() if att.is_player else players.duplicate()
	if not att.is_player:
		dmg *= G.enemy_dmg_mult()
	for tg in targets:
		if tg == null or tg.dead or att.hit_list.has(tg):
			continue
		var dx: float = tg.position.x - att.position.x
		if absf(tg.position.y - att.position.y) > 30.0 or absf(tg.z - att.z) > 120.0 or absf(dx) > reach + 26.0:
			continue
		if not both and dx * att.facing < -24.0:
			continue
		var dir := att.facing
		if both:
			dir = 1 if dx >= 0.0 else -1
		if tg.take_hit(dmg, dir, knock):
			n += 1
			att.hit_list.append(tg)
			hit_fx(tg, knock, snd, dir, false)
			if att.is_player and not tg.is_boss:
				focus = tg
				focus_t = 2.5
	if att.is_player:
		for p in props.duplicate():
			if att.hit_list.has(p):
				continue
			var dx: float = p.position.x - att.position.x
			if absf(p.position.y - att.position.y) > 64.0 or absf(dx) > reach + p.get_meta("half") or att.z > 140.0:
				continue
			if not both and dx * att.facing < -30.0:
				continue
			att.hit_list.append(p)
			n += 1
			_hit_prop(p)
	if n > 0:
		if snd != "":
			G.sfx(snd)
			if knock: G.sfx("heavy", 1.0, -5.0)
		else:
			G.sfx("heavy" if knock else ["hit1", "hit2", "hit3"].pick_random())
		shake(6.0 if knock else 3.0)
		G.hitstop(0.09 if knock else 0.055)
	return n

func hit_fx(tg: Fighter, knock: bool, snd: String, dir: int, sound := true) -> void:
	_word(tg, knock, snd)
	sparks.append({"p": Vector2(tg.position.x - dir * 10.0, tg.position.y - tg.d.h * G.CHAR_SCALE * 0.6 - tg.z), "t": 0.0})
	if sound:
		G.sfx("heavy" if knock else ["hit1", "hit2"].pick_random())
		shake(6.0 if knock else 3.0)
	G.hitstop(0.09 if knock else 0.055)

func target_for(e: Fighter) -> Fighter:
	# enemies go for whichever hero is closest and still standing
	var best: Fighter = null
	for p in players:
		if p.dead:
			continue
		if best == null or absf(p.position.x - e.position.x) + absf(p.position.y - e.position.y) < absf(best.position.x - e.position.x) + absf(best.position.y - e.position.y):
			best = p
	return best if best != null else players[0]

func grab_candidate(p: Fighter) -> Fighter:
	for e in enemies:
		if e.dead or e.cid == "krone" or e.holder != null or not e.entered or e.z > 0.0 or not (e.state in ["idle", "walk", "hurt"]):
			continue
		var dx: float = e.position.x - p.position.x
		if dx * p.facing > 18.0 and absf(dx) < 66.0 * G.CHAR_SCALE and absf(e.position.y - p.position.y) < 16.0:
			return e
	return null

func thrown_hit(e: Fighter) -> void:
	# a thrown enemy bowls over anyone it flies into
	var dir := 1 if e.vel.x > 0.0 else -1
	for o in enemies.duplicate():
		if o == e or o.dead or e.hit_list.has(o):
			continue
		if absf(o.position.x - e.position.x) < 78.0 and absf(o.position.y - e.position.y) < 36.0 and o.z < 90.0:
			if o.take_hit(10.0, dir, true):
				e.hit_list.append(o)
				hit_fx(o, true, "", dir)

func _word(tg: Fighter, knock: bool, snd: String) -> void:
	var list := ["POW!", "BAM!", "BANG!", "THWACK!", "WHAP!", "BIFF!"]
	var col := Color(1.0, 0.9, 0.15)
	if tg.is_player:
		list = ["OUCH!", "OOF!", "ARGH!", "UGH!"]
		col = Color(1.0, 0.3, 0.25)
	elif snd == "slash":
		list = ["SLASH!", "SHING!", "SLICE!"]
		col = Color(0.6, 0.95, 1.0)
	elif snd == "clang":
		list = ["CLANG!", "KLONK!", "BONG!"]
		col = Color(0.8, 0.9, 1.0)
	elif snd == "wood":
		list = ["CRACK!", "WHACK!", "THUNK!"]
		col = Color(1.0, 0.75, 0.35)
	elif snd == "glass":
		list = ["SMASH!", "CRASH!"]
		col = Color(0.6, 1.0, 0.7)
	elif knock:
		list = ["KAPOW!", "WHAM!", "BOOM!", "KRAK!", "SMASH!"]
		col = Color(1.0, 0.55, 0.1)
	words.append({"p": Vector2(tg.position.x + randf_range(-40.0, 40.0), tg.position.y - tg.d.h * G.CHAR_SCALE * randf_range(0.75, 1.0) - tg.z), "t": 0.0, "s": list.pick_random(), "c": col, "r": randf_range(-0.3, 0.3), "big": knock})

func _hit_prop(p: Node2D) -> void:
	var hp: int = p.get_meta("hp") - 1
	p.set_meta("hp", hp)
	sparks.append({"p": p.position + Vector2(randf_range(-200.0, 200.0) if p == car else 0.0, -70), "t": 0.0})
	if p == car:
		G.score += 300
		var s: Sprite2D = p.get_child(0)
		var want := "car1" if hp > 32 else ("car2" if hp > 14 else "car3")
		var tx := G.tex("props/%s.png" % want)
		if tx != null and s.texture != tx:
			s.texture = tx
			s.offset = Vector2(-tx.get_width() * 0.5, -tx.get_height())
			var k: float = PROP_H["car"] / tx.get_height()
			s.scale = Vector2(k, k)
			fx.burst(p.position + Vector2(randf_range(-150.0, 150.0), -120), "vending")
			G.sfx("break")
			shake(10.0)
		if hp % 3 == 0:
			words.append({"p": p.position + Vector2(randf_range(-220.0, 220.0), -190), "t": 0.0, "s": ["CRUNCH!", "CLANG!", "SMASH!", "BONK!", "KRAK!"].pick_random(), "c": Color(1.0, 0.85, 0.2), "r": randf_range(-0.25, 0.25), "big": false})
		if hp <= 0:
			car_wrecked = true
			props.erase(p)
			for i in 4:
				fx.burst(p.position + Vector2(randf_range(-260.0, 260.0), -100), "tyres")
			words.append({"p": p.position + Vector2(0, -230), "t": 0.0, "s": "KA-BOOM!", "c": Color(1.0, 0.45, 0.1), "r": -0.1, "big": true})
			G.sfx("break")
			G.sfx("glass")
			shake(16.0)
		return
	if hp > 0:
		var tw := create_tween()
		tw.tween_property(p, "rotation", 0.09, 0.05)
		tw.tween_property(p, "rotation", -0.06, 0.07)
		tw.tween_property(p, "rotation", 0.0, 0.07)
		return
	G.sfx("break")
	words.append({"p": p.position + Vector2(0, -150), "t": 0.0, "s": ["CRASH!", "SMASH!", "KRUNCH!"].pick_random(), "c": Color(0.95, 0.95, 0.9), "r": randf_range(-0.25, 0.25), "big": true})
	props.erase(p)
	fx.burst(p.position + Vector2(0, -60), p.get_meta("kind"))
	var r := randf()
	var drop := ""
	if r < 0.34: drop = ["burger", "burger", "soda", "soda", "chicken"].pick_random()
	elif r < 0.62: drop = ["pipe", "knife", "bat", "wrench", "plank", "bottle", "axe", "chain"].pick_random()
	elif r < 0.88: drop = "cash"
	if drop != "":
		drop_item(drop, p.position + Vector2(0, 6), -1)
	p.queue_free()
	G.score += 100

func drop_item(kind: String, at: Vector2, uses: int) -> void:
	var s := Sprite2D.new()
	var tx := G.tex("props/%s.png" % kind)
	s.texture = tx
	s.centered = false
	s.offset = Vector2(-tx.get_width() * 0.5, -tx.get_height())
	var k: float = (float(G.WEAPONS[kind].len) / tx.get_width()) if G.WEAPONS.has(kind) else (PICK_H[kind] / tx.get_height())
	s.scale = Vector2(k, k)
	var n := Node2D.new()
	n.add_child(s)
	n.position = Vector2(at.x, clampf(at.y, G.FLOOR_TOP, G.FLOOR_BOT))
	n.set_meta("kind", kind)
	n.set_meta("uses", uses)
	n.set_meta("t", 0.0)
	ents.add_child(n)
	pickups.append(n)

func _update_pickups(delta: float) -> void:
	for n in pickups.duplicate():
		var t: float = n.get_meta("t") + delta
		n.set_meta("t", t)
		var s: Sprite2D = n.get_child(0)
		s.position.y = -maxf(0.0, sin(minf(t, 0.5) / 0.5 * PI) * 60.0) - absf(sin(t * 3.0)) * 5.0
		if t > 12.0:
			s.visible = int(t * 10.0) % 2 == 0
		if t > 15.0:
			pickups.erase(n)
			n.queue_free()
			continue
		if t < 0.4:
			continue
		for pl in players:
			if pl.dead or pl.hp <= 0.0 or pl.z > 30.0 or pl.state in ["fall", "down", "dying"]:
				continue
			if absf(n.position.x - pl.position.x) < 56.0 and absf(n.position.y - pl.position.y) < 30.0:
				var kind: String = n.get_meta("kind")
				if G.WEAPONS.has(kind):
					# stand on it and press attack to pick it up (or swap for the one you hold)
					if not (pl.just("attack") and pl.state in ["idle", "walk"]):
						continue
					if pl.weapon != "":
						drop_item(pl.weapon, pl.position + Vector2(-pl.facing * 40.0, 0), pl.weapon_uses)
					var u: int = n.get_meta("uses")
					pl.weapon = kind
					pl.weapon_uses = u if u > 0 else int(G.WEAPONS[kind].uses)
					pl.go("pickup", "idle")
					words.append({"p": pl.position + Vector2(0, -pl.d.h * G.CHAR_SCALE - 30.0), "t": 0.1, "s": kind.to_upper() + "!", "c": Color(0.6, 0.95, 1.0), "r": 0.0, "big": false})
				else:
					match kind:
						"burger": pl.heal(pl.max_hp * 0.35)
						"soda": pl.heal(pl.max_hp * 0.18)
						"chicken": pl.heal(pl.max_hp)
						"cash": G.score += 1000
				G.sfx("pickup")
				pickups.erase(n)
				n.queue_free()
				break

func spawn_bolt(from: Fighter) -> void:
	bolts.append({"p": Vector2(from.position.x + from.facing * 80.0, from.position.y), "dir": from.facing, "t": 0.0})
	G.sfx("swing", 1.6)

func _update_bolts(delta: float) -> void:
	for b in bolts:
		b.t += delta
		b.p.x += b.dir * 760.0 * delta
		for pl in players:
			if b.t < 9.0 and not pl.dead and absf(b.p.x - pl.position.x) < 34.0 and absf(b.p.y - pl.position.y) < 24.0 and pl.z < 100.0:
				if pl.take_hit(11.0 * G.enemy_dmg_mult(), b.dir, false):
					G.sfx("hit1")
					sparks.append({"p": Vector2(pl.position.x, pl.position.y - 150.0), "t": 0.0})
				b.t = 9.0
	bolts = bolts.filter(func(b): return b.t < 2.2)

func on_death(f: Fighter) -> void:
	if f.is_player:
		G.plives[f.pad] -= 1
		if G.plives[f.pad] < 0:
			# this hero is out; the game ends when nobody is left standing
			if players.all(func(p): return p.dead) and not done:
				over_t = 0.0
				G.music("")
			return
		for e in enemies:
			e.take_hit(4.0, 1 if e.position.x > f.position.x else -1, true)
		f.revive(Vector2(cam_x + 260.0 + f.pad * 90.0, 590.0))
	else:
		enemies.erase(f)
		bosses.erase(f)
		if f.cid == "krone":
			G.voice("krone_end", true)
		if focus == f:
			focus = null
		G.score += int(f.d.get("score", 200)) * (3 if f.is_boss else 1)
		f.queue_free()
