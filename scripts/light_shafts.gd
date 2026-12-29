class_name LightShafts
extends Node2D
## Soft beams of sunlight slanting down through a gap in the canopy. Built
## once as a mesh and gently breathing.

var height := 600.0
var count := 4

var _t := 0.0


func _ready() -> void:
	z_index = 4
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(position)
	var p := Paint.new()
	var slant := Vector2(-0.38, 1.0).normalized()
	for i in count:
		var top := Vector2(rng.randf_range(-60, 60) + i * 50.0, 0)
		var w0 := rng.randf_range(16.0, 40.0)
		var w1 := w0 * rng.randf_range(2.0, 3.2)
		var bottom := top + slant * height * rng.randf_range(0.75, 1.0)
		var side := slant.orthogonal()
		var c0 := Color(1.0, 0.97, 0.75, rng.randf_range(0.09, 0.15))
		var c1 := Color(1.0, 0.97, 0.75, 0.0)
		var mid0 := top.lerp(bottom, 0.15)
		p.poly_shaded(PackedVector2Array([top - side * w0, top + side * w0, mid0 + side * w0 * 1.2, mid0 - side * w0 * 1.2]),
				PackedColorArray([Color(c0, 0.0), Color(c0, 0.0), c0, c0]))
		p.poly_shaded(PackedVector2Array([mid0 - side * w0 * 1.2, mid0 + side * w0 * 1.2, bottom + side * w1, bottom - side * w1]),
				PackedColorArray([c0, c0, c1, c1]))
	var mi := MeshInstance2D.new()
	mi.mesh = p.build()
	mi.material = Art.additive()
	add_child(mi)


func _process(delta: float) -> void:
	_t += delta
	modulate.a = 0.75 + 0.25 * sin(_t * 0.6 + position.x)
