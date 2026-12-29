class_name Water
extends Area2D
## A deep pool. Falling in knocks you out and sends you back to the last
## checkpoint.

var rect := Rect2(0, 0, 100, 300)

var _t := 0.0
var _surface: Node2D


func _ready() -> void:
	z_index = 5
	position = rect.position
	collision_layer = 0
	collision_mask = Game.L_HEROES | Game.L_MOBS | Game.L_PROPS | Game.L_DEBRIS
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(rect.size.x, rect.size.y - 30.0)
	cs.shape = r
	cs.position = Vector2(rect.size.x * 0.5, 30.0 + r.size.y * 0.5)
	add_child(cs)
	body_entered.connect(_on_body)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/water.gdshader")
	mat.set_shader_parameter("noise", Art.noise_texture())
	mat.set_shader_parameter("surface_y", rect.position.y)
	material = mat
	_surface = Node2D.new()
	_surface.draw.connect(_draw_surface)
	add_child(_surface)
	var glint := Art.light(Color(0.6, 0.85, 1.0), 220.0, 0.25)
	glint.position = Vector2(rect.size.x * 0.5, 0)
	glint.texture_scale = rect.size.x / 200.0
	add_child(glint)


func _on_body(body: Node) -> void:
	var b := body as Node2D
	Game.burst(Vector2(b.global_position.x, rect.position.y), Color(0.75, 0.92, 1.0), 14, 240.0)
	if not b is RagdollPart or (b as RagdollPart).face:
		Audio.play("splash", Vector2(b.global_position.x, rect.position.y), 0.0 if b is CharacterBody2D else -6.0)
	if b is Hero:
		(b as Hero).die.call_deferred()
	elif b is Mob:
		(b as Mob).die.call_deferred()
	elif b is RigidBody2D:
		(b as RigidBody2D).linear_damp = 4.0
		(b as RigidBody2D).angular_damp = 3.0


func _process(delta: float) -> void:
	_t += delta
	var view := Game.camera.get_screen_center_position() if Game.camera else Vector2.ZERO
	if view.x > rect.position.x - 900.0 and view.x < rect.end.x + 900.0 and view.y > rect.position.y - 700.0:
		queue_redraw()
		_surface.queue_redraw()


func _wave(x: float) -> float:
	return sin(x * 0.03 + _t * 2.0) * 3.0 + sin(x * 0.011 - _t) * 2.0


## The water body; its look comes from the water shader.
func _draw() -> void:
	var w := rect.size.x
	var body := PackedVector2Array()
	var x := 0.0
	while x <= w:
		body.append(Vector2(x, _wave(x)))
		x += 12.0
	body.append(Vector2(w, _wave(w)))
	body.append(Vector2(w, rect.size.y))
	body.append(Vector2(0, rect.size.y))
	draw_colored_polygon(body, Color.WHITE)


## Surface line, ripples and lily pads, drawn without the water shader.
func _draw_surface() -> void:
	var w := rect.size.x
	var top := PackedVector2Array()
	var x := 0.0
	while x <= w:
		top.append(Vector2(x, _wave(x)))
		x += 12.0
	_surface.draw_polyline(top, Color(0.85, 0.97, 1.0, 0.7), 2.0)
	for i in int(w / 70.0):
		var sx := fposmod(i * 70.0 + _t * 12.0, w)
		var y := 10.0 + (i % 4) * 9.0
		_surface.draw_line(Vector2(sx, y), Vector2(sx + 18.0 + (i % 3) * 8.0, y), Color(0.8, 0.95, 1.0, 0.18), 1.5)
	for i in int(w / 200.0):
		var px := fposmod(i * 200.0 + 70.0 + sin(_t * 0.5 + i) * 10.0, w)
		var py := _wave(px) + 1.0
		var r := 12.0 + (i * 7) % 6
		_surface.draw_set_transform(Vector2(px, py), sin(i * 2.3) * 0.3, Vector2(1.0, 0.38))
		_surface.draw_circle(Vector2(0, 2), r + 1.0, Color(0.05, 0.2, 0.15, 0.5))
		_surface.draw_circle(Vector2.ZERO, r, Color(0.24, 0.52, 0.22))
		_surface.draw_circle(Vector2(-r * 0.25, -r * 0.2), r * 0.6, Color(0.32, 0.62, 0.28))
		for k in 5:
			_surface.draw_line(Vector2.ZERO, Vector2.from_angle(k * 1.1 + 0.6) * r * 0.9, Color(0.2, 0.42, 0.18), 1.0)
		_surface.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(r + 1.0, -r * 0.3), Vector2(r + 1.0, r * 0.3)]), Color(0.15, 0.35, 0.4))
		_surface.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if i % 2 == 0:
			var f := Vector2(px - 3.0, py - 3.0)
			for k in 6:
				_surface.draw_circle(f + Vector2.from_angle(k * TAU / 6.0) * 3.0, 2.6, Color(1.0, 0.75, 0.88))
			_surface.draw_circle(f, 2.0, Color(1.0, 0.9, 0.4))
