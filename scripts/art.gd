class_name Art
extends RefCounted
## Shared look-and-feel resources: shader materials, noise textures and the
## light texture, created once and reused by everything.

## Light mask bits. Terrain is lit only by glowing things (its shader does its
## own sky lighting); everything else is lit by the sun too.
const LIGHT_SCENE := 1
const LIGHT_TERRAIN := 2

static var _sway: ShaderMaterial
static var _sway_glow: ShaderMaterial
static var _terrain: ShaderMaterial
static var _noise: NoiseTexture2D
static var _light_tex: GradientTexture2D
static var _additive: CanvasItemMaterial
static var _unshaded: CanvasItemMaterial


static func noise_texture() -> NoiseTexture2D:
	if _noise == null:
		var n := FastNoiseLite.new()
		n.seed = 7
		n.frequency = 0.012
		n.fractal_octaves = 4
		_noise = NoiseTexture2D.new()
		_noise.width = 512
		_noise.height = 512
		_noise.seamless = true
		_noise.generate_mipmaps = true
		_noise.noise = n
	return _noise


static func sway_material(glow := false) -> ShaderMaterial:
	if glow:
		if _sway_glow == null:
			_sway_glow = ShaderMaterial.new()
			_sway_glow.shader = load("res://shaders/sway_glow.gdshader")
		return _sway_glow
	if _sway == null:
		_sway = ShaderMaterial.new()
		_sway.shader = load("res://shaders/sway.gdshader")
	return _sway


static func terrain_material() -> ShaderMaterial:
	if _terrain == null:
		_terrain = ShaderMaterial.new()
		_terrain.shader = load("res://shaders/terrain.gdshader")
		_terrain.set_shader_parameter("noise", noise_texture())
	return _terrain


## Blends by adding light: for glows, rays and sparkles.
static func additive() -> CanvasItemMaterial:
	if _additive == null:
		_additive = CanvasItemMaterial.new()
		_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_additive.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _additive


## Ignores lighting entirely: for things that glow.
static func unshaded() -> CanvasItemMaterial:
	if _unshaded == null:
		_unshaded = CanvasItemMaterial.new()
		_unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _unshaded


static func light_texture() -> GradientTexture2D:
	if _light_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0.15), Color(1, 1, 1, 0)])
		_light_tex = GradientTexture2D.new()
		_light_tex.gradient = g
		_light_tex.fill = GradientTexture2D.FILL_RADIAL
		_light_tex.fill_from = Vector2(0.5, 0.5)
		_light_tex.fill_to = Vector2(1.0, 0.5)
		_light_tex.width = 256
		_light_tex.height = 256
	return _light_tex


## A glow that lights up the scenery and terrain around it.
static func light(color: Color, radius: float, energy := 1.0, shadows := false) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = light_texture()
	l.texture_scale = radius / 128.0
	l.color = color
	l.energy = energy
	l.height = 40.0
	l.range_item_cull_mask = LIGHT_SCENE | LIGHT_TERRAIN
	l.shadow_enabled = shadows
	if shadows:
		l.shadow_filter = Light2D.SHADOW_FILTER_PCF5
		l.shadow_filter_smooth = 3.0
		l.shadow_color = Color(0, 0, 0, 0.75)
	return l
