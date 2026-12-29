class_name Plate
extends Area2D
## A pressure plate. It counts the weight on it (heroes, mobs, crates,
## boulders) and is pressed while that reaches `required`. Heavy plates need
## Bruno, a boulder, or a stack of crates.

signal changed(pressed: bool)

var required := 1.0
var pressed := false

var _press := 0.0
var _glow: PointLight2D


static func weight_of(body: Node) -> float:
	if body is Hero:
		return (body as Hero).weight
	if body is Prop:
		return 3.0 if (body as Prop).style == "boulder" else 1.0
	if body is Mob:
		return 1.0
	return 0.0


func _ready() -> void:
	z_index = 1
	collision_layer = 0
	collision_mask = Game.L_HEROES | Game.L_PROPS | Game.L_MOBS
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(70, 16)
	cs.shape = r
	cs.position = Vector2(0, -8)
	add_child(cs)
	_glow = Art.light(Color(0.5, 1.0, 0.6), 110.0, 0.0)
	_glow.position = Vector2(0, -10)
	add_child(_glow)


func _physics_process(delta: float) -> void:
	var w := 0.0
	for body in get_overlapping_bodies():
		w += weight_of(body)
	var now := w >= required
	if now != pressed:
		pressed = now
		changed.emit(pressed)
		Game.burst(global_position + Vector2(0, -6), Color(0.7, 1.0, 0.7) if pressed else Color(0.8, 0.8, 0.8), 6, 80.0)
		Audio.play("plate_on" if pressed else "plate_off", global_position)
		if not pressed and w > 0.0:
			Game.say("Not heavy enough...")
			Audio.ui("deny")
	_press = move_toward(_press, 1.0 if pressed else 0.0, delta * 8.0)
	_glow.energy = _press * 0.9
	if Game.near_camera(global_position):
		queue_redraw()


func _draw() -> void:
	# A carved stone slab with a rune that lights up when pressed.
	draw_rect(Rect2(-40, -5, 80, 7), Color(0.34, 0.34, 0.36))
	draw_rect(Rect2(-40, -5, 80, 2), Color(0.5, 0.5, 0.52))
	var top := -12.0 + _press * 7.0
	var stone := Color(0.58, 0.57, 0.53)
	draw_rect(Rect2(-32, top, 64, -top - 3.0), stone)
	draw_rect(Rect2(-32, top, 64, 3.0), stone.lightened(0.2))
	draw_rect(Rect2(-32, top, 64, -top - 3.0), Color(0.22, 0.21, 0.2), false, 2.0)
	var rune := Color(0.5, 1.0, 0.6) if pressed else Color(0.3, 0.3, 0.28)
	var c := Vector2(0, top + (-top - 3.0) * 0.5)
	draw_polyline(PackedVector2Array([c + Vector2(-8, 2), c + Vector2(-3, -3), c + Vector2(3, 2), c + Vector2(8, -3)]), rune, 2.0)
	draw_circle(c + Vector2(-14, 0), 1.6, rune)
	draw_circle(c + Vector2(14, 0), 1.6, rune)
	if required > 1.0:
		var font := ThemeDB.fallback_font
		draw_string(font, Vector2(-30, top + 9.0), "HEAVY", HORIZONTAL_ALIGNMENT_CENTER, 60, 9, Color(0.2, 0.15, 0.1))
