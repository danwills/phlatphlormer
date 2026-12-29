extends Mob
## Stand-in turret: a rooted flower that lobs goo at heroes in range.

var _cool := 1.5
var _gulp := 0.0


func _configure() -> void:
	max_hp = 35.0
	size = Vector2(30, 36)
	color = Color(0.88, 0.45, 0.38)
	contact_damage = 10.0
	knock_taken = 0.15


func _behave(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 1000.0 * delta)
	_cool -= delta
	_gulp -= delta
	var t := _target(560.0)
	if t == null:
		return
	facing = 1 if t.global_position.x > global_position.x else -1
	if _cool <= 0.0:
		_cool = 2.0
		_gulp = 0.25
		_spit(t.global_position)


func _spit(at: Vector2) -> void:
	Audio.play("spit", global_position)
	var p := Projectile.new()
	p.from_hero = false
	p.gravity_force = 900.0
	var from := global_position + Vector2(facing * 12.0, -size.y * 0.35)
	var dx := at.x - from.x
	var t := clampf(absf(dx) / 320.0, 0.45, 1.4)
	p.velocity = Vector2(dx / t, (at.y - from.y) / t - 0.5 * p.gravity_force * t)
	p.damage = 12.0
	p.knockback = 250.0
	p.color = Color(0.75, 0.95, 0.3)
	p.radius = 6.0
	p.life = 3.0
	p.position = from
	Game.world.add_child(p)


func _draw() -> void:
	var c := _tint()
	var stem := Color(0.3, 0.6, 0.25)
	draw_line(Vector2(0, size.y * 0.5), Vector2(0, -2), stem, 5.0)
	for s: float in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([Vector2(0, size.y * 0.35), Vector2(s * 14, size.y * 0.2), Vector2(s * 10, size.y * 0.45)]), stem.lightened(0.15))
	var head := Vector2(facing * 2.0, -size.y * 0.22)
	var bulge := 1.0 + maxf(0.0, _gulp) * 1.2
	for k in 6:
		draw_circle(head + Vector2.from_angle(k * TAU / 6.0 + anim_t * 0.5) * 11.0, 6.0, c.lightened(0.2))
	draw_circle(head, 10.0 * bulge, c)
	draw_arc(head, 10.0 * bulge, 0.0, TAU, 16, c.darkened(0.5), 1.5)
	draw_circle(head + Vector2(facing * 6.0, 2.0), 4.0, Hero.INK)
	_draw_eyes(head + Vector2(-facing * 2.0, -4.0), 3.5, 2.5, true)
