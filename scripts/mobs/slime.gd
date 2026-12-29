extends Mob
## Stand-in walker: patrols back and forth, turning at walls and ledges.


func _configure() -> void:
	max_hp = 28.0
	size = Vector2(34, 24)
	color = Color(0.45, 0.78, 0.32)
	contact_damage = 10.0


func _behave(_delta: float) -> void:
	if is_on_wall():
		facing = int(signf(get_wall_normal().x))
	elif is_on_floor() and not _ground_ahead():
		facing = -facing
	velocity.x = facing * 70.0


func _draw() -> void:
	var c := _tint()
	var squish := sin(anim_t * 8.0) * 2.0
	var r := Rect2(-size.x * 0.5 - squish * 0.5, -size.y * 0.5 + squish, size.x + squish, size.y - squish)
	var blob := _dome(r)
	draw_colored_polygon(blob, c)
	blob.append(blob[0])
	draw_polyline(blob, c.darkened(0.5), 2.0)
	draw_circle(Vector2(-size.x * 0.2, -size.y * 0.1 + squish), 3.0, c.lightened(0.5))
	_draw_eyes(Vector2(facing * 4.0, 1.0 + squish), 6.0, 4.0)
