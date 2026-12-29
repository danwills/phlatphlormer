extends Mob
## The Bramble King, end-of-level boss. Charges and gets stunned on the walls,
## leaps and slams out shockwaves, and spits fans of seeds. Below half health
## it gets faster and calls in some slimes.

signal defeated

const SlimeScript := preload("res://scripts/mobs/slime.gd")

var title := "The Bramble King"
var arena_left := 0.0
var arena_right := 0.0
var awake := false

var _state := "idle"
var _timer := 1.5
var _phase2 := false
var _leaps := 0
var _airborne := false


func _configure() -> void:
	max_hp = 650.0
	size = Vector2(110, 96)
	color = Color(0.45, 0.32, 0.22)
	contact_damage = 18.0
	knock_taken = 0.0


func take_damage(amount: float, _from_pos: Vector2, _knock := Vector2.ZERO) -> void:
	if not awake or hp <= 0.0:
		return
	hp -= amount
	flash = 0.1
	Game.burst(global_position + Vector2(randf_range(-30, 30), randf_range(-30, 30)), Color(0.9, 0.7, 0.4), 6, 150.0)
	Audio.play("boss_hurt", global_position)
	if not _phase2 and hp < max_hp * 0.5:
		_enter_phase2()
	if hp <= 0.0:
		die()


func die() -> void:
	hp = 0.0
	Game.shake(18.0)
	Audio.play("boss_die", global_position)
	Audio.music("victory")
	for i in 4:
		Game.burst(global_position + Vector2(randf_range(-50, 50), randf_range(-40, 40)), Color(0.5, 0.85, 0.4), 20, 300.0, 0.9, 6.0)
	Ragdoll.spawn_box(global_position, size, color, Vector2(0, -400), true)
	defeated.emit()
	queue_free()


func _enter_phase2() -> void:
	_phase2 = true
	Game.say("The Bramble King is furious!")
	Game.shake(10.0)
	Audio.play("boss_roar", global_position, 2.0, 1.15)
	for x in [arena_left + 80.0, arena_right - 80.0]:
		var s: Mob = SlimeScript.new()
		s.position = Vector2(x, global_position.y - 20.0)
		Game.world.add_child.call_deferred(s)


func _behave(delta: float) -> void:
	if not awake:
		for h in Game.party:
			if not h.dead and h.global_position.x > arena_left + 100.0:
				_wake()
				break
		return
	_timer -= delta
	var t := _target(INF)
	var on_floor := is_on_floor()
	contact_damage = 26.0 if _state == "charge" else 18.0
	match _state:
		"idle":
			if t:
				facing = 1 if t.global_position.x > global_position.x else -1
			velocity.x = move_toward(velocity.x, facing * (90.0 if _phase2 else 60.0), 600.0 * delta)
			if _timer <= 0.0:
				_choose_attack(t)
		"windup":
			velocity.x = move_toward(velocity.x, 0.0, 1500.0 * delta)
			if _timer <= 0.0:
				_state = "charge"
				_timer = 3.0
				Audio.play("boss_hurt", global_position, 0.0, 0.7)
		"charge":
			velocity.x = facing * (580.0 if _phase2 else 470.0)
			if is_on_wall() or _timer <= 0.0 or _at_arena_edge():
				Game.shake(10.0)
				Game.burst(global_position + Vector2(facing * size.x * 0.5, 0), Game.DUST, 18, 240.0)
				Audio.play("boss_slam", global_position, -4.0, 1.2)
				_state = "stunned"
				_timer = 1.2
				velocity = Vector2(-facing * 220.0, -320.0)
		"leap":
			if not on_floor:
				_airborne = true
			elif _airborne:
				_slam()
				_leaps -= 1
				if _leaps > 0:
					_leap(t)
				else:
					_state = "idle"
					_timer = 0.8 if _phase2 else 1.1
		"spit":
			velocity.x = move_toward(velocity.x, 0.0, 1500.0 * delta)
			if _timer <= 0.0:
				_spit_fan()
				_state = "idle"
				_timer = 0.8 if _phase2 else 1.2
		"stunned":
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			if _timer <= 0.0:
				_state = "idle"
				_timer = 0.7
	global_position.x = clampf(global_position.x, arena_left + size.x * 0.5, arena_right - size.x * 0.5)


func _wake() -> void:
	awake = true
	Game.boss = self
	Game.say("%s awakens!" % title)
	Game.shake(12.0)
	Audio.play("boss_roar", global_position)
	Audio.music("boss")
	_timer = 1.2


func _at_arena_edge() -> bool:
	return global_position.x <= arena_left + size.x * 0.5 + 2.0 or global_position.x >= arena_right - size.x * 0.5 - 2.0


func _choose_attack(t: Hero) -> void:
	if t:
		facing = 1 if t.global_position.x > global_position.x else -1
	var r := randf()
	if r < 0.4:
		_state = "windup"
		_timer = 0.4 if _phase2 else 0.6
	elif r < 0.75:
		_leaps = 2 if _phase2 else 1
		_leap(t)
	else:
		_state = "spit"
		_timer = 0.5


func _leap(t: Hero) -> void:
	_state = "leap"
	Audio.play("boss_leap", global_position)
	_airborne = false
	var target_x := t.global_position.x if t else (arena_left + arena_right) * 0.5
	target_x = clampf(target_x, arena_left + size.x, arena_right - size.x)
	var air_time := 1.1
	velocity = Vector2((target_x - global_position.x) / air_time, -GRAVITY * air_time * 0.5)


func _slam() -> void:
	Game.shake(14.0)
	Audio.play("boss_slam", global_position)
	var floor_y := global_position.y + size.y * 0.5
	Game.burst(Vector2(global_position.x, floor_y), Game.DUST, 24, 300.0, 0.6, 6.0)
	for dir: float in [-1.0, 1.0]:
		var p := Projectile.new()
		p.from_hero = false
		p.velocity = Vector2(dir * (520.0 if _phase2 else 420.0), 0.0)
		p.damage = 16.0
		p.knockback = 380.0
		p.color = Color(0.85, 0.7, 0.45)
		p.radius = 12.0
		p.life = 2.2
		p.position = Vector2(global_position.x + dir * size.x * 0.5, floor_y - 15.0)
		Game.world.add_child(p)


func _spit_fan() -> void:
	Audio.play("spit", global_position, 2.0, 0.6)
	var n := 8 if _phase2 else 5
	for i in n:
		var p := Projectile.new()
		p.from_hero = false
		var a := -PI * 0.5 + lerpf(-0.9, 0.9, float(i) / (n - 1))
		p.velocity = Vector2.from_angle(a) * 560.0
		p.gravity_force = 900.0
		p.damage = 12.0
		p.knockback = 260.0
		p.color = Color(0.95, 0.6, 0.3)
		p.radius = 7.0
		p.life = 3.0
		p.position = global_position + Vector2(0, -size.y * 0.5)
		Game.world.add_child(p)


func _draw() -> void:
	var c := _tint()
	if _phase2 and flash <= 0.0:
		c = c.lerp(Color(0.62, 0.22, 0.15), 0.35)
	var hw := size.x * 0.5
	var hh := size.y * 0.5
	var jitter := Vector2(randf_range(-2.0, 2.0), 0) if _state == "windup" else Vector2.ZERO
	draw_set_transform(jitter, 0.0, Vector2.ONE)
	for s: float in [-1.0, 1.0]:
		draw_rect(Rect2(s * hw * 0.5 - 9.0, hh - 12.0, 18, 12), c.darkened(0.5))
	var body := Rect2(-hw, -hh, size.x, size.y - 10.0)
	draw_rect(body, c)
	for i in 5:
		var x := -hw + 14.0 + i * 20.0
		draw_line(Vector2(x, -hh + 18.0), Vector2(x + 4.0, hh - 16.0), c.darkened(0.25), 2.0)
	draw_rect(body, c.darkened(0.55), false, 3.0)
	# Mossy cap and thorny crown.
	for i in 7:
		draw_circle(Vector2(-hw + 8.0 + i * 16.0, -hh + 2.0), 11.0, Color(0.3, 0.6, 0.28))
	for i in 5:
		var x := -hw + 20.0 + i * 17.5
		draw_colored_polygon(PackedVector2Array([Vector2(x - 7, -hh - 6), Vector2(x + 7, -hh - 6), Vector2(x, -hh - 26 - (i % 2) * 8)]), Color(0.55, 0.2, 0.2))
	var eye_col := Color(1.0, 0.3, 0.2) if _state == "windup" or _phase2 else Hero.INK
	var ec := Vector2(facing * 14.0, -hh + 34.0)
	for s: float in [-1.0, 1.0]:
		var e := ec + Vector2(s * 18.0, 0)
		draw_circle(e, 9.0, Color(1, 0.95, 0.8))
		draw_circle(e + Vector2(facing * 3.0, 1.0), 5.0, eye_col)
		draw_line(e + Vector2(-s * 13.0, -14.0), e + Vector2(s * 11.0, -7.0), Hero.INK, 4.0)
	var mouth := Rect2(ec + Vector2(-22, 18), Vector2(44, 14 if _state != "spit" else 22))
	draw_rect(mouth, Color(0.2, 0.05, 0.05))
	for i in 5:
		var x := mouth.position.x + 4.0 + i * 9.0
		draw_colored_polygon(PackedVector2Array([Vector2(x, mouth.position.y), Vector2(x + 7, mouth.position.y), Vector2(x + 3.5, mouth.position.y + 6)]), Color(1, 0.97, 0.85))
	if _state == "stunned":
		for k in 3:
			var a := anim_t * 4.0 + k * TAU / 3.0
			draw_circle(Vector2(cos(a) * 30.0, -hh - 36.0 + sin(a) * 8.0), 4.0, Color(1, 0.95, 0.4))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
