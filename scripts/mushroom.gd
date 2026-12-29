class_name Mushroom
extends Area2D
## A bounce mushroom grown by Mossy. Anything that lands on it gets flung
## high into the air: heroes, mobs, crates. Only two exist at a time.

const MAX_COUNT := 2
const BOUNCE := 1080.0

var _grow := 0.0
var _boing := 0.0
var _cool := {}


static func plant(at: Vector2) -> Mushroom:
	while Game.mushrooms.size() >= (MAX_COUNT + 1 if Game.buffed("mossy") else MAX_COUNT):
		var old := Game.mushrooms.pop_front() as Node2D
		if is_instance_valid(old):
			Game.burst(old.global_position, Color(0.9, 0.5, 0.6), 8, 100.0)
			old.queue_free()
	var m := Mushroom.new()
	m.position = at
	Game.world.add_child(m)
	Game.mushrooms.append(m)
	Game.burst(at, Color(0.6, 1.0, 0.5), 12, 140.0)
	Audio.play("bloom", at)
	return m


func _ready() -> void:
	z_index = 1
	collision_layer = 0
	collision_mask = Game.L_HEROES | Game.L_MOBS | Game.L_PROPS | Game.L_DEBRIS
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(56, 22)
	cs.shape = r
	cs.position = Vector2(0, -24)
	add_child(cs)
	# With Glow Spores they shine bright cyan.
	var spores := Game.buffed("mossy")
	var glow := Art.light(Color(0.4, 1.0, 0.85) if spores else Color(1.0, 0.55, 0.7), 200.0 if spores else 140.0, 1.1 if spores else 0.55)
	glow.position = Vector2(0, -30)
	add_child(glow)


func _bounce() -> float:
	return BOUNCE * (1.12 if Game.buffed("mossy") else 1.0)


func _physics_process(delta: float) -> void:
	_grow = minf(1.0, _grow + delta * 4.0)
	_boing = maxf(0.0, _boing - delta * 3.0)
	for k in _cool.keys():
		_cool[k] -= delta
		if _cool[k] <= 0.0:
			_cool.erase(k)
	for body in get_overlapping_bodies():
		if _cool.has(body):
			continue
		var b := body as Node2D
		if b.global_position.y > global_position.y - 14.0:
			continue
		if body is Hero:
			var h := body as Hero
			if h.velocity.y < -200.0:
				continue
			h.bounce(_bounce() * (1.15 if h.in_jump_held else 1.0))
		elif body is Mob:
			(body as Mob).velocity.y = -_bounce() * 0.85
		elif body is RigidBody2D:
			var rb := body as RigidBody2D
			rb.linear_velocity.y = -_bounce() * 0.8
		else:
			continue
		_cool[body] = 0.3
		_boing = 1.0
		Game.burst(global_position + Vector2(0, -34), Color(1.0, 0.85, 0.9), 8, 120.0)
		Audio.play("bounce", global_position, 0.0, 1.0 if body is Hero else 1.2)
	if Game.near_camera(global_position):
		queue_redraw()


func _draw() -> void:
	var s := _grow * (1.0 + sin(_boing * 12.0) * 0.18 * _boing)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0 + (1.0 - _grow) * -0.5, s))
	draw_rect(Rect2(-8, -22, 16, 22), Color(0.95, 0.9, 0.78))
	draw_rect(Rect2(-8, -22, 16, 22), Color(0.6, 0.5, 0.4), false, 1.5)
	var cap := PackedVector2Array()
	for i in 17:
		var a := PI + PI * i / 16.0
		cap.append(Vector2(cos(a) * 32.0, -20.0 + sin(a) * 22.0))
	draw_colored_polygon(cap, Color(0.86, 0.3, 0.4))
	cap.append(cap[0])
	draw_polyline(cap, Color(0.5, 0.15, 0.2), 2.0)
	for p in [Vector2(-16, -28), Vector2(4, -36), Vector2(18, -26), Vector2(-4, -24)]:
		draw_circle(p, 4.5, Color(1.0, 0.95, 0.9))
	draw_circle(Vector2(-6, -12), 1.5, Hero.INK)
	draw_circle(Vector2(6, -12), 1.5, Hero.INK)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
