class_name RagdollPart
extends RigidBody2D
## One rigid piece of a ragdoll.

var size := Vector2(10, 10)
var color := Color.WHITE
var face := false
var circle := false


func _ready() -> void:
	z_index = 2
	collision_layer = Game.L_DEBRIS
	collision_mask = Game.L_TERRAIN | Game.L_ONEWAY | Game.L_PROPS | Game.L_DEBRIS
	mass = maxf(0.15, size.x * size.y / 600.0)
	var mat := PhysicsMaterial.new()
	mat.friction = 0.9
	mat.bounce = 0.15
	physics_material_override = mat
	var cs := CollisionShape2D.new()
	if circle:
		var c := CircleShape2D.new()
		c.radius = size.x * 0.5
		cs.shape = c
	else:
		var r := RectangleShape2D.new()
		r.size = size
		cs.shape = r
	add_child(cs)


func _physics_process(_delta: float) -> void:
	if global_position.y > Game.DEATH_Y:
		queue_free()


func _draw() -> void:
	var ink := color.darkened(0.5)
	if circle:
		draw_circle(Vector2.ZERO, size.x * 0.5, color)
		draw_arc(Vector2.ZERO, size.x * 0.5, 0.0, TAU, 12, ink, 1.5)
		return
	var r := Rect2(-size * 0.5, size)
	draw_rect(r, color)
	draw_rect(r, ink, false, 2.0)
	if face:
		var k := maxf(2.5, size.x * 0.09)
		for s: float in [-1.0, 1.0]:
			var e := Vector2(s * size.x * 0.18, -size.y * 0.12)
			draw_line(e - Vector2(k, k), e + Vector2(k, k), Hero.INK, 2.0)
			draw_line(e + Vector2(-k, k), e + Vector2(k, -k), Hero.INK, 2.0)
		var m := Vector2(0, size.y * 0.2)
		draw_polyline(PackedVector2Array([m + Vector2(-6, 0), m + Vector2(-2, -2), m + Vector2(2, 1), m + Vector2(6, -1)]), Hero.INK, 2.0)
