class_name Fireflies
extends Node2D
## A drifting swarm of fireflies, with a soft light that follows them.

const COUNT := 9

var radius := 120.0

var _t := 0.0
var _seeds: Array[Vector3] = []
var _light: PointLight2D


func _ready() -> void:
	z_index = 3
	material = Art.additive()
	for i in COUNT:
		_seeds.append(Vector3(randf() * TAU, randf_range(0.3, 0.9), randf_range(0.5, 1.0)))
	_light = Art.light(Color(0.85, 1.0, 0.45), radius * 1.6, 0.6)
	add_child(_light)


func _process(delta: float) -> void:
	_t += delta
	if not Game.near_camera(global_position, 300.0):
		_light.visible = false
		return
	_light.visible = true
	_light.energy = 0.45 + 0.15 * sin(_t * 1.7)
	_light.position = Vector2(sin(_t * 0.4) * radius * 0.3, cos(_t * 0.33) * radius * 0.2)
	queue_redraw()


func _mote(i: int) -> Vector2:
	var s := _seeds[i]
	return Vector2(sin(_t * s.y + s.x) * radius, sin(_t * s.y * 1.3 + s.x * 2.0) * radius * 0.5)


func _draw() -> void:
	for i in COUNT:
		var blink := clampf(sin(_t * 2.0 * _seeds[i].z + _seeds[i].x * 3.0) * 1.4, 0.0, 1.0)
		if blink <= 0.0:
			continue
		var p := _mote(i)
		draw_circle(p, 7.0, Color(0.7, 1.0, 0.3, 0.12 * blink))
		draw_circle(p, 3.0, Color(0.85, 1.0, 0.5, 0.5 * blink))
		draw_circle(p, 1.4, Color(1.0, 1.0, 0.85, blink))
