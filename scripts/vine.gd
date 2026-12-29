class_name Vine
extends Hero
## Ivy, the vine companion. The CharacterBody is Ivy's head; the rest of the
## body is a verlet rope that trails, drapes and whips along behind it.
##
## When you play as Ivy, jumping in mid-air shoots a tendril at the nearest
## surface above (or at the cursor). Ivy then swings from it with its own
## body as the rope: Left/Right pumps the swing, Up/Down or the mouse wheel
## reels in and out, and jump lets go with a fling.
##
## Her ability (right-click) fires the tendril along the aim: at terrain she
## swings from it (even from the ground); at a crate, mob or pickup she yanks
## it to her.

const SEGMENTS := 14
const BODY_SEG := 8.0
const GRAB_RANGE := 320.0
const MIN_ROPE := 50.0
const MAX_ROPE := 330.0
const REEL_SPEED := 260.0
const PUMP := 950.0
const MAX_SWING_SPEED := 1150.0
const CHAIN_GRAVITY := 1400.0
const SHOOT_TIME := 0.1
const LEAF := Color(0.52, 0.86, 0.38)
const PULL_RANGE := 380.0

var anchored := false

var _anchor_body: Node2D
var _anchor_local := Vector2.ZERO
var _rope_len := 0.0
var _seg_len := BODY_SEG
var _shoot_t := 0.0
var _pts := PackedVector2Array()
var _prev := PackedVector2Array()
var _ground_grace := 0.0
var _flick_to := Vector2.ZERO
var _flick_t := 0.0


func _ready() -> void:
	super()
	_reset_chain()


func _reset_chain() -> void:
	_pts.resize(SEGMENTS)
	_prev.resize(SEGMENTS)
	for i in SEGMENTS:
		_pts[i] = global_position + Vector2(-facing * i * BODY_SEG, 0)
		_prev[i] = _pts[i]
	_seg_len = BODY_SEG


func _move(delta: float) -> void:
	_flick_t -= delta
	_ground_grace -= delta
	if not anchored and mode == Mode.CONTROLLED and in_jump_pressed \
			and not is_on_floor() and _coyote <= 0.0 and _wall_coyote <= 0.0:
		var grabbed := false
		if Game.mouse_aim:
			grabbed = _grab_along(aim)
		if not grabbed:
			grabbed = _try_grab()
		if grabbed:
			in_jump_pressed = false
	if anchored:
		_swing_move(delta)
	else:
		super(delta)
	_simulate_chain(delta)


# --- Swinging ---------------------------------------------------------------

func _try_grab() -> bool:
	var space := get_world_2d().direct_space_state
	# Sweep from up-and-forward, through straight up, to up-and-back; the
	# first surface found wins.
	for i in 9:
		var a := -PI * 0.5 + facing * (0.9 - i * 0.2)
		var q := PhysicsRayQueryParameters2D.create(global_position,
				global_position + Vector2.from_angle(a) * GRAB_RANGE,
				Game.L_TERRAIN | Game.L_PROPS | Game.L_ONEWAY)
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			continue
		var at: Vector2 = hit.position
		if global_position.distance_to(at) < 40.0:
			continue
		_attach(hit.collider as Node2D, at)
		return true
	return false


func _grab_along(dir: Vector2) -> bool:
	if dir.y > 0.3:
		return false
	var hit := _ray(dir, GRAB_RANGE, Game.L_TERRAIN | Game.L_PROPS | Game.L_ONEWAY, false)
	if hit.is_empty() or global_position.distance_to(hit.position) < 40.0:
		return false
	_attach(hit.collider as Node2D, hit.position)
	return true


func _ray(dir: Vector2, length: float, mask: int, areas: bool) -> Dictionary:
	var q := PhysicsRayQueryParameters2D.create(global_position, global_position + dir * length, mask)
	q.collide_with_areas = areas
	return get_world_2d().direct_space_state.intersect_ray(q)


## Tendril: swing from terrain, or yank a crate, mob or pickup over.
func use_ability(target: Vector2) -> bool:
	var dir := (target - global_position).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2(facing, 0.0)
	var reach := PULL_RANGE * (1.5 if Game.buffed("ivy") else 1.0)
	_sfx("tendril")
	var hit := _ray(dir, reach, Game.L_TERRAIN | Game.L_ONEWAY | Game.L_PROPS | Game.L_MOBS | Game.L_DEBRIS | Game.L_ITEMS, true)
	if hit.is_empty():
		_flick_to = global_position + dir * reach * 0.6
		_flick_t = 0.15
		return true
	var at: Vector2 = hit.position
	var body = hit.collider
	_flick_to = at
	_flick_t = 0.15
	var toward_me := (global_position - at).normalized()
	if body is Pickup:
		(body as Pickup).pull_to(self)
	elif body is Mob:
		(body as Mob).take_damage(24.0 if Game.buffed("ivy") else 6.0, global_position, toward_me * 650.0 + Vector2(0, -260))
	elif body is RigidBody2D and not (body is Prop and (body as Prop).style == "plank"):
		var rb := body as RigidBody2D
		rb.apply_central_impulse((toward_me * 560.0 + Vector2(0, -260)) * rb.mass)
	elif mode == Mode.CONTROLLED and global_position.distance_to(at) > 40.0:
		if anchored:
			_release(false)
		_attach(body as Node2D, at)
		if is_on_floor():
			# Yanked up off the ground toward the anchor.
			velocity = (at - global_position).normalized() * 620.0
			_ground_grace = 0.3
	Game.burst(at, LEAF, 6, 100.0)
	return true


func _attach(body: Node2D, at: Vector2) -> void:
	anchored = true
	_anchor_body = body
	_anchor_local = body.to_local(at)
	_rope_len = clampf(global_position.distance_to(at), MIN_ROPE, MAX_ROPE)
	_shoot_t = SHOOT_TIME
	_wall_run_time = 0.0
	_floating = false
	_squash = Vector2(0.8, 1.2)
	Game.burst(at, LEAF, 8, 120.0)
	Audio.play("attach", at)


func _anchor_point() -> Vector2:
	return _anchor_body.to_global(_anchor_local)


func _release(launch: bool) -> void:
	anchored = false
	_anchor_body = null
	_jump_buffer = 0.0
	if launch:
		velocity *= 1.12
		velocity.y -= 220.0
		_jump_cut_ok = false
		_squash = Vector2(0.75, 1.3)
		Game.burst(global_position, LEAF, 10, 150.0)
		_sfx("release")


func _swing_move(delta: float) -> void:
	if not is_instance_valid(_anchor_body):
		_release(false)
		return
	if in_jump_pressed:
		_release(true)
		return
	_shoot_t -= delta
	var anchor := _anchor_point()
	_rope_len = clampf(_rope_len + in_y * REEL_SPEED * delta + Game.take_wheel() * 26.0, MIN_ROPE, MAX_ROPE)

	velocity.y += GRAVITY * delta
	var radial := (global_position - anchor).normalized()
	var tangent := radial.orthogonal()
	if in_x != 0.0:
		if tangent.x * in_x < 0.0:
			tangent = -tangent
		velocity += tangent * PUMP * delta
		facing = int(in_x)
	velocity = velocity.limit_length(MAX_SWING_SPEED)

	move_and_slide()
	_push_props()

	# The rope: never further than its length from the anchor. Whatever speed
	# points away from the anchor is removed, which is what makes it swing.
	var to := global_position - anchor
	if to.length() > _rope_len:
		var n := to.normalized()
		move_and_collide(anchor + n * _rope_len - global_position)
		var outward := velocity.dot(n)
		if outward > 0.0:
			velocity -= n * outward
		var rb := _anchor_body as RigidBody2D
		if rb:
			rb.apply_impulse(n * (outward * 0.02 + GRAVITY * delta * 0.8), anchor - rb.global_position)
	if velocity.length() > 650.0 and randf() < 0.15:
		Game.burst(global_position, LEAF, 1, 60.0, 0.8, 3.0)
	if is_on_floor() and _ground_grace <= 0.0:
		_release(false)
	_was_on_wall = is_on_wall()


func take_damage(amount: float, from_pos: Vector2, knock := Vector2.ZERO) -> void:
	var was := hp
	super(amount, from_pos, knock)
	if hp < was and anchored:
		_release(false)


func die() -> void:
	if anchored:
		_release(false)
	super()


func respawn(at: Vector2) -> void:
	super(at)
	anchored = false
	_reset_chain()


func _on_teleported() -> void:
	anchored = false
	_reset_chain()


# --- The body rope ----------------------------------------------------------

func _simulate_chain(delta: float) -> void:
	if anchored:
		_seg_len = _rope_len / (SEGMENTS - 1)
	else:
		# After letting go the stretched body snaps back to its resting length.
		_seg_len = move_toward(_seg_len, BODY_SEG, delta * 70.0)
	var g := Vector2(0, CHAIN_GRAVITY) * delta * delta
	var last := SEGMENTS - 1
	var tail_target := Vector2.ZERO
	if anchored:
		var k := clampf(1.0 - _shoot_t / SHOOT_TIME, 0.0, 1.0)
		tail_target = _pts[last].lerp(_anchor_point(), k)

	for i in range(1, SEGMENTS):
		var p := _pts[i]
		var v := (p - _prev[i]) * 0.985
		_prev[i] = p
		_pts[i] = p + v + g

	var head := global_position + Vector2(0, 2)
	for _iter in 10:
		_pts[0] = head
		if anchored:
			_pts[last] = tail_target
		for i in last:
			var a := _pts[i]
			var b := _pts[i + 1]
			var d := b - a
			var dist := d.length()
			if dist < 0.001:
				continue
			var corr := d * ((dist - _seg_len) / dist)
			var pin_a := i == 0
			var pin_b := anchored and i + 1 == last
			if pin_a and pin_b:
				continue
			elif pin_a:
				_pts[i + 1] = b - corr
			elif pin_b:
				_pts[i] = a + corr
			else:
				_pts[i] = a + corr * 0.5
				_pts[i + 1] = b - corr * 0.5

	# Keep the body out of the ground, with a bit of friction so it drapes
	# and drags instead of sliding around like soap.
	var space := get_world_2d().direct_space_state
	var free_end := last - 1 if anchored else last
	for i in range(1, free_end + 1):
		var q := PhysicsRayQueryParameters2D.create(_prev[i], _pts[i], Game.L_TERRAIN | Game.L_PROPS)
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			continue
		var n: Vector2 = hit.normal
		var vel := _pts[i] - _prev[i]
		vel = (vel - n * vel.dot(n)) * 0.6
		_pts[i] = (hit.position as Vector2) + n * 1.5
		_prev[i] = _pts[i] - vel


func _spawn_remains() -> void:
	# A real chain of pinned bits, so the vine flops about properly.
	var parts: Array = [{pos = Vector2.ZERO, size = Vector2(22, 22), color = body_color, face = true}]
	var joints: Array = []
	var prev_pos := Vector2.ZERO
	for i in range(2, SEGMENTS, 2):
		var rel := _pts[i] - global_position
		var r := lerpf(9.0, 5.0, float(i) / SEGMENTS)
		parts.append({pos = rel, size = Vector2(r, r) * 2.0, color = body_color, circle = true})
		joints.append([parts.size() - 2, parts.size() - 1, (prev_pos + rel) * 0.5])
		prev_pos = rel
	Ragdoll.spawn(global_position, parts, joints, velocity)


# --- Drawing ----------------------------------------------------------------

func _draw() -> void:
	if dead or _pts.size() != SEGMENTS:
		return
	if _invuln > 0.0 and fmod(_anim_t, 0.14) < 0.07:
		return
	var dark := body_color.darkened(0.45)
	var local := PackedVector2Array()
	for p in _pts:
		local.append(to_local(p))

	# The stem: a dark outline pass, then the colour, tapering to the tip.
	for pass_i in 2:
		var col := dark if pass_i == 0 else body_color
		for i in SEGMENTS - 1:
			var t := float(i) / (SEGMENTS - 1)
			var w := lerpf(11.0, 4.0, t) + (3.0 if pass_i == 0 else 0.0)
			draw_line(local[i], local[i + 1], col, w)
			draw_circle(local[i + 1], w * 0.5, col)
	for i in SEGMENTS - 1:
		draw_line(local[i] + Vector2(0, -1.5), local[i + 1] + Vector2(0, -1.5), body_color.lightened(0.3), 1.5)

	# Leaves alternate sides and flutter with how fast that bit is moving.
	for i in range(2, SEGMENTS, 2):
		var dir := (local[i] - local[i - 1]).normalized()
		if dir == Vector2.ZERO:
			dir = Vector2.RIGHT
		var side := 1.0 if i % 4 == 0 else -1.0
		var speed := (_pts[i] - _prev[i]).length()
		var flutter := sin(_anim_t * (6.0 + speed) + i) * (0.25 + minf(speed * 0.05, 0.6))
		var out := (dir.orthogonal() * side).rotated(flutter)
		var base := local[i]
		var tip := base + out * 11.0 + dir * 3.0
		var mid := base.lerp(tip, 0.5)
		var leaf := PackedVector2Array([base, mid + dir * 4.0, tip, mid - dir * 4.0])
		draw_colored_polygon(leaf, LEAF)
		draw_line(base, tip, LEAF.darkened(0.35), 1.0)

	if _flick_t > 0.0:
		var to := to_local(_flick_to)
		draw_line(Vector2.ZERO, to, body_color.darkened(0.3), 4.0)
		draw_line(Vector2.ZERO, to, LEAF, 2.0)
		draw_circle(to, 4.0, LEAF)
	if mode == Mode.CONTROLLED and Game.mouse_aim and not anchored and not is_on_floor():
		var guide := _ray(aim, GRAB_RANGE, Game.L_TERRAIN | Game.L_PROPS | Game.L_ONEWAY, false)
		if not guide.is_empty() and aim.y <= 0.3:
			var g := to_local(guide.position)
			var n := int(g.length() / 14.0)
			for i in n:
				draw_circle(g * (float(i) / n), 1.5, Color(1, 1, 1, 0.5))
			draw_arc(g, 6.0, 0.0, TAU, 12, Color(1, 1, 1, 0.8), 2.0)

	var tail := local[SEGMENTS - 1]
	if anchored:
		draw_arc(tail, 5.0, 0.0, TAU, 10, dark, 3.0)
	else:
		for k in 5:
			draw_circle(tail + Vector2.from_angle(k * TAU / 5.0 + _anim_t) * 4.0, 3.0, Color(1.0, 0.6, 0.75))
		draw_circle(tail, 2.5, Color(1.0, 0.9, 0.4))

	# The head: a round bud with a sprout, a face and whatever it's holding.
	var pivot := Vector2(0, size.y * 0.5)
	draw_set_transform(pivot - pivot * _squash, 0.0, _squash)
	if gliding:
		draw_arc(Vector2(0, -6), 22.0, PI + 0.35, TAU - 0.35, 14, Color(0.35, 0.75, 0.3), 6.0)
	if jet_active:
		var f := 10.0 + randf() * 10.0
		draw_colored_polygon(PackedVector2Array([Vector2(-5, 10), Vector2(5, 10), Vector2(0, 10 + f)]), Color(1.0, 0.55, 0.15))
	var r := size.x * 0.5
	draw_circle(Vector2.ZERO, r + 1.5, dark)
	draw_circle(Vector2.ZERO, r, body_color)
	draw_circle(Vector2(-r * 0.3, -r * 0.4), r * 0.3, body_color.lightened(0.3))
	var sway := sin(_anim_t * 3.0) * 0.2
	for s: float in [-1.0, 1.0]:
		var stem := Vector2(s * 2.0, -r + 1.0)
		var tip := stem + Vector2(s * 9.0, -7.0).rotated(sway)
		draw_colored_polygon(PackedVector2Array([stem, stem.lerp(tip, 0.5) + Vector2(0, -4), tip,
				stem.lerp(tip, 0.5) + Vector2(0, 3)]), LEAF)
	if armour_id != "none":
		var ac: Color = Game.ARMOURS[armour_id].color
		draw_arc(Vector2.ZERO, r - 1.0, PI + 0.5, TAU - 0.5, 10, ac, 4.0)
	_draw_face(Vector2(facing * 3.0, -1.0), size.x * 1.1)
	_draw_weapon(Vector2(facing * (r + 3.0), 4.0))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_relic(r)
	_draw_overhead(r)
