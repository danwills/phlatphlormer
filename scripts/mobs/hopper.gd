extends Mob
## Stand-in hopper: crouches, then leaps at the nearest hero.

var _wait := 1.0


func _configure() -> void:
	max_hp = 40.0
	size = Vector2(30, 28)
	color = Color(0.62, 0.42, 0.78)
	contact_damage = 14.0


func _behave(delta: float) -> void:
	if not is_on_floor():
		return
	velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
	_wait -= delta
	var t := _target(520.0)
	if t:
		facing = 1 if t.global_position.x > global_position.x else -1
	if _wait <= 0.0:
		if t:
			var dist := absf(t.global_position.x - global_position.x)
			velocity = Vector2(facing * clampf(dist * 1.1, 120.0, 300.0), -560.0)
		else:
			facing = -facing
			velocity = Vector2(facing * 90.0, -380.0)
		_wait = randf_range(0.9, 1.6)


func _draw() -> void:
	var c := _tint()
	var crouch := 4.0 if is_on_floor() and _wait < 0.3 else 0.0
	var stretch := -4.0 if not is_on_floor() else 0.0
	var r := Rect2(-size.x * 0.5 - crouch * 0.5, -size.y * 0.5 + crouch + stretch, size.x + crouch, size.y - crouch - stretch)
	for s: float in [-1.0, 1.0]:
		draw_rect(Rect2(s * size.x * 0.32 - 4.0, size.y * 0.5 - 6.0, 8, 6), c.darkened(0.45))
	draw_rect(r, c)
	draw_rect(r, c.darkened(0.5), false, 2.0)
	draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.55), Vector2(r.size.x, r.size.y * 0.45)), c.lightened(0.25))
	_draw_eyes(Vector2(facing * 3.0, r.position.y + 2.0), 7.0, 5.0, true)
	draw_line(Vector2(facing * 2.0 - 5.0, r.position.y + 14.0), Vector2(facing * 2.0 + 5.0, r.position.y + 14.0), Hero.INK, 2.0)
