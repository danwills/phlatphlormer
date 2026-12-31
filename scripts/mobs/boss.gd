extends Mob
## The end-of-level boss: ten of them, one per level, each tougher than the
## last. All charge and get stunned on the walls, leap and slam out
## shockwaves, and spit fans of seeds. Below half health they get faster and
## call in minions. Higher tiers add more:
##   2+  charges bounce off the first wall and come straight back
##   3+  rains seeds down across the arena
##   5+  bursts a ring of thorns in every direction
##   6+  enrages below a quarter health: faster still
##   8+  an extra leap in each string of slams
## Set `tier` before adding it to the tree.

signal defeated

const SlimeScript := preload("res://scripts/mobs/slime.gd")
const BatScript := preload("res://scripts/mobs/bat.gd")
const HopperScript := preload("res://scripts/mobs/hopper.gd")

## Name, body, mossy cap and crown colours for each tier.
const BOSSES := [
	{title = "The Bramble King", color = Color(0.45, 0.32, 0.22), cap = Color(0.3, 0.6, 0.28), crown = Color(0.55, 0.2, 0.2)},
	{title = "Thornback the Boar", color = Color(0.42, 0.3, 0.3), cap = Color(0.35, 0.45, 0.25), crown = Color(0.75, 0.7, 0.6)},
	{title = "The Mire Toad", color = Color(0.3, 0.42, 0.3), cap = Color(0.25, 0.35, 0.2), crown = Color(0.65, 0.6, 0.25)},
	{title = "The Hollow Stag", color = Color(0.5, 0.4, 0.3), cap = Color(0.4, 0.55, 0.3), crown = Color(0.88, 0.84, 0.74)},
	{title = "Queen Waspthorn", color = Color(0.75, 0.6, 0.2), cap = Color(0.25, 0.2, 0.1), crown = Color(0.95, 0.85, 0.3)},
	{title = "The Stoneroot Golem", color = Color(0.45, 0.45, 0.48), cap = Color(0.35, 0.5, 0.3), crown = Color(0.62, 0.62, 0.68)},
	{title = "Baron Mushgloom", color = Color(0.55, 0.3, 0.5), cap = Color(0.8, 0.35, 0.35), crown = Color(0.95, 0.9, 0.85)},
	{title = "The Storm Heron", color = Color(0.4, 0.45, 0.6), cap = Color(0.6, 0.65, 0.8), crown = Color(0.95, 0.95, 0.6)},
	{title = "The Ember Treant", color = Color(0.4, 0.22, 0.15), cap = Color(0.9, 0.45, 0.15), crown = Color(1.0, 0.75, 0.3)},
	{title = "The Rotwood Titan", color = Color(0.25, 0.2, 0.25), cap = Color(0.35, 0.25, 0.4), crown = Color(0.65, 0.15, 0.3)},
]
## The size the drawing is laid out at; bigger bosses are scaled up from it.
const BASE_SIZE := Vector2(110, 96)

var tier := 1
var title := "The Bramble King"
var arena_left := 0.0
var arena_right := 0.0
var awake := false

var _state := "idle"
var _timer := 1.5
var _phase2 := false
var _enraged := false
var _leaps := 0
var _airborne := false
var _bounced := false
## Multipliers from the tier: move speed, how long it pauses between
## attacks (smaller is faster), and damage dealt.
var _speed := 1.0
var _pace := 1.0
var _hit := 1.0
var _cap := Color.WHITE
var _crown := Color.WHITE


func _configure() -> void:
	tier = clampi(tier, 1, BOSSES.size())
	var t := float(tier - 1)
	var look: Dictionary = BOSSES[tier - 1]
	title = look.title
	color = look.color
	_cap = look.cap
	_crown = look.crown
	max_hp = 650.0 * (1.0 + 0.3 * t)
	size = BASE_SIZE * (1.0 + 0.04 * t)
	_speed = 1.0 + 0.05 * t
	_pace = maxf(0.55, 1.0 - 0.05 * t)
	_hit = 1.0 + 0.05 * t
	contact_damage = 18.0 * _hit
	knock_taken = 0.0
	level_scaled = false


func take_damage(amount: float, _from_pos: Vector2, _knock := Vector2.ZERO) -> void:
	if not awake or hp <= 0.0:
		return
	hp -= amount
	flash = 0.1
	Game.burst(global_position + Vector2(randf_range(-30, 30), randf_range(-30, 30)), Color(0.9, 0.7, 0.4), 6, 150.0)
	Audio.play("boss_hurt", global_position)
	if not _phase2 and hp < max_hp * 0.5:
		_enter_phase2()
	if tier >= 6 and not _enraged and hp < max_hp * 0.25:
		_enrage()
	if hp <= 0.0:
		die()


func die() -> void:
	hp = 0.0
	Game.shake(18.0)
	Audio.play("boss_die", global_position)
	Audio.music("victory")
	for i in 4:
		Game.burst(global_position + Vector2(randf_range(-50, 50), randf_range(-40, 40)), _cap.lightened(0.3), 20, 300.0, 0.9, 6.0)
	Ragdoll.spawn_box(global_position, size, color, Vector2(0, -400), true)
	defeated.emit()
	queue_free()


func _enter_phase2() -> void:
	_phase2 = true
	Game.say("%s is furious!" % title)
	Game.shake(10.0)
	Audio.play("boss_roar", global_position, 2.0, 1.15)
	_summon(SlimeScript, 1 + tier / 4)
	if tier >= 4:
		_summon(BatScript, 1 + tier / 6)
	if tier >= 7:
		_summon(HopperScript, 1)


func _enrage() -> void:
	_enraged = true
	_pace *= 0.75
	_speed *= 1.15
	Game.say("%s is enraged!" % title)
	Game.shake(12.0)
	Audio.play("boss_roar", global_position, 3.0, 0.9)


## `per_side` of a minion at each end of the arena.
func _summon(script: GDScript, per_side: int) -> void:
	for x in [arena_left + 80.0, arena_right - 80.0]:
		for i in per_side:
			var m: Mob = script.new()
			m.position = Vector2(x + (i * 50.0 if x < global_position.x else -i * 50.0), global_position.y - 20.0)
			if script == BatScript:
				m.position.y -= 220.0
			Game.world.add_child.call_deferred(m)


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
	contact_damage = (26.0 if _state == "charge" else 18.0) * _hit
	match _state:
		"idle":
			if t:
				facing = 1 if t.global_position.x > global_position.x else -1
			velocity.x = move_toward(velocity.x, facing * (90.0 if _phase2 else 60.0) * _speed, 600.0 * delta)
			if _timer <= 0.0:
				_choose_attack(t)
		"windup":
			velocity.x = move_toward(velocity.x, 0.0, 1500.0 * delta)
			if _timer <= 0.0:
				_state = "charge"
				_timer = 3.0
				_bounced = false
				Audio.play("boss_hurt", global_position, 0.0, 0.7)
		"charge":
			velocity.x = facing * (580.0 if _phase2 else 470.0) * _speed
			if is_on_wall() or _timer <= 0.0 or _at_arena_edge():
				Game.shake(10.0)
				Game.burst(global_position + Vector2(facing * size.x * 0.5, 0), Game.DUST, 18, 240.0)
				Audio.play("boss_slam", global_position, -4.0, 1.2)
				if tier >= 2 and not _bounced and _timer > 0.0:
					# Rebound and come straight back the other way.
					_bounced = true
					facing = -facing
					_timer = 3.0
					velocity.y = -200.0
				else:
					_state = "stunned"
					_timer = 1.2 * maxf(_pace, 0.7)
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
					_timer = (0.8 if _phase2 else 1.1) * _pace
		"spit":
			velocity.x = move_toward(velocity.x, 0.0, 1500.0 * delta)
			if _timer <= 0.0:
				_spit_fan()
				_state = "idle"
				_timer = (0.8 if _phase2 else 1.2) * _pace
		"rain":
			velocity.x = move_toward(velocity.x, 0.0, 1500.0 * delta)
			if _timer <= 0.0:
				_seed_rain(t)
				_state = "idle"
				_timer = (1.0 if _phase2 else 1.4) * _pace
		"ring":
			velocity.x = move_toward(velocity.x, 0.0, 1500.0 * delta)
			if _timer <= 0.0:
				_thorn_ring()
				_state = "idle"
				_timer = (0.9 if _phase2 else 1.3) * _pace
		"stunned":
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			if _timer <= 0.0:
				_state = "idle"
				_timer = 0.7 * _pace
	global_position.x = clampf(global_position.x, arena_left + size.x * 0.5, arena_right - size.x * 0.5)


func _wake() -> void:
	awake = true
	Game.boss = self
	Game.say("%s awakens!" % title)
	Game.shake(12.0)
	Audio.play("boss_roar", global_position, 0.0, 1.0 - 0.03 * (tier - 1))
	Audio.music("boss")
	_timer = 1.2


func _at_arena_edge() -> bool:
	return global_position.x <= arena_left + size.x * 0.5 + 2.0 or global_position.x >= arena_right - size.x * 0.5 - 2.0


func _choose_attack(t: Hero) -> void:
	if t:
		facing = 1 if t.global_position.x > global_position.x else -1
	var moves := {charge = 4.0, leap = 3.5, spit = 2.5}
	if tier >= 3:
		moves.rain = 2.5
	if tier >= 5:
		moves.ring = 2.0
	var total := 0.0
	for w: float in moves.values():
		total += w
	var r := randf() * total
	var pick := "charge"
	for m: String in moves:
		r -= moves[m]
		if r <= 0.0:
			pick = m
			break
	match pick:
		"charge":
			_state = "windup"
			_timer = (0.4 if _phase2 else 0.6) * maxf(_pace, 0.7)
		"leap":
			_leaps = (2 if _phase2 else 1) + (1 if tier >= 8 else 0)
			_leap(t)
		"spit":
			_state = "spit"
			_timer = 0.5
		"rain":
			_state = "rain"
			_timer = 0.7
			Audio.play("boss_roar", global_position, -6.0, 1.4)
		"ring":
			_state = "ring"
			_timer = 0.6


func _leap(t: Hero) -> void:
	_state = "leap"
	Audio.play("boss_leap", global_position)
	_airborne = false
	var target_x := t.global_position.x if t else (arena_left + arena_right) * 0.5
	target_x = clampf(target_x, arena_left + size.x, arena_right - size.x)
	var air_time := 1.1 / sqrt(_speed)
	velocity = Vector2((target_x - global_position.x) / air_time, -GRAVITY * air_time * 0.5)


func _slam() -> void:
	Game.shake(14.0)
	Audio.play("boss_slam", global_position)
	var floor_y := global_position.y + size.y * 0.5
	Game.burst(Vector2(global_position.x, floor_y), Game.DUST, 24, 300.0, 0.6, 6.0)
	for dir: float in [-1.0, 1.0]:
		_shot(Vector2(global_position.x + dir * size.x * 0.5, floor_y - 15.0),
				Vector2(dir * (520.0 if _phase2 else 420.0) * _speed, 0.0), 16.0, 12.0, Color(0.85, 0.7, 0.45), 0.0, 380.0)


func _spit_fan() -> void:
	Audio.play("spit", global_position, 2.0, 0.6)
	var n := 5 + (tier - 1) / 2 + (3 if _phase2 else 0)
	for i in n:
		var a := -PI * 0.5 + lerpf(-0.9, 0.9, float(i) / (n - 1))
		_shot(global_position + Vector2(0, -size.y * 0.5), Vector2.from_angle(a) * 560.0, 12.0, 7.0,
				Color(0.95, 0.6, 0.3), 900.0, 260.0, 3.0)


## Seeds falling from high above the arena, a few right over the target.
func _seed_rain(t: Hero) -> void:
	Audio.play("spit", global_position, 3.0, 0.45)
	var floor_y := global_position.y + size.y * 0.5
	var n := 5 + tier + (3 if _phase2 else 0)
	for i in n:
		var x := randf_range(arena_left + 40.0, arena_right - 40.0)
		if t and i < 2:
			x = t.global_position.x + randf_range(-40.0, 40.0)
		_shot(Vector2(x, floor_y - 760.0 - randf() * 260.0), Vector2(randf_range(-20.0, 20.0), 0.0), 13.0, 8.0,
				_crown, 700.0, 220.0, 3.5)


## Thorns flying out in every direction from the body.
func _thorn_ring() -> void:
	Audio.play("boss_slam", global_position, -2.0, 1.5)
	Game.burst(global_position, _crown, 16, 220.0)
	var n := 10 + tier + (4 if _phase2 else 0)
	var spin := randf() * TAU
	for i in n:
		var d := Vector2.from_angle(spin + TAU * i / n)
		_shot(global_position + d * size.x * 0.5, d * 380.0 * _speed, 12.0, 7.0, _crown.darkened(0.2), 0.0, 240.0, 2.2)


func _shot(at: Vector2, vel: Vector2, damage: float, radius: float, col: Color, grav := 0.0,
		knock := 260.0, life := 2.2) -> void:
	var p := Projectile.new()
	p.from_hero = false
	p.velocity = vel
	p.gravity_force = grav
	p.damage = damage * _hit
	p.knockback = knock
	p.color = col
	p.radius = radius
	p.life = life
	p.position = at
	Game.world.add_child(p)


func _draw() -> void:
	var c := _tint()
	if (_phase2 or _enraged) and flash <= 0.0:
		c = c.lerp(Color(0.62, 0.22, 0.15), 0.5 if _enraged else 0.35)
	# Drawn at the base size, scaled up to this boss's size.
	var hw := BASE_SIZE.x * 0.5
	var hh := BASE_SIZE.y * 0.5
	var charging := _state == "windup" or _state == "rain" or _state == "ring"
	var jitter := Vector2(randf_range(-2.0, 2.0), 0) if charging else Vector2.ZERO
	draw_set_transform(jitter, 0.0, size / BASE_SIZE)
	for s: float in [-1.0, 1.0]:
		draw_rect(Rect2(s * hw * 0.5 - 9.0, hh - 12.0, 18, 12), c.darkened(0.5))
	var body := Rect2(-hw, -hh, BASE_SIZE.x, BASE_SIZE.y - 10.0)
	draw_rect(body, c)
	for i in 5:
		var x := -hw + 14.0 + i * 20.0
		draw_line(Vector2(x, -hh + 18.0), Vector2(x + 4.0, hh - 16.0), c.darkened(0.25), 2.0)
	draw_rect(body, c.darkened(0.55), false, 3.0)
	# Tusks from tier 2 up.
	if tier >= 2:
		for s: float in [-1.0, 1.0]:
			var base := Vector2(facing * 14.0 + s * 26.0, -hh + 62.0)
			draw_colored_polygon(PackedVector2Array([base, base + Vector2(s * 8.0, 0), base + Vector2(s * 4.0, -16.0)]), Color(0.95, 0.92, 0.8))
	# Mossy cap and crown, with more spikes the higher the tier.
	for i in 7:
		draw_circle(Vector2(-hw + 8.0 + i * 16.0, -hh + 2.0), 11.0, _cap)
	var spikes := 5 + (tier - 1) / 3
	for i in spikes:
		var x := -hw + 14.0 + i * (BASE_SIZE.x - 28.0) / (spikes - 1)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 7, -hh - 6), Vector2(x + 7, -hh - 6), Vector2(x, -hh - 26 - (i % 2) * 8)]), _crown)
	var eye_col := Color(1.0, 0.3, 0.2) if charging or _phase2 else Hero.INK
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
