class_name Backdrop
extends Node2D
## Painted sky, sun, clouds and parallax hills and forest behind the level.
## Lives on a background CanvasLayer. Every piece is painted once into its
## own node and then just slid around each frame as the camera moves, which
## is far cheaper than repainting.

const SKY_TOP := Color(0.38, 0.66, 0.92)
const SKY_LOW := Color(0.86, 0.95, 0.86)
const WORLD_WIDTH := 15000.0
const CLOUD_STRIP := 3000.0
const LAYERS := [
	{factor = 0.06, base = 0.52, amp = 110.0, freq = 0.0018, color = Color(0.62, 0.78, 0.8), trees = 0.0},
	{factor = 0.15, base = 0.6, amp = 70.0, freq = 0.0028, color = Color(0.47, 0.69, 0.57), trees = 90.0},
	{factor = 0.3, base = 0.68, amp = 55.0, freq = 0.004, color = Color(0.32, 0.56, 0.4), trees = 62.0},
	{factor = 0.5, base = 0.78, amp = 45.0, freq = 0.006, color = Color(0.2, 0.42, 0.28), trees = 46.0},
]

var _sky: Node2D
var _clouds: Node2D
var _layers: Array[Node2D] = []
var _noise := FastNoiseLite.new()
var _t := 0.0
var _view := Vector2.ZERO


func _ready() -> void:
	_noise.seed = 11
	_noise.frequency = 1.0
	_sky = Node2D.new()
	_sky.draw.connect(_draw_sky)
	add_child(_sky)
	_clouds = Node2D.new()
	_clouds.draw.connect(_draw_clouds)
	add_child(_clouds)
	for i in LAYERS.size():
		var layer := Node2D.new()
		layer.add_child(_paint_layer(i))
		add_child(layer)
		_layers.append(layer)


func _process(delta: float) -> void:
	_t += delta
	var view := get_viewport_rect().size
	if view != _view:
		_view = view
		_sky.queue_redraw()
	var cam := Vector2(640, 300)
	if Game.camera and is_instance_valid(Game.camera):
		cam = Game.camera.get_screen_center_position()
	_sky.position.y = -(cam.y - 300.0) * 0.02
	_clouds.position = Vector2(-fposmod(cam.x * 0.03 - _t * 6.0, CLOUD_STRIP), -(cam.y - 300.0) * 0.04)
	for i in LAYERS.size():
		var f: float = LAYERS[i].factor
		var base_y: float = _view.y * float(LAYERS[i].base) - (cam.y - 300.0) * f * 0.6
		_layers[i].position = Vector2(-cam.x * f, base_y)
		_layers[i].visible = base_y - float(LAYERS[i].amp) - 80.0 < _view.y


func _draw_sky() -> void:
	var v := _view
	_sky.draw_polygon(PackedVector2Array([Vector2(0, -100), Vector2(v.x, -100), Vector2(v.x, v.y + 100), Vector2(0, v.y + 100)]),
			PackedColorArray([SKY_TOP, SKY_TOP, SKY_LOW, SKY_LOW]))
	var sun := Vector2(v.x * 0.78, v.y * 0.15)
	for i in range(6, 0, -1):
		_sky.draw_circle(sun, 30.0 + i * 26.0, Color(1.0, 0.97, 0.8, 0.07))
	_sky.draw_circle(sun, 34.0, Color(1.0, 0.98, 0.88))
	for i in 5:
		var a := 1.75 + i * 0.22
		var far := sun + Vector2.from_angle(a) * v.length()
		var side := Vector2.from_angle(a).orthogonal() * (60.0 + i * 25.0)
		_sky.draw_colored_polygon(PackedVector2Array([sun, far + side, far - side]), Color(1.0, 1.0, 0.85, 0.035))


func _draw_clouds() -> void:
	# Two copies of one strip so it can wrap seamlessly.
	for copy in 2:
		for i in 8:
			var u := copy * CLOUD_STRIP + i * CLOUD_STRIP / 8.0 + (i * 137) % 160
			var y := 50.0 + (i * 53) % 140
			for k in 5:
				_clouds.draw_circle(Vector2(u + k * 22.0 - 44.0, y - (12.0 if k % 2 == 1 else 0.0)), 22.0 + (k % 3) * 5.0, Color(1, 1, 1, 0.8))


func _height(L: Dictionary, index: int, u: float) -> float:
	return _noise.get_noise_1d(u * float(L.freq) + index * 1000.0) * float(L.amp)


## The whole layer, across the level, relative to its baseline at y = 0:
## rolling hills lit along their crests, and a forest of rounded crowns with
## sunlit rims, nearer layers getting trunks and more detail.
func _paint_layer(index: int) -> MeshInstance2D:
	var L: Dictionary = LAYERS[index]
	var f: float = L.factor
	var col: Color = L.color
	var x0 := -1000.0
	var x1 := WORLD_WIDTH * f + 2600.0
	var p := Paint.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = index * 31 + 5

	var spacing: float = L.trees
	if spacing > 0.0:
		var u := x0
		while u < x1:
			var wu := u + rng.randf() * spacing * 0.6
			var sy := _height(L, index, wu) + 8.0
			var k := rng.randf_range(0.6, 1.4) * (0.6 + f)
			var tc := col.darkened(rng.randf_range(0.04, 0.16))
			var lit := tc.lerp(Color(0.95, 1.0, 0.8), 0.18 + f * 0.1)
			if f >= 0.3:
				p.line(Vector2(wu, sy + 4.0), Vector2(wu, sy - 40.0 * k), 6.0 * k, 3.0 * k, tc.darkened(0.3), tc.darkened(0.2))
			var crown := Vector2(wu, sy - 50.0 * k)
			var blobs := 4 + int(f * 8.0)
			for b in blobs:
				var off := Vector2(rng.randf_range(-1.0, 1.0) * 22.0, rng.randf_range(-1.0, 0.6) * 18.0) * k
				var r := rng.randf_range(11.0, 19.0) * k
				var shade := clampf(off.normalized().dot(Flora.SUN) * 0.5 + 0.5, 0.0, 1.0)
				p.disc(crown + off, r, tc.lerp(lit, shade * 0.7), tc.darkened(0.12), 10, Flora.SUN * 0.35)
			u += spacing

	var x := x0
	var top := col.lerp(Color(0.92, 1.0, 0.85), 0.16)
	var base := col.lerp(Color(0.45, 0.6, 0.62), 0.25)
	while x < x1:
		var ha := _height(L, index, x)
		var hb := _height(L, index, x + 24.0)
		p.poly_shaded(PackedVector2Array([Vector2(x, ha), Vector2(x + 24.0, hb), Vector2(x + 24.0, hb + 14.0), Vector2(x, ha + 14.0)]),
				PackedColorArray([top, top, col, col]))
		p.poly_shaded(PackedVector2Array([Vector2(x, ha + 14.0), Vector2(x + 24.0, hb + 14.0), Vector2(x + 24.0, 1600.0), Vector2(x, 1600.0)]),
				PackedColorArray([col, col, base, base]))
		x += 24.0
	var mi := MeshInstance2D.new()
	mi.mesh = p.build()
	return mi
