class_name Gate
extends AnimatableBody2D
## A wooden portcullis that rises while all of its plates are pressed and
## drops again when they're released. Sits behind terrain so it slides up
## out of sight into the stone above it.

var size := Vector2(20, 110)
var plates: Array[Plate] = []

var _open := 0.0
var _closed_y := 0.0


func _ready() -> void:
	z_index = -2
	collision_layer = Game.L_TERRAIN
	collision_mask = 0
	sync_to_physics = true
	_closed_y = position.y
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	add_child(cs)


func _physics_process(delta: float) -> void:
	var want := 1.0
	for p in plates:
		if not p.pressed:
			want = 0.0
	var was := _open
	_open = move_toward(_open, want, delta * (1.6 if want > 0.0 else 2.4))
	position.y = _closed_y - size.y * _open
	if (was <= 0.0 and _open > 0.0) or (was >= 1.0 and _open < 1.0):
		Audio.play("gate", global_position + Vector2(0, size.y * 0.5), 0.0, 1.0 if want > 0.0 else 1.15)
	if was < 1.0 and _open >= 1.0:
		Game.say("A gate opened!")
	if was != _open and Game.near_camera(global_position):
		queue_redraw()


func _draw() -> void:
	var r := Rect2(-size * 0.5, size)
	draw_rect(r, Color(0.2, 0.14, 0.09))
	for i in 3:
		var x := r.position.x + 3.0 + i * (size.x - 6.0) / 2.0
		draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color(0.55, 0.38, 0.22), 5.0)
	for i in 4:
		var y := r.position.y + 10.0 + i * (size.y - 20.0) / 3.0
		draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(0.45, 0.45, 0.48), 3.0)
	for i in 3:
		var x := r.position.x + 3.0 + i * (size.x - 6.0) / 2.0
		draw_colored_polygon(PackedVector2Array([Vector2(x - 3, r.end.y - 2), Vector2(x + 3, r.end.y - 2), Vector2(x, r.end.y + 6)]), Color(0.45, 0.45, 0.48))
