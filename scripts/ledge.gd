class_name Ledge
extends StaticBody2D
## A one-way mossy log platform: jump up through it, drop down with
## Down + Jump.

var width := 140.0


func _ready() -> void:
	add_to_group("oneway")
	collision_layer = Game.L_ONEWAY
	collision_mask = 0
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(width, 16)
	cs.shape = r
	cs.position = Vector2(0, 8)
	cs.one_way_collision = true
	add_child(cs)
	_paint()


## A mossy log: a shaded round trunk with bark furrows, cut ends showing
## growth rings, a cap of moss and grass, and vines trailing underneath.
func _paint() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(global_position)
	var p := Paint.new()
	var hw := width * 0.5
	var top := Flora.BARK_LIGHT
	var mid := Flora.BARK
	var bottom := Flora.BARK_DARK
	p.poly_shaded(PackedVector2Array([Vector2(-hw, 1), Vector2(hw, 1), Vector2(hw, 10), Vector2(-hw, 10)]),
			PackedColorArray([top, top, mid, mid]))
	p.poly_shaded(PackedVector2Array([Vector2(-hw, 10), Vector2(hw, 10), Vector2(hw, 19), Vector2(-hw, 19)]),
			PackedColorArray([mid, mid, bottom, bottom]))
	var x := -hw + 4.0
	while x < hw - 4.0:
		var y := rng.randf_range(4.0, 16.0)
		var length := rng.randf_range(10.0, 30.0)
		p.line(Vector2(x, y), Vector2(minf(x + length, hw - 2.0), y + rng.randf_range(-1.0, 1.0)), 1.4, 0.6, Flora.BARK_DARK, Flora.BARK_DARK, 0.0, 0.0)
		x += rng.randf_range(6.0, 16.0)
	for s: float in [-1.0, 1.0]:
		var c := Vector2(s * hw, 10)
		p.ellipse(c, Vector2(5.0, 9.5), 0.0, Color(0.75, 0.6, 0.4), Color(0.48, 0.34, 0.2), 12)
		for r: float in [6.5, 3.5]:
			p.ellipse(c, Vector2(r * 0.5, r), 0.0, Color(0.6, 0.45, 0.28), Color(0.55, 0.4, 0.25), 10)
			p.ellipse(c, Vector2(r * 0.5 - 0.8, r - 1.2), 0.0, Color(0.72, 0.57, 0.38), Color(0.72, 0.57, 0.38), 10)
	x = -hw
	while x < hw:
		Flora.moss(p, rng, Vector2(x, 3), rng.randf_range(4.0, 7.0))
		x += rng.randf_range(5.0, 9.0)
	x = -hw + 2.0
	while x < hw - 2.0:
		Flora.blade(p, Vector2(x, 2), rng.randf_range(4.0, 10.0), rng.randf_range(-0.4, 0.4), 2.4, Flora.GRASS_ROOT, Flora.GRASS_TIP, 0.6)
		x += rng.randf_range(3.0, 6.0)
	if rng.randf() < 0.5:
		Flora.toadstools(p, rng, Vector2(rng.randf_range(-hw, hw) * 0.6, 2), 2, Color(0.8, 0.45, 0.25))
	x = -hw + rng.randf_range(5.0, 20.0)
	while x < hw - 4.0:
		Flora.vine(p, rng, Vector2(x, 16), rng.randf_range(12.0, 60.0))
		x += rng.randf_range(18.0, 40.0)
	add_child(p.instance())
