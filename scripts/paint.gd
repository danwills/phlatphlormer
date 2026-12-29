class_name Paint
extends RefCounted
## Collects coloured triangles into a single mesh, so a richly detailed piece
## of scenery (thousands of leaves, blades and pebbles) is drawn with one draw
## call instead of thousands of draw commands every frame.
##
## UV.x on each vertex is how much it sways in the wind (see sway.gdshader):
## 0 is rooted, 1 is a free leaf tip.

var verts := PackedVector2Array()
var colors := PackedColorArray()
var uvs := PackedVector2Array()
## Sway weight given to new vertices when a call doesn't say otherwise.
var sway := 0.0


func is_empty() -> bool:
	return verts.is_empty()


func tri(a: Vector2, b: Vector2, c: Vector2, ca: Color, cb := ca, cc := ca, sa := -1.0, sb := -1.0, sc := -1.0) -> void:
	verts.append(a)
	verts.append(b)
	verts.append(c)
	colors.append(ca)
	colors.append(cb)
	colors.append(cc)
	uvs.append(Vector2(sway if sa < 0.0 else sa, 0.0))
	uvs.append(Vector2(sway if sb < 0.0 else sb, 0.0))
	uvs.append(Vector2(sway if sc < 0.0 else sc, 0.0))


## A convex polygon, as a fan. Concave shapes go through `concave`.
func poly(pts: PackedVector2Array, col: Color) -> void:
	for i in range(1, pts.size() - 1):
		tri(pts[0], pts[i], pts[i + 1], col)


## A convex polygon with a colour per point (for smooth shading).
func poly_shaded(pts: PackedVector2Array, cols: PackedColorArray, sways := PackedFloat32Array()) -> void:
	for i in range(1, pts.size() - 1):
		if sways.is_empty():
			tri(pts[0], pts[i], pts[i + 1], cols[0], cols[i], cols[i + 1])
		else:
			tri(pts[0], pts[i], pts[i + 1], cols[0], cols[i], cols[i + 1], sways[0], sways[i], sways[i + 1])


func concave(pts: PackedVector2Array, col: Color) -> void:
	var idx := Geometry2D.triangulate_polygon(pts)
	for i in range(0, idx.size(), 3):
		tri(pts[idx[i]], pts[idx[i + 1]], pts[idx[i + 2]], col)


## A disc shaded from `inner` at the centre (nudged toward `light`) to
## `outer` at the rim.
func disc(c: Vector2, r: float, inner: Color, outer := inner, segs := 10, light := Vector2.ZERO) -> void:
	var mid := c + light * r
	var prev := c + Vector2(r, 0)
	for i in range(1, segs + 1):
		var p := c + Vector2.from_angle(TAU * i / segs) * r
		tri(mid, prev, p, inner, outer, outer)
		prev = p


func ellipse(c: Vector2, radii: Vector2, angle: float, inner: Color, outer := inner, segs := 10) -> void:
	var prev := c + Vector2(radii.x, 0).rotated(angle)
	for i in range(1, segs + 1):
		var a := TAU * i / segs
		var p := c + Vector2(cos(a) * radii.x, sin(a) * radii.y).rotated(angle)
		tri(c, prev, p, inner, outer, outer)
		prev = p


## A tapered stroke from a (width w0) to b (width w1).
func line(a: Vector2, b: Vector2, w0: float, w1: float, ca: Color, cb := ca, sa := -1.0, sb := -1.0) -> void:
	var n := (b - a).orthogonal().normalized()
	sa = sway if sa < 0.0 else sa
	sb = sway if sb < 0.0 else sb
	tri(a + n * w0 * 0.5, a - n * w0 * 0.5, b + n * w1 * 0.5, ca, ca, cb, sa, sa, sb)
	tri(a - n * w0 * 0.5, b - n * w1 * 0.5, b + n * w1 * 0.5, ca, cb, cb, sa, sb, sb)


## A tapered stroke along a path, coloured and swaying from start to end.
func stroke(pts: PackedVector2Array, w0: float, w1: float, c0: Color, c1 := c0, s0 := -1.0, s1 := -1.0) -> void:
	s0 = sway if s0 < 0.0 else s0
	s1 = sway if s1 < 0.0 else s1
	var n := pts.size()
	if n < 2:
		return
	for i in n - 1:
		var t0 := float(i) / (n - 1)
		var t1 := float(i + 1) / (n - 1)
		line(pts[i], pts[i + 1], lerpf(w0, w1, t0), lerpf(w0, w1, t1), c0.lerp(c1, t0), c0.lerp(c1, t1), lerpf(s0, s1, t0), lerpf(s0, s1, t1))


## A pointed leaf with a darker midrib, from `base` along `dir`.
func leaf(base: Vector2, dir: Vector2, length: float, width: float, col: Color, s_base := -1.0, s_tip := -1.0) -> void:
	s_base = sway if s_base < 0.0 else s_base
	s_tip = sway if s_tip < 0.0 else s_tip
	var side := dir.orthogonal() * width * 0.5
	var tip := base + dir * length
	var mid := base + dir * length * 0.42
	var s_mid := lerpf(s_base, s_tip, 0.45)
	var light := col.lightened(0.12)
	var dark := col.darkened(0.18)
	tri(base, mid + side, tip, dark, light, col, s_base, s_mid, s_tip)
	tri(base, tip, mid - side, dark, col, col.darkened(0.08), s_base, s_tip, s_mid)


func build() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if verts.is_empty():
		return mesh
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Builds the mesh into a MeshInstance2D that sways in the wind. A `glow`
## mesh ignores lighting, for things that shine.
func instance(z := 0, glow := false) -> MeshInstance2D:
	var mi := MeshInstance2D.new()
	mi.mesh = build()
	mi.z_index = z
	mi.material = Art.sway_material(glow)
	return mi
