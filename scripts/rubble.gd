class_name Rubble
extends StaticBody2D
## A cracked pile of rocks blocking the way. Only a ground pound shakes it
## apart; the bits tumble away as debris.

var size := Vector2(34, 70)
var _shake := 0.0
var _hint_cd := 0.0


func _ready() -> void:
	add_to_group("rubble")
	z_index = 1
	collision_layer = Game.L_TERRAIN
	collision_mask = 0
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	add_child(cs)


func _process(delta: float) -> void:
	_hint_cd -= delta
	if _shake > 0.0:
		_shake -= delta
		position.x = _home_x + sin(_shake * 70.0) * 3.0 * _shake / 0.3
		if _shake <= 0.0:
			position.x = _home_x


## Hit by an ordinary attack: it wobbles but holds, and says what will work.
func nudge() -> void:
	if _shake <= 0.0:
		_home_x = position.x
	_shake = 0.3
	Game.burst(global_position, Game.DUST, 5, 90.0, 0.4, 4.0)
	Audio.play("rubble_tap", global_position)
	if _hint_cd <= 0.0:
		_hint_cd = 6.0
		var bruno: Hero = null
		for h in Game.party:
			if h.hero_id == "bruno":
				bruno = h
		if bruno == null:
			Game.say("Too tough to break by hitting! Recruit Bruno (back up the hill, %s)." % Game.keys("press E", "tap Use"))
		elif Game.controlled == bruno:
			Game.say("Too tough to break by hitting! %s for Bruno's Ground Pound." % Game.keys("Right-click (or Shift)", "Tap Skill"))
		else:
			Game.say("Too tough to break by hitting! %s to have Bruno Ground Pound it." % Game.keys("Right-click", "Tap Skill"))


var _home_x := 0.0


func smash() -> void:
	if is_queued_for_deletion():
		return
	var parts: Array = []
	var rng := RandomNumberGenerator.new()
	for i in 9:
		var d := rng.randf_range(9.0, 16.0)
		parts.append({pos = Vector2(rng.randf_range(-size.x, size.x) * 0.4, rng.randf_range(-size.y, size.y) * 0.4),
				size = Vector2(d, d), color = Color(0.5, 0.48, 0.45).darkened(rng.randf() * 0.2), circle = true})
	Ragdoll.spawn(global_position, parts, [], Vector2(0, -250))
	Game.burst(global_position, Game.DUST, 24, 260.0, 0.7, 6.0)
	Game.shake(6.0)
	Audio.play("smash", global_position)
	Game.say("The rubble crumbles!")
	queue_free()


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var rocks := [Color(0.5, 0.48, 0.45), Color(0.42, 0.4, 0.38), Color(0.58, 0.55, 0.5)]
	var y := size.y * 0.5 - 10.0
	while y > -size.y * 0.5:
		var x := -size.x * 0.5 + 8.0
		while x < size.x * 0.5:
			var r := rng.randf_range(8.0, 12.0)
			draw_circle(Vector2(x, y), r, rocks[rng.randi() % 3])
			draw_arc(Vector2(x, y), r, 0.0, TAU, 10, Color(0.25, 0.24, 0.22), 1.5)
			x += rng.randf_range(12.0, 16.0)
		y -= rng.randf_range(12.0, 15.0)
	draw_polyline(PackedVector2Array([Vector2(-6, -size.y * 0.4), Vector2(2, -size.y * 0.15), Vector2(-4, 4), Vector2(5, size.y * 0.3)]), Color(0.15, 0.12, 0.1), 2.0)
