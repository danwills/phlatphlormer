class_name TerrainArt
extends Node2D
## Dressing for one terrain polygon, built once into a few meshes:
##   - tops: two rows of grass (one behind the action, one in front of it),
##     tall clumps, wildflowers, ferns, bushes, mossy rocks, toadstools and,
##     in dark places, glowing mushrooms that light their surroundings
##   - walls: ivy creeping over the face, roots and ferns poking out
##   - overhangs: hanging vines, roots and beards of moss
## The soil, stones and moss on the faces themselves come from the terrain
## shader.

var polygon := PackedVector2Array()

static var _noise: FastNoiseLite


func _ready() -> void:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.seed = 3
		_noise.frequency = 0.02
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(polygon)
	var back := Paint.new()
	var face := Paint.new()
	var front := Paint.new()
	var glow := Paint.new()
	var lights: Array[Vector2] = []
	var n := polygon.size()
	for i in n:
		var a := polygon[i]
		var b := polygon[(i + 1) % n]
		if a.distance_to(b) < 1.0:
			continue
		var normal := (b - a).orthogonal().normalized()
		if Geometry2D.is_point_in_polygon((a + b) * 0.5 + normal * 3.0, polygon):
			normal = -normal
		if normal.y < -0.5:
			_top(a, b, normal, rng, back, front, glow, lights)
		elif normal.y > 0.5:
			_underside(a, b, rng, back)
		else:
			_wall(a, b, normal, rng, back, face)
	# Behind the terrain, on its face (drawn after it), and in front of the
	# heroes.
	for layer: Array in [[back, -2, false], [glow, -2, true], [face, -1, false], [front, 4, false]]:
		var p: Paint = layer[0]
		if not p.is_empty():
			add_child(p.instance(layer[1], layer[2]))
	for at in lights:
		var l := Art.light(Color(0.35, 0.95, 0.85), 170.0, 0.9)
		l.position = at
		add_child(l)


func _top(a: Vector2, b: Vector2, up: Vector2, rng: RandomNumberGenerator, back: Paint, front: Paint,
		glow: Paint, lights: Array[Vector2]) -> void:
	var dir := (b - a).normalized()
	var length := a.distance_to(b)
	var flat := up.y < -0.88
	# Grass.
	var d := 0.0
	while d < length:
		var p := a + dir * d
		var shade := Lighting.shade_at(p.x)
		var wild := _noise.get_noise_1d(p.x) * 0.5 + 0.5
		var h := 6.0 + 12.0 * wild + rng.randf_range(-3.0, 3.0)
		var lean := rng.randf_range(-0.35, 0.35) + 0.08
		var tip := Flora.GRASS_TIP.lerp(Flora.GRASS_DRY, clampf(wild - 0.6, 0.0, 0.4) * rng.randf()).darkened(shade * 0.25)
		Flora.blade(back, p - up * 2.0, h * 1.3, lean, 3.0, Flora.GRASS_ROOT.darkened(0.3), tip.darkened(0.3), 0.7, up)
		if rng.randf() < 0.6:
			Flora.blade(front, p - up * 4.0, h * 0.75 + 3.0, -lean * 0.8, 2.6, Flora.GRASS_ROOT, tip.lightened(rng.randf_range(0.0, 0.15)), 0.6, up)
		d += rng.randf_range(1.7, 3.0)
	# Clutter.
	d = rng.randf_range(10.0, 40.0)
	while d < length - 8.0:
		var p := a + dir * d
		var shade := Lighting.shade_at(p.x)
		var roll := rng.randf()
		var step := rng.randf_range(18.0, 46.0)
		if roll < 0.1:
			for k in rng.randi_range(1, 3):
				Flora.flower(back if rng.randf() < 0.7 else front, rng, p + dir * k * 6.0 - up * 2.0, rng.randf_range(12.0, 26.0))
		elif roll < 0.15:
			# A tall clump.
			for k in rng.randi_range(7, 13):
				Flora.blade(back, p + dir * rng.randf_range(-8, 8) - up * 2.0, rng.randf_range(22.0, 42.0), rng.randf_range(-0.4, 0.4),
						3.2, Flora.GRASS_ROOT.darkened(0.2), Flora.GRASS_TIP.lerp(Flora.GRASS_DRY, rng.randf() * 0.5), 1.0, up)
		elif roll < 0.19 + shade * 0.08:
			Flora.fern(back, rng, p - up * 2.0, rng.randf_range(26.0, 48.0), Flora.LEAVES if shade < 0.5 else Flora.LEAVES_DEEP)
			step += 20.0
		elif roll < 0.22 + shade * 0.04 and flat and length > 120.0:
			Flora.bush(back, rng, p + up * -3.0, rng.randf_range(44.0, 96.0), Flora.LEAVES if shade < 0.5 else Flora.LEAVES_DEEP)
			step += 50.0
		elif roll < 0.25 and flat and length > 90.0:
			Flora.rock(back, rng, p - up * 3.0, rng.randf_range(18.0, 56.0), rng.randf_range(12.0, 34.0), rng.randf_range(0.3, 1.0))
			step += 30.0
		elif roll < 0.3:
			Flora.moss(back, rng, p - up * 2.0, rng.randf_range(6.0, 14.0))
		elif roll < 0.32 + shade * 0.04:
			Flora.toadstools(back, rng, p - up * 2.0, rng.randi_range(1, 4),
					[Color(0.85, 0.2, 0.18), Color(0.7, 0.5, 0.3), Color(0.9, 0.75, 0.5)][rng.randi() % 3])
		elif roll < 0.32 + shade * 0.1 and shade > 0.45:
			Flora.glowcaps(glow, rng, p - up * 2.0, rng.randi_range(3, 6),
					[Color(0.35, 1.0, 0.9), Color(0.5, 0.8, 1.0), Color(0.75, 0.6, 1.0)][rng.randi() % 3])
			if lights.is_empty() or lights[-1].distance_to(p) > 220.0:
				lights.append(p + Vector2(0, -16))
			step += 30.0
		elif roll < 0.4:
			for k in rng.randi_range(2, 5):
				var at := p + dir * rng.randf_range(-10, 10) - up * 2.0
				front.disc(at, rng.randf_range(1.5, 3.0), Color(0.55, 0.53, 0.5), Color(0.3, 0.29, 0.28), 6, Vector2(0.3, -0.4))
		d += step


func _underside(a: Vector2, b: Vector2, rng: RandomNumberGenerator, back: Paint) -> void:
	var dir := (b - a).normalized()
	var length := a.distance_to(b)
	var d := rng.randf_range(0.0, 10.0)
	while d < length:
		var p := a + dir * d + Vector2(0, -2)
		var roll := rng.randf()
		if roll < 0.35:
			Flora.vine(back, rng, p, rng.randf_range(20.0, 130.0), 0.0, rng.randf() < 0.3)
		elif roll < 0.55:
			Flora.root(back, rng, p, Vector2(rng.randf_range(-0.4, 0.4), 1.0).normalized(), rng.randf_range(12.0, 45.0))
		else:
			# A beard of moss.
			for k in rng.randi_range(3, 7):
				var at := p + dir * rng.randf_range(-6, 6)
				var c := Flora.ramp(Flora.MOSS, rng.randf_range(0.15, 0.6))
				back.line(at, at + Vector2(rng.randf_range(-2, 2), rng.randf_range(5, 16)), 2.6, 0.6, c, c.darkened(0.2), 0.0, 0.5)
		d += rng.randf_range(7.0, 20.0)


func _wall(a: Vector2, b: Vector2, out: Vector2, rng: RandomNumberGenerator, back: Paint, face: Paint) -> void:
	var dir := (b - a).normalized()
	var length := a.distance_to(b)
	# Ivy creeping down from the top of some walls, over the face.
	if rng.randf() < 0.55 and length > 40.0:
		var start := a if a.y < b.y else b
		var down := dir if a.y < b.y else -dir
		var reach := minf(length, rng.randf_range(60.0, 260.0))
		var pts := PackedVector2Array()
		var ph := rng.randf() * TAU
		var t := 0.0
		while t <= reach:
			pts.append(start + down * t - out * (6.0 + sin(ph + t * 0.05) * 5.0))
			t += 8.0
		if pts.size() > 1:
			face.stroke(pts, 2.2, 1.0, Color(0.18, 0.3, 0.12), Color(0.2, 0.34, 0.13), 0.0, 0.0)
			for q in pts:
				for k in 2:
					var ld := Vector2.from_angle(rng.randf() * TAU)
					face.leaf(q, ld, rng.randf_range(6.0, 10.0), 6.0, Flora.ramp(Flora.LEAVES, rng.randf_range(0.3, 0.85)), 0.05, 0.25)
	var d := rng.randf_range(10.0, 40.0)
	while d < length - 6.0:
		var p := a + dir * d
		var roll := rng.randf()
		if roll < 0.18:
			Flora.root(back, rng, p - out * 3.0, (out + Vector2(0, 0.6)).normalized(), rng.randf_range(10.0, 34.0))
		elif roll < 0.26:
			Flora.fern(back, rng, p - out * 2.0, rng.randf_range(18.0, 32.0), Flora.LEAVES, 0.0, (out + Vector2(0, -0.8)).normalized())
		elif roll < 0.36:
			Flora.vine(back, rng, p + out * 2.0, rng.randf_range(15.0, 60.0))
		d += rng.randf_range(24.0, 60.0)
