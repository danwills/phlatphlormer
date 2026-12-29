class_name Checkpoint
extends Area2D
## Flag on a pole. Touching it sets the respawn point and heals the party.

var _t := 0.0
var _light: PointLight2D


func _ready() -> void:
	z_index = 1
	collision_layer = 0
	collision_mask = Game.L_HEROES
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(60, 140)
	cs.shape = r
	cs.position = Vector2(0, -70)
	add_child(cs)
	body_entered.connect(_on_body)
	_light = Art.light(Color(1.0, 0.72, 0.38), 300.0, 0.5, true)
	_light.position = Vector2(-12, -108)
	add_child(_light)


func _is_current() -> bool:
	return Game.checkpoint.distance_to(_spawn_point()) < 1.0


func _spawn_point() -> Vector2:
	return global_position + Vector2(0, -30)


func _on_body(body: Node) -> void:
	if not body is Hero or _is_current() or global_position.x < Game.checkpoint.x:
		return
	Game.checkpoint = _spawn_point()
	for h in Game.party:
		if not h.dead:
			h.hp = h.max_hp
	Game.say("Checkpoint! The party is patched up.")
	Audio.play("checkpoint", global_position + Vector2(14, -100))
	Game.burst(global_position + Vector2(14, -100), Color(0.6, 1.0, 0.6), 16, 180.0)


func _process(delta: float) -> void:
	_t += delta
	if Game.near_camera(global_position):
		var lit := _is_current()
		_light.energy = (1.15 if lit else 0.45) + 0.08 * sin(_t * 9.0) + 0.05 * sin(_t * 23.0)
		_light.color = Color(1.0, 0.78, 0.42) if lit else Color(1.0, 0.55, 0.3)
		queue_redraw()


func _draw() -> void:
	# A carved post with a hanging lantern.
	draw_rect(Rect2(-4, -124, 8, 124), Color(0.36, 0.25, 0.16))
	draw_rect(Rect2(1, -124, 3, 124), Color(0.5, 0.37, 0.25))
	for y: float in [-100.0, -60.0, -24.0]:
		draw_line(Vector2(-4, y), Vector2(4, y + 3.0), Color(0.22, 0.15, 0.1), 1.5)
	draw_line(Vector2(-4, -116), Vector2(-16, -116), Color(0.36, 0.25, 0.16), 3.0)
	var lamp := Vector2(-14, -104)
	draw_line(lamp + Vector2(2, -12), lamp + Vector2(2, -7), Color(0.2, 0.2, 0.2), 1.5)
	var flame := 0.75 + 0.25 * sin(_t * 11.0) if _is_current() else 0.35
	draw_rect(Rect2(lamp + Vector2(-5, -7), Vector2(14, 16)), Color(1.0, 0.75, 0.35, flame))
	draw_circle(lamp + Vector2(2, 2), 4.0 * flame + 1.0, Color(1.0, 0.95, 0.7))
	draw_rect(Rect2(lamp + Vector2(-5, -7), Vector2(14, 16)), Color(0.18, 0.15, 0.12), false, 2.0)
	draw_rect(Rect2(lamp + Vector2(-6, -9), Vector2(16, 3)), Color(0.18, 0.15, 0.12))
	draw_rect(Rect2(lamp + Vector2(-6, 9), Vector2(16, 2)), Color(0.18, 0.15, 0.12))
	draw_circle(Vector2(0, -126), 5.0, Color(1.0, 0.85, 0.3))
	var col := Color(0.35, 0.85, 0.4) if _is_current() else Color(0.85, 0.35, 0.3)
	var pts := PackedVector2Array()
	for i in 7:
		var x := i * 6.0
		pts.append(Vector2(3 + x, -116 + sin(_t * 5.0 - i * 0.7) * 3.0 * i / 6.0))
	for i in range(6, -1, -1):
		var x := i * 6.0
		pts.append(Vector2(3 + x, -92 + sin(_t * 5.0 - i * 0.7) * 3.0 * i / 6.0))
	draw_colored_polygon(pts, col)
