class_name Prop
extends RigidBody2D
## Pushable physics stuff: crates, boulders and planks. Anything heavy that
## hits a mob fast enough hurts it.

var size := Vector2(40, 40)
var style := "crate"  # crate | boulder | plank

var _born := 0


func _ready() -> void:
	z_index = 1
	collision_layer = Game.L_PROPS
	collision_mask = Game.L_TERRAIN | Game.L_ONEWAY | Game.L_PROPS | Game.L_HEROES | Game.L_MOBS | Game.L_DEBRIS
	var cs := CollisionShape2D.new()
	var mat := PhysicsMaterial.new()
	if style == "boulder":
		var c := CircleShape2D.new()
		c.radius = size.x * 0.5
		cs.shape = c
		mass = 6.0
		mat.friction = 1.0
		mat.rough = true
	else:
		var r := RectangleShape2D.new()
		r.size = size
		cs.shape = r
		mass = size.x * size.y / 800.0
		mat.friction = 0.8
	physics_material_override = mat
	add_child(cs)
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_body)
	_born = Engine.get_physics_frames()


func _on_body(body: Node) -> void:
	var speed := linear_velocity.length()
	# Quiet while everything settles as the level loads.
	if speed > 90.0 and not body is Hero and Engine.get_physics_frames() - _born > 60:
		var db := linear_to_db(clampf(speed / 600.0, 0.15, 1.0))
		Audio.play("thud" if style == "boulder" else "knock", global_position, db, 0.8 if size.x > 50.0 else 1.0)
	if body is Mob and speed > 260.0:
		var mob := body as Mob
		mob.take_damage.call_deferred(speed * 0.06 * mass, global_position, linear_velocity * 0.6)


func _physics_process(_delta: float) -> void:
	if global_position.y > Game.DEATH_Y:
		queue_free()


func _draw() -> void:
	match style:
		"boulder":
			_draw_boulder()
		"plank":
			_draw_planks(Rect2(-size * 0.5, size), 1)
		_:
			_draw_crate()


## Planks with grain lines, knots and a lighter top edge.
func _draw_planks(rect: Rect2, count: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(size.x * 13.0 + size.y)
	var h := rect.size.y / count
	for i in count:
		var r := Rect2(rect.position + Vector2(0, h * i), Vector2(rect.size.x, h))
		var wood := Color(0.62, 0.44, 0.26).darkened(rng.randf_range(0.0, 0.15))
		draw_rect(r, wood)
		draw_rect(Rect2(r.position, Vector2(r.size.x, minf(2.0, h * 0.2))), wood.lightened(0.2))
		draw_rect(Rect2(r.position + Vector2(0, r.size.y - 2.0), Vector2(r.size.x, 2.0)), wood.darkened(0.3))
		for g in 3:
			var y := r.position.y + r.size.y * rng.randf_range(0.25, 0.8)
			var x0 := r.position.x + rng.randf_range(0.0, r.size.x * 0.4)
			draw_line(Vector2(x0, y), Vector2(x0 + r.size.x * rng.randf_range(0.3, 0.6), y + rng.randf_range(-1.0, 1.0)), wood.darkened(0.22), 1.0)
		if rng.randf() < 0.5:
			var k := r.position + Vector2(rng.randf_range(0.2, 0.8) * r.size.x, r.size.y * 0.5)
			draw_set_transform(k, 0.0, Vector2(1.6, 1.0))
			draw_circle(Vector2.ZERO, minf(2.5, h * 0.25), wood.darkened(0.4))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_rect(rect, Color(0.2, 0.12, 0.06), false, 1.5)


func _draw_crate() -> void:
	var rect := Rect2(-size * 0.5, size)
	_draw_planks(rect, 3)
	var frame := Color(0.45, 0.3, 0.17)
	var w := 5.0
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, w)), frame)
	draw_rect(Rect2(rect.position + Vector2(0, rect.size.y - w), Vector2(rect.size.x, w)), frame.darkened(0.15))
	draw_rect(Rect2(rect.position, Vector2(w, rect.size.y)), frame)
	draw_rect(Rect2(rect.position + Vector2(rect.size.x - w, 0), Vector2(w, rect.size.y)), frame.darkened(0.15))
	draw_line(rect.position + Vector2(w, rect.size.y - w), rect.position + Vector2(rect.size.x - w, w), frame, 5.0)
	draw_line(rect.position + Vector2(w, rect.size.y - w), rect.position + Vector2(rect.size.x - w, w), frame.lightened(0.15), 1.5)
	for c: Vector2 in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
		var inward := (Vector2.ZERO - c).normalized()
		draw_circle(c + inward * 4.5, 1.6, Color(0.35, 0.35, 0.38))
		draw_circle(c + inward * 4.5 + Vector2(-0.5, -0.5), 0.7, Color(0.7, 0.7, 0.72))
	draw_rect(rect, Color(0.18, 0.1, 0.05), false, 2.0)


func _draw_boulder() -> void:
	var r := size.x * 0.5
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for i in 14:
		var a := TAU * i / 14.0
		var d := Vector2.from_angle(a)
		pts.append(d * r * (0.95 + 0.06 * sin(a * 3.0 + 1.0)))
		cols.append(Flora.ROCK_DARK.lerp(Flora.ROCK_LIGHT, d.dot(Flora.SUN) * 0.42 + 0.48))
	draw_polygon(pts, cols)
	draw_colored_polygon(PackedVector2Array([pts[9], pts[10], pts[11], Vector2(r * 0.1, -r * 0.1)]), Flora.ROCK_LIGHT.darkened(0.05))
	draw_line(Vector2(r * 0.1, r * 0.15), Vector2(r * 0.5, r * 0.5), Flora.ROCK_DARK.darkened(0.3), 2.0)
	draw_line(Vector2(-r * 0.4, -r * 0.05), Vector2(-r * 0.15, r * 0.3), Flora.ROCK_DARK.darkened(0.2), 1.5)
	for k in 5:
		var a := -PI * 0.5 + (k - 2) * 0.32
		draw_circle(Vector2.from_angle(a) * r * 0.82, r * 0.22, Flora.MOSS[1])
		draw_circle(Vector2.from_angle(a) * r * 0.84 + Vector2(1, -1), r * 0.13, Flora.MOSS[2])
	for k in 4:
		draw_circle(Vector2(-r * 0.3 + k * r * 0.2, r * 0.35 - (k % 2) * r * 0.2), 2.2, Color(0.75, 0.78, 0.62))
	pts.append(pts[0])
	draw_polyline(pts, Color(0.15, 0.15, 0.15), 2.0)
