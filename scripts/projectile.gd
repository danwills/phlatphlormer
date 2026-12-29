class_name Projectile
extends Area2D
## A thrown or shot thing: hero slingshot stones and seeds, spitter goo, the
## boss's seeds and shockwaves.

var velocity := Vector2.ZERO
var damage := 10.0
var knockback := 200.0
var color := Color.WHITE
var radius := 5.0
var from_hero := true
var gravity_force := 0.0
var life := 2.0

var _done := false


func _ready() -> void:
	z_index = 4
	material = Art.unshaded()
	add_child(Art.light(color, 70.0 + radius * 6.0, 0.6))
	collision_layer = 0
	collision_mask = Game.L_TERRAIN | Game.L_PROPS | Game.L_DEBRIS \
			| (Game.L_MOBS if from_hero else Game.L_HEROES)
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = radius
	cs.shape = c
	add_child(cs)
	body_entered.connect(func(body: Node) -> void: _hit.call_deferred(body))


func _physics_process(delta: float) -> void:
	velocity.y += gravity_force * delta
	position += velocity * delta
	rotation = velocity.angle()
	life -= delta
	if life <= 0.0 or global_position.y > Game.DEATH_Y:
		queue_free()


func _hit(body: Node) -> void:
	if _done or not is_instance_valid(body):
		return
	_done = true
	var push := velocity.normalized() * knockback
	if body.has_method("take_damage"):
		body.take_damage(damage, global_position, push)
	elif body is RigidBody2D:
		(body as RigidBody2D).apply_central_impulse(push * 0.5 * (body as RigidBody2D).mass)
	elif body is Rubble:
		(body as Rubble).nudge()
	Game.burst(global_position, color, 6, 110.0)
	Audio.play("shot_hit" if from_hero else "splat", global_position)
	queue_free()


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius + 3.0, Color(color, 0.3))
	draw_colored_polygon(PackedVector2Array([Vector2(-radius * 2.2, 0), Vector2(0, -radius), Vector2(radius, 0), Vector2(0, radius)]), Color(color, 0.6))
	draw_circle(Vector2.ZERO, radius, color)
	draw_circle(Vector2(radius * 0.3, -radius * 0.3), radius * 0.35, color.lightened(0.5))
