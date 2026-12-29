extends Mob
## Stand-in flyer: drifts around its roost and swoops at heroes who come near.

var _home := Vector2.ZERO
var _swoop := 0.0
var _rest := 0.0


func _configure() -> void:
	max_hp = 18.0
	size = Vector2(26, 18)
	color = Color(0.45, 0.35, 0.55)
	contact_damage = 8.0
	uses_gravity = false


func _ready() -> void:
	super()
	collision_mask = Game.L_TERRAIN
	_home = global_position


func _behave(delta: float) -> void:
	_rest -= delta
	var t := _target(380.0)
	if t and _rest <= 0.0:
		var to := t.global_position - global_position
		velocity = velocity.move_toward(to.normalized() * 200.0, 500.0 * delta)
		_swoop += delta
		if _swoop > 1.6:
			_swoop = 0.0
			_rest = 1.3
	else:
		var target := _home + Vector2(sin(anim_t * 1.3) * 60.0, sin(anim_t * 2.6) * 20.0)
		velocity = velocity.move_toward((target - global_position) * 2.0, 400.0 * delta)
	if absf(velocity.x) > 5.0:
		facing = 1 if velocity.x > 0.0 else -1


func _spawn_remains() -> void:
	var parts: Array = [{pos = Vector2.ZERO, size = Vector2(18, 18), color = color, face = true}]
	var joints: Array = []
	for s: float in [-1.0, 1.0]:
		parts.append({pos = Vector2(s * 16.0, -2.0), size = Vector2(16, 8), color = color.darkened(0.25)})
		joints.append([0, parts.size() - 1, Vector2(s * 9.0, -2.0)])
	Ragdoll.spawn(global_position, parts, joints, velocity)


func _draw() -> void:
	var c := _tint()
	var flap := sin(anim_t * 18.0) * 7.0
	for s: float in [-1.0, 1.0]:
		var wing := PackedVector2Array([Vector2(s * 6, -4), Vector2(s * 24, -8 + flap), Vector2(s * 18, 2 + flap * 0.5), Vector2(s * 12, 0), Vector2(s * 6, 5)])
		draw_colored_polygon(wing, c.darkened(0.25))
	draw_circle(Vector2.ZERO, 10.0, c)
	draw_arc(Vector2.ZERO, 10.0, 0.0, TAU, 16, c.darkened(0.5), 1.5)
	for s: float in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([Vector2(s * 3, -8), Vector2(s * 8, -15), Vector2(s * 8, -6)]), c)
	_draw_eyes(Vector2(facing * 2.0, -1.0), 4.0, 3.0, false, Color(0.8, 0.1, 0.2))
