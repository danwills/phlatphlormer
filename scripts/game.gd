extends Node
## Autoload: input bindings, shared data tables, party state and small effect
## helpers that any node can call.

signal message_posted(text: String)
## A big announcement card: something new and important was picked up.
signal power_up(title: String, text: String, color: Color, kind: String, id: String)

# Physics layer bits.
const L_TERRAIN := 1
const L_HEROES := 2
const L_MOBS := 4
const L_PROPS := 8
const L_ONEWAY := 16
const L_DEBRIS := 32
const L_ITEMS := 64

const DEATH_Y := 1600.0
const DUST := Color(0.85, 0.8, 0.65, 0.8)

## `ability` is what the ability key does for that hero; Boxy has none of
## its own and instead orders the companion to use theirs.
const HEROES := {
	"boxy": {name = "Boxy", blurb = "A box with big dreams", color = Color(0.93, 0.76, 0.33),
		size = Vector2(36, 36), speed = 1.0, jump = 1.0, hp = 100.0, weight = 1.0,
		ability = "", cooldown = 0.0, quips = ["Onward!", "Boxes can dream."]},
	"pip": {name = "Pip", blurb = "Tiny and quick. Fits through small gaps. Ability: Zip dash", color = Color(0.43, 0.78, 1.0),
		size = Vector2(26, 26), speed = 1.15, jump = 1.1, hp = 70.0, weight = 1.0,
		ability = "Zip", cooldown = 0.6, quips = ["Zoom zoom!", "I fit anywhere!", "Wheee!"]},
	"ivy": {name = "Ivy", blurb = "A vine. Swings from things, yanks things. Ability: Tendril", color = Color(0.38, 0.72, 0.3),
		size = Vector2(24, 24), speed = 1.0, jump = 1.0, hp = 85.0, weight = 1.0,
		ability = "Tendril", cooldown = 0.35, quips = ["Gotcha!", "Hang in there!", "Let's swing by."]},
	"bruno": {name = "Bruno", blurb = "Big and heavy. Smashes rubble. Ability: Ground Pound", color = Color(0.78, 0.4, 0.33),
		size = Vector2(46, 42), speed = 0.88, jump = 0.92, hp = 160.0, weight = 3.0,
		ability = "Ground Pound", cooldown = 1.0, quips = ["HNNG!", "Bruno smash. Gently.", "Heavy is good."]},
	"mossy": {name = "Mossy", blurb = "Heals friends nearby. Ability: Bloom a bounce mushroom", color = Color(0.56, 0.82, 0.5),
		size = Vector2(34, 32), speed = 1.05, jump = 1.0, hp = 110.0, weight = 1.0,
		ability = "Bloom", cooldown = 0.8, quips = ["Grow, little one!", "Feeling green?", "Boing!"]},
}

const WEAPONS := {
	"fists": {name = "Fists", tier = 0, kind = "melee", damage = 8.0, cooldown = 0.32, reach = 30.0,
		knockback = 240.0, color = Color(1, 1, 1), width = 4.0},
	"stick": {name = "Sturdy Stick", tier = 1, kind = "melee", damage = 14.0, cooldown = 0.38, reach = 50.0,
		knockback = 320.0, color = Color(0.6, 0.42, 0.24), width = 5.0},
	"slingshot": {name = "Slingshot", tier = 2, kind = "ranged", damage = 13.0, cooldown = 0.42, speed = 720.0,
		knockback = 220.0, color = Color(0.85, 0.75, 0.55), shots = 1},
	"leaf_blade": {name = "Leaf Blade", tier = 3, kind = "melee", damage = 26.0, cooldown = 0.34, reach = 64.0,
		knockback = 420.0, color = Color(0.55, 0.95, 0.5), width = 6.0},
	"seed_cannon": {name = "Seed Cannon", tier = 4, kind = "ranged", damage = 20.0, cooldown = 0.36, speed = 880.0,
		knockback = 320.0, color = Color(1.0, 0.82, 0.3), shots = 3},
	"thorn_hammer": {name = "Thorn Hammer", tier = 5, kind = "melee", damage = 48.0, cooldown = 0.55, reach = 72.0,
		knockback = 900.0, color = Color(0.55, 0.55, 0.6), width = 7.0, head = true},
}

const ARMOURS := {
	"none": {name = "No armour", tier = 0, reduction = 0.0, hp = 0.0, color = Color(1, 1, 1)},
	"bark": {name = "Bark Vest", tier = 1, reduction = 0.15, hp = 15.0, color = Color(0.52, 0.36, 0.22)},
	"shell": {name = "Beetle Shell", tier = 2, reduction = 0.3, hp = 30.0, color = Color(0.2, 0.55, 0.5)},
	"crystal": {name = "Moss-Crystal Plate", tier = 3, reduction = 0.45, hp = 50.0, color = Color(0.55, 0.9, 0.95)},
}

## Relics each power up one particular hero, while that hero is in the party.
const RELICS := {
	"captain_whistle": {name = "Captain's Whistle", hero = "boxy", color = Color(1.0, 0.8, 0.3),
		short = "Boxy hits harder, orders recharge faster",
		effect = "Boxy hits 50% harder, and companions recharge twice as fast when Boxy gives the order."},
	"swift_feather": {name = "Swift Feather", hero = "pip", color = Color(0.45, 0.8, 1.0),
		short = "Pip: two Zips per jump, longer Zips",
		effect = "Pip can Zip twice before landing, and each Zip goes further."},
	"thorn_sap": {name = "Thornwhip Sap", hero = "ivy", color = Color(0.5, 0.95, 0.35),
		short = "Ivy: longer, harder-hitting Tendril",
		effect = "Ivy's Tendril reaches 50% further and hits four times as hard."},
	"stone_heart": {name = "Stone Heart", hero = "bruno", color = Color(1.0, 0.5, 0.35),
		short = "Bruno: huge, fast-recharging Pound",
		effect = "Bruno's Ground Pound hits twice as wide and recharges twice as fast."},
	"glow_spores": {name = "Glow Spores", hero = "mossy", color = Color(0.4, 1.0, 0.85),
		short = "Mossy: 3 glowing mushrooms, faster heals",
		effect = "Mossy grows up to 3 bouncier, glowing mushrooms and heals twice as fast."},
}

const LEVEL_COUNT := 10
const LEVEL_NAMES := ["Verdant Hollow", "Thornback Ridge", "Mirewood", "Hollow Stag Glade", "Wasp Spire Wilds",
		"Stoneroot Deeps", "Fungal Barony", "Stormheron Cliffs", "Emberwood", "The Rotwood Heart"]
const SAVE_PATH := "user://progress.cfg"

const FLIGHT := [
	{name = "None", hint = ""},
	{name = "Double Jump", hint = "Press jump again in mid-air."},
	{name = "Leaf Glider", hint = "Hold jump while falling to glide."},
	{name = "Jetpack", hint = "Hold jump in the air to fly. Refuels on the ground."},
]

var world: Node2D
var camera: Camera2D
## party[0] is the main hero; party[1], if present, is the one companion.
var party: Array[Hero] = []
var controlled: Hero
var checkpoint := Vector2.ZERO
var flight_level := 0
var boss: Mob
var level_complete := false
var acorns := 0
var acorn_total := 0
var mushrooms: Array[Node2D] = []
## Relic ids collected so far.
var relics := {}
## True once the mouse has been used, so attacks and abilities aim at the
## cursor; a gamepad's right stick takes over when it moves.
var mouse_aim := false
## True while the on-screen touch controls are in use: from the first touch
## until a key or gamepad button is pressed.
var touch := false
## Where the touch controls are aiming, or zero to aim the way you're facing.
var touch_aim := Vector2.ZERO

## The level being played, 1 to LEVEL_COUNT.
var level := 1
## What the party brings into this level: {party = [hero ids], flight,
## relics = [ids], gear = {hero id: [weapon, armour]}}. Restarting a level
## starts again from this; finishing one saves the new state for the next.
var carry := {}

var _shake := 0.0
var _wheel := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	touch = DisplayServer.is_touchscreen_available()
	_load_progress()
	# For testing: `godot --path . -- --level=5` starts on that level.
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--level="):
			level = clampi(int(arg.trim_prefix("--level=")), 1, LEVEL_COUNT)


func reset() -> void:
	party.clear()
	controlled = null
	boss = null
	camera = null
	world = null
	flight_level = 0
	level_complete = false
	acorns = 0
	acorn_total = 0
	mushrooms.clear()
	relics.clear()
	checkpoint = Vector2.ZERO
	_shake = 0.0
	flight_level = int(carry.get("flight", 0))
	for id: String in carry.get("relics", []):
		relics[id] = true


## Moves on to the next level, bringing the party and their gear along.
func advance(heroes: Array) -> void:
	var gear := {}
	for h: Hero in heroes:
		gear[h.hero_id] = [h.weapon_id, h.armour_id]
	var ids: Array = party.map(func(h: Hero) -> String: return h.hero_id)
	carry = {party = ids, flight = flight_level, relics = relics.keys(), gear = gear}
	level = mini(level + 1, LEVEL_COUNT)
	_save_progress()


## Back to level 1 with nothing.
func new_game() -> void:
	level = 1
	carry = {}
	_save_progress()


## Enemies hit harder further into the game.
func damage_scale() -> float:
	return 1.0 + 0.07 * (level - 1)


## And take more hitting.
func mob_hp_scale() -> float:
	return 1.0 + 0.2 * (level - 1)


func _save_progress() -> void:
	var f := ConfigFile.new()
	f.set_value("progress", "level", level)
	f.set_value("progress", "carry", carry)
	f.save(SAVE_PATH)


func _load_progress() -> void:
	var f := ConfigFile.new()
	if f.load(SAVE_PATH) != OK:
		return
	level = clampi(int(f.get_value("progress", "level", 1)), 1, LEVEL_COUNT)
	var c = f.get_value("progress", "carry", {})
	carry = c if c is Dictionary else {}


func _process(delta: float) -> void:
	if camera == null or not is_instance_valid(camera):
		return
	if _shake > 0.05:
		camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake
		_shake = move_toward(_shake, 0.0, delta * 30.0)
	else:
		camera.offset = Vector2.ZERO


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		touch = true
		mouse_aim = false
	elif touch and (event is InputEventKey or event is InputEventJoypadButton) and event.is_pressed():
		touch = false
	var mb := event as InputEventMouseButton
	if mb and mb.pressed:
		mouse_aim = true
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_wheel -= 1.0
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_wheel += 1.0
	elif event is InputEventMouseMotion and (event as InputEventMouseMotion).relative.length() > 3.0:
		mouse_aim = true
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5:
		mouse_aim = false


## Mouse wheel notches since the last call (negative is up).
func take_wheel() -> float:
	var w := _wheel
	_wheel = 0.0
	return w


func mouse_world() -> Vector2:
	return world.get_global_mouse_position()


## Where the controlled hero is aiming: right stick, else the touch controls,
## else the mouse, else the way they're facing (tilted up while holding Up).
func aim_dir(h: Hero) -> Vector2:
	var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	if stick.length() > 0.4:
		return stick.normalized()
	if touch and touch_aim != Vector2.ZERO:
		return touch_aim
	if mouse_aim and world:
		var d := mouse_world() - h.global_position
		if d.length() > 4.0:
			return d.normalized()
	if Input.is_action_pressed("move_up"):
		return Vector2(h.facing, -1.0).normalized()
	return Vector2(h.facing, 0.0)


## A world point to aim at, for orders given to the companion.
func aim_point(from: Hero) -> Vector2:
	if mouse_aim and world:
		return mouse_world()
	return from.global_position + aim_dir(from) * 220.0


## The other party member, if any.
func partner_of(h: Hero) -> Hero:
	for other in party:
		if other != h:
			return other
	return null


func near_camera(pos: Vector2, margin := 400.0) -> bool:
	if camera == null or not is_instance_valid(camera):
		return true
	var c := camera.get_screen_center_position()
	return absf(pos.x - c.x) < 640.0 + margin and absf(pos.y - c.y) < 400.0 + margin


func say(text: String) -> void:
	message_posted.emit(text)


## Picks the wording for whichever controls are in use.
func keys(keyboard: String, touch_text: String) -> String:
	return touch_text if touch else keyboard


## True if a relic for this hero has been found.
func buffed(hero_id: String) -> bool:
	for id: String in relics:
		if RELICS[id].hero == hero_id:
			return true
	return false


func relic_for(hero_id: String) -> String:
	for id: String in RELICS:
		if RELICS[id].hero == hero_id:
			return id
	return ""


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func closest_hero(pos: Vector2, max_dist := INF) -> Hero:
	var best: Hero = null
	var best_d := max_dist
	for h in party:
		if h.dead:
			continue
		var d := pos.distance_to(h.global_position)
		if d < best_d:
			best_d = d
			best = h
	return best


## One-shot puff of particles in the world.
func burst(pos: Vector2, color: Color, amount := 10, speed := 160.0, lifetime := 0.5, size := 4.0) -> void:
	if world == null or not is_instance_valid(world):
		return
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.amount = amount
	p.lifetime = lifetime
	p.explosiveness = 1.0
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector2(0, 500)
	p.scale_amount_min = size * 0.5
	p.scale_amount_max = size
	var ramp := Gradient.new()
	ramp.set_color(0, color)
	ramp.set_color(1, Color(color, 0.0))
	p.color_ramp = ramp
	p.position = pos
	p.z_index = 6
	world.add_child(p)
	p.emitting = true
	get_tree().create_timer(lifetime + 0.3, false).timeout.connect(p.queue_free)


func _setup_input() -> void:
	_bind("move_left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], JOY_AXIS_LEFT_X, -1.0)
	_bind("move_right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], JOY_AXIS_LEFT_X, 1.0)
	_bind("move_up", [KEY_UP], [JOY_BUTTON_DPAD_UP], JOY_AXIS_LEFT_Y, -1.0)
	_bind("move_down", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], JOY_AXIS_LEFT_Y, 1.0)
	_bind("aim_left", [], [], JOY_AXIS_RIGHT_X, -1.0)
	_bind("aim_right", [], [], JOY_AXIS_RIGHT_X, 1.0)
	_bind("aim_up", [], [], JOY_AXIS_RIGHT_Y, -1.0)
	_bind("aim_down", [], [], JOY_AXIS_RIGHT_Y, 1.0)
	_bind("jump", [KEY_SPACE, KEY_W, KEY_Z, KEY_K], [JOY_BUTTON_A])
	_bind("attack", [KEY_J, KEY_X], [JOY_BUTTON_X], -1, 0.0, MOUSE_BUTTON_LEFT)
	_bind("ability", [KEY_SHIFT, KEY_L], [JOY_BUTTON_RIGHT_SHOULDER], -1, 0.0, MOUSE_BUTTON_RIGHT)
	_bind("command", [KEY_F], [JOY_BUTTON_B])
	_bind("interact", [KEY_E, KEY_C], [JOY_BUTTON_Y])
	_bind("switch", [KEY_TAB, KEY_Q], [JOY_BUTTON_LEFT_SHOULDER])
	_bind("render_scale", [KEY_F2])
	_bind("fullscreen", [KEY_F11])
	_bind("mute", [KEY_M])
	_bind("restart", [KEY_R], [JOY_BUTTON_BACK])
	_bind("next", [KEY_ENTER, KEY_KP_ENTER])
	_bind("new_game", [KEY_N])
	_bind("pause", [KEY_ESCAPE, KEY_P], [JOY_BUTTON_START])
	_bind("help", [KEY_F1, KEY_H])


func _bind(action: StringName, keys: Array, buttons: Array = [], axis := -1, axis_value := 0.0, mouse := 0) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.3)
	for k: Key in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(action, e)
	for b: JoyButton in buttons:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		InputMap.action_add_event(action, e)
	if axis >= 0:
		var e := InputEventJoypadMotion.new()
		e.axis = axis as JoyAxis
		e.axis_value = axis_value
		InputMap.action_add_event(action, e)
	if mouse > 0:
		var e := InputEventMouseButton.new()
		e.button_index = mouse as MouseButton
		InputMap.action_add_event(action, e)
