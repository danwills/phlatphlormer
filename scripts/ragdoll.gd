class_name Ragdoll
extends Node2D
## Floppy physics remains left behind when a hero or mob is knocked out:
## rigid parts pinned together, which fade away after a while.

const LIFETIME := 12.0
const MAX_RAGDOLLS := 16

var _age := 0.0


## `parts` are dictionaries {pos, size, color, face?, circle?} and `joints`
## are [part_a, part_b, pin_position]; positions are relative to `at`.
static func spawn(at: Vector2, parts: Array, joints: Array, velocity: Vector2) -> Ragdoll:
	var existing := Game.get_tree().get_nodes_in_group("ragdolls")
	if existing.size() >= MAX_RAGDOLLS:
		existing[0].queue_free()
	var r := Ragdoll.new()
	r.position = at
	r.add_to_group("ragdolls")
	for i in parts.size():
		var d: Dictionary = parts[i]
		var p := RagdollPart.new()
		p.name = "p%d" % i
		p.position = d.pos
		p.size = d.size
		p.color = d.color
		p.face = d.get("face", false)
		p.circle = d.get("circle", false)
		p.linear_velocity = velocity + Vector2(randf_range(-80.0, 80.0), randf_range(-140.0, 0.0))
		p.angular_velocity = randf_range(-8.0, 8.0)
		r.add_child(p)
	for j: Array in joints:
		var pin := PinJoint2D.new()
		pin.position = j[2]
		pin.node_a = NodePath("../p%d" % j[0])
		pin.node_b = NodePath("../p%d" % j[1])
		r.add_child(pin)
	Game.world.add_child.call_deferred(r)
	return r


## A box body with stubby legs and round hands.
static func spawn_box(at: Vector2, size: Vector2, color: Color, velocity: Vector2, limbs := true, face := true) -> Ragdoll:
	var torso_h := size.y - 6.0
	var parts: Array = [{pos = Vector2(0, -3), size = Vector2(size.x, torso_h), color = color, face = face}]
	var joints: Array = []
	if limbs:
		var bottom := -3.0 + torso_h * 0.5
		var leg_w := maxf(5.0, size.x * 0.16)
		for s: float in [-1.0, 1.0]:
			parts.append({pos = Vector2(s * size.x * 0.25, bottom + 5.0), size = Vector2(leg_w, 10.0), color = color.darkened(0.5)})
			joints.append([0, parts.size() - 1, Vector2(s * size.x * 0.25, bottom)])
		for s: float in [-1.0, 1.0]:
			parts.append({pos = Vector2(s * (size.x * 0.5 + 4.0), 0.0), size = Vector2(8, 8), color = color.darkened(0.2), circle = true})
			joints.append([0, parts.size() - 1, Vector2(s * size.x * 0.5, 0.0)])
	return spawn(at, parts, joints, velocity)


func _process(delta: float) -> void:
	_age += delta
	if _age > LIFETIME:
		modulate.a -= delta
		if modulate.a <= 0.0:
			queue_free()
