class_name Lighting
extends Node
## Lights the world by area. Each zone of the level has its own ambient
## light and sun: bright open meadow, a dim forest under the canopy where
## glowing things matter, a dusky canyon, airy sky islands and a gloomy boss
## arena. The sun is a shadow-casting directional light, so overhangs and
## islands throw real shadows. Zones blend into each other as the camera
## moves.

const BLEND := 600.0
## x where the zone starts, ambient light, sun strength and colour, shade
## (0 open sky, 1 deep gloom: more ferns and glowing mushrooms grow there),
## and what it sounds like: birdsong, crickets, wind, drone and echo (0 to 1).
const ZONES := [
	{x = -1000.0, ambient = Color(0.7, 0.73, 0.8), sun = 0.48, sun_color = Color(1.0, 0.95, 0.82), shade = 0.0,
		birds = 1.0, insects = 0.0, wind = 0.35, drone = 0.0, echo = 0.04},
	{x = 4300.0, ambient = Color(0.64, 0.68, 0.76), sun = 0.44, sun_color = Color(1.0, 0.93, 0.8), shade = 0.15,
		birds = 0.8, insects = 0.15, wind = 0.4, drone = 0.0, echo = 0.1},
	{x = 5650.0, ambient = Color(0.3, 0.37, 0.4), sun = 0.24, sun_color = Color(0.95, 1.0, 0.8), shade = 0.85,
		birds = 0.3, insects = 1.0, wind = 0.15, drone = 0.0, echo = 0.18},
	{x = 8000.0, ambient = Color(0.48, 0.52, 0.6), sun = 0.36, sun_color = Color(1.0, 0.9, 0.75), shade = 0.4,
		birds = 0.6, insects = 0.35, wind = 0.5, drone = 0.0, echo = 0.1},
	{x = 9000.0, ambient = Color(0.4, 0.37, 0.46), sun = 0.34, sun_color = Color(1.0, 0.72, 0.5), shade = 0.65,
		birds = 0.2, insects = 0.5, wind = 0.8, drone = 0.0, echo = 0.32},
	{x = 10600.0, ambient = Color(0.72, 0.75, 0.84), sun = 0.46, sun_color = Color(1.0, 0.96, 0.88), shade = 0.0,
		birds = 0.5, insects = 0.0, wind = 1.0, drone = 0.0, echo = 0.05},
	{x = 12400.0, ambient = Color(0.28, 0.24, 0.32), sun = 0.16, sun_color = Color(1.0, 0.55, 0.45), shade = 0.95,
		birds = 0.0, insects = 0.2, wind = 0.35, drone = 1.0, echo = 0.28},
]

## The zones of the level being played: ZONES for level 1, and LevelGen
## builds its own from them.
static var zones: Array = ZONES

## How dark it is where the camera is, 0 to 1. Heroes carry a faint glow
## that grows with it.
static var darkness := 0.0

var _world_tint: CanvasModulate
var _sun: DirectionalLight2D
var _layer_tints: Array[CanvasModulate] = []
var _halo: ColorRect


## The blended zone settings at world x.
static func zone_at(x: float) -> Dictionary:
	var i := 0
	while i + 1 < zones.size() and x >= float(zones[i + 1].x):
		i += 1
	var z: Dictionary = zones[i]
	if i == 0:
		return z
	var t := clampf((x - float(z.x)) / BLEND + 0.5, 0.0, 1.0)
	if t >= 1.0:
		return z
	var prev: Dictionary = zones[i - 1]
	t = smoothstep(0.0, 1.0, t)
	var out := {}
	for key: String in z:
		if z[key] is Color:
			out[key] = (prev[key] as Color).lerp(z[key], t)
		else:
			out[key] = lerpf(prev[key], z[key], t)
	return out


static func shade_at(x: float) -> float:
	return float(zone_at(x).shade)


## `world` gets the shadowing sun; each of `layers` (backdrop, foreground)
## gets a softer version of the same tint.
func setup(world: Node2D, layers: Array) -> void:
	_world_tint = CanvasModulate.new()
	world.add_child(_world_tint)
	_sun = DirectionalLight2D.new()
	_sun.rotation_degrees = 22.0
	_sun.height = 0.7
	_sun.shadow_enabled = true
	_sun.shadow_filter = Light2D.SHADOW_FILTER_PCF5
	_sun.shadow_filter_smooth = 4.0
	_sun.shadow_color = Color(0, 0, 0, 1)
	_sun.max_distance = 2500.0
	_sun.range_item_cull_mask = Art.LIGHT_SCENE
	world.add_child(_sun)
	for layer: CanvasLayer in layers:
		var cm := CanvasModulate.new()
		layer.add_child(cm)
		_layer_tints.append(cm)
	# Ambient occlusion around the terrain, over the backdrop and the hazy
	# trees but under the main scenery.
	_halo = ColorRect.new()
	_halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_halo.z_index = -4
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/ao_halo.gdshader")
	_halo.material = mat
	world.add_child(_halo)
	_apply(zone_at(0.0))


func _process(_delta: float) -> void:
	if Game.camera and is_instance_valid(Game.camera):
		var centre := Game.camera.get_screen_center_position()
		_apply(zone_at(centre.x))
		var view := _halo.get_viewport_rect().size
		_halo.size = view + Vector2(64, 64)
		_halo.position = centre - _halo.size * 0.5


func _apply(z: Dictionary) -> void:
	var ambient: Color = z.ambient
	_world_tint.color = ambient
	_sun.energy = z.sun
	_sun.color = z.sun_color
	var lit := Color(minf(1.0, ambient.r + z.sun), minf(1.0, ambient.g + z.sun), minf(1.0, ambient.b + z.sun))
	for cm in _layer_tints:
		cm.color = lit.lerp(Color.WHITE, 0.25) * (z.sun_color as Color).lerp(Color.WHITE, 0.6)
	darkness = clampf(1.0 - (ambient.get_luminance() + float(z.sun)) / 1.15, 0.0, 1.0)
