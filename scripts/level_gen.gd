class_name LevelGen
extends Level
## Levels 2 to 10, laid out from a seed so each is the same every time:
## stretches of meadow and dark forest, pits of ledges over water, rope
## bridges, floating islands, climbs and drops, secrets that want a
## particular companion, and a boss arena at the end. Each level is longer
## than the last, with more and tougher mobs, dimmer light, and a harder
## boss (see boss.gd).
##
## Gaps and climbs stay within what a plain jump can do (about 128px up and
## 190px across at a walk), so no level needs any flight to finish. Gear,
## flight and relics the party doesn't have yet turn up along the way, and
## companions not in the party wait near the start.

## Lighting presets, taken from level 1's zones.
const MEADOW := 0
const HILLS := 1
const FOREST := 2
const OPEN := 3
const CANYON := 4
const SKY := 5
const ARENA := 6

var number := 2
var rng := RandomNumberGenerator.new()
## The end of the ground built so far.
var _x := 0.0
var _y := 400.0
var _zones: Array = []
## Rewards still to place, handed out one per section.
var _rewards: Array = []
var _since_checkpoint := 0
var _last := ""
## Ground surface points not built yet: one polygon runs until a gap.
var _surface: Array = []
## [kind, start, end] of each section, for testing.
var sections: Array = []


func build() -> void:
	rng.seed = number * 7919 + 17
	_zones = []
	Lighting.zones = _zones
	_zone(MEADOW)
	solid(_box(-700, -2200, 700, BOTTOM + 2200))
	_plan_rewards()

	_start()
	var count := 6 + number / 2
	var kinds := ["flat", "hills", "ledges", "bridge", "islands", "climb", "drop", "gate", "rubble", "forest"]
	for i in count:
		var kind: String = kinds[rng.randi() % kinds.size()]
		while kind == _last or (kind == "climb" and _y < -250.0) or (kind == "drop" and _y > 400.0):
			kind = kinds[rng.randi() % kinds.size()]
		_last = kind
		# A checkpoint every couple of sections, and before every stretch of water.
		if _since_checkpoint >= 2 or (kind in ["ledges", "islands", "bridge"] and _since_checkpoint > 0):
			checkpoint(_x - 120.0, _y)
			_since_checkpoint = 0
		var from := Vector2(_x, _y)
		call("_" + kind)
		sections.append([kind, from, Vector2(_x, _y)])
		_since_checkpoint += 1
	_arena()

	# Bedrock under the water for debris to land on.
	solid(_box(-700, 1300, _x + 1200, BOTTOM - 1300), false)
	camera_limits = Rect2i(-200, -1500, int(_x) + 200, 2650)


# --- Planning ---------------------------------------------------------------

## Everything the party could still use: better weapons and armour, flight,
## missing relics, and berries. Spread through the level in order.
func _plan_rewards() -> void:
	var gear: Dictionary = Game.carry.get("gear", {})
	var best_w := 0
	var best_a := 0
	for id: String in gear:
		best_w = maxi(best_w, int(Game.WEAPONS[gear[id][0]].tier))
		best_a = maxi(best_a, int(Game.ARMOURS[gear[id][1]].tier))
	var weapons := Game.WEAPONS.keys().filter(func(w: String) -> bool: return int(Game.WEAPONS[w].tier) > best_w)
	var armours := Game.ARMOURS.keys().filter(func(a: String) -> bool: return int(Game.ARMOURS[a].tier) > best_a)
	for lvl in range(Game.flight_level + 1, Game.FLIGHT.size()):
		_rewards.append(["flight", str(lvl)])
	while not weapons.is_empty() or not armours.is_empty():
		if not weapons.is_empty():
			_rewards.append(["weapon", weapons.pop_front()])
		if not armours.is_empty():
			_rewards.append(["armour", armours.pop_front()])
	for id: String in Game.RELICS:
		if not Game.relics.has(id):
			_rewards.append(["relic", id])


## The next reward, or a berry once they've run out.
func _reward(at: Vector2) -> void:
	if _rewards.is_empty():
		pickup("heal", "", at)
	else:
		var r: Array = _rewards.pop_front()
		pickup(r[0], r[1], at)


## A zone of lighting and ambience from here on, dimmer and warmer in later
## levels as the journey heads into the evening.
func _zone(preset: int) -> void:
	var z: Dictionary = Lighting.ZONES[preset].duplicate()
	var dusk := float(number - 1) / float(Game.LEVEL_COUNT - 1)
	z.x = _x if not _zones.is_empty() else -1000.0
	z.ambient = (z.ambient as Color).darkened(0.32 * dusk).lerp(Color(0.45, 0.35, 0.5), 0.15 * dusk)
	z.sun = float(z.sun) * (1.0 - 0.4 * dusk)
	z.sun_color = (z.sun_color as Color).lerp(Color(1.0, 0.55, 0.4), 0.6 * dusk)
	z.shade = minf(1.0, float(z.shade) + 0.25 * dusk)
	z.insects = minf(1.0, float(z.insects) + 0.5 * dusk)
	z.birds = float(z.birds) * (1.0 - 0.6 * dusk)
	_zones.append(z)


## Some mobs along a stretch of ground; tougher kinds join in later levels.
func _mobs(x0: float, x1: float, y: float, count: int) -> void:
	var kinds := ["slime", "slime", "hopper"]
	if number >= 3:
		kinds.append("spitter")
	if number >= 4:
		kinds.append("bat")
	if number >= 6:
		kinds.append("spitter")
		kinds.append("hopper")
	for i in count:
		var x := lerpf(x0, x1, (i + 0.5) / count) + rng.randf_range(-40.0, 40.0)
		match kinds[rng.randi() % kinds.size()]:
			"slime":
				slime(x, y)
			"hopper":
				hopper(x, y)
			"spitter":
				spitter(x, y)
			"bat":
				bat(x, y - rng.randf_range(180.0, 280.0))


## How many mobs a stretch this long gets.
func _crowd(length: float) -> int:
	return maxi(1, int(length / 700.0 * (1.0 + 0.18 * number)))


## Ground from here on at the current height, `length` long. A change of
## height since the last point makes a wall or a drop.
func _flat_ground(length: float) -> void:
	_point(Vector2(_x, _y))
	_point(Vector2(_x + length, _y))


func _point(p: Vector2) -> void:
	if _surface.is_empty() or _surface[-1] != p:
		_surface.append(p)


## Builds the ground so far, before a gap.
func _gap() -> void:
	if _surface.size() >= 2:
		ground(_surface)
	_surface = []


# --- Sections ---------------------------------------------------------------

func _start() -> void:
	var length := 1300.0
	_flat_ground(length)
	spawn_point = Vector2(120, _y - 30.0)
	var title: String = Game.LEVEL_NAMES[number - 1]
	sign_post(300, _y, "Level %d of %d\n%s" % [number, Game.LEVEL_COUNT, title])
	tree(560, _y, 380)
	tree(1150, _y, 330)
	grove(-150, length, _y)
	# Companions not in the party wait here, to swap in.
	var waiting := ["pip", "ivy", "bruno", "mossy"].filter(func(id: String) -> bool:
			return not Game.carry.get("party", []).has(id))
	for i in waiting.size():
		companion(waiting[i], 700.0 + i * 120.0, _y)
	_reward(Vector2(1220, _y - 44.0))
	_x += length


func _flat() -> void:
	var length := rng.randf_range(900.0, 1400.0)
	_flat_ground(length)
	for i in 2 + rng.randi() % 2:
		tree(_x + rng.randf_range(80.0, length - 80.0), _y, rng.randf_range(300.0, 480.0))
	grove(_x, _x + length, _y)
	_mobs(_x + 200.0, _x + length - 100.0, _y, _crowd(length))
	# An acorn on a high ledge.
	var lx := _x + length * 0.5
	ledge(lx, _y - 120.0, 120.0)
	acorn(Vector2(lx, _y - 155.0))
	if rng.randf() < 0.5:
		crate(_x + length * 0.3, _y - 20.0)
		crate(_x + length * 0.3 + 42.0, _y - 20.0)
	_reward(Vector2(_x + length - 90.0, _y - 44.0))
	_x += length


func _hills() -> void:
	_zone(HILLS)
	var pts: Array = [Vector2(_x, _y)]
	var x := _x
	var y := _y
	for i in 6:
		x += rng.randf_range(180.0, 260.0)
		y = clampf(y + rng.randf_range(-90.0, 90.0), -300.0, 560.0)
		pts.append(Vector2(x, y))
	x += 200.0
	pts.append(Vector2(x, y))
	for pt: Vector2 in pts:
		_point(pt)
	for i in 3:
		var p: Vector2 = pts[1 + i * 2]
		tree(p.x, p.y, rng.randf_range(300.0, 420.0))
	grove(_x, x, minf(_y, y), 200.0)
	_mobs(_x + 200.0, x - 100.0, maxf(_y, y), _crowd(x - _x))
	_reward(Vector2(x - 100.0, y - 44.0))
	if rng.randf() < 0.5:
		boulder(_x + 260.0, _y - 150.0)
	_x = x
	_y = y


## A pit of one-way ledges over deep water, with bats about.
func _ledges() -> void:
	var n := 4 + rng.randi() % 3
	var width := 170.0 + (n - 1) * 240.0 + 170.0
	_gap()
	water(_x, _x + width)
	var high := _y
	for i in n:
		var cx := _x + 170.0 + i * 240.0
		var ly := _y + rng.randf_range(-60.0, 10.0)
		high = minf(high, ly)
		ledge(cx, ly, rng.randf_range(160.0, 180.0))
	rock(_x + width * 0.5, high - 260.0, 140.0, 44.0)
	acorn(Vector2(_x + width * 0.5, high - 315.0))
	for i in 1 + number / 4:
		bat(_x + rng.randf_range(200.0, width - 200.0), _y - rng.randf_range(180.0, 260.0))
	if rng.randf() < 0.5:
		pickup("heal", "", Vector2(_x + 170.0 + 240.0, _y - 160.0))
	fireflies(_x + width * 0.5, _y - 100.0)
	_x += width
	_flat_ground(300.0)
	_x += 300.0


func _bridge() -> void:
	var span := rng.randf_range(380.0, 500.0)
	_flat_ground(200.0)
	_x += 200.0
	_gap()
	water(_x, _x + span)
	bridge(_x, _x + span, _y)
	_reward(Vector2(_x + span * 0.5, _y - 125.0))
	_x += span
	_flat_ground(500.0)
	tree(_x + 300.0, _y, 400.0)
	_mobs(_x + 150.0, _x + 450.0, _y, 1)
	_x += 500.0


## Floating islands over water, with rocks to swing from.
func _islands() -> void:
	_zone(SKY)
	var count := 3 + rng.randi() % 2
	_gap()
	var x := _x
	var top := _y
	for i in count:
		x += rng.randf_range(110.0, 160.0)
		top = clampf(top + rng.randf_range(-40.0, 40.0), -400.0, 560.0)
		var w := rng.randf_range(220.0, 300.0)
		island(x, x + w, top)
		if i == 1:
			_reward(Vector2(x + w * 0.6, top - 44.0))
		elif number >= 3 and rng.randf() < 0.5:
			slime(x + w * 0.6, top)
		x += w
	water(_x, x + 130.0)
	rock(_x + (x - _x) * 0.5, top - 300.0, 120.0, 40.0)
	acorn(Vector2(_x + (x - _x) * 0.5, top - 355.0))
	bat(_x + (x - _x) * 0.3, top - 250.0)
	_x = x + 130.0
	_y = top
	_zone(OPEN)
	_flat_ground(350.0)
	_x += 350.0


## A wall up to higher ground, with a ledge halfway to hop up on.
func _climb() -> void:
	var rise := rng.randf_range(160.0, 230.0)
	_flat_ground(400.0)
	_mobs(_x + 100.0, _x + 300.0, _y, 1)
	ledge(_x + 330.0, _y - rise * 0.5, 120.0)
	_x += 400.0
	_y -= rise
	_zone(CANYON)
	_flat_ground(500.0)
	tree(_x + 250.0, _y, 360.0)
	_reward(Vector2(_x + 420.0, _y - 44.0))
	_x += 500.0


## A drop to lower ground, and a secret alcove under the lip.
func _drop() -> void:
	var fall := rng.randf_range(200.0, 320.0)
	_flat_ground(300.0)
	_x += 300.0
	_y += fall
	_zone(FOREST)
	_flat_ground(900.0)
	solid(PackedVector2Array([Vector2(_x, _y - 110.0), Vector2(_x + 90.0, _y - 110.0), Vector2(_x + 90.0, _y - 90.0),
			Vector2(_x, _y - 90.0)]))
	acorn(Vector2(_x + 40.0, _y - 30.0))
	fireflies(_x + 300.0, _y - 120.0)
	shafts(_x + 450.0, _y - 900.0)
	for i in 3:
		tree(_x + 200.0 + i * 260.0, _y, rng.randf_range(380.0, 520.0))
	_mobs(_x + 250.0, _x + 850.0, _y, _crowd(900.0))
	_x += 900.0
	_zone(OPEN)


## A plate and a gated hut with an acorn inside: someone has to stay on the
## plate. A ledge helps over the hut.
func _gate() -> void:
	_zone(FOREST)
	_flat_ground(1100.0)
	sign_post(_x + 90.0, _y, "A plate opens the hut.\nPress F to leave your companion on it.",
			"A plate opens the hut.\nTap Stay to leave your companion on it.")
	var p := plate(_x + 230.0, _y)
	var hx := _x + 650.0
	solid(PackedVector2Array([Vector2(hx, _y - 160.0), Vector2(hx + 140.0, _y - 160.0), Vector2(hx + 140.0, _y),
			Vector2(hx + 122.0, _y), Vector2(hx + 122.0, _y - 82.0), Vector2(hx, _y - 82.0)]))
	gate(hx + 11.0, _y - 82.0, 82.0, [p])
	acorn(Vector2(hx + 65.0, _y - 18.0))
	ledge(hx - 80.0, _y - 95.0, 90.0)
	crate(_x + 420.0, _y - 20.0)
	fireflies(_x + 500.0, _y - 150.0)
	tree(_x + 950.0, _y, 460.0)
	_mobs(hx + 220.0, _x + 1050.0, _y, 1 + number / 4)
	_x += 1100.0


## A rock shelter with rubble across the doorway: one for Bruno.
func _rubble() -> void:
	_flat_ground(900.0)
	var sx := _x + 380.0
	solid(PackedVector2Array([Vector2(sx, _y - 100.0), Vector2(sx + 130.0, _y - 100.0), Vector2(sx + 130.0, _y),
			Vector2(sx + 110.0, _y), Vector2(sx + 110.0, _y - 75.0), Vector2(sx, _y - 75.0)]))
	rubble(sx + 17.0, _y, Vector2(34, 75))
	acorn(Vector2(sx + 65.0, _y - 25.0))
	_reward(Vector2(sx + 65.0, _y - 140.0))
	tree(_x + 150.0, _y, 340.0)
	tree(_x + 750.0, _y, 420.0)
	_mobs(_x + 600.0, _x + 850.0, _y, 1)
	_x += 900.0


## Dark woods, thick with trees, fireflies and spitters.
func _forest() -> void:
	_zone(FOREST)
	var length := rng.randf_range(1200.0, 1600.0)
	_flat_ground(length)
	var x := _x + 100.0
	while x < _x + length - 100.0:
		tree(x, _y, rng.randf_range(400.0, 560.0))
		x += rng.randf_range(220.0, 320.0)
	grove(_x, _x + length, _y, 110.0)
	for i in 3:
		fireflies(_x + length * (0.2 + i * 0.3), _y - 140.0)
	shafts(_x + length * 0.4, _y - 900.0)
	_mobs(_x + 200.0, _x + length - 100.0, _y, _crowd(length) + 1)
	if number >= 3:
		spitter(_x + length - 160.0, _y)
	_reward(Vector2(_x + length * 0.5, _y - 44.0))
	_x += length
	_zone(OPEN)


func _arena() -> void:
	_zone(OPEN)
	_flat_ground(600.0)
	checkpoint(_x + 80.0, _y)
	pickup("heal", "", Vector2(_x + 200.0, _y - 50.0))
	pickup("heal", "", Vector2(_x + 280.0, _y - 50.0))
	while not _rewards.is_empty():
		_reward(Vector2(_x + 360.0 + _rewards.size() * 60.0, _y - 50.0))
	_x += 600.0
	_zone(ARENA)
	var left := _x + 300.0
	var right := left + 1000.0 + 20.0 * number
	_point(Vector2(_x, _y))
	_point(Vector2(right + 400.0, _y))
	_gap()
	solid(_box(right, _y - 1800.0, 400.0, 1820.0))
	boss = BossScript.new()
	boss.set("tier", number)
	boss.set("arena_left", left)
	boss.set("arena_right", right)
	boss.position = Vector2((left + right) * 0.5 + 100.0, _y - 120.0)
	sign_post(_x + 160.0, _y, "Beware: %s\nlurks ahead." % BossScript.BOSSES[number - 1].title)
	for i in 3:
		tree(left + (right - left) * (0.15 + i * 0.35), _y, rng.randf_range(420.0, 560.0))
	grove(_x, right, _y, 140.0)
	fireflies(left + 150.0, _y - 120.0)
	fireflies(right - 150.0, _y - 140.0)
	add_child(boss)
	_x = right + 400.0
