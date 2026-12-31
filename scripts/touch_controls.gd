class_name TouchControls
extends Control
## On-screen controls for touchscreens, such as an iPad in the browser: a
## floating thumbstick anywhere on the left half, action buttons on the
## right, and big buttons for the pause menu. They appear on the first touch
## and hide again when a key or gamepad button is pressed (see Game.touch).
## Everything is fed in as InputEventActions, so the game sees the same
## actions a keyboard would give it.
##   Hit, Skill  tap to use, or drag the button to aim before letting go
##   Stick       pushed up it aims up, pushed down it drops through ledges

const STICK_R := 80.0
## How far an aim button must be dragged before it aims.
const AIM_DEAD := 22.0
const INK := Color(1, 1, 1, 0.9)

## Gameplay buttons, placed from the bottom-right corner (`top`: the top-right),
## `size` being the radius at 1280x720. `aim` buttons can be
## dragged to aim; `on_release` ones fire when let go, after aiming.
var _buttons: Array[Dictionary] = [
	{id = "jump", action = &"jump", text = "Jump", at = Vector2(-120, -120), size = 64.0, color = Color(0.45, 0.8, 1.0)},
	{id = "attack", action = &"attack", text = "Hit", at = Vector2(-285, -100), size = 50.0, color = Color(1.0, 0.6, 0.4), aim = true},
	{id = "ability", action = &"ability", text = "Skill", at = Vector2(-255, -250), size = 46.0, color = Color(0.6, 1.0, 0.55), aim = true, on_release = true},
	{id = "interact", action = &"interact", text = "Use", at = Vector2(-110, -290), size = 36.0, color = Color(1.0, 0.9, 0.5)},
	{id = "switch", action = &"switch", text = "Swap", at = Vector2(-400, -215), size = 34.0, color = Color(0.85, 0.75, 1.0)},
	{id = "command", action = &"command", text = "Stay", at = Vector2(-420, -90), size = 32.0, color = Color(0.85, 0.75, 1.0)},
	# Up by the acorn counter, out of the way of thumbs.
	{id = "pause", action = &"pause", text = "II", at = Vector2(-180, 30), size = 22.0, color = Color(1, 1, 1), top = true},
	# Browsers only allow fullscreen from a finger lifting, so on release.
	{id = "fullscreen", action = &"fullscreen", text = "Full", at = Vector2(-236, 30), size = 22.0, color = Color(1, 1, 1), top = true, on_release = true},
]
## Shown instead while paused, in a row across the middle of the screen.
var _menu: Array[Dictionary] = [
	{id = "resume", action = &"pause", text = "Resume", color = Color(0.6, 1.0, 0.55)},
	{id = "restart", action = &"restart", text = "Restart level", color = Color(1.0, 0.6, 0.4)},
	{id = "mute", action = &"mute", text = "Sound", color = Color(0.45, 0.8, 1.0)},
	{id = "res", action = &"render_scale", text = "Half res", color = Color(1.0, 0.9, 0.5)},
	{id = "fullscreen", action = &"fullscreen", text = "Full screen", color = Color(1, 1, 1), on_release = true},
	{id = "help", action = &"help", text = "Help", color = Color(0.85, 0.75, 1.0)},
	{id = "new", action = &"new_game", text = "New game", color = Color(1.0, 0.45, 0.45)},
]
var _again := {id = "again", action = &"next", text = "Next level", color = Color(1.0, 0.9, 0.45), r = 60.0}

## finger index -> the button dictionary it's holding, or "stick".
var _fingers := {}
var _stick_origin := Vector2.ZERO
var _stick := Vector2.ZERO
## Actions currently held down by the stick: action -> strength.
var _axes := {}
## Aim kept for a moment after a Skill is let go, until the game has used it.
var _aim_lock := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS


func _exit_tree() -> void:
	_release_all()


func _input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	# This can see a touch before Game does, so switches touch mode on too.
	Game.touch = true
	Game.mouse_aim = false
	var touch := event as InputEventScreenTouch
	if touch:
		if touch.pressed:
			_press(touch.index, touch.position)
		else:
			_lift(touch.index)
	else:
		var drag := event as InputEventScreenDrag
		var held = _fingers.get(drag.index)
		if held is String:
			_move_stick(drag.position)
		elif held is Dictionary and held.get("aim", false):
			held.drag = drag.position - held.pos
	get_viewport().set_input_as_handled()


func _press(finger: int, pos: Vector2) -> void:
	for b in _visible_buttons():
		if pos.distance_to(b.pos) < b.r * 1.3:
			b.drag = Vector2.ZERO
			_fingers[finger] = b
			if not b.get("on_release", false):
				_send(b.action, true)
			return
	if not get_tree().paused and pos.x < size.x * 0.5 and not _fingers.values().has("stick"):
		_fingers[finger] = "stick"
		_stick_origin = pos
		_move_stick(pos)


func _lift(finger: int) -> void:
	var held = _fingers.get(finger)
	_fingers.erase(finger)
	if held is String:
		_stick = Vector2.ZERO
		_update_axes()
	elif held is Dictionary:
		if held.get("on_release", false):
			# Keep the aim it was dragged to until the game reads the press.
			if held.drag.length() > AIM_DEAD:
				Game.touch_aim = held.drag.normalized()
				_aim_lock = 0.15
			_send(held.action, true)
			get_tree().create_timer(0.1, true).timeout.connect(_send.bind(held.action, false))
		else:
			_send(held.action, false)
		held.drag = Vector2.ZERO


func _move_stick(pos: Vector2) -> void:
	var d := pos - _stick_origin
	# The stick base follows a thumb that slides too far, so it never runs out.
	if d.length() > STICK_R:
		_stick_origin = pos - d.limit_length(STICK_R)
		d = pos - _stick_origin
	_stick = d / STICK_R
	_update_axes()


func _update_axes() -> void:
	var v := _stick
	_axis(&"move_left", -v.x if v.x < -0.25 else 0.0)
	_axis(&"move_right", v.x if v.x > 0.25 else 0.0)
	_axis(&"move_up", -v.y if v.y < -0.55 else 0.0)
	_axis(&"move_down", v.y if v.y > 0.6 else 0.0)


func _axis(action: StringName, strength: float) -> void:
	var was: float = _axes.get(action, 0.0)
	if strength > 0.0:
		if absf(strength - was) > 0.05 or was == 0.0:
			_axes[action] = strength
			_send(action, true, strength)
	elif was > 0.0:
		_axes.erase(action)
		_send(action, false)


func _send(action: StringName, pressed: bool, strength := 1.0) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = pressed
	e.strength = strength if pressed else 0.0
	Input.parse_input_event(e)


func _release_all() -> void:
	for held in _fingers.values():
		if held is Dictionary and not held.get("on_release", false):
			_send(held.action, false)
	_fingers.clear()
	_stick = Vector2.ZERO
	_update_axes()
	Game.touch_aim = Vector2.ZERO


## The buttons that can be pressed right now, with their screen positions.
func _visible_buttons() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if get_tree().paused:
		var w := minf(170.0, (size.x - 40.0) / _menu.size())
		for i in _menu.size():
			var b := _menu[i]
			b.r = w * 0.42
			b.pos = Vector2(size.x * 0.5 + (i - (_menu.size() - 1) * 0.5) * w, size.y * 0.5 + 110.0)
			out.append(b)
		return out
	if Game.level_complete:
		_again.text = "Play again" if Game.level >= Game.LEVEL_COUNT else "Next level"
		_again.pos = Vector2(size.x * 0.5, size.y * 0.35 + 190.0)
		out.append(_again)
	var partner := Game.partner_of(Game.controlled) if Game.controlled else null
	# A phone's smaller layout makes everything bigger; the buttons need it least.
	var k := clampf(size.y / 720.0, 0.75, 1.0)
	for b in _buttons:
		if (b.id == "switch" or b.id == "command") and partner == null:
			continue
		b.r = b.size * k
		b.pos = Vector2(size.x, 0.0 if b.get("top", false) else size.y) + Vector2(b.at) * (1.0 if b.get("top", false) else k)
		out.append(b)
	return out


func _process(delta: float) -> void:
	var vs := get_viewport_rect().size
	if size != vs:
		size = vs
	visible = Game.touch
	if not visible:
		if not _fingers.is_empty() or not _axes.is_empty():
			_release_all()
		return
	# Aim: a dragged Hit or Skill button, else a Skill just let go, else the
	# stick when it's pushed well over, else none (the way you're facing).
	_aim_lock -= delta
	var aim := Vector2.ZERO
	for held in _fingers.values():
		if held is Dictionary and held.get("aim", false) and held.drag.length() > AIM_DEAD:
			aim = held.drag.normalized()
	if aim == Vector2.ZERO and _aim_lock > 0.0:
		aim = Game.touch_aim
	if aim == Vector2.ZERO and _stick.length() > 0.6:
		aim = _stick.normalized()
	Game.touch_aim = aim
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	if _fingers.values().has("stick"):
		draw_circle(_stick_origin, STICK_R, Color(1, 1, 1, 0.12))
		draw_arc(_stick_origin, STICK_R, 0.0, TAU, 40, Color(1, 1, 1, 0.35), 2.0)
		draw_circle(_stick_origin + _stick * STICK_R, 30.0, Color(1, 1, 1, 0.45))
	elif not get_tree().paused:
		var hint := Vector2(150.0, size.y - 140.0)
		draw_arc(hint, STICK_R * 0.7, 0.0, TAU, 40, Color(1, 1, 1, 0.15), 2.0)
		draw_string(font, hint + Vector2(-60, 6), "move", HORIZONTAL_ALIGNMENT_CENTER, 120, 16, Color(1, 1, 1, 0.25))

	var held_buttons := _fingers.values()
	for b in _visible_buttons():
		var down := held_buttons.has(b)
		var col: Color = b.color
		var text: String = b.text
		if b.id == "ability":
			var me := Game.controlled
			var user := me if me and me.ability_name != "" else Game.partner_of(me) if me else null
			if user == null or user.ability_name == "":
				col = Color(0.6, 0.6, 0.6)
			else:
				text = user.ability_name
				if user._ability_cd > 0.0:
					col = col.darkened(0.45)
		elif b.id == "command":
			var partner := Game.partner_of(Game.controlled)
			if partner and partner.holding:
				text = "Follow"
		var centre: Vector2 = b.pos
		if down and b.get("aim", false):
			centre += Vector2(b.drag).limit_length(b.r * 0.6)
		draw_circle(b.pos, b.r, Color(col, 0.42 if down else 0.22))
		draw_arc(b.pos, b.r, 0.0, TAU, 40, Color(col, 0.9 if down else 0.6), 3.0)
		if centre != b.pos:
			draw_circle(centre, b.r * 0.45, Color(col, 0.5))
		var fs := 22 if b.r > 55.0 else 17 if b.r > 40.0 else 14
		draw_string_outline(font, centre + Vector2(-b.r, fs * 0.35), text, HORIZONTAL_ALIGNMENT_CENTER, b.r * 2.0, fs, 4, Color(0, 0, 0, 0.5))
		draw_string(font, centre + Vector2(-b.r, fs * 0.35), text, HORIZONTAL_ALIGNMENT_CENTER, b.r * 2.0, fs, INK)

	# A dotted aim line from the hero while a button is being dragged to aim.
	var me := Game.controlled
	if me and is_instance_valid(me) and Game.touch_aim != Vector2.ZERO and not get_tree().paused:
		var aiming := false
		for held in held_buttons:
			if held is Dictionary and held.get("aim", false):
				aiming = true
		if aiming:
			var from := me.get_global_transform_with_canvas().origin
			for i in range(1, 8):
				draw_circle(from + Game.touch_aim * (20.0 * i + 10.0), 3.0, Color(1, 1, 1, 0.7 - i * 0.07))
