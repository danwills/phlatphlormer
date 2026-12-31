class_name Mob
extends CharacterBody2D
## Base for the stand-in enemies: health, contact damage, knockback and a
## ragdoll when defeated. Subclasses set stats in _configure() and move in
## _behave().

const GRAVITY := 1500.0

var max_hp := 30.0
var hp := 30.0
var size := Vector2(32, 24)
var color := Color(0.5, 0.8, 0.3)
var contact_damage := 10.0
var knock_taken := 1.0
var uses_gravity := true
var facing := -1
var flash := 0.0
var stun := 0.0
var anim_t := 0.0
## Whether max_hp grows with the level number (bosses scale themselves).
var level_scaled := true

var _contact: Area2D


func _configure() -> void:
	pass


func _behave(_delta: float) -> void:
	pass


func _ready() -> void:
	add_to_group("mobs")
	_configure()
	if level_scaled:
		max_hp *= Game.mob_hp_scale()
	hp = max_hp
	z_index = 2
	collision_layer = Game.L_MOBS
	collision_mask = Game.L_TERRAIN | Game.L_ONEWAY | Game.L_PROPS
	floor_snap_length = 8.0
	var rect := RectangleShape2D.new()
	rect.size = size
	var cs := CollisionShape2D.new()
	cs.shape = rect
	add_child(cs)
	_contact = Area2D.new()
	_contact.collision_layer = 0
	_contact.collision_mask = Game.L_HEROES
	var cs2 := CollisionShape2D.new()
	cs2.shape = rect
	_contact.add_child(cs2)
	add_child(_contact)
	anim_t = randf() * 5.0


func _physics_process(delta: float) -> void:
	# Mobs far off-screen sleep.
	if not Game.near_camera(global_position, 700.0):
		return
	anim_t += delta
	flash -= delta
	if stun > 0.0:
		stun -= delta
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		if not uses_gravity:
			velocity.y = move_toward(velocity.y, 0.0, 900.0 * delta)
	else:
		_behave(delta)
	if uses_gravity:
		velocity.y = minf(velocity.y + GRAVITY * delta, 900.0)
	move_and_slide()
	if stun <= 0.0:
		for body in _contact.get_overlapping_bodies():
			var h := body as Hero
			if h:
				h.take_damage(contact_damage, global_position)
	if global_position.y > Game.DEATH_Y:
		queue_free()
	queue_redraw()


func take_damage(amount: float, _from_pos: Vector2, knock := Vector2.ZERO) -> void:
	if hp <= 0.0:
		return
	hp -= amount
	flash = 0.12
	stun = 0.3
	velocity = knock * knock_taken
	Game.burst(global_position, color.lightened(0.3), 8, 150.0)
	Audio.play("mob_hit", global_position, 0.0, 40.0 / size.x)
	if hp <= 0.0:
		die()


func die() -> void:
	hp = 0.0
	_spawn_remains()
	Game.burst(global_position, color, 16, 220.0)
	Audio.play("mob_die", global_position, 0.0, sqrt(40.0 / size.x))
	queue_free()


func _spawn_remains() -> void:
	Ragdoll.spawn_box(global_position, size, color, velocity, false)


func _target(max_dist: float) -> Hero:
	return Game.closest_hero(global_position, max_dist)


func _ground_ahead() -> bool:
	var from := global_position + Vector2(facing * (size.x * 0.5 + 6.0), 0.0)
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, size.y * 0.5 + 24.0),
			Game.L_TERRAIN | Game.L_ONEWAY | Game.L_PROPS)
	return not get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func _tint() -> Color:
	return color.lerp(Color.WHITE, 0.65) if flash > 0.0 else color


func _draw_eyes(center: Vector2, spread: float, r: float, angry := false, iris := Hero.INK) -> void:
	for s: float in [-1.0, 1.0]:
		var e := center + Vector2(s * spread, 0)
		draw_circle(e, r, Color.WHITE)
		draw_circle(e + Vector2(facing * r * 0.35, 0), r * 0.55, iris)
		if angry:
			draw_line(e + Vector2(-s * r * 1.1, -r - 3.0), e + Vector2(s * r * 1.1, -r + 1.0), Hero.INK, 2.5)


## Dome-ish blob outline inside a rect (flat bottom, round top).
func _dome(r: Rect2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var steps := 14
	for i in steps + 1:
		var a := PI + PI * i / steps
		pts.append(Vector2(r.get_center().x + cos(a) * r.size.x * 0.5, r.end.y - r.size.y * 0.25 + sin(a) * r.size.y * 0.75))
	pts.append(Vector2(r.end.x, r.end.y))
	pts.append(Vector2(r.position.x, r.end.y))
	return pts
