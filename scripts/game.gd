extends Node
## Global data, helpers, input map and procedural sound effects.

const W := 1280.0
const H := 720.0
const FLOOR_TOP := 462.0
const FLOOR_BOT := 704.0
const HERO_IDS := ["travis", "magnus", "cherry"]
const CHAR_SCALE := 1.15      # in-stage size of every fighter (1.0 = the arcade-original proportion)

# h = on-screen height in px at 720p (heroes ~42% of the screen, like the arcade original)
const CHARS := {
	"travis": {"name": "TRAVIS", "h": 300, "hp": 120, "spd": 265, "pow": 1.0, "reach": 100, "blurb": "Framed by the Crown.\nThe cuffs are still on.", "stats": [3, 3, 3]},
	"magnus": {"name": "IRON MAGNUS", "h": 338, "hp": 160, "spd": 205, "pow": 1.45, "reach": 108, "blurb": "Dock foreman.\nThey burned his union hall.", "stats": [5, 1, 4]},
	"cherry": {"name": "CHERRY", "h": 276, "hp": 95, "spd": 330, "pow": 0.8, "reach": 92, "blurb": "Courier. Mechanic.\nShe holds the grid key.", "stats": [2, 5, 2]},
	"dreads": {"name": "DREADS", "h": 300, "hp": 46, "spd": 150, "pow": 0.8, "reach": 92, "ai": "brawler", "score": 300, "drop": "chain"},
	"ember": {"name": "EMBER", "h": 282, "hp": 38, "spd": 190, "pow": 0.7, "reach": 96, "ai": "brawler", "score": 300, "drop": "bottle"},
	"striker": {"name": "STRIKER", "h": 302, "hp": 56, "spd": 140, "pow": 1.0, "reach": 112, "ai": "brawler", "score": 400, "drop": "baton"},
	"roxie": {"name": "ROXIE", "h": 288, "hp": 52, "spd": 180, "pow": 0.95, "reach": 112, "ai": "brawler", "score": 500, "drop": "baton"},
	"kage": {"name": "KAGE", "h": 286, "hp": 58, "spd": 255, "pow": 1.0, "reach": 96, "ai": "fast", "score": 700, "drop": "knife"},
	"beast": {"name": "BEAST", "h": 352, "hp": 110, "spd": 120, "pow": 1.5, "reach": 110, "ai": "heavy", "score": 900, "drop": "wrench"},
	"stutz": {"name": "STUTZ", "h": 362, "hp": 125, "spd": 125, "pow": 1.6, "reach": 114, "ai": "heavy", "score": 1000},
	"kabuto": {"name": "KABUTO", "h": 330, "hp": 105, "spd": 160, "pow": 1.5, "reach": 150, "ai": "sword", "score": 1200, "drop": "katana"},
	"krone": {"name": "BARON KRONE", "h": 292, "hp": 420, "spd": 170, "pow": 1.3, "reach": 120, "ai": "krone", "score": 10000},
}

# dmg = damage multiplier, reach = extra reach in px, uses = hits before it breaks, len = on-screen length,
# knock = every swing knocks down, snd = impact sound
const WEAPONS := {
	"pipe": {"dmg": 1.6, "reach": 36, "uses": 12, "len": 105, "knock": false, "snd": "clang"},
	"knife": {"dmg": 2.0, "reach": 20, "uses": 8, "len": 72, "knock": false, "snd": "slash"},
	"bat": {"dmg": 1.8, "reach": 46, "uses": 12, "len": 140, "knock": true, "snd": "wood"},
	"baton": {"dmg": 1.5, "reach": 36, "uses": 14, "len": 112, "knock": false, "snd": "wood"},
	"katana": {"dmg": 2.4, "reach": 62, "uses": 9, "len": 172, "knock": false, "snd": "slash"},
	"wrench": {"dmg": 1.9, "reach": 28, "uses": 10, "len": 100, "knock": false, "snd": "clang"},
	"chain": {"dmg": 1.5, "reach": 74, "uses": 10, "len": 178, "knock": false, "snd": "clang"},
	"bottle": {"dmg": 2.0, "reach": 18, "uses": 3, "len": 74, "knock": false, "snd": "glass"},
	"plank": {"dmg": 1.9, "reach": 44, "uses": 6, "len": 142, "knock": true, "snd": "wood"},
	"axe": {"dmg": 2.7, "reach": 40, "uses": 6, "len": 136, "knock": true, "snd": "slash"},
}

const STAGES := [
	{"name": "LOWSIDE ALLEY", "bg": 1, "fx": ["rain", "flicker", "steam"], "pool": ["dreads", "ember", "striker"], "boss": ["dreads"], "tag": "The lights are out. The Crown is moving in."},
	{"name": "SUBWAY LINE 9", "bg": 2, "fx": ["flicker", "dust"], "pool": ["dreads", "ember", "striker", "roxie"], "boss": ["roxie"], "newcomer": true, "tag": "Last train to nowhere."},
	{"name": "LINE 9 EXPRESS", "bg": 11, "file": "bg11.png", "fx": ["train"], "pool": ["dreads", "ember", "striker", "roxie"], "boss": ["striker", "roxie"], "props": ["crate", "trashcan"], "tag": "Doors are closed. Nobody gets off."},
	{"name": "NIGHT MARKET", "bg": 3, "newcomer": true, "fx": ["steam", "flicker", "embers"], "pool": ["dreads", "ember", "striker", "roxie", "kage"], "boss": ["kage"], "tag": "Something moves in the smoke."},
	{"name": "THE SCRAPYARD", "bg": 4, "newcomer": true, "fx": ["dust", "flicker"], "pool": ["dreads", "ember", "striker", "roxie", "kage", "beast"], "boss": ["beast"], "tag": "Where the Crown buries its problems."},
	{"name": "BONUS ROUND", "bg": 4, "fx": ["dust", "flicker"], "pool": [], "boss": [], "bonus": true, "tag": "Wreck the Baron's ride!"},
	{"name": "NEON STRIP", "bg": 5, "newcomer": true, "fx": ["rain", "flicker"], "pool": ["ember", "striker", "roxie", "kage", "beast", "stutz"], "boss": ["stutz"], "tag": "Insert coin. Take a beating."},
	{"name": "ROOFTOP DOJO", "bg": 6, "newcomer": true, "fx": ["embers", "dust"], "pool": ["dreads", "striker", "roxie", "kage", "beast", "stutz", "kabuto"], "boss": ["kabuto"], "tag": "The Baron's blade is waiting."},
	{"name": "POWER PLANT", "bg": 7, "fx": ["steam", "embers", "flicker"], "pool": ["dreads", "ember", "striker", "roxie", "kage", "beast", "stutz", "kabuto"], "boss": ["beast", "stutz"], "tag": "Turn the grid back on."},
	{"name": "RAIN BRIDGE", "bg": 8, "fx": ["rain", "storm"], "pool": ["dreads", "ember", "striker", "roxie", "kage", "beast", "stutz", "kabuto"], "boss": ["kage", "kabuto"], "elite": true, "tag": "Half the city is lit. No turning back."},
	{"name": "CROWN TOWER", "bg": 9, "fx": ["dust", "flicker"], "pool": ["striker", "roxie", "kage", "beast", "stutz", "kabuto"], "boss": ["roxie", "stutz"], "elite": true, "tag": "Everyone he has left is in this lobby."},
	{"name": "TOWER ELEVATOR", "bg": 12, "file": "bg12.png", "fx": ["shaft"], "pool": ["striker", "roxie", "kage", "beast", "stutz"], "boss": ["kabuto"], "elite": true, "single": true, "props": [], "tag": "Going up. All the way up."},
	{"name": "THE PENTHOUSE", "bg": 10, "fx": ["embers"], "pool": ["striker", "roxie", "kage", "kabuto"], "boss": ["krone"], "elite": true, "tag": "The lights are on, Baron. Nowhere to hide."},
]

var heroes: Array = ["travis"]      # one entry per player
var plives: Array = [3, 3]           # lives left per player
var stage_idx := 0
var score := 0
# options (saved to user://settings.cfg)
var vol_music := 0.8
var vol_sfx := 0.9
var vol_voice := 1.0
var fullscreen := false
var difficulty := 1                 # 0 easy, 1 normal, 2 hard
var scores: Array = []              # high-score table: [score, who, stage]
const DIFF_NAMES := ["EASY", "NORMAL", "HARD"]
var _tex := {}
var _sfx := {}
var _players: Array[AudioStreamPlayer] = []
var _pi := 0
var _f1: Font       # display face (titles, big numbers)
var _f2: Font       # body face (HUD, small print)
var _music: AudioStreamPlayer
var _music_name := ""
var _voice: AudioStreamPlayer
var cap_name := ""      # subtitle for the line being spoken
var cap_text := ""
var cap_t := 0.0

# spoken catch phrases: file art/audio/v_<key>.wav, [speaker, subtitle]
const LINES := {
	"travis_pick": ["TRAVIS", "Wrong guy to frame."], "travis_special": ["TRAVIS", "Outta my way!"],
	"magnus_pick": ["IRON MAGNUS", "Time to clock in."], "magnus_special": ["IRON MAGNUS", "Iron never breaks!"],
	"cherry_pick": ["CHERRY", "Try and keep up!"], "cherry_special": ["CHERRY", "Special delivery!"],
	"dreads": ["DREADS", "Welcome to Lowside, hero."], "roxie": ["ROXIE", "You're under arrest. My way."],
	"striker": ["STRIKER", "Fall in line, civilian!"], "kage": ["KAGE", "You will not see me coming."],
	"beast": ["BEAST", "I'll crush you!"], "stutz": ["STUTZ", "Fresh meat."],
	"kabuto": ["KABUTO", "Your blade... or your life."], "krone": ["BARON KRONE", "You're trespassing in my city."],
	"krone_end": ["BARON KRONE", "This city... was mine."],
	"ember": ["EMBER", "Aww, did that hurt?"],
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bind("left", [KEY_LEFT, KEY_A], JOY_BUTTON_DPAD_LEFT)
	_bind("right", [KEY_RIGHT, KEY_D], JOY_BUTTON_DPAD_RIGHT)
	_bind("up", [KEY_UP, KEY_W], JOY_BUTTON_DPAD_UP)
	_bind("down", [KEY_DOWN, KEY_S], JOY_BUTTON_DPAD_DOWN)
	_bind("attack", [KEY_J, KEY_Z], JOY_BUTTON_X)
	_bind("jump", [KEY_K, KEY_X, KEY_SPACE], JOY_BUTTON_A)
	_bind("kick", [KEY_L, KEY_C], [JOY_BUTTON_B, JOY_BUTTON_Y])
	_bind("start", [KEY_ENTER, KEY_KP_ENTER], JOY_BUTTON_START)
	_bind("pause", [KEY_ESCAPE, KEY_P], JOY_BUTTON_BACK)
	# two-player layout: P1 = WASD + F G H (pad 1), P2 = arrows + , . / or numpad 1 2 3 (pad 2)
	var p1 := {"left": [KEY_A], "right": [KEY_D], "up": [KEY_W], "down": [KEY_S], "attack": [KEY_F], "jump": [KEY_G], "kick": [KEY_H]}
	var p2 := {"left": [KEY_LEFT], "right": [KEY_RIGHT], "up": [KEY_UP], "down": [KEY_DOWN], "attack": [KEY_COMMA, KEY_KP_1], "jump": [KEY_PERIOD, KEY_KP_2], "kick": [KEY_SLASH, KEY_KP_3]}
	var joy := {"left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT, "up": JOY_BUTTON_DPAD_UP, "down": JOY_BUTTON_DPAD_DOWN, "attack": JOY_BUTTON_X, "jump": JOY_BUTTON_A, "kick": [JOY_BUTTON_B, JOY_BUTTON_Y]}
	for a in p1:
		_bind("p1_" + a, p1[a], joy[a], 0)
		_bind("p2_" + a, p2[a], joy[a], 1)
	for dev in 2:
		for axis in [[JOY_AXIS_LEFT_X, -1.0, "left"], [JOY_AXIS_LEFT_X, 1.0, "right"], [JOY_AXIS_LEFT_Y, -1.0, "up"], [JOY_AXIS_LEFT_Y, 1.0, "down"]]:
			var m2 := InputEventJoypadMotion.new()
			m2.device = dev
			m2.axis = axis[0]
			m2.axis_value = axis[1]
			InputMap.action_add_event("p%d_%s" % [dev + 1, axis[2]], m2)
	for axis in [[JOY_AXIS_LEFT_X, -1.0, "left"], [JOY_AXIS_LEFT_X, 1.0, "right"], [JOY_AXIS_LEFT_Y, -1.0, "up"], [JOY_AXIS_LEFT_Y, 1.0, "down"]]:
		var m := InputEventJoypadMotion.new()
		m.device = -1          # any pad, like the buttons
		m.axis = axis[0]
		m.axis_value = axis[1]
		InputMap.action_add_event(axis[2], m)
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_make_sfx()
	# recorded effects replace the synthesized ones when the files are there
	for pair in [["hit1", "punch1"], ["hit2", "punch2"], ["hit3", "punch1"], ["heavy", "heavy"], ["swing", "swing"], ["clang", "clang"], ["wood", "wood"], ["slash", "slash"], ["glass", "glass"], ["break", "break"], ["bodyfall", "bodyfall"], ["start", "start"]]:
		var path := "res://art/audio/%s.wav" % pair[1]
		if ResourceLoader.exists(path):
			_sfx[pair[0]] = load(path)
	_f1 = load("res://art/fonts/Bangers-Regular.ttf") if ResourceLoader.exists("res://art/fonts/Bangers-Regular.ttf") else ThemeDB.fallback_font
	_f2 = load("res://art/fonts/RussoOne-Regular.ttf") if ResourceLoader.exists("res://art/fonts/RussoOne-Regular.ttf") else ThemeDB.fallback_font
	_voice = AudioStreamPlayer.new()
	_voice.volume_db = 3.0
	add_child(_voice)
	_music = AudioStreamPlayer.new()
	_music.volume_db = -9.0
	add_child(_music)
	load_settings()

# ------------------------------------------------------------- settings ----
func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load("user://settings.cfg") == OK:
		vol_music = cf.get_value("audio", "music", vol_music)
		vol_sfx = cf.get_value("audio", "sfx", vol_sfx)
		vol_voice = cf.get_value("audio", "voice", vol_voice)
		fullscreen = cf.get_value("video", "fullscreen", fullscreen)
		difficulty = clampi(cf.get_value("game", "difficulty", difficulty), 0, 2)
		scores = cf.get_value("game", "scores", [])
	apply_settings()

func save_settings() -> void:
	var cf := ConfigFile.new()
	cf.set_value("audio", "music", vol_music)
	cf.set_value("audio", "sfx", vol_sfx)
	cf.set_value("audio", "voice", vol_voice)
	cf.set_value("video", "fullscreen", fullscreen)
	cf.set_value("game", "difficulty", difficulty)
	cf.set_value("game", "scores", scores)
	cf.save("user://settings.cfg")

func apply_settings() -> void:
	_music.volume_db = _music_db()
	_voice.volume_db = 3.0 + linear_to_db(maxf(vol_voice, 0.001))
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)

func _music_db() -> float:
	return -9.0 + linear_to_db(maxf(vol_music, 0.001))

func add_score() -> void:
	if score <= 0:
		return
	var who := " + ".join(heroes.map(func(h): return CHARS[h].name))
	scores.append([score, who, stage_label(stage_idx)])
	scores.sort_custom(func(a, b): return a[0] > b[0])
	scores = scores.slice(0, 8)
	save_settings()

# ----------------------------------------------------------- difficulty ----
func enemy_hp_mult() -> float:
	return [0.75, 1.0, 1.3][difficulty]

func enemy_dmg_mult() -> float:
	return [0.7, 1.0, 1.3][difficulty]

func start_lives() -> int:
	return [5, 3, 2][difficulty]

# --------------------------------------------------------------- stages ----
func level(idx: int) -> int:
	# 0-based count of real (non-bonus) stages before this one; drives wave sizes and difficulty ramp
	var n := 0
	for i in idx:
		if not STAGES[i].get("bonus", false):
			n += 1
	return n

func stage_label(idx: int) -> String:
	return "BONUS" if STAGES[idx].get("bonus", false) else "STAGE %d" % (level(idx) + 1)

func voice(key: String, force := false) -> bool:
	# plays a catch phrase with its subtitle; unforced lines never talk over one already playing
	var path := "res://art/audio/v_%s.wav" % key
	if not LINES.has(key) or not ResourceLoader.exists(path) or (_voice.playing and not force):
		return false
	_voice.stream = load(path)
	_voice.play()
	cap_name = LINES[key][0]
	cap_text = LINES[key][1]
	cap_t = maxf(2.2, _voice.stream.get_length() + 0.8)
	return true

func _process(delta: float) -> void:
	cap_t = maxf(0.0, cap_t - delta)
	# end the impact freeze on time; checked every frame so the game can never stay in slow motion
	if Engine.time_scale < 1.0 and Time.get_ticks_msec() >= _stop_until:
		Engine.time_scale = 1.0

func caption(ci: CanvasItem, y: float) -> void:
	if cap_t <= 0.0:
		return
	var a := minf(cap_t * 3.0, 1.0)
	ci.draw_rect(Rect2(W * 0.5 - 380.0, y - 44.0, 760.0, 62.0), Color(0, 0, 0, 0.55 * a))
	text(ci, cap_name, Vector2(W * 0.5 - 360.0, y - 22.0), 16, Color(1.0, 0.8, 0.2, a), HORIZONTAL_ALIGNMENT_LEFT, -1, 3)
	text(ci, "\"%s\"" % cap_text, Vector2(0, y + 8.0), 30, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, W, 5)

func music(n: String) -> void:
	# "" stops; asking for the track that is already playing does nothing
	if n == _music_name:
		return
	_music_name = n
	var tw := create_tween()
	tw.tween_property(_music, "volume_db", -50.0, 0.5 if _music.playing else 0.01)
	tw.tween_callback(func():
		_music.stop()
		var path := "res://art/audio/music_%s.mp3" % _music_name
		if _music_name != "" and ResourceLoader.exists(path):
			var st: AudioStream = load(path)
			if st is AudioStreamMP3:
				st.loop = true
			_music.stream = st
			_music.volume_db = _music_db()
			_music.play())

func _bind(action: String, keys: Array, joy, device := -1) -> void:
	InputMap.add_action(action, 0.4)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(action, e)
	for b in (joy if joy is Array else [joy]):
		var j := InputEventJoypadButton.new()
		j.device = device          # -1 = any pad
		j.button_index = b
		InputMap.action_add_event(action, j)

func tex(path: String) -> Texture2D:
	if not _tex.has(path):
		_tex[path] = load("res://art/" + path) if ResourceLoader.exists("res://art/" + path) else null
	return _tex[path]

func frame(cid: String, f: String) -> Texture2D:
	return tex("chars/%s/%s.png" % [cid, f])

var _anc := {}

func anchor(cid: String, f: String) -> Dictionary:
	# per-frame body anchor (x of the spine, measured from the frame's left edge) and hand point,
	# written by tools/anchor_frames.py so every frame lines up on the same body position
	if not _anc.has(cid):
		var path := "res://art/chars/%s/anchors.json" % cid
		_anc[cid] = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else {}
		if _anc[cid] == null:
			_anc[cid] = {}
	return _anc[cid].get(f, {})

var _nwalk := {}

func walk_frames(cid: String) -> int:
	if _nwalk.has(cid):
		return _nwalk[cid]
	var n := 1
	while n < 16 and frame(cid, "walk%d" % (n + 1)) != null:
		n += 1
	_nwalk[cid] = n
	return n

# ------------------------------------------------------------- hit-stop ----
var _stop_until := 0

func hitstop(sec: float) -> void:
	# freeze the action for a few frames on impact so hits land with weight
	var until := Time.get_ticks_msec() + int(sec * 1000.0)
	if until <= _stop_until:
		return
	_stop_until = until
	Engine.time_scale = 0.04

func stopped() -> bool:
	return Time.get_ticks_msec() < _stop_until

func font() -> Font:
	return _f1

# ---------------------------------------------------------------- sound ----
func sfx(n: String, pitch := 1.0, vol := 0.0) -> void:
	if not _sfx.has(n):
		return
	var p := _players[_pi]
	_pi = (_pi + 1) % _players.size()
	p.stream = _sfx[n]
	p.pitch_scale = pitch * randf_range(0.94, 1.06)
	p.volume_db = vol + linear_to_db(maxf(vol_sfx, 0.001))
	p.play()

func _wave(dur: float, fn: Callable) -> AudioStreamWAV:
	var rate := 22050
	var n := int(dur * rate)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var v: float = clampf(fn.call(t, t / dur), -1.0, 1.0)
		data.encode_s16(i * 2, int(v * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w

func _impact(dur: float, f0: float, f1: float, thump_decay: float, noise: float, noise_decay: float, lp: float, rings: Array, ring_decay: float, whoosh := 0.0) -> AudioStreamWAV:
	var rate := 22050
	var n := int(dur * rate)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	var low := 0.0
	for i in n:
		var t := float(i) / rate
		var k := t / dur
		phase += TAU * lerpf(f0, f1, minf(k * 2.5, 1.0)) / rate
		low += ((randf() * 2.0 - 1.0) - low) * lp          # one-pole low-pass on the noise
		var v := sin(phase) * exp(-t * thump_decay) * (1.0 if f0 > 0.0 else 0.0)
		v += low * noise * exp(-t * noise_decay) * 2.0
		v += low * whoosh * sin(k * PI) * 3.0
		for r in rings:
			v += sin(t * TAU * r) * exp(-t * ring_decay) * 0.22
		v = tanh(v * 1.6) * minf(1.0, (1.0 - k) * 12.0)
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w

func _make_sfx() -> void:
	# impact sounds: a pitched body thump + a low-passed noise slap (+ ringing partials for metal and glass)
	_sfx["hit1"] = _impact(0.16, 190.0, 70.0, 26.0, 0.55, 55.0, 0.35, [], 0.0)
	_sfx["hit2"] = _impact(0.16, 230.0, 85.0, 30.0, 0.5, 60.0, 0.45, [], 0.0)
	_sfx["hit3"] = _impact(0.18, 160.0, 60.0, 22.0, 0.6, 48.0, 0.3, [], 0.0)
	_sfx["heavy"] = _impact(0.34, 130.0, 42.0, 13.0, 0.75, 28.0, 0.22, [], 0.0)
	_sfx["clang"] = _impact(0.5, 210.0, 90.0, 40.0, 0.35, 70.0, 0.8, [830.0, 1370.0, 2210.0, 3140.0], 9.0)
	_sfx["wood"] = _impact(0.2, 320.0, 170.0, 36.0, 0.75, 42.0, 0.5, [540.0, 910.0], 34.0)
	_sfx["slash"] = _impact(0.26, 240.0, 100.0, 45.0, 0.8, 22.0, 0.92, [2650.0, 3900.0], 16.0)
	_sfx["glass"] = _impact(0.5, 300.0, 150.0, 50.0, 0.7, 16.0, 0.97, [2100.0, 3350.0, 4700.0, 6100.0], 13.0)
	_sfx["swing"] = _impact(0.14, 0.0, 0.0, 1.0, 0.0, 1.0, 0.25, [], 0.0, 0.3)
	_sfx["break"] = _wave(0.38, func(t, k): return (randf() * 2.0 - 1.0) * pow(1.0 - k, 1.6) * (0.6 + 0.4 * sin(t * 300.0)))
	_sfx["pickup"] = _wave(0.2, func(t, k): return sin(t * TAU * (660.0 if k < 0.5 else 990.0)) * (1.0 - k) * 0.5)
	_sfx["select"] = _wave(0.09, func(t, k): return sin(t * TAU * 520.0) * (1.0 - k) * 0.45)
	_sfx["start"] = _wave(0.5, func(t, k): return sin(t * TAU * (330.0 + 660.0 * k)) * (1.0 - k) * 0.5)
	_sfx["ko"] = _wave(0.6, func(t, k): return sin(t * TAU * (300.0 - 220.0 * k)) * (1.0 - k) * 0.6 + (randf() * 2.0 - 1.0) * pow(1.0 - k, 6.0) * 0.5)
	_sfx["thunder"] = _wave(1.4, func(t, k): return (randf() * 2.0 - 1.0) * pow(1.0 - k, 2.0) * (0.5 + 0.5 * sin(t * 37.0)) * 0.7)
	_sfx["jump"] = _wave(0.12, func(t, k): return sin(t * TAU * (220.0 + 400.0 * k)) * (1.0 - k) * 0.25)

# ----------------------------------------------------------------- text ----
func text(ci: CanvasItem, s: String, pos: Vector2, size: int, col := Color.WHITE, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0, outline := 6) -> void:
	# comic-style lettering: soft drop shadow, heavy dark outline, a coloured inner rim, then the fill
	var big := size >= 28
	var f := _f1 if big else _f2
	var sz := size if big else int(size * 0.9)
	if outline > 0:
		var o := maxi(outline, int(sz * 0.2)) if big else maxi(4, int(sz * 0.22))
		ci.draw_string_outline(f, pos + Vector2(sz * 0.07, sz * 0.1), s, align, width, sz, o, Color(0, 0, 0, 0.5 * col.a))
		ci.draw_string_outline(f, pos, s, align, width, sz, o, Color(0.04, 0.02, 0.07, col.a))
		if big:
			ci.draw_string_outline(f, pos, s, align, width, sz, int(o * 0.45), Color(col.r * 0.45, col.g * 0.12, col.b * 0.25 + 0.12, col.a))
	ci.draw_string(f, pos, s, align, width, sz, col)
