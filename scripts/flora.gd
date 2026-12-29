class_name Flora
extends RefCounted
## Painters for trees, bushes, ferns, grass, flowers, moss, vines, roots,
## rocks and mushrooms. Each adds triangles to a Paint. Everything is shaded
## as if lit by a sun high to the upper right: leaves facing it are bright,
## undersides and interiors fall into shadow, and darker shapes are painted
## first so brighter ones sit on top.

## Toward the sun, in world coordinates (y down).
const SUN := Vector2(0.55, -0.83)

const LEAVES := [Color(0.08, 0.2, 0.1), Color(0.17, 0.38, 0.15), Color(0.36, 0.6, 0.2), Color(0.66, 0.84, 0.36)]
const LEAVES_DEEP := [Color(0.05, 0.14, 0.09), Color(0.11, 0.28, 0.14), Color(0.24, 0.47, 0.2), Color(0.47, 0.7, 0.32)]
const LEAVES_AUTUMN := [Color(0.22, 0.12, 0.06), Color(0.5, 0.27, 0.08), Color(0.8, 0.5, 0.14), Color(0.98, 0.78, 0.3)]
const BARK := Color(0.31, 0.23, 0.16)
const BARK_DARK := Color(0.14, 0.1, 0.08)
const BARK_LIGHT := Color(0.52, 0.42, 0.31)
const ROCK_DARK := Color(0.24, 0.24, 0.24)
const ROCK_LIGHT := Color(0.66, 0.64, 0.58)
const MOSS := [Color(0.12, 0.28, 0.1), Color(0.24, 0.46, 0.15), Color(0.42, 0.64, 0.2), Color(0.62, 0.8, 0.3)]
const GRASS_ROOT := Color(0.12, 0.27, 0.09)
const GRASS_TIP := Color(0.56, 0.8, 0.3)
const GRASS_DRY := Color(0.78, 0.76, 0.4)
const PETALS := [Color(1.0, 0.98, 0.95), Color(1.0, 0.86, 0.25), Color(1.0, 0.55, 0.72), Color(0.62, 0.5, 1.0), Color(1.0, 0.45, 0.3)]


## Picks a colour along a 4-step palette, t from 0 (shadow) to 1 (sunlit).
static func ramp(pal: Array, t: float) -> Color:
	t = clampf(t, 0.0, 1.0) * 3.0
	var i := mini(int(t), 2)
	return (pal[i] as Color).lerp(pal[i + 1], t - i)


## Faded toward the sky, for things further away.
static func haze(c: Color, amount: float) -> Color:
	return c.lerp(Color(0.55, 0.72, 0.78), amount)


# --- Leaves ------------------------------------------------------------------

## A clump of leaves filling a rough disc: the building block of canopies,
## bushes and hedges. A dark body gives it volume; leaves are scattered over
## it, brighter on the sunny rim, darker inside and underneath.
static func foliage(p: Paint, rng: RandomNumberGenerator, c: Vector2, r: float, pal: Array,
		sway := 0.5, density := 1.0, leaf_len := 9.0, hz := 0.0) -> void:
	p.disc(c + Vector2(-r * 0.05, r * 0.08), r * 0.9, haze(ramp(pal, 0.18), hz), haze(ramp(pal, 0.02), hz), 14, Vector2(0.2, -0.25))
	var leaves := []
	var count := int(r * r * 0.07 * density)
	for i in count:
		var a := rng.randf() * TAU
		var dist := sqrt(rng.randf()) * r
		var off := Vector2(cos(a), sin(a) * 0.85) * dist
		var rim := dist / r
		var lit := off.normalized().dot(SUN) * rim * 0.45 + 0.42 + rng.randf_range(-0.14, 0.14)
		lit *= lerpf(0.55, 1.08, rim)
		leaves.append([lit, c + off, a])
	leaves.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for l: Array in leaves:
		var a: float = l[2]
		var dir := Vector2.from_angle(a + rng.randf_range(-1.0, 1.0))
		dir = (dir + Vector2(0, 0.45)).normalized()
		var length := leaf_len * rng.randf_range(0.7, 1.35)
		var col := haze(ramp(pal, l[0]), hz)
		var s := sway * rng.randf_range(0.6, 1.0)
		p.leaf(l[1] - dir * length * 0.3, dir, length, length * rng.randf_range(0.42, 0.6), col, s * 0.6, s)


# --- Trees -------------------------------------------------------------------

## A broadleaf tree rooted at `base`: flared roots, a shaded trunk with bark
## grooves, knots, moss and maybe climbing ivy, branches that fork toward the
## crown, and a canopy of leaf clumps at their tips with vines hanging below.
static func tree(p: Paint, rng: RandomNumberGenerator, base: Vector2, height: float, pal: Array = LEAVES, hz := 0.0) -> void:
	var lean := rng.randf_range(-0.1, 0.1)
	var trunk_w := height * rng.randf_range(0.055, 0.075)
	var bark := haze(BARK, hz)
	var bark_dark := haze(BARK_DARK, hz)
	var bark_light := haze(BARK_LIGHT, hz)
	var phase := rng.randf() * TAU
	var trunk_top := 0.62

	var spine := PackedVector2Array()
	for i in 9:
		var t := i / 8.0 * trunk_top
		spine.append(base + Vector2(sin(t * 5.0 + phase) * trunk_w * 0.5 + lean * height * t, -height * t))

	# Branches and where the leaf clumps go, worked out first so they can be
	# painted in the right order.
	var limbs := []
	var clumps := []
	var crown := spine[8]
	_branch(rng, crown, -PI * 0.5 + lean, height * 0.26, trunk_w * 0.8, 3 if height > 440.0 else 2, limbs, clumps)
	for k in rng.randi_range(3, 5):
		var t := rng.randf_range(0.45, 0.95)
		var at := spine[int(t * 8.0)]
		var side := -1.0 if k % 2 == 0 else 1.0
		var angle := -PI * 0.5 + side * rng.randf_range(0.55, 1.15)
		_branch(rng, at, angle, height * rng.randf_range(0.2, 0.32), trunk_w * rng.randf_range(0.4, 0.6), 1, limbs, clumps)
	var cr := height * 0.3
	var cc := crown + Vector2(0, -height * 0.12)
	for k in 4:
		clumps.append([cc + Vector2(rng.randf_range(-cr, cr) * 0.7, rng.randf_range(-cr, cr * 0.4) * 0.6), cr * rng.randf_range(0.42, 0.55)])

	# Roots, behind and around the trunk base.
	for k in rng.randi_range(4, 6):
		var side := -1.0 if k % 2 == 0 else 1.0
		var reach := trunk_w * rng.randf_range(1.4, 3.0)
		var start := base + Vector2(side * trunk_w * rng.randf_range(0.1, 0.35), -trunk_w * rng.randf_range(0.4, 0.9))
		var end := base + Vector2(side * reach, rng.randf_range(4.0, 14.0))
		var mid := start.lerp(end, 0.5) + Vector2(side * reach * 0.12, -trunk_w * 0.15)
		var c := bark.darkened(rng.randf_range(0.0, 0.25))
		p.stroke(PackedVector2Array([start, mid, end]), trunk_w * rng.randf_range(0.45, 0.6), 2.0, c, c.darkened(0.3), 0.0, 0.0)

	# The back of the canopy: shadowed clumps behind the branches.
	for cl: Array in clumps:
		var r: float = cl[1]
		p.disc(cl[0] + Vector2(-r * 0.12, r * 0.12), r * 1.02, haze(ramp(pal, 0.08), hz), haze(ramp(pal, 0.0), hz), 14)

	# Trunk: dark on the shadow side, warm on the sunny side.
	p.sway = 0.0
	for i in 8:
		var a := spine[i]
		var b := spine[i + 1]
		var wa := trunk_w * lerpf(1.0, 0.55, i / 8.0)
		var wb := trunk_w * lerpf(1.0, 0.55, (i + 1) / 8.0)
		var n := (b - a).orthogonal().normalized()
		if n.x > 0.0:
			n = -n
		var la := a + n * wa
		var ra := a - n * wa
		var lb := b + n * wb
		var rb := b - n * wb
		p.poly_shaded(PackedVector2Array([la, a, b, lb]), PackedColorArray([bark_dark, bark, bark, bark_dark]))
		p.poly_shaded(PackedVector2Array([a, ra, rb, b]), PackedColorArray([bark, bark_light, bark_light, bark]))
	# Bark grooves and highlights.
	for g in rng.randi_range(5, 8):
		var f := rng.randf_range(-0.8, 0.8)
		var pts := PackedVector2Array()
		var t0 := rng.randf_range(0.0, 0.3)
		var t1 := rng.randf_range(0.5, 1.0)
		for i in 7:
			var t := lerpf(t0, t1, i / 6.0)
			var si := clampi(int(t * 8.0), 0, 7)
			var at := spine[si].lerp(spine[si + 1], t * 8.0 - si)
			var w := trunk_w * lerpf(1.0, 0.55, t)
			pts.append(at + Vector2(f * w + sin(t * 20.0 + g) * 1.5, 0))
		var groove := bark_dark if f < 0.3 else bark.darkened(0.3)
		p.stroke(pts, 2.0, 1.0, groove, groove)
		if f > 0.2:
			var hl := PackedVector2Array()
			for q in pts:
				hl.append(q + Vector2(2.0, 0))
			p.stroke(hl, 1.2, 0.6, bark_light.lightened(0.1), bark_light)
	# Knots.
	for k in rng.randi_range(1, 3):
		var at := spine[rng.randi_range(2, 6)] + Vector2(rng.randf_range(-0.4, 0.4) * trunk_w, 0)
		p.ellipse(at, Vector2(trunk_w * 0.22, trunk_w * 0.32), 0.0, bark_light, bark_dark, 10)
		p.ellipse(at, Vector2(trunk_w * 0.1, trunk_w * 0.16), 0.0, bark_dark, bark_dark, 8)
	# Moss on the shady lower trunk.
	for k in int(trunk_w * 3.0):
		var t := pow(rng.randf(), 1.6) * 0.35
		var si := clampi(int(t * 8.0), 0, 7)
		var at := spine[si].lerp(spine[si + 1], t * 8.0 - si)
		var w := trunk_w * lerpf(1.0, 0.55, t)
		var pos := at + Vector2(-w * rng.randf_range(0.3, 1.0), 0)
		p.disc(pos, rng.randf_range(1.5, 4.0), haze(ramp(MOSS, rng.randf_range(0.3, 0.9)), hz), haze(ramp(MOSS, 0.2), hz), 6)

	# Branches.
	for limb: Array in limbs:
		var pts: PackedVector2Array = limb[0]
		p.stroke(pts, limb[1], limb[2], bark.darkened(0.08), bark, limb[3], limb[4])
		var top := PackedVector2Array()
		for q in pts:
			top.append(q + Vector2(0.6, -limb[2] * 0.3))
		p.stroke(top, float(limb[1]) * 0.3, float(limb[2]) * 0.3, bark_light, bark_light, limb[3], limb[4])

	# Ivy climbing the trunk on some trees.
	if rng.randf() < 0.45:
		var pts := PackedVector2Array()
		var ph := rng.randf() * TAU
		for i in 14:
			var t := i / 13.0 * trunk_top * rng.randf_range(0.7, 1.0)
			var si := clampi(int(t * 8.0), 0, 7)
			var at := spine[si].lerp(spine[si + 1], t * 8.0 - si)
			var w := trunk_w * lerpf(1.0, 0.55, t)
			pts.append(at + Vector2(sin(t * 18.0 + ph) * w * 0.8, 0))
		p.stroke(pts, 2.0, 1.2, Color(0.2, 0.32, 0.12), Color(0.2, 0.32, 0.12), 0.0, 0.0)
		for q in pts:
			for s: float in [-1.0, 1.0]:
				if rng.randf() < 0.8:
					p.leaf(q, Vector2(s, rng.randf_range(-0.6, 0.3)).normalized(), rng.randf_range(6, 9), 5.0,
							haze(ramp(LEAVES, rng.randf_range(0.35, 0.8)), hz), 0.05, 0.2)

	# Front canopy, lowest clumps first.
	clumps.sort_custom(func(x: Array, y: Array) -> bool: return x[0].y > y[0].y)
	var sway := clampf(height / 500.0, 0.4, 1.0)
	for cl: Array in clumps:
		foliage(p, rng, cl[0], cl[1], pal, sway, 0.45 if hz < 0.1 else 0.15, clampf(height * 0.03, 9.0, 14.0) * (1.0 + hz * 2.0), hz)

	# Vines trailing from the canopy.
	for k in rng.randi_range(2, 6):
		var cl: Array = clumps[rng.randi() % clumps.size()]
		var r: float = cl[1]
		var top: Vector2 = cl[0] + Vector2(rng.randf_range(-r, r) * 0.7, r * 0.6)
		vine(p, rng, top, rng.randf_range(30.0, height * 0.35), hz)


static func _branch(rng: RandomNumberGenerator, from: Vector2, angle: float, length: float, width: float,
		depth: int, limbs: Array, clumps: Array) -> void:
	var dir := Vector2.from_angle(angle)
	var end := from + dir * length
	var mid := from.lerp(end, 0.5) + dir.orthogonal() * length * rng.randf_range(-0.12, 0.12)
	var w1 := width * 0.62
	var s0 := clampf((3 - depth) * 0.08, 0.0, 0.3)
	limbs.append([PackedVector2Array([from, mid, end]), width, w1, s0, s0 + 0.08])
	if depth <= 0 or length < 26.0:
		clumps.append([end, length * rng.randf_range(0.75, 1.0) + 16.0])
		return
	var forks := rng.randi_range(2, 3)
	for k in forks:
		var spread := rng.randf_range(0.3, 0.75) * (-1.0 if k % 2 == 0 else 1.0)
		var a := angle + spread
		# Keep the crown growing upward.
		a = lerp_angle(a, -PI * 0.5, 0.2)
		_branch(rng, end if k < 2 else mid, a, length * rng.randf_range(0.6, 0.78), w1, depth - 1, limbs, clumps)


# --- Undergrowth -------------------------------------------------------------

## A dome of foliage sitting on the ground, maybe with berries or blossom.
static func bush(p: Paint, rng: RandomNumberGenerator, base: Vector2, width: float, pal: Array = LEAVES, hz := 0.0) -> void:
	p.ellipse(base + Vector2(0, 2), Vector2(width * 0.55, 6.0), 0.0, Color(0, 0, 0, 0.35), Color(0, 0, 0, 0.0), 12)
	var clumps := []
	for k in rng.randi_range(3, 5):
		var x := rng.randf_range(-0.38, 0.38) * width
		var r := width * rng.randf_range(0.24, 0.36)
		clumps.append([base + Vector2(x, -r * 0.75 - rng.randf_range(0.0, width * 0.12)), r])
	clumps.sort_custom(func(x: Array, y: Array) -> bool: return x[0].y > y[0].y)
	for cl: Array in clumps:
		foliage(p, rng, cl[0], cl[1], pal, 0.35, 1.4, 7.0, hz)
	var extra := rng.randf()
	if extra < 0.3:
		for k in rng.randi_range(6, 12):
			var cl: Array = clumps[rng.randi() % clumps.size()]
			var at: Vector2 = cl[0] + Vector2.from_angle(rng.randf() * TAU) * float(cl[1]) * rng.randf_range(0.2, 0.85)
			p.disc(at, rng.randf_range(2.0, 3.2), Color(0.85, 0.1, 0.18), Color(0.5, 0.04, 0.1), 7, Vector2(0.3, -0.3))
			p.disc(at + Vector2(0.7, -0.8), 0.8, Color(1, 0.8, 0.8))
	elif extra < 0.55:
		var petal: Color = PETALS[rng.randi() % PETALS.size()]
		for k in rng.randi_range(5, 10):
			var cl: Array = clumps[rng.randi() % clumps.size()]
			var at: Vector2 = cl[0] + Vector2.from_angle(rng.randf() * TAU) * float(cl[1]) * rng.randf_range(0.2, 0.85)
			blossom(p, at, rng.randf_range(2.5, 3.8), petal, 0.4)


## A fern: arching fronds lined with leaflets that shrink toward the tip.
static func fern(p: Paint, rng: RandomNumberGenerator, base: Vector2, size: float, pal: Array = LEAVES, hz := 0.0, up := Vector2.UP) -> void:
	var fronds := rng.randi_range(5, 9)
	var basis := up.angle() + PI * 0.5
	for i in fronds:
		var spread := lerpf(-1.25, 1.25, (i + 0.5) / fronds) + rng.randf_range(-0.12, 0.12)
		var length := size * rng.randf_range(0.7, 1.0) * (1.0 - absf(spread) * 0.25)
		var dir := Vector2.from_angle(-PI * 0.5 + spread + basis)
		var droop := (up * -1.0) * length * (0.25 + absf(spread) * 0.35)
		var pts := PackedVector2Array()
		for k in 9:
			var t := k / 8.0
			pts.append(base + dir * length * t + droop * t * t)
		var lit := 0.35 + 0.35 * (1.0 - absf(spread)) + rng.randf_range(-0.1, 0.1)
		var col := haze(ramp(pal, lit), hz)
		p.stroke(pts, 2.2, 0.8, col.darkened(0.25), col, 0.05, 0.9)
		for k in range(1, 8):
			var t := k / 8.0
			var along := (pts[k + 1] - pts[k - 1]).normalized()
			var leaf_len := size * 0.2 * pow(1.0 - t, 0.7) + 2.0
			for s: float in [-1.0, 1.0]:
				var ld := (along.orthogonal() * s + along * 0.55).normalized()
				p.leaf(pts[k], ld, leaf_len, leaf_len * 0.45, haze(ramp(pal, lit + s * 0.06 + t * 0.12), hz), t * 0.9, t * 0.9 + 0.1)


## One grass blade, optionally bent in the middle.
static func blade(p: Paint, root: Vector2, h: float, lean: float, w: float, c_root: Color, c_tip: Color, sway: float, up := Vector2.UP) -> void:
	var side := -up.orthogonal()
	var tip := root + up * h + side * lean * h
	if h < 14.0:
		p.tri(root + side * w * 0.5, root - side * w * 0.5, tip, c_root, c_root, c_tip, 0.0, 0.0, sway)
		return
	var mid := root + up * h * 0.55 + side * lean * h * 0.3
	var c_mid := c_root.lerp(c_tip, 0.55)
	p.line(root, mid, w, w * 0.65, c_root, c_mid, 0.0, sway * 0.4)
	p.tri(mid + side * w * 0.33, mid - side * w * 0.33, tip, c_mid, c_mid, c_tip, sway * 0.4, sway * 0.4, sway)


static func blossom(p: Paint, at: Vector2, r: float, petal: Color, sway: float) -> void:
	var old := p.sway
	p.sway = sway
	for k in 5:
		var d := Vector2.from_angle(k * TAU / 5.0 + at.x)
		p.ellipse(at + d * r * 0.7, Vector2(r * 0.65, r * 0.42), d.angle(), petal.lightened(0.15), petal.darkened(0.12), 6)
	p.disc(at, r * 0.38, Color(1.0, 0.85, 0.3), Color(0.85, 0.55, 0.1), 6)
	p.sway = old


## A wildflower of a random kind: daisy, buttercup, bluebell spray, clover or
## foxglove spike.
static func flower(p: Paint, rng: RandomNumberGenerator, root: Vector2, h: float, hz := 0.0) -> void:
	var kind := rng.randi() % 5
	var lean := rng.randf_range(-0.25, 0.25)
	var top := root + Vector2(lean * h, -h)
	var mid := root.lerp(top, 0.5) + Vector2(rng.randf_range(-3, 3), 0)
	var stem := haze(Color(0.22, 0.45, 0.16), hz)
	p.stroke(PackedVector2Array([root, mid, top]), 1.6, 1.0, stem.darkened(0.2), stem, 0.0, 0.8)
	p.leaf(root.lerp(mid, 0.6), Vector2(-signf(lean + 0.01), -0.5).normalized(), h * 0.3, h * 0.12, stem.lightened(0.1), 0.2, 0.5)
	match kind:
		0:
			_daisy(p, top, rng.randf_range(4.0, 6.0), haze(PETALS[0], hz))
		1:
			_daisy(p, top, rng.randf_range(3.0, 4.2), haze(PETALS[1], hz), 5)
		2:
			var bell := haze(Color(0.45, 0.45, 0.95), hz)
			for k in 4:
				var at := mid.lerp(top, 0.3 + k * 0.22) + Vector2(4.0 + k, 2.0)
				p.tri(at + Vector2(-3, 0), at + Vector2(3, 0), at + Vector2(0, 7), bell, bell, bell.darkened(0.3), 0.7, 0.7, 0.9)
				p.tri(at + Vector2(-3.5, 6), at + Vector2(3.5, 6), at + Vector2(0, 4), bell.lightened(0.2), bell.lightened(0.2), bell, 0.9, 0.9, 0.9)
		3:
			var pink := haze(Color(0.95, 0.55, 0.75), hz)
			for k in 12:
				var d := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 4.0)
				p.disc(top + d, 1.8, pink.lightened(0.2), pink.darkened(0.15), 5, Vector2(0.3, -0.3))
			for s: float in [-1.0, 1.0]:
				p.disc(root + Vector2(s * 5.0, -3.0), 3.5, stem.lightened(0.2), stem, 7)
		_:
			var col := haze(PETALS[2 + rng.randi() % 3], hz)
			for k in 6:
				var at := mid.lerp(top, k / 6.0)
				p.ellipse(at + Vector2(2.5, 0), Vector2(3.0, 2.2), 0.4, col.lightened(0.15), col.darkened(0.2), 6)


static func _daisy(p: Paint, at: Vector2, r: float, petal: Color, petals := 9) -> void:
	for k in petals:
		var d := Vector2.from_angle(k * TAU / petals)
		p.ellipse(at + d * r * 0.6, Vector2(r * 0.6, r * 0.22), d.angle(), petal, petal.darkened(0.15), 6)
	p.disc(at, r * 0.32, Color(1.0, 0.8, 0.2), Color(0.8, 0.5, 0.1), 7, Vector2(0.3, -0.3))


## A cushion of moss with little spore stalks.
static func moss(p: Paint, rng: RandomNumberGenerator, c: Vector2, r: float, hz := 0.0) -> void:
	for k in int(r * 2.2):
		var a := rng.randf_range(PI, TAU)
		var off := Vector2(cos(a) * r * sqrt(rng.randf()), sin(a) * r * 0.55 * rng.randf())
		var lit := 0.35 + 0.5 * (-off.y / (r * 0.55)) + rng.randf_range(-0.15, 0.15)
		p.disc(c + off, rng.randf_range(1.6, 3.4), haze(ramp(MOSS, lit), hz), haze(ramp(MOSS, lit - 0.25), hz), 6)
	for k in rng.randi_range(0, int(r * 0.4)):
		var root := c + Vector2(rng.randf_range(-r, r) * 0.7, -r * 0.3)
		var top := root + Vector2(rng.randf_range(-2, 2), -rng.randf_range(5, 10))
		p.line(root, top, 0.9, 0.6, Color(0.55, 0.35, 0.15), Color(0.7, 0.45, 0.2), 0.0, 0.4)
		p.disc(top, 1.2, Color(0.8, 0.5, 0.25), Color(0.55, 0.3, 0.12), 5)


## A strand hanging from `top`, with alternating leaves, freer the lower it goes.
static func vine(p: Paint, rng: RandomNumberGenerator, top: Vector2, length: float, hz := 0.0, flowers := false) -> void:
	var pts := PackedVector2Array()
	var ph := rng.randf() * TAU
	var y := 0.0
	while y <= length:
		pts.append(top + Vector2(sin(ph + y * 0.07) * 3.5, y))
		y += 7.0
	if pts.size() < 2:
		return
	var free := clampf(length / 140.0, 0.4, 1.6)
	var stem := haze(Color(0.2, 0.36, 0.13), hz)
	p.stroke(pts, 2.2, 1.0, stem, stem.lightened(0.15), 0.0, free)
	for k in range(1, pts.size()):
		var t := float(k) / (pts.size() - 1)
		var s := 1.0 if k % 2 == 0 else -1.0
		var size := rng.randf_range(5.0, 8.5) * lerpf(1.0, 0.7, t)
		var dir := Vector2(s, rng.randf_range(0.1, 0.7)).normalized()
		p.leaf(pts[k], dir, size, size * 0.62, haze(ramp(LEAVES, rng.randf_range(0.3, 0.85)), hz), free * t, free * t + 0.15)
		if flowers and rng.randf() < 0.12:
			blossom(p, pts[k] + dir * 3.0, 2.4, Color(1.0, 0.75, 0.85), free * t)


## A root strand poking out of soil along `dir`, wiggling and tapering.
static func root(p: Paint, rng: RandomNumberGenerator, start: Vector2, dir: Vector2, length: float, hz := 0.0) -> void:
	var pts := PackedVector2Array()
	var ph := rng.randf() * TAU
	var side := dir.orthogonal()
	for k in 7:
		var t := k / 6.0
		pts.append(start + dir * length * t + side * sin(ph + t * 6.0) * length * 0.08 + Vector2(0, t * t * length * 0.3))
	var c := haze(Color(0.36, 0.25, 0.16).darkened(rng.randf_range(0.0, 0.3)), hz)
	p.stroke(pts, rng.randf_range(2.5, 4.5), 0.6, c, c.lightened(0.1), 0.0, 0.25)


## A boulder half sunk into the ground at `base`, shaded with facets, cracks,
## lichen and a cap of moss.
static func rock(p: Paint, rng: RandomNumberGenerator, base: Vector2, w: float, h: float, moss_amt := 0.7, hz := 0.0) -> void:
	p.ellipse(base + Vector2(0, 1), Vector2(w * 0.62, 5.0), 0.0, Color(0, 0, 0, 0.4), Color(0, 0, 0, 0), 12)
	var c := base + Vector2(0, -h * 0.45)
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var dark := haze(ROCK_DARK, hz)
	var light := haze(ROCK_LIGHT.lerp(Color(0.6, 0.55, 0.48), rng.randf()), hz)
	var n := 11
	for i in n:
		var a := PI + TAU * i / n
		var r := Vector2(w * 0.5, h * 0.55) * rng.randf_range(0.82, 1.08)
		var q := c + Vector2(cos(a) * r.x, sin(a) * r.y)
		q.y = minf(q.y, base.y + 3.0)
		pts.append(q)
		var lit := Vector2(cos(a), sin(a)).dot(SUN) * 0.5 + 0.5
		cols.append(dark.lerp(light, lit * 0.85))
	var centre_pts := PackedVector2Array([c + Vector2(w * 0.08, -h * 0.1)])
	var centre_cols := PackedColorArray([dark.lerp(light, 0.75)])
	centre_pts.append_array(pts)
	centre_pts.append(pts[0])
	centre_cols.append_array(cols)
	centre_cols.append(cols[0])
	p.poly_shaded(centre_pts, centre_cols)
	# Facets.
	for k in rng.randi_range(2, 3):
		var i := rng.randi() % n
		var f := PackedVector2Array([c.lerp(pts[i], 0.25), pts[i].lerp(c, 0.12), pts[(i + 1) % n].lerp(c, 0.12)])
		var lit := (pts[i] - c).normalized().dot(SUN) * 0.5 + 0.5
		p.poly(f, dark.lerp(light, lit).lightened(0.06))
	# Cracks.
	for k in rng.randi_range(1, 3):
		var from := c + Vector2(rng.randf_range(-w, w) * 0.3, rng.randf_range(-h, h) * 0.3)
		var to := from + Vector2.from_angle(rng.randf_range(0.6, 2.4)) * rng.randf_range(w * 0.15, w * 0.35)
		p.line(from, to, 1.6, 0.4, dark.darkened(0.4), dark.darkened(0.3), 0.0, 0.0)
	# Lichen.
	for k in rng.randi_range(2, 6):
		var at := c + Vector2(rng.randf_range(-w, w) * 0.32, rng.randf_range(-h, h) * 0.3)
		p.disc(at, rng.randf_range(1.5, 3.5), haze(Color(0.75, 0.78, 0.6), hz), haze(Color(0.62, 0.66, 0.5), hz), 7)
	# Moss cap over the top.
	if moss_amt > 0.0:
		var cap := PackedVector2Array()
		for i in n:
			if pts[i].y < c.y - h * (0.05 + 0.4 * (1.0 - moss_amt)):
				cap.append(pts[i])
		for q in cap:
			moss(p, rng, q + Vector2(0, 3.0), rng.randf_range(5.0, 9.0) * moss_amt + 2.0, hz)
		var top := c + Vector2(0, -h * 0.5)
		moss(p, rng, top + Vector2(0, 4.0), w * 0.28 * moss_amt + 3.0, hz)


## A little cluster of toadstools.
static func toadstools(p: Paint, rng: RandomNumberGenerator, base: Vector2, count: int, cap: Color, hz := 0.0) -> void:
	for k in count:
		var at := base + Vector2(rng.randf_range(-10, 10) * count * 0.5, 0)
		var h := rng.randf_range(6.0, 16.0)
		var r := h * rng.randf_range(0.5, 0.8)
		var lean := rng.randf_range(-0.2, 0.2)
		var top := at + Vector2(lean * h, -h)
		var stem := haze(Color(0.92, 0.88, 0.78), hz)
		p.line(at, top, r * 0.35, r * 0.28, stem.darkened(0.15), stem, 0.0, 0.0)
		var pts := PackedVector2Array()
		for i in 11:
			var a := PI + PI * i / 10.0
			pts.append(top + Vector2(cos(a) * r, sin(a) * r * 0.75 + 1.0))
		p.line(top + Vector2(-r * 0.9, 1.0), top + Vector2(r * 0.9, 1.0), 2.4, 2.4, haze(cap.darkened(0.5), hz), haze(cap.darkened(0.5), hz), 0.0, 0.0)
		var cc := PackedColorArray()
		for q in pts:
			cc.append(haze(cap.lerp(cap.lightened(0.35), clampf((q - top).normalized().dot(SUN), 0.0, 1.0)), hz))
		pts.insert(0, top + Vector2(r * 0.2, -r * 0.35))
		cc.insert(0, haze(cap.lightened(0.3), hz))
		p.poly_shaded(pts, cc)
		if cap.r > cap.g:
			for s in 3:
				p.disc(top + Vector2(rng.randf_range(-r, r) * 0.6, -rng.randf_range(0.2, 0.6) * r), r * 0.15, Color(1, 0.97, 0.9), Color(0.9, 0.85, 0.8), 6)


## Glowing mushrooms: painted bright, meant for a `glow` Paint.
static func glowcaps(p: Paint, rng: RandomNumberGenerator, base: Vector2, count: int, col: Color) -> void:
	for k in count:
		var at := base + Vector2(rng.randf_range(-14, 14), rng.randf_range(-2, 2))
		var h := rng.randf_range(8.0, 20.0)
		var r := h * rng.randf_range(0.35, 0.55)
		var top := at + Vector2(rng.randf_range(-3, 3), -h)
		p.line(at, top, r * 0.3, r * 0.22, col.darkened(0.55), col.lerp(Color.WHITE, 0.3), 0.0, 0.05)
		p.disc(top, r * 2.2, Color(col, 0.18), Color(col, 0.0), 12)
		p.ellipse(top, Vector2(r, r * 0.55), 0.0, col.lerp(Color.WHITE, 0.6), col, 10)
		p.ellipse(top + Vector2(0, r * 0.3), Vector2(r * 0.9, r * 0.18), 0.0, col.darkened(0.3), col.darkened(0.4), 8)
