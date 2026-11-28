extends Node2D
class_name Fighter
## A hero or an enemy. position = feet on the floor (x along the street, y = depth), z = jump height.

const ATK := {
	"atk1": {"dur": 0.22, "at": 0.07, "dmg": 8.0, "knock": false, "reach": 1.0},
	"atk2": {"dur": 0.36, "at": 0.14, "dmg": 13.0, "knock": false, "reach": 1.1},
	"atk3": {"dur": 0.44, "at": 0.16, "dmg": 18.0, "knock": true, "reach": 1.15},
}
const COMBO := ["atk1", "atk1", "atk2"]      # punch button: jab, jab, power punch (knocks down)
const KICKS := [
	{"name": "atk3", "dur": 0.4, "at": 0.15, "dmg": 14.0, "knock": false, "reach": 1.25, "kick": true},
	{"name": "atk3", "dur": 0.46, "at": 0.16, "dmg": 19.0, "knock": true, "reach": 1.3, "kick": true},
]
const GRAV := 1700.0

var stage
var cid := ""
var d := {}
var ai := ""
var is_player := false
var is_boss := false
var hp := 100.0
var max_hp := 100.0
var facing := 1
var z := 0.0
var vz := 0.0
var vel := Vector2.ZERO
var state := "idle"
var t := 0.0
var anim_t := 0.0
var invuln := 0.0
var flash := 0.0
var dead := false
var spr: Sprite2D
var sc := 1.0
var base_mod := Color.WHITE
var cur := {}
var struck := false
var hit_list: Array = []
var combo := 0
var combo_timer := 0.0
var buffered := ""          # "p" or "k": the next attack queued during this one
var air_atk := false
var kick_n := 0
var weapon := ""
var weapon_uses := 0
var wpn: Sprite2D
var drop := ""
var ai_cd := 1.0
var ai_think := 0.0
var ai_goal := Vector2.ZERO
var entered := false
var pad := 0               # which player's controls drive this hero
var grabbed: Fighter       # the enemy this hero is holding
var holder: Fighter        # the hero holding this enemy
var knees := 0
var cur_frame := "idle"
var walk_dist := 0.0
var trail := []           # recent weapon tip angles for the swing streak
var knee_t := 0.0

func setup(p_stage, p_cid: String, player: bool, boss := false, elite := false) -> void:
	stage = p_stage
	cid = p_cid
	d = G.CHARS[cid]
	ai = d.get("ai", "")
	is_player = player
	is_boss = boss
	var big := boss and cid != "krone"
	max_hp = float(d.hp) * (2.6 if big else 1.0) * (1.35 if elite and not player else 1.0) * (1.0 if player else G.enemy_hp_mult())
	hp = max_hp
	sc = (float(d.h) * G.CHAR_SCALE) * (1.1 if big else 1.0) / G.frame(cid, "idle").get_height()
	spr = Sprite2D.new()
	spr.centered = false
	spr.scale = Vector2(sc, sc)
	add_child(spr)
	if elite and not player:
		base_mod = Color(1.0, 0.74, 0.7)
	if big:
		base_mod = base_mod * Color(1.0, 0.92, 0.82)
	spr.modulate = base_mod
	ai_cd = randf_range(0.6, 1.6)
	drop = d.get("drop", "")
	if player:
		wpn = Sprite2D.new()
		wpn.centered = false
		wpn.visible = false
		add_child(wpn)
	set_frame("idle")

func fr(f: String) -> String:
	# the wheelchair boss sheet has a different frame order
	if cid == "krone":
		match f:
			"hurt": return "atk4"
			"fall": return "hurt"
			"walk3": return "walk1"
			"walk4": return "walk2"
			"getup": return "idle"
	if f == "fall": return "hurt"
	if f == "getup": return "jump"
	return f

func set_frame(f: String) -> void:
	var tx := G.frame(cid, fr(f))
	if tx == null:
		return
	cur_frame = fr(f)
	spr.texture = tx
	var a := G.anchor(cid, cur_frame)
	spr.offset = Vector2(-float(a.get("x", tx.get_width() * 0.5)), -tx.get_height())

func go(s: String, f := "") -> void:
	state = s
	t = 0.0
	if spr != null and s != "pickup":
		spr.scale = Vector2(sc, sc)      # undo the pickup squash if something interrupted it
	if f != "":
		set_frame(f)

func _draw() -> void:
	var r := (float(d.h) * G.CHAR_SCALE) * 0.17 * (1.0 - minf(z, 300.0) / 600.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.26))
	draw_circle(Vector2.ZERO, r, Color(0, 0, 0, 0.4))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if trail.size() >= 2 and wpn != null and wpn.visible and G.WEAPONS.has(weapon):
		# white swing streak following the weapon tip
		var piv := wpn.position
		var L: float = float(G.WEAPONS[weapon].len) * 0.92
		for i in trail.size() - 1:
			var a0: float = trail[i]
			var a1: float = trail[i + 1]
			var k := float(i + 1) / trail.size()
			if absf(a1 - a0) < 0.02:
				continue          # no sweep between these two samples: nothing to draw (and a flat polygon can't be triangulated)
			var p := PackedVector2Array([piv + Vector2(cos(a0), sin(a0)) * L * 0.35, piv + Vector2(cos(a0), sin(a0)) * L, piv + Vector2(cos(a1), sin(a1)) * L, piv + Vector2(cos(a1), sin(a1)) * L * 0.35])
			draw_colored_polygon(p, Color(1, 1, 1, 0.45 * k))

func _physics_process(delta: float) -> void:
	if dead:
		return
	t += delta
	anim_t += delta
	if state != "attack":
		trail.clear()
	invuln = maxf(0.0, invuln - delta)
	flash = maxf(0.0, flash - delta)
	combo_timer -= delta
	match state:
		"idle", "walk":
			if is_player: _player_ground(delta)
			else: _ai_ground(delta)
		"attack": _attack(delta)
		"jump": _air(delta)
		"dash": _dash(delta)
		"grab": _grab(delta)
		"pose":
			if t > 0.3:
				go("idle", "idle")
		"pickup":
			# quick dip to scoop an item off the floor
			spr.scale = Vector2(sc, sc * (1.0 - 0.14 * sin(minf(t / 0.24, 1.0) * PI)))
			if t > 0.24:
				spr.scale = Vector2(sc, sc)
				go("idle", "idle")
		"held":
			# carried by a hero; let go if they lost their grip
			if holder == null or not is_instance_valid(holder) or holder.grabbed != self:
				release()
		"thrown":
			z += vz * delta
			vz -= 1500.0 * delta
			position.x += vel.x * delta
			stage.thrown_hit(self)
			if z <= 0.0 and vz < 0.0:
				z = 0.0
				go("down", "ko")
				G.sfx("bodyfall", 1.0, -1.0)
				stage.shake(7.0)
		"hurt":
			position.x += vel.x * delta
			vel.x *= 0.86
			if t > (0.16 if (is_boss or ai == "heavy") else 0.3):
				go("idle", "idle")
		"fall":
			z += vz * delta
			vz -= 1500.0 * delta
			position.x += vel.x * delta
			if z <= 0.0 and vz < 0.0:
				z = 0.0
				go("down", "ko")
				G.sfx("bodyfall", 1.0, -2.0)
				stage.shake(5.0)
		"down":
			if t > 0.85:
				if hp <= 0.0:
					go("dying")
					if is_boss or is_player: G.sfx("ko")
				else:
					go("getup", "getup")
		"getup":
			if t > 0.28:
				invuln = 1.3 if is_player else 0.25
				go("idle", "idle")
		"dying":
			spr.visible = int(t * 18.0) % 2 == 0
			if t > 0.9:
				dead = true
				spr.visible = false
				stage.on_death(self)
				return
	position.y = clampf(position.y, G.FLOOR_TOP, G.FLOOR_BOT)
	if is_player:
		position.x = clampf(position.x, stage.cam_x + 45.0, stage.cam_x + G.W - 45.0)
	else:
		if position.x > stage.cam_x + 30.0 and position.x < stage.cam_x + G.W - 30.0:
			entered = true
		if entered:
			position.x = clampf(position.x, stage.cam_x - 60.0, stage.cam_x + G.W + 60.0)
	spr.position.y = -z
	spr.flip_h = facing < 0
	var ax: float = G.anchor(cid, cur_frame).get("x", spr.texture.get_width() * 0.5)
	spr.offset.x = -(spr.texture.get_width() - ax) if facing < 0 else -ax      # mirror the anchor too
	if G.stopped() and flash > 0.0:
		spr.position.x = randf_range(-4.0, 4.0)       # shudder while the hit freezes
	else:
		spr.position.x = 0.0
	var m := base_mod
	if flash > 0.0:
		m = Color(2.2, 2.2, 2.2)
	elif invuln > 0.0 and is_player and int(anim_t * 20.0) % 2 == 0:
		m.a = 0.45
	spr.modulate = m
	if wpn != null:
		_update_weapon()
	queue_redraw()

func _walk_anim(moving: bool) -> void:
	# frames advance with distance travelled, so feet plant instead of sliding
	if moving:
		if state != "walk":
			state = "walk"
			anim_t = 0.0
		var n := G.walk_frames(cid)
		walk_dist += vel.length() * get_physics_process_delta_time()
		# one full cycle covers two strides of the art, so planted feet keep pace with the ground
		var cyc: float = float(G.anchor(cid, "_walk").get("cycle", spr.texture.get_height() * 0.68))
		var step := cyc * sc / n
		set_frame("walk%d" % (int(walk_dist / step) % n + 1))
	else:
		state = "idle"
		set_frame("idle")

const GRIP := {"pipe": [0.1, 0.27, 16.7], "knife": [0.1, 0.64, -7.0]}   # grip point (fractions) and tilt of the art

var _wpn_behind := false

func _loc(p: Vector2) -> Vector2:
	# a point in the current frame's texture -> fighter-local position (before mirroring)
	var ax: float = G.anchor(cid, cur_frame).get("x", spr.texture.get_width() * 0.5)
	return Vector2((p.x - ax) * sc, (p.y - spr.texture.get_height()) * sc)

func _update_weapon() -> void:
	# between swings the weapon is carried on the body (long ones slung on the shoulder behind the
	# torso, short ones tucked in the belt) so it moves with the body instead of the swinging walk arms;
	# a swing draws it from over the shoulder and whips it through the punching fist
	if weapon == "" or state in ["hurt", "fall", "down", "getup", "dying"]:
		wpn.visible = false
		return
	var tx := G.tex("props/%s.png" % weapon)
	var k: float = float(G.WEAPONS[weapon].len) / tx.get_width()
	var g: Array = GRIP.get(weapon, [0.1, 0.5, 0.0])
	var a := G.anchor(cid, cur_frame)
	var th := float(spr.texture.get_height())
	var top := float(a.get("top", 0))
	var hd: Array = a.get("head", [a.get("x", spr.texture.get_width() * 0.5), top + th * 0.045])
	var hx := float(hd[0])
	var bh := th - top                                   # body height in this frame
	var shoulder := _loc(Vector2(hx + bh * 0.07, top + bh * 0.34))
	var short: bool = float(G.WEAPONS[weapon].len) < 90.0
	var bob := sin(walk_dist * 0.05) * 2.0 if state == "walk" else 0.0
	var piv: Vector2
	var ang: float
	var behind := false
	if state == "attack" and cur.get("armed", false):
		var wind: float = cur.at * 0.55
		if t < wind:
			piv = shoulder + Vector2(-4.0, -6.0) * sc
			ang = deg_to_rad(lerpf(-140.0, -165.0, t / wind))      # cock it back over the shoulder
			behind = not short
		else:
			var u: float = clampf((t - wind) / (cur.at * 0.6), 0.0, 1.0)
			u = 1.0 - pow(1.0 - u, 3.0)
			var hand := shoulder
			if a.has("hand"):
				hand = _loc(Vector2(a.hand[0], a.hand[1])) + Vector2(-10.0, 0.0) * sc
			piv = shoulder.lerp(hand, u)
			ang = deg_to_rad(lerpf(-165.0, 20.0, u))                # whip it through the target
			trail.append(ang if facing > 0 else PI - ang)
			if trail.size() > 6:
				trail.pop_front()
	elif short:
		# tucked in the belt, handle up, so it rides with the hips
		piv = _loc(Vector2(hx + bh * 0.06, top + bh * 0.47)) + Vector2(0.0, bob)
		ang = deg_to_rad(100.0)
	else:
		# slung on the shoulder: grip behind the chest, barrel up and back past the head
		piv = _loc(Vector2(hx + bh * 0.02, top + bh * 0.33)) + Vector2(0.0, bob)
		ang = deg_to_rad(-140.0)
		behind = true
	if behind != _wpn_behind:
		move_child(wpn, 0 if behind else get_child_count() - 1)
		_wpn_behind = behind
	ang -= deg_to_rad(float(g[2]))
	wpn.visible = true
	wpn.texture = tx
	wpn.offset = Vector2(-tx.get_width() * float(g[0]), -tx.get_height() * float(g[1]))
	wpn.scale = Vector2(k * facing, k)
	wpn.rotation = ang * facing
	wpn.position = Vector2(piv.x * facing, piv.y - z)

# ---------------------------------------------------------------- input ----
func _act(a: String) -> String:
	# one player: every key set and pad works. Two players: each hero listens to its own set
	return a if G.heroes.size() < 2 else "p%d_%s" % [pad + 1, a]

func just(a: String) -> bool:
	return Input.is_action_just_pressed(_act(a))

func held(a: String) -> bool:
	return Input.is_action_pressed(_act(a))

func _vec() -> Vector2:
	return Input.get_vector(_act("left"), _act("right"), _act("up"), _act("down"))

# ---------------------------------------------------------------- grabs ----
func _grab(delta: float) -> void:
	var e := grabbed
	if e == null or not is_instance_valid(e) or e.dead or e.state != "held":
		grabbed = null
		go("idle", "idle")
		return
	var s := G.CHAR_SCALE
	e.position = Vector2(position.x + facing * 62.0 * s, position.y + 1.0)
	e.facing = -facing
	knee_t -= delta
	set_frame("atk3" if knee_t > 0.0 else "atk1")
	var mv := _vec()
	if just("jump") or (just("attack") and absf(mv.x) > 0.4):
		# throw: forward by default, or over the shoulder if holding the other way
		var dir := facing
		if absf(mv.x) > 0.4:
			dir = 1 if mv.x > 0.0 else -1
		facing = dir
		grabbed = null
		e.thrown(dir, 16.0 * d.pow)
		stage.hit_fx(e, true, "", dir)
		G.sfx("swing", 0.7)
		go("pose", "atk2")
	elif (just("attack") or just("kick")) and knee_t <= 0.0:
		knees += 1
		knee_t = 0.2
		var finish := knees >= 3
		stage.hit_fx(e, finish, "", facing)
		if e.held_hit(9.0 * d.pow, finish, facing):
			grabbed = null
			go("pose", "atk3")
	elif t > (1.0 if e.is_boss else 2.4):
		e.release()
		grabbed = null
		go("idle", "idle")

func be_held(by: Fighter) -> void:
	holder = by
	vel = Vector2.ZERO
	go("held", "hurt")

func release() -> void:
	holder = null
	ai_cd = 0.5
	go("idle", "idle")

func held_hit(dmg: float, finish: bool, dir: int) -> bool:
	# a knee from the hero holding us; returns true when it knocks us out of the hold
	hp -= dmg
	flash = 0.1
	if hp <= 0.0 or finish:
		holder = null
		vz = 440.0
		vel = Vector2(dir * 260.0, 0.0)
		go("fall", "fall")
		return true
	return false

func thrown(dir: int, dmg: float) -> void:
	holder = null
	hp -= dmg
	facing = -dir
	vz = 430.0
	vel = Vector2(dir * 660.0, 0.0)
	hit_list.clear()
	go("thrown", "fall")

# --------------------------------------------------------------- player ----
func _player_ground(delta: float) -> void:
	var mv := _vec()
	vel = Vector2(mv.x * d.spd, mv.y * d.spd * 0.62)
	if absf(mv.x) > 0.1:
		facing = 1 if mv.x > 0.0 else -1
	position += vel * delta
	_walk_anim(mv.length() > 0.1)
	if weapon == "" and absf(mv.x) > 0.3:
		var e: Fighter = stage.grab_candidate(self)       # walk into an enemy to grab them
		if e != null:
			grabbed = e
			knees = 0
			knee_t = 0.0
			e.be_held(self)
			go("grab", "atk1")
			return
	if just("jump"):
		vz = 650.0
		vel.y = 0.0
		air_atk = false
		hit_list.clear()
		go("jump", "jump")
		G.sfx("jump")
	else:
		var p := just("attack")
		var k := just("kick")
		if (p and (k or held("kick"))) or (k and held("attack")):
			# punch + kick together: spinning clear-out that hits both sides (costs a little health)
			_start_attack(SPECIAL.duplicate())
		elif k:
			_start_attack(_next_kick())
		elif p:
			_start_attack(_next_attack())

func _next_attack() -> Dictionary:
	if combo_timer <= 0.0:
		combo = 0
	if weapon != "":
		# armed: wind up from the stance, then lash out on the extended-arm frame
		return {"name": "idle", "dur": 0.36, "at": 0.16, "dmg": 12.0, "knock": G.WEAPONS[weapon].knock or combo >= 2, "reach": 1.1, "armed": true}
	var a: Dictionary = ATK[COMBO[combo]].duplicate()
	a["name"] = COMBO[combo]
	if combo == COMBO.size() - 1:
		a["knock"] = true
		a["dmg"] = 18.0
	return a

func _next_kick() -> Dictionary:
	# kick button: a high kick, and a second kick in quick succession knocks down
	if combo_timer <= 0.0:
		kick_n = 0
	var a: Dictionary = KICKS[mini(kick_n, KICKS.size() - 1)].duplicate()
	return a

func _start_attack(a: Dictionary) -> void:
	cur = a
	struck = false
	buffered = ""
	hit_list.clear()
	go("attack", a.name)
	G.sfx("swing", 1.0 if not a.knock else 0.8)

const SPECIAL := {"name": "atk2", "dur": 0.46, "at": 0.1, "dmg": 20.0, "knock": true, "reach": 1.35, "both": true, "special": true}

func _attack(_delta: float) -> void:
	# punch and kick pressed a moment apart still count as "together" for the special
	if is_player and t <= 0.1 and not cur.get("special", false) and not cur.get("armed", false) and not struck:
		var other := "attack" if cur.get("kick", false) else "kick"
		if just(other):
			_start_attack(SPECIAL.duplicate())
			return
	if is_player and t > 0.05 and not cur.get("special", false):
		if just("attack"):
			buffered = "p"
		elif just("kick"):
			buffered = "k"
	if cur.get("armed", false) and cur_frame != "atk1" and t >= cur.at * 0.55:
		set_frame("atk1")
	if not struck and t >= cur.at:
		struck = true
		if cur.get("bolt", false):
			stage.spawn_bolt(self)
			return
		var dmg: float = cur.dmg * d.pow
		var reach: float = (d.reach * G.CHAR_SCALE) * cur.reach
		var snd := ""
		if is_player and weapon != "" and cur.get("armed", false):
			dmg *= G.WEAPONS[weapon].dmg
			reach += G.WEAPONS[weapon].reach
			snd = G.WEAPONS[weapon].snd
		var n: int = stage.strike(self, reach, dmg, cur.knock, cur.get("both", false), snd)
		if is_player:
			if n > 0:
				if cur.get("special", false):
					hp = maxf(1.0, hp - 6.0)
				elif cur.get("kick", false):
					kick_n += 1
					combo_timer = 0.6
				else:
					combo = (combo + 1) % COMBO.size()
					combo_timer = 0.6
				if weapon != "" and cur.get("armed", false):
					weapon_uses -= 1
					if weapon_uses <= 0:
						if weapon == "bottle" or weapon == "plank": G.sfx("glass" if weapon == "bottle" else "break")
						weapon = ""
			else:
				combo = 0
				kick_n = 0
	if t >= cur.dur or (buffered != "" and struck and t >= cur.dur * 0.7):
		var again := buffered if is_player else ""
		go("idle", "idle")
		if again == "k":
			_start_attack(_next_kick())
		elif again == "p":
			_start_attack(_next_attack())

func _air(delta: float) -> void:
	z += vz * delta
	vz -= GRAV * delta
	position.x += vel.x * delta
	if is_player and not air_atk and (just("attack") or just("kick")):
		air_atk = true
		set_frame("atk4")
		G.sfx("swing", 0.85)
	if air_atk:
		stage.strike(self, (d.reach * G.CHAR_SCALE) * 1.05, 15.0 * d.pow, true, false, "")
	if z <= 0.0 and vz < 0.0:
		z = 0.0
		go("idle", "idle")

func _dash(delta: float) -> void:
	position.x += vel.x * delta
	stage.strike(self, (d.reach * G.CHAR_SCALE) * 0.9, cur.dmg * d.pow, true, false, "")
	if t >= cur.dur:
		go("idle", "idle")

func heal(v: float) -> void:
	hp = minf(max_hp, hp + v)

func revive(at: Vector2) -> void:
	dead = false
	hp = max_hp
	position = at
	z = 380.0
	vz = 0.0
	vel = Vector2.ZERO
	invuln = 2.5
	weapon = ""
	weapon_uses = 0
	grabbed = null
	spr.visible = true
	go("jump", "jump")

# ------------------------------------------------------------------ hit ----
func take_hit(dmg: float, dir: int, knock: bool) -> bool:
	if dead or invuln > 0.0 or state in ["fall", "down", "getup", "dying", "thrown"]:
		return false
	if grabbed != null:                 # getting hit breaks the hold
		if is_instance_valid(grabbed) and grabbed.state == "held":
			grabbed.release()
		grabbed = null
	holder = null
	hp -= dmg
	flash = 0.1
	facing = -dir
	trail.clear()
	if hp <= 0.0 or knock or z > 0.0:
		if is_player and weapon != "":
			stage.drop_item(weapon, position, weapon_uses)      # knocked down: the weapon goes flying
			weapon = ""
		elif not is_player and drop != "" and randf() < (1.0 if is_boss and hp <= 0.0 else (0.6 if hp <= 0.0 else 0.3)):
			stage.drop_item(drop, position, -1)                 # enemies lose theirs too - grab it
			drop = ""
		vz = 440.0
		vel = Vector2(dir * (300.0 if hp <= 0.0 else 240.0), 0.0)
		go("fall", "fall")
	else:
		vel = Vector2(dir * 110.0, 0.0)
		go("hurt", "hurt")
	return true

# ------------------------------------------------------------------- AI ----
func _ai_ground(delta: float) -> void:
	var p: Fighter = stage.target_for(self)
	ai_cd -= delta
	ai_think -= delta
	if p == null or p.dead:
		_walk_anim(false)
		return
	var dx := p.position.x - position.x
	var dy := p.position.y - position.y
	var waiting := ai_cd > 0.5
	if ai_think <= 0.0:
		ai_think = randf_range(0.25, 0.55)
		var side := -1.0 if dx > 0.0 else 1.0
		var dist: float = (d.reach * G.CHAR_SCALE) * 0.8
		var off := 0.0
		if ai == "krone":
			dist = 430.0
		elif waiting:
			dist += randf_range(60.0, 170.0)
			off = randf_range(-80.0, 80.0)
		var lo: float = stage.cam_x + 60.0
		var hi: float = stage.cam_x + G.W - 60.0
		var gx := p.position.x + side * dist
		if gx < lo or gx > hi:
			gx = p.position.x - side * dist      # no room on this side: go round the other way
		ai_goal = Vector2(clampf(gx, lo, hi), p.position.y + off)
	var to := ai_goal - position
	var moving := to.length() > 14.0
	if moving:
		vel = to.normalized() * d.spd
		vel.y *= 0.7
		position += vel * delta
	# keep a little personal space so a wave spreads out instead of stacking on one spot
	for o in stage.enemies:
		if o == self or not is_instance_valid(o) or o.dead or o.state in ["held", "thrown"]:
			continue
		var dd: Vector2 = position - o.position
		if absf(dd.x) < 64.0 and absf(dd.y) < 22.0:
			var sx := signf(dd.x) if absf(dd.x) > 1.0 else (1.0 if get_instance_id() > o.get_instance_id() else -1.0)
			position.x += sx * 70.0 * delta       # sideways only: keep them in the hero's lane so fights stay reachable
	facing = 1 if dx > 0.0 else -1
	_walk_anim(moving)
	if ai_cd > 0.0 or not entered or p.state in ["fall", "down", "getup", "dying"] or p.invuln > 0.6:
		return
	var adx := absf(dx)
	var ady := absf(dy)
	var cd_lo := 0.55 if is_boss else 0.9
	var cd_hi := 1.3 if is_boss else 2.2
	if ai == "krone":
		if adx < 175.0 and ady < 32.0:
			_enemy_attack("atk2", true)
		elif ady < 24.0 and randf() < 0.6:
			_start_attack({"name": "atk1", "dur": 0.7, "at": 0.35, "dmg": 12.0, "knock": false, "reach": 1.0, "bolt": true})
		elif randf() < 0.35:
			cur = {"dmg": 18.0, "dur": 0.85}
			hit_list.clear()
			vel = Vector2(facing * 620.0, 0.0)
			go("dash", "atk3")
			G.sfx("swing", 0.6)
		ai_cd = randf_range(0.7, 1.4)
		return
	if ady < 22.0 and adx < (d.reach * G.CHAR_SCALE) * 0.95:
		var r := randf()
		_enemy_attack("atk1" if r < 0.5 else ("atk2" if r < 0.8 else "atk3"), false)
		ai_cd = randf_range(cd_lo, cd_hi)
	elif ai == "heavy" and ady < 30.0 and adx < 430.0 and adx > 160.0 and randf() < 0.02:
		cur = {"dmg": 15.0, "dur": 0.62}
		hit_list.clear()
		vel = Vector2(facing * 520.0, 0.0)
		go("dash", "atk4")
		G.sfx("swing", 0.6)
		ai_cd = randf_range(cd_lo + 0.6, cd_hi + 0.6)
	elif ai == "fast" and adx < 340.0 and adx > 150.0 and ady < 40.0 and randf() < 0.03:
		vz = 560.0
		vel = Vector2(facing * 400.0, 0.0)
		air_atk = true
		hit_list.clear()
		go("jump", "atk4")
		ai_cd = randf_range(cd_lo, cd_hi)
	elif ai == "sword" and ady < 22.0 and adx < (d.reach * G.CHAR_SCALE) * 1.1:
		_enemy_attack("atk4" if randf() < 0.4 else "atk2", randf() < 0.3)
		ai_cd = randf_range(cd_lo, cd_hi)

func _enemy_attack(n: String, knock: bool) -> void:
	var base: Dictionary = ATK[n] if ATK.has(n) else ATK["atk3"]
	var a := base.duplicate()
	a["name"] = n
	a["at"] = a.at + 0.14        # telegraph so the player can react
	a["dur"] = a.dur + 0.2
	a["dmg"] = a.dmg * 0.7
	if knock: a["knock"] = true
	_start_attack(a)
