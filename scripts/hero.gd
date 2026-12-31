class_name Hero
extends CharacterBody2D
## A box with a face. The main hero and the companions all use this body;
## `mode` decides whether it is driven by the player, by the follower AI, or is
## standing in the level waiting to be recruited.

signal died(hero: Hero)

enum Mode { CONTROLLED, FOLLOW, IDLE }

const GRAVITY := 1500.0
const MAX_FALL := 950.0
const WALK_SPEED := 230.0
const SPRINT_SPEED := 470.0
const SPRINT_BUILD_TIME := 0.9
const GROUND_ACCEL := 1900.0
const AIR_ACCEL := 1100.0
const GROUND_FRICTION := 2400.0
const AIR_DRAG := 450.0
const JUMP_SPEED := 620.0
const COYOTE_TIME := 0.1
const JUMP_BUFFER_TIME := 0.12
const WALL_RUN_MIN_ENTRY := 170.0
const WALL_SLIDE_SPEED := 150.0
const WALL_JUMP := Vector2(400.0, -600.0)
const GLIDE_FALL := 110.0
const JET_THRUST := 2900.0
const JET_MAX_RISE := 380.0
const FUEL_MAX := 1.6
const LEG_H := 6.0
const RECRUIT_RANGE := 90.0
const BOOST_SPEED := 880.0
const ZIP_SPEED := 950.0
const ZIP_TIME := 0.18
const POUND_SPEED := 1150.0
const HEAL_RADIUS := 230.0
const INK := Color(0.12, 0.1, 0.12)

var hero_id := "boxy"
var display_name := "Boxy"
var blurb := ""
var body_color := Color.WHITE
var size := Vector2(36, 36)
var speed_mult := 1.0
var jump_mult := 1.0
var base_hp := 100.0
var max_hp := 100.0
var hp := 100.0
var weight := 1.0
var ability_name := ""
var ability_cooldown := 0.0
var quips: Array = []
var weapon_id := "fists"
var armour_id := "none"
var mode: Mode = Mode.IDLE
## Ordered to wait: the follower AI holds this spot instead of following.
var holding := false
var hold_x := 0.0
## Unit vector this hero attacks and uses abilities along.
var aim := Vector2.RIGHT

var facing := 1
var momentum := 0.0
var fuel := FUEL_MAX
var dead := false
var jet_active := false
var gliding := false

# Intent for this tick, read from the player's input or decided by the AI.
var in_x := 0.0
var in_y := 0.0
var in_jump_pressed := false
var in_jump_held := false
var in_down := false
var in_attack := false
var in_ability := false
var attack_dir := 0

var _coyote := 0.0
var _jump_buffer := 0.0
var _jump_cut_ok := false
var _air_jumps := 0
var _wall_run_ready := true
var _wall_run_banned := 0
var _wall_run_time := 0.0
var _wall_run_speed := 0.0
var _wall_run_dir := 0
var _wall_coyote := 0.0
var _last_wall_dir := 0
var _was_on_wall := false
var _wall_jump_lock := 0.0
var _floating := false
var _drop_time := 0.0
var _attack_cd := 0.0
var _swing := 0.0
var _invuln := 0.0
var _hurt := 0.0
var _squash := Vector2.ONE
var _run_phase := 0.0
var _step_n := 0
var _anim_t := 0.0
var _ai_stuck := 0.0
var _ai_jump_cd := 0.0
var _ability_cd := 0.0
var _zip_t := 0.0
var _zip_dir := Vector2.RIGHT
var _zip_ready := true
var _zip_extra := false
var _pounding := false
var _pound_hop := false
var _pound_vx := 0.0
var _heal_tick := 0.0
var _swing_angle := 0.0
var _bubble := ""
var _bubble_t := 0.0
var _shape: CollisionShape2D
var _glow: PointLight2D


func setup(id: String) -> Hero:
	var d: Dictionary = Game.HEROES[id]
	hero_id = id
	display_name = d.name
	blurb = d.blurb
	body_color = d.color
	size = d.size
	speed_mult = d.speed
	jump_mult = d.jump
	base_hp = d.hp
	max_hp = base_hp
	hp = max_hp
	weight = d.weight
	ability_name = d.ability
	ability_cooldown = d.cooldown
	quips = d.quips
	_anim_t = randf() * 10.0
	return self


func _ready() -> void:
	z_index = 3
	collision_mask = Game.L_TERRAIN | Game.L_ONEWAY | Game.L_PROPS
	floor_snap_length = 10.0
	floor_max_angle = deg_to_rad(50.0)
	_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	_shape.shape = rect
	add_child(_shape)
	# A faint glow around heroes that grows in dark places, and the jetpack
	# flame's light.
	_glow = Art.light(Color(1.0, 0.92, 0.78), 200.0, 0.0)
	add_child(_glow)
	set_mode(mode)


func set_mode(m: Mode) -> void:
	mode = m
	collision_layer = 0 if m == Mode.IDLE or dead else Game.L_HEROES
	_ai_stuck = 0.0


func is_alive() -> bool:
	return not dead


func _physics_process(delta: float) -> void:
	_anim_t += delta
	if dead:
		return
	# Recruitable heroes standing far off-screen just wait.
	if mode == Mode.IDLE and not Game.near_camera(global_position):
		return
	_bubble_t -= delta
	match mode:
		Mode.CONTROLLED:
			_read_player()
		Mode.FOLLOW:
			_think_follow(delta)
		Mode.IDLE:
			_clear_intent()
	_tick(delta)
	_move(delta)
	if in_ability and _ability_cd <= 0.0:
		if ability_name != "":
			if use_ability(Game.aim_point(self)):
				_ability_cd = effective_cooldown()
		else:
			_order_partner()
	if in_attack:
		if attack_dir != 0:
			facing = attack_dir
		_try_attack()
	if hero_id == "mossy" and mode != Mode.IDLE:
		_mossy_heal(delta)
	if global_position.y > Game.DEATH_Y:
		die()
	queue_redraw()


func _clear_intent() -> void:
	in_x = 0.0
	in_y = 0.0
	in_jump_pressed = false
	in_jump_held = false
	in_down = false
	in_attack = false
	in_ability = false
	attack_dir = 0


func _read_player() -> void:
	var ax := Input.get_axis("move_left", "move_right")
	in_x = signf(ax) if absf(ax) > 0.25 else 0.0
	in_y = Input.get_axis("move_up", "move_down")
	in_jump_pressed = Input.is_action_just_pressed("jump")
	in_jump_held = Input.is_action_pressed("jump")
	in_down = Input.is_action_pressed("move_down")
	in_attack = Input.is_action_pressed("attack")
	in_ability = Input.is_action_just_pressed("ability")
	attack_dir = 0
	aim = Game.aim_dir(self)


func _tick(delta: float) -> void:
	_coyote -= delta
	_jump_buffer -= delta
	_wall_coyote -= delta
	_wall_jump_lock -= delta
	_attack_cd -= delta
	_swing -= delta
	_invuln -= delta
	_hurt -= delta
	_ai_jump_cd -= delta
	_ability_cd -= delta
	if _drop_time > 0.0:
		_drop_time -= delta
		if _drop_time <= 0.0:
			set_collision_mask_value(5, true)
	_squash = _squash.lerp(Vector2.ONE, minf(1.0, delta * 12.0))
	var glow := 0.0
	if mode == Mode.CONTROLLED:
		glow = Lighting.darkness * 0.75
	elif mode == Mode.FOLLOW:
		glow = Lighting.darkness * 0.35
	if jet_active:
		glow += 0.8
	_glow.energy = move_toward(_glow.energy, glow, delta * 2.0)
	_glow.color = Color(1.0, 0.65, 0.3) if jet_active else Color(1.0, 0.92, 0.78)
	_glow.visible = _glow.energy > 0.01 and not dead


func _move(delta: float) -> void:
	if _pounding:
		_pound_step(delta)
		return
	if _zip_t > 0.0:
		_zip_step(delta)
		return
	if _pound_hop and not is_on_floor() and velocity.y > -80.0:
		_begin_pound()
		return
	if _pound_hop:
		# The leap carries Bruno toward the spot he was told to pound.
		velocity.x = _pound_vx
		velocity.y += GRAVITY * delta
		move_and_slide()
		if is_on_floor() and velocity.y >= 0.0:
			_pound_hop = false
		return
	var on_floor := is_on_floor()
	var flat := on_floor and get_floor_normal().dot(Vector2.UP) > 0.995
	var flight := Game.flight_level

	if on_floor:
		_coyote = COYOTE_TIME
		_air_jumps = 1 if flight >= 1 else 0
		_wall_run_ready = true
		_wall_run_banned = 0
		_zip_ready = true
		_zip_extra = Game.buffed("pip")
		fuel = minf(FUEL_MAX, fuel + delta * 1.5)
		if velocity.y >= 0.0:
			_jump_cut_ok = false
	if in_jump_pressed:
		_jump_buffer = JUMP_BUFFER_TIME
	if is_on_wall() and not on_floor:
		_wall_coyote = 0.1
		_last_wall_dir = -int(signf(get_wall_normal().x))

	# Momentum builds while running on flat ground and lifts the top speed
	# from a walk to a sprint. Slopes, stopping and turning bleed it off; in
	# the air it is kept.
	var running := in_x != 0.0 and signf(velocity.x) == in_x \
			and absf(velocity.x) > WALK_SPEED * speed_mult * 0.8
	if on_floor:
		if flat and running:
			momentum = minf(1.0, momentum + delta / SPRINT_BUILD_TIME)
		elif running:
			momentum = maxf(0.0, momentum - delta * 1.2)
		else:
			momentum = maxf(0.0, momentum - delta * 3.0)
	var max_speed := lerpf(WALK_SPEED, SPRINT_SPEED, momentum) * speed_mult

	if _wall_run_time <= 0.0:
		if in_x != 0.0:
			var accel := GROUND_ACCEL if on_floor else AIR_ACCEL
			if _wall_jump_lock > 0.0:
				accel *= 0.25
			if on_floor or signf(velocity.x) != in_x or absf(velocity.x) < max_speed:
				velocity.x = move_toward(velocity.x, in_x * max_speed, accel * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, (GROUND_FRICTION if on_floor else AIR_DRAG) * delta)

	if _jump_buffer > 0.0 and _coyote <= 0.0 and _try_team_boost():
		pass
	elif _jump_buffer > 0.0:
		if _coyote > 0.0:
			if in_down and _standing_on_oneway():
				set_collision_mask_value(5, false)
				_drop_time = 0.25
				_jump_buffer = 0.0
				_coyote = 0.0
			else:
				_jump(1.0)
		elif _wall_coyote > 0.0:
			_wall_jump()
		elif _air_jumps > 0:
			_air_jumps -= 1
			_jump(0.9)
			_sfx("air_jump")
			Game.burst(global_position + Vector2(0, size.y * 0.5), Color(1, 1, 1, 0.8), 8, 120.0)

	# Wall-run: keep running up the wall while holding into it.
	if _wall_run_time > 0.0:
		if in_x == float(_wall_run_dir) and is_on_wall():
			_wall_run_time -= delta
			velocity.y = -_wall_run_speed
			velocity.x = _wall_run_dir * 80.0
			_run_phase += _wall_run_speed * delta * 0.05
			_footstep(-2.0, 1.15)
			if randf() < 0.3:
				Game.burst(global_position + Vector2(_wall_run_dir * size.x * 0.5, size.y * 0.4), Game.DUST, 2, 60.0)
		else:
			_wall_run_time = 0.0

	if _wall_run_time <= 0.0:
		var g := GRAVITY
		if velocity.y < 0.0 and _jump_cut_ok and not in_jump_held:
			g *= 2.2
		velocity.y += g * delta
		if is_on_wall() and not on_floor and in_x == -signf(get_wall_normal().x) and velocity.y > WALL_SLIDE_SPEED:
			velocity.y = move_toward(velocity.y, WALL_SLIDE_SPEED, 3000.0 * delta)

	# Flight upgrades: glide (level 2) and jetpack (level 3), both on held jump.
	var can_float := not on_floor and in_jump_held and _wall_run_time <= 0.0 and flight >= 2
	if not can_float:
		_floating = false
	elif velocity.y > -60.0:
		_floating = true
	jet_active = false
	gliding = false
	if _floating:
		if flight >= 3 and fuel > 0.0:
			jet_active = true
			fuel = maxf(0.0, fuel - delta)
			velocity.y = maxf(velocity.y - JET_THRUST * delta, -JET_MAX_RISE)
		else:
			gliding = true
			if velocity.y > GLIDE_FALL:
				velocity.y = move_toward(velocity.y, GLIDE_FALL, 2500.0 * delta)
	velocity.y = minf(velocity.y, MAX_FALL)

	var pre_velocity := velocity
	move_and_slide()
	_push_props()

	if is_on_floor() and not on_floor and pre_velocity.y > 350.0:
		_squash = Vector2(1.3, 0.7)
		_sfx("land", linear_to_db(clampf(pre_velocity.y / 900.0, 0.3, 1.0)))
		Game.burst(global_position + Vector2(0, size.y * 0.5), Game.DUST, 6, 90.0)

	# Hitting a wall fast enough while holding into it turns into a run up it.
	var on_wall := is_on_wall()
	if on_wall and not _was_on_wall and _wall_run_ready and _wall_run_time <= 0.0:
		var n := get_wall_normal()
		var dir := -int(signf(n.x))
		var entry := absf(pre_velocity.x)
		if absf(n.x) > 0.9 and in_x == float(dir) and dir != _wall_run_banned and entry >= WALL_RUN_MIN_ENTRY:
			var power := clampf(entry / (SPRINT_SPEED * speed_mult), 0.3, 1.0)
			_wall_run_dir = dir
			_wall_run_speed = (300.0 + 260.0 * power) * jump_mult
			_wall_run_time = 0.15 + 0.5 * power
			_wall_run_ready = false
			_jump_cut_ok = false
			facing = dir
			_sfx("wall_jump", -4.0, 0.8)
	_was_on_wall = on_wall

	if in_x != 0.0 and _wall_run_time <= 0.0:
		facing = int(in_x)
	if is_on_floor():
		_run_phase += absf(velocity.x) * delta * 0.05
		if absf(velocity.x) > 40.0:
			_footstep(linear_to_db(clampf(absf(velocity.x) / SPRINT_SPEED, 0.35, 1.0)), 1.0 + momentum * 0.1)


## A footfall each time a leg comes down (the legs swing with _run_phase).
func _footstep(db: float, pitch: float) -> void:
	var n := int(_run_phase / PI)
	if n != _step_n:
		_step_n = n
		_sfx("step", db, pitch)


## Plays a sound from this hero. Small heroes sound higher, and the one
## you're not playing as is a little quieter.
func _sfx(sound: String, db := 0.0, pitch := 1.0) -> void:
	Audio.play(sound, global_position, db - (0.0 if mode == Mode.CONTROLLED else 4.0), pitch * sqrt(36.0 / size.x))


## Jumping while over your companion's head bounces you off it.
func _try_team_boost() -> bool:
	if mode != Mode.CONTROLLED or velocity.y < -150.0:
		return false
	var c := Game.partner_of(self)
	if c == null or c.dead:
		return false
	var my_bottom := global_position.y + size.y * 0.5
	var their_top := c.global_position.y - c.size.y * 0.5
	if absf(global_position.x - c.global_position.x) > (size.x + c.size.x) * 0.5 + 8.0 \
			or my_bottom < their_top - 18.0 or my_bottom > their_top + 20.0:
		return false
	velocity.y = -BOOST_SPEED * jump_mult
	_jump_buffer = 0.0
	_jump_cut_ok = false
	_floating = false
	_squash = Vector2(0.7, 1.35)
	c._squash = Vector2(1.4, 0.6)
	c.bubble("Hup!")
	_sfx("boost")
	Game.burst(Vector2(global_position.x, my_bottom), Color(1, 1, 0.8), 12, 180.0)
	return true


## Launch upward (mushrooms and the like).
func bounce(speed: float) -> void:
	velocity.y = -speed
	_jump_cut_ok = false
	_floating = false
	_pounding = false
	_coyote = 0.0
	_air_jumps = 1 if Game.flight_level >= 1 else 0
	_zip_ready = true
	_zip_extra = Game.buffed("pip")
	_squash = Vector2(0.7, 1.35)


func _jump(strength: float) -> void:
	velocity.y = -JUMP_SPEED * jump_mult * strength
	_coyote = 0.0
	_jump_buffer = 0.0
	_jump_cut_ok = true
	_floating = false
	_squash = Vector2(0.75, 1.3)
	Game.burst(global_position + Vector2(0, size.y * 0.5), Game.DUST, 5, 80.0)
	if strength >= 1.0:
		_sfx("jump")


func _wall_jump() -> void:
	velocity = Vector2(-_last_wall_dir * WALL_JUMP.x, WALL_JUMP.y * jump_mult)
	facing = -_last_wall_dir
	_wall_run_banned = _last_wall_dir
	_wall_jump_lock = 0.18
	_wall_run_time = 0.0
	_wall_run_ready = true
	_wall_coyote = 0.0
	_jump_buffer = 0.0
	_jump_cut_ok = true
	_floating = false
	_squash = Vector2(0.8, 1.25)
	Game.burst(global_position + Vector2(_last_wall_dir * size.x * 0.5, 0), Game.DUST, 6, 100.0)
	_sfx("wall_jump")


func _standing_on_oneway() -> bool:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var col := c.get_collider() as Node
		if col and col.is_in_group("oneway") and c.get_normal().y < -0.5:
			return true
	return false


## CharacterBody2D doesn't push rigid bodies by itself, so nudge them.
func _push_props() -> void:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var rb := c.get_collider() as RigidBody2D
		if rb == null:
			continue
		var n := c.get_normal()
		var offset := c.get_position() - rb.global_position
		if absf(n.x) > 0.5:
			rb.apply_impulse(Vector2(-n.x * (25.0 + 40.0 * momentum), 0.0), offset)
		elif n.y < -0.5:
			rb.apply_impulse(Vector2(0.0, 7.0 * size.x / 36.0), offset)


# --- Combat -----------------------------------------------------------------

func _try_attack() -> void:
	if _attack_cd > 0.0:
		return
	var w: Dictionary = Game.WEAPONS[weapon_id]
	_attack_cd = w.cooldown
	_swing = 0.2
	if mode == Mode.CONTROLLED and absf(aim.x) > 0.15:
		facing = 1 if aim.x > 0.0 else -1
	_swing_angle = aim.angle()
	if w.kind == "melee":
		_sfx("swing_heavy" if float(w.knockback) >= 400.0 else "swing")
		_melee(w)
	else:
		_sfx("shoot", 0.0, 1.0 / sqrt(float(w.get("shots", 1))))
		_shoot(w)


func _melee(w: Dictionary) -> void:
	var reach: float = w.reach
	var shape := RectangleShape2D.new()
	shape.size = Vector2(reach, size.y + 24.0)
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = shape
	q.transform = Transform2D(aim.angle(), global_position + aim * (size.x * 0.5 + reach * 0.5 - 6.0))
	q.collision_mask = Game.L_MOBS | Game.L_PROPS | Game.L_DEBRIS | Game.L_TERRAIN
	var push := (aim + Vector2(0, -0.45)).normalized() * float(w.knockback)
	var seen := {}
	for hit in get_world_2d().direct_space_state.intersect_shape(q, 24):
		var body = hit.collider
		if seen.has(body):
			continue
		seen[body] = true
		if body.has_method("take_damage"):
			body.take_damage(float(w.damage) * damage_mult(), global_position, push)
			Game.burst(body.global_position, Color(1, 0.95, 0.6), 6, 140.0)
			_sfx("hit", 0.0, 0.85 if damage_mult() > 1.0 else 1.0)
		elif body is RigidBody2D:
			body.apply_central_impulse(push * 0.5 * body.mass)
			Audio.play("knock", body.global_position)
		elif body is Rubble:
			body.nudge()


func _shoot(w: Dictionary) -> void:
	var shots: int = w.get("shots", 1)
	for i in shots:
		var angle := (i - (shots - 1) * 0.5) * 0.14
		var p := Projectile.new()
		p.from_hero = true
		p.velocity = aim.rotated(angle) * float(w.speed)
		p.damage = float(w.damage) * damage_mult()
		p.knockback = w.knockback
		p.color = w.color
		p.position = global_position + aim * (size.x * 0.5 + 6.0)
		Game.world.add_child(p)
	_squash = Vector2(1.1, 0.92)


func take_damage(amount: float, from_pos: Vector2, knock := Vector2.ZERO) -> void:
	if dead or mode == Mode.IDLE or _invuln > 0.0 or _zip_t > 0.0:
		return
	var a: Dictionary = Game.ARMOURS[armour_id]
	hp -= amount * Game.damage_scale() * (1.0 - float(a.reduction))
	_invuln = 0.9
	_hurt = 0.35
	momentum = 0.0
	_wall_run_time = 0.0
	_pounding = false
	if knock == Vector2.ZERO:
		knock = Vector2(signf(global_position.x - from_pos.x) * 320.0, -300.0)
	knock.y = minf(knock.y, -200.0)
	velocity = knock
	Game.burst(global_position, Color(1.0, 0.35, 0.3), 10, 180.0)
	Game.shake(5.0)
	_sfx("hurt")
	if hp <= 0.0:
		die()


func heal(amount: float) -> void:
	hp = minf(max_hp, hp + amount)
	Game.burst(global_position, Color(1.0, 0.5, 0.6), 10, 120.0)
	_sfx("heal")


## Equips the item if it's better than what this hero carries. The item it
## replaces is dropped so the other party member can grab it.
func try_equip(kind: String, id: String) -> bool:
	if kind == "weapon":
		if int(Game.WEAPONS[id].tier) <= int(Game.WEAPONS[weapon_id].tier):
			return false
		var old := weapon_id
		weapon_id = id
		if old != "fists":
			Pickup.drop("weapon", old, global_position)
	else:
		if int(Game.ARMOURS[id].tier) <= int(Game.ARMOURS[armour_id].tier):
			return false
		var old := armour_id
		armour_id = id
		var bonus: float = Game.ARMOURS[id].hp - Game.ARMOURS[old].hp
		max_hp = base_hp + float(Game.ARMOURS[id].hp)
		hp = minf(max_hp, hp + bonus)
		if old != "none":
			Pickup.drop("armour", old, global_position)
	_squash = Vector2(1.25, 0.8)
	Game.burst(global_position, Color(1, 1, 0.7), 12, 150.0)
	_sfx("equip")
	return true


func die() -> void:
	if dead:
		return
	dead = true
	hp = 0.0
	_spawn_remains()
	visible = false
	collision_layer = 0
	_shape.set_deferred("disabled", true)
	_sfx("ko")
	Game.say("%s got knocked out!" % display_name)
	died.emit(self)


func _spawn_remains() -> void:
	Ragdoll.spawn_box(global_position, size, body_color, velocity, true)


func respawn(at: Vector2) -> void:
	dead = false
	hp = max_hp
	global_position = at
	velocity = Vector2.ZERO
	momentum = 0.0
	fuel = FUEL_MAX
	visible = true
	holding = false
	_pounding = false
	_zip_t = 0.0
	_invuln = 1.5
	_shape.set_deferred("disabled", false)
	set_mode(mode)
	Game.burst(at, Color(1, 1, 0.7), 14, 160.0)
	Audio.play("respawn", at)


# --- Abilities --------------------------------------------------------------

## Uses this hero's special ability toward `target`. Returns true if it fired.
func effective_cooldown() -> float:
	return ability_cooldown * (0.5 if hero_id == "bruno" and Game.buffed("bruno") else 1.0)


func damage_mult() -> float:
	return 1.5 if hero_id == "boxy" and Game.buffed("boxy") else 1.0


func heal_radius() -> float:
	return HEAL_RADIUS * (1.35 if Game.buffed("mossy") else 1.0)


func use_ability(target: Vector2) -> bool:
	match hero_id:
		"pip":
			return _start_zip(target)
		"bruno":
			return _start_pound(target)
		"mossy":
			return _bloom(target)
	return false


## Boxy has no ability of its own: it tells the companion to use theirs.
func _order_partner() -> void:
	var c := Game.partner_of(self)
	if c == null or c.dead or c.ability_name == "" or c._ability_cd > 0.0:
		return
	if c.use_ability(Game.aim_point(self)):
		_sfx("order")
		c._ability_cd = c.effective_cooldown() * (0.5 if Game.buffed("boxy") else 1.0)
		c.bubble(c.quips.pick_random())


func bubble(text: String, time := 2.2) -> void:
	_bubble = text
	_bubble_t = time


func set_holding(on: bool) -> void:
	holding = on
	hold_x = global_position.x
	bubble("I'll wait here!" if on else "Coming!")
	_sfx("hold" if on else "switch")


var _zip_hits := {}


func _start_zip(target: Vector2) -> bool:
	if not _zip_ready:
		# The Swift Feather gives a second Zip before landing.
		if not _zip_extra:
			return false
		_zip_extra = false
		_zip_ready = true
	var d := target - global_position
	_zip_dir = d.normalized() if d.length() > 4.0 else Vector2(facing, 0.0)
	_zip_t = ZIP_TIME * (1.45 if Game.buffed("pip") else 1.0)
	_zip_hits.clear()
	if not is_on_floor():
		_zip_ready = false
	_wall_run_time = 0.0
	_floating = false
	if absf(_zip_dir.x) > 0.1:
		facing = 1 if _zip_dir.x > 0.0 else -1
	Game.burst(global_position, body_color, 8, 120.0)
	_sfx("zip")
	return true


func _zip_step(delta: float) -> void:
	_zip_t -= delta
	velocity = _zip_dir * ZIP_SPEED
	move_and_slide()
	_push_props()
	# Zipping through mobs clobbers them, once each.
	var q := PhysicsShapeQueryParameters2D.new()
	var c := CircleShape2D.new()
	c.radius = size.x * 0.75
	q.shape = c
	q.transform = Transform2D(0.0, global_position)
	q.collision_mask = Game.L_MOBS
	for hit in get_world_2d().direct_space_state.intersect_shape(q, 8):
		var m := hit.collider as Mob
		if m and not _zip_hits.has(m):
			_zip_hits[m] = true
			m.take_damage(14.0, global_position, _zip_dir * 380.0 + Vector2(0, -160))
	if _zip_t <= 0.0:
		velocity *= 0.45
		_jump_cut_ok = false


func _start_pound(target: Vector2) -> bool:
	if _pounding or _pound_hop:
		return false
	if is_on_floor():
		# Leap up to about 260px toward the target, slamming down at the top.
		# Played with keys, or touch without aiming, there's no target to leap
		# at: just a short hop.
		var dx := clampf(target.x - global_position.x, -260.0, 260.0)
		var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down").length() > 0.4
		var touch_aimed := Game.touch and Game.touch_aim != Vector2.ZERO
		if mode == Mode.CONTROLLED and not Game.mouse_aim and not stick and not touch_aimed:
			dx = facing * 50.0
		_pound_vx = dx / (560.0 / GRAVITY)
		velocity = Vector2(_pound_vx, -560.0)
		if absf(dx) > 10.0:
			facing = 1 if dx > 0.0 else -1
		_pound_hop = true
		_squash = Vector2(0.8, 1.25)
		_sfx("jump", -3.0, 0.8)
	else:
		_begin_pound()
	return true


func _begin_pound() -> void:
	_pound_hop = false
	_pounding = true
	_wall_run_time = 0.0
	_floating = false
	_squash = Vector2(0.8, 1.2)
	velocity = Vector2(0, POUND_SPEED)
	_sfx("pound_up")


func _pound_step(_delta: float) -> void:
	velocity = Vector2(0, POUND_SPEED)
	move_and_slide()
	if is_on_floor() or get_slide_collision_count() > 0:
		_pounding = false
		_pound_impact()


func _pound_impact() -> void:
	# The Stone Heart doubles the reach of the shockwave.
	var reach := 2.0 if Game.buffed("bruno") else 1.0
	var feet := global_position + Vector2(0, size.y * 0.5)
	Game.shake(9.0)
	Game.burst(feet, Game.DUST, 22, 280.0, 0.6, 6.0)
	Audio.play("pound", feet, 0.0, 0.85 if reach > 1.0 else 1.0)
	_squash = Vector2(1.45, 0.6)
	velocity.y = -180.0
	for n: Node in get_tree().get_nodes_in_group("mobs"):
		var m := n as Mob
		var d := m.global_position - feet
		if absf(d.x) < 170.0 * reach and absf(d.y) < 90.0 * reach:
			m.take_damage(30.0, feet, Vector2(signf(d.x) * 260.0, -480.0))
	var q := PhysicsShapeQueryParameters2D.new()
	var c := CircleShape2D.new()
	c.radius = 190.0 * reach
	q.shape = c
	q.transform = Transform2D(0.0, feet)
	q.collision_mask = Game.L_PROPS | Game.L_DEBRIS
	for hit in get_world_2d().direct_space_state.intersect_shape(q, 32):
		var rb := hit.collider as RigidBody2D
		if rb:
			var d := rb.global_position - feet
			var k := 1.0 - clampf(d.length() / (190.0 * reach), 0.0, 1.0)
			rb.apply_central_impulse(Vector2(signf(d.x) * 0.4, -1.0).normalized() * 650.0 * k * rb.mass)
	for n: Node in get_tree().get_nodes_in_group("rubble"):
		var r := n as Rubble
		if r.global_position.distance_to(feet) < 170.0 * reach:
			r.smash()


func _bloom(target: Vector2) -> bool:
	var space := get_world_2d().direct_space_state
	for from: Vector2 in [target, global_position]:
		if from.distance_to(global_position) > 340.0:
			continue
		var q := PhysicsRayQueryParameters2D.create(from + Vector2(0, -10), from + Vector2(0, 420),
				Game.L_TERRAIN | Game.L_ONEWAY)
		var hit := space.intersect_ray(q)
		if not hit.is_empty() and (hit.normal as Vector2).y < -0.6:
			Mushroom.plant(hit.position)
			return true
	return false


func _mossy_heal(delta: float) -> void:
	_heal_tick -= delta
	if _heal_tick > 0.0:
		return
	_heal_tick = 0.5
	for h in Game.party:
		if not h.dead and h.hp < h.max_hp and h.global_position.distance_to(global_position) < heal_radius():
			h.hp = minf(h.max_hp, h.hp + (5.0 if Game.buffed("mossy") else 2.5))
			Game.burst(h.global_position - Vector2(0, h.size.y * 0.5), Color(0.6, 1.0, 0.6, 0.8), 2, 40.0, 0.6, 3.0)
			Audio.play("heal", h.global_position, -5.0, 1.25)


# --- Follower AI ------------------------------------------------------------

func _think_follow(delta: float) -> void:
	_clear_intent()
	var leader := Game.controlled
	if leader == null or leader == self or leader.dead:
		return
	var to_leader := leader.global_position - global_position
	aim = Vector2(facing, 0.0)
	if holding:
		var hx := hold_x - global_position.x
		if absf(hx) > 10.0 and is_on_floor():
			in_x = signf(hx)
		_ai_pick_fight()
		return
	if to_leader.length() > 800.0 or _ai_stuck > 2.5:
		_teleport_near(leader)
		return
	var target_x := leader.global_position.x - leader.facing * (30.0 + size.x)
	var dx := target_x - global_position.x
	if absf(dx) > 24.0:
		in_x = signf(dx)
	if is_on_floor():
		if _ai_jump_cd <= 0.0:
			var blocked := in_x != 0.0 and is_on_wall() and -signf(get_wall_normal().x) == in_x
			var gap := in_x != 0.0 and to_leader.y < 150.0 \
					and not _ground_at(global_position.x + in_x * (size.x * 0.5 + 20.0))
			var above := to_leader.y < -60.0 and absf(to_leader.x) < 240.0
			if blocked or gap or above:
				in_jump_pressed = true
				_ai_jump_cd = 0.35
		in_jump_held = in_jump_pressed
	else:
		# Keep the full jump while rising, fly up to a leader who is higher,
		# and glide over gaps (but not when the leader is below).
		in_jump_held = velocity.y < 0.0 or to_leader.y < -40.0 \
				or (to_leader.y < 100.0 and not _ground_at(global_position.x))
		if velocity.y > 50.0 and to_leader.y < -80.0 and _air_jumps > 0:
			in_jump_pressed = true
	if (absf(dx) > 120.0 and absf(velocity.x) < 30.0) or to_leader.y < -200.0:
		_ai_stuck += delta
	else:
		_ai_stuck = maxf(0.0, _ai_stuck - delta)
	_ai_pick_fight()


func _ai_pick_fight() -> void:
	if _attack_cd > 0.0:
		return
	var w: Dictionary = Game.WEAPONS[weapon_id]
	var reach: float = (float(w.reach) + size.x * 0.5) if w.kind == "melee" else 420.0
	for m: Node2D in get_tree().get_nodes_in_group("mobs"):
		var d := m.global_position - global_position
		if absf(d.x) < reach and absf(d.y) < (40.0 + size.y if w.kind == "melee" else 260.0):
			in_attack = true
			attack_dir = 1 if d.x > 0.0 else -1
			aim = d.normalized() if w.kind == "ranged" else Vector2(attack_dir, 0.0)
			return


func _ground_at(x: float) -> bool:
	var from := Vector2(x, global_position.y)
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 220),
			Game.L_TERRAIN | Game.L_ONEWAY | Game.L_PROPS)
	return not get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func _teleport_near(leader: Hero) -> void:
	Game.burst(global_position, body_color, 10, 140.0)
	global_position = leader.global_position + Vector2(0, (leader.size.y - size.y) * 0.5)
	velocity = Vector2.ZERO
	_ai_stuck = 0.0
	_on_teleported()
	Game.burst(global_position, body_color, 10, 140.0)


func _on_teleported() -> void:
	pass


# --- Drawing ----------------------------------------------------------------

func _draw() -> void:
	if dead:
		return
	if _invuln > 0.0 and fmod(_anim_t, 0.14) < 0.07:
		return
	var hw := size.x * 0.5
	var hh := size.y * 0.5
	var on_floor := is_on_floor()
	if on_floor:
		# Contact shadow.
		draw_set_transform(Vector2(0, hh), 0.0, Vector2(1.0, 0.22))
		draw_circle(Vector2.ZERO, hw * 1.15, Color(0, 0, 0, 0.18))
		draw_circle(Vector2.ZERO, hw * 0.8, Color(0, 0, 0, 0.18))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Speed streaks while sprinting.
	if momentum > 0.55 and absf(velocity.x) > WALK_SPEED:
		var a := (momentum - 0.55) * 2.0
		for i in 3:
			var y := -hh + 8.0 + i * 9.0
			var x0 := -facing * (hw + 6.0 + i * 4.0)
			draw_line(Vector2(x0, y), Vector2(x0 - facing * (14.0 + i * 5.0), y), Color(1, 1, 1, a * 0.7), 2.0)

	if _zip_t > 0.0:
		for i in 3:
			var off := -_zip_dir * (i + 1) * 11.0
			draw_rect(Rect2(off - size * 0.5, size), Color(body_color, 0.3 - i * 0.08))
	if _pounding:
		for i in 3:
			var x := (i - 1) * hw * 0.7
			draw_line(Vector2(x, -hh - 8.0), Vector2(x, -hh - 30.0), Color(1, 1, 1, 0.6), 2.0)
	var lean := clampf(velocity.x / SPRINT_SPEED, -1.0, 1.0) * 0.12 if on_floor else 0.0
	if _wall_run_time > 0.0:
		lean = -_wall_run_dir * 0.6
	var pivot := Vector2(0, hh)
	draw_set_transform(pivot - (pivot * _squash).rotated(lean), lean, _squash)

	var outline := body_color.darkened(0.5)
	# Legs.
	var leg_w := maxf(5.0, size.x * 0.16)
	for side: float in [-1.0, 1.0]:
		var lift := 2.0
		if on_floor:
			lift = maxf(0.0, sin(_run_phase + (0.0 if side < 0 else PI)) * 3.0) if absf(velocity.x) > 20.0 else 0.0
		draw_rect(Rect2(side * hw * 0.45 - leg_w * 0.5, hh - LEG_H - 1.0 - lift, leg_w, LEG_H + 1.0), outline)

	# Little wings, or a folded leaf glider, on the back.
	if mode != Mode.IDLE and Game.flight_level in [1, 2] and not gliding:
		var bx := -facing * (hw - 2.0)
		if Game.flight_level == 1:
			var flap := sin(_anim_t * (18.0 if not on_floor else 4.0)) * 4.0
			var wing := PackedVector2Array([Vector2(bx, -hh + 8.0), Vector2(bx - facing * 16.0, -hh - 2.0 + flap),
					Vector2(bx - facing * 13.0, -hh + 10.0 + flap * 0.5), Vector2(bx - facing * 5.0, -hh + 14.0)])
			draw_colored_polygon(wing, Color(1, 1, 1, 0.95))
			wing.append(wing[0])
			draw_polyline(wing, Color(0.5, 0.6, 0.8), 1.5)
		else:
			var leaf := PackedVector2Array([Vector2(bx, -hh + 2.0), Vector2(bx - facing * 9.0, -hh + 10.0),
					Vector2(bx - facing * 2.0, -hh + 24.0), Vector2(bx + facing * 3.0, -hh + 10.0)])
			draw_colored_polygon(leaf, Color(0.35, 0.72, 0.3))
			draw_line(leaf[0], leaf[2], Color(0.22, 0.5, 0.2), 1.5)
	# Jetpack on the back.
	if Game.flight_level >= 3 and mode != Mode.IDLE:
		var bx := -facing * (hw + 4.0)
		draw_rect(Rect2(bx - 4.0, -hh + 6.0, 8.0, 16.0), Color(0.5, 0.5, 0.55))
		draw_rect(Rect2(bx - 4.0, -hh + 6.0, 8.0, 16.0), INK, false, 1.5)
		if jet_active:
			var f := 10.0 + randf() * 10.0
			var base := Vector2(bx, -hh + 22.0)
			draw_colored_polygon(PackedVector2Array([base + Vector2(-4, 0), base + Vector2(4, 0), base + Vector2(0, f)]), Color(1.0, 0.55, 0.15))
			draw_colored_polygon(PackedVector2Array([base + Vector2(-2, 0), base + Vector2(2, 0), base + Vector2(0, f * 0.6)]), Color(1.0, 0.95, 0.5))

	# Body.
	var body := Rect2(-hw, -hh, size.x, size.y - LEG_H)
	draw_rect(body, body_color)
	draw_rect(Rect2(body.position + Vector2(3, 3), Vector2(size.x - 6.0, 3.0)), body_color.lightened(0.35))
	draw_rect(body, outline, false, 2.0)

	# Armour: a helmet band and a belt in the armour's colour.
	if armour_id != "none":
		var a: Dictionary = Game.ARMOURS[armour_id]
		var ac: Color = a.color
		draw_rect(Rect2(-hw - 1.0, -hh - 3.0, size.x + 2.0, 7.0), ac)
		draw_rect(Rect2(-hw - 1.0, -hh - 3.0, size.x + 2.0, 7.0), ac.darkened(0.5), false, 1.5)
		draw_rect(Rect2(-hw, hh - LEG_H - 7.0, size.x, 5.0), ac.darkened(0.15))
		if int(a.tier) >= 3:
			draw_circle(Vector2(0, -hh + 0.5), 3.0, Color(0.85, 1.0, 1.0))

	_draw_face(Vector2(facing * size.x * 0.12, -size.y * 0.1), size.x)
	_draw_weapon(Vector2(facing * (hw + 3.0), 2.0))

	if gliding:
		var top := Vector2(0, -hh - 16.0)
		draw_line(Vector2(0, -hh), top, Color(0.35, 0.25, 0.12), 2.0)
		draw_arc(top + Vector2(0, 12), size.x * 0.9, PI + 0.35, TAU - 0.35, 14, Color(0.35, 0.75, 0.3), 6.0)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_relic(hh)
	_draw_overhead(hh)


## A gem circling a hero powered up by their relic.
func _draw_relic(hh: float) -> void:
	var id := Game.relic_for(hero_id)
	if id == "" or not Game.relics.has(id) or mode == Mode.IDLE:
		return
	var col: Color = Game.RELICS[id].color
	var a := _anim_t * 2.6
	var p := Vector2(cos(a) * (size.x * 0.5 + 10.0), -hh * 0.2 + sin(a) * 6.0)
	var behind := sin(a) < 0.0
	var r := 4.0 if not behind else 3.0
	draw_circle(p, r + 4.0, Color(col, 0.18))
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r * 1.3), p + Vector2(r, 0), p + Vector2(0, r * 1.3), p + Vector2(-r, 0)]),
			col.lightened(0.2) if not behind else col.darkened(0.2))


func _draw_face(fc: Vector2, width: float) -> void:
	var eye_dx := width * 0.17
	var eye_r := maxf(3.0, width * 0.12)
	var blink := fmod(_anim_t, 3.3) < 0.1
	for s: float in [-1.0, 1.0]:
		var ep := fc + Vector2(s * eye_dx, 0)
		if _hurt > 0.0:
			var k := eye_r * 0.8
			draw_line(ep - Vector2(k, k), ep + Vector2(k, k), INK, 2.0)
			draw_line(ep + Vector2(-k, k), ep + Vector2(k, -k), INK, 2.0)
		elif blink:
			draw_line(ep - Vector2(eye_r, 0), ep + Vector2(eye_r, 0), INK, 2.0)
		else:
			draw_circle(ep, eye_r, Color.WHITE)
			var look := Vector2(facing * eye_r * 0.35, clampf(velocity.y * 0.003, -1.5, 1.5))
			draw_circle(ep + look, eye_r * 0.55, INK)
			if momentum > 0.75 or _wall_run_time > 0.0:
				draw_line(ep + Vector2(s * eye_r, -eye_r - 3.0), ep + Vector2(-s * eye_r, -eye_r), INK, 2.0)
	var mp := fc + Vector2(0, eye_r + 5.0)
	if _hurt > 0.0:
		draw_circle(mp, 3.5, INK)
	elif not is_on_floor() and velocity.y < -100.0:
		draw_circle(mp, 2.5, INK)
	elif momentum > 0.75:
		draw_rect(Rect2(mp - Vector2(5, 2), Vector2(10, 4)), Color.WHITE)
		draw_rect(Rect2(mp - Vector2(5, 2), Vector2(10, 4)), INK, false, 1.5)
	else:
		draw_arc(mp - Vector2(0, 3), 5.0, 0.3, PI - 0.3, 8, INK, 2.0)


func _draw_weapon(hand: Vector2) -> void:
	var w: Dictionary = Game.WEAPONS[weapon_id]
	var k := clampf(_swing / 0.2, 0.0, 1.0)
	if weapon_id == "fists":
		hand += Vector2.from_angle(_swing_angle) * 10.0 * k
	elif w.kind == "melee":
		var length: float = float(w.reach) * 0.75
		var width: float = w.width
		# At rest the weapon is held up and forward; a swing sweeps across
		# the aim direction from above to below.
		var a := -1.0 if facing > 0 else PI + 1.0
		if _swing > 0.0:
			var a0 := _swing_angle - 1.4 * facing
			var a1 := _swing_angle + 1.0 * facing
			a = lerpf(a1, a0, k)
			draw_arc(hand, length, minf(a0, a), maxf(a0, a), 12, Color(1, 1, 1, 0.35 * k), 3.0)
		var dir := Vector2.from_angle(a)
		draw_line(hand, hand + dir * length, Color(w.color).darkened(0.4), width + 2.0)
		draw_line(hand, hand + dir * length, w.color, width)
		if w.get("head", false):
			var tip := hand + dir * length
			var side := dir.orthogonal() * 10.0
			var head := PackedVector2Array([tip - side - dir * 6.0, tip + side - dir * 6.0,
					tip + side + dir * 8.0, tip - side + dir * 8.0])
			draw_colored_polygon(head, Color(0.45, 0.45, 0.5))
			head.append(head[0])
			draw_polyline(head, INK, 1.5)
			for s: float in [-1.0, 1.0]:
				var spike := tip + side * s
				draw_colored_polygon(PackedVector2Array([spike - dir * 3.0, spike + dir * 3.0,
						spike + side * s * 0.5]), Color(0.3, 0.5, 0.25))
	else:
		var dir := aim
		draw_line(hand, hand + dir * 17.0, Color(w.color).darkened(0.5), 9.0)
		draw_line(hand, hand + dir * 16.0, w.color, 6.0)
		draw_circle(hand + dir * 17.0, 3.0, Color(w.color).lightened(0.4))
	draw_circle(hand, 4.0, body_color.darkened(0.2))
	draw_arc(hand, 4.0, 0, TAU, 10, body_color.darkened(0.55), 1.5)


func _draw_overhead(hh: float) -> void:
	var font := ThemeDB.fallback_font
	if mode == Mode.IDLE:
		var bob := sin(_anim_t * 3.0) * 3.0
		_outlined(font, Vector2(-40, -hh - 14.0 + bob), "!", 22, Color(1, 0.9, 0.3), 80.0)
		var me := Game.controlled
		if me and not me.dead and me.global_position.distance_to(global_position) < RECRUIT_RANGE * 1.6:
			_outlined(font, Vector2(-160, -hh - 60.0), "%s Recruit %s" % [Game.keys("[E]", "[Use]"), display_name], 19, Color.WHITE, 320.0)
			_outlined(font, Vector2(-260, -hh - 40.0), blurb, 15, Color(0.85, 1.0, 0.8), 520.0)
	elif mode == Mode.CONTROLLED and Game.party.size() > 1:
		var y := -hh - 12.0
		draw_colored_polygon(PackedVector2Array([Vector2(-5, y - 6), Vector2(5, y - 6), Vector2(0, y)]), Color(1, 1, 1, 0.85))
	elif holding:
		_outlined(font, Vector2(-40, -hh - 10.0), "waiting", 15, Color(1, 0.95, 0.6), 80.0)
	if _bubble_t > 0.0 and _bubble != "":
		var tw := font.get_string_size(_bubble, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		var box := Rect2(-tw * 0.5 - 7.0, -hh - 56.0, tw + 14.0, 26.0)
		var a := clampf(_bubble_t * 3.0, 0.0, 1.0)
		draw_colored_polygon(PackedVector2Array([Vector2(-5, box.end.y - 1.0), Vector2(5, box.end.y - 1.0), Vector2(0, box.end.y + 7.0)]), Color(1, 1, 1, 0.92 * a))
		draw_rect(box, Color(1, 1, 1, 0.92 * a))
		draw_rect(box, Color(INK, a), false, 1.5)
		draw_string(font, Vector2(-tw * 0.5, box.position.y + 19.0), _bubble, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(INK, a))


func _outlined(font: Font, pos: Vector2, text: String, font_size: int, color: Color, width: float) -> void:
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, 4, Color(0, 0, 0, 0.65))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, color)
