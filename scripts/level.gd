class_name Level
extends Node2D
## Level 1, "Verdant Hollow", built in code: terrain, ledges, water, props,
## pickups, mobs, companions waiting to be recruited and the boss arena.
## The gear gets better the further right you go, and eight Golden Acorns
## are tucked away behind secrets that each want a particular companion
## (or some lateral thinking with crates and mushrooms).

const BOTTOM := 1800.0
const WATER_TOP := 1020.0

const SlimeScript := preload("res://scripts/mobs/slime.gd")
const HopperScript := preload("res://scripts/mobs/hopper.gd")
const BatScript := preload("res://scripts/mobs/bat.gd")
const SpitterScript := preload("res://scripts/mobs/spitter.gd")
const BossScript := preload("res://scripts/mobs/boss.gd")

var spawn_point := Vector2(120, 570)
var camera_limits := Rect2i(-200, -1500, 14300, 2650)
var recruitables: Array[Hero] = []
var boss: Mob


func build() -> void:
	Lighting.zones = Lighting.ZONES
	# Left boundary and a bedrock floor under the water for debris to land on.
	solid(_box(-700, -2200, 700, BOTTOM + 2200))
	solid(_box(-700, 1300, 15200, BOTTOM - 1300), false)

	_meadow()
	_hill_plateau()
	_ledge_pit()
	_forest()
	_canyon()
	_sky_islands()
	_arena()
	_atmosphere()


# --- Sections ---------------------------------------------------------------

func _meadow() -> void:
	ground([Vector2(0, 600), Vector2(1900, 600)])
	for t: Array in [[260, 380], [700, 300], [1180, 430], [1650, 340]]:
		tree(t[0], 600, t[1])
	sign_post(150, 600, "Move: A/D or Left/Right\nJump: Space, W, Z or K",
			"Move: slide a thumb on the left.\nJump: the big Jump button.")
	sign_post(330, 600, "Attack: J, X or click.\nWith a mouse, you aim at the cursor.",
			"Hit: tap the Hit button.\nDrag it to aim.")
	pickup("weapon", "stick", Vector2(430, 560))
	# A mossy log with a tunnel under it that only someone small fits through.
	solid(PackedVector2Array([Vector2(520, 520), Vector2(545, 500), Vector2(640, 500), Vector2(662, 522),
			Vector2(655, 568), Vector2(525, 568)]))
	acorn(Vector2(590, 584))
	crate(760, 580)
	crate(802, 580)
	crate(781, 540)
	sign_post(930, 600, "Companions wait around the level.\nWalk up and press E to recruit one.\nTab switches who you play as.",
			"Companions wait around the level.\nWalk up and tap Use to recruit one.\nSwap switches who you play as.")
	companion("pip", 1100, 600)
	sign_post(1240, 600, "Team boost! Jump again while\nabove your companion's head.")
	ledge(1310, 375, 110)
	acorn(Vector2(1310, 340))
	slime(1450, 600)
	pickup("relic", "captain_whistle", Vector2(1720, 556))
	sign_post(1580, 600, "Run on flat ground to build speed.\nSprint into a wall to run up it!")


func _hill_plateau() -> void:
	ground([Vector2(1900, 240), Vector2(2350, 240), Vector2(2550, 190), Vector2(2750, 160), Vector2(2950, 200),
			Vector2(3150, 240), Vector2(3650, 240), Vector2(3850, 210), Vector2(4300, 210)])
	checkpoint(2020, 240)
	tree(2140, 240, 360)
	# A mossy overhang to teach Ivy's swing.
	rock(2420, 20, 170, 50)
	sign_post(2260, 240, "Ivy the vine: jump, then jump again\nin mid-air to latch on and swing.")
	companion("ivy", 2330, 240)
	pickup("weapon", "slingshot", Vector2(2620, 140))
	boulder(2760, 110)
	slime(2450, 240)
	pickup("armour", "bark", Vector2(2950, 150))
	tree(3080, 230, 300)
	seesaw(3300, 240)
	pickup("relic", "swift_feather", Vector2(3180, 196))
	hopper(3540, 240)
	tree(3760, 220, 400)
	companion("bruno", 3700, 240)
	sign_post(3850, 210, "Cracked rocks! Bruno's Ground Pound\n(right-click) can smash them.",
			"Cracked rocks! Bruno's Ground Pound\n(Skill) can smash them.")
	# A rock shelter with rubble across its doorway.
	solid(PackedVector2Array([Vector2(3980, 110), Vector2(4110, 110), Vector2(4110, 210), Vector2(4090, 210),
			Vector2(4090, 135), Vector2(3980, 135)]))
	rubble(3997, 210, Vector2(34, 75))
	acorn(Vector2(4045, 185))
	sign_post(4190, 210, "Ledges: jump up through them.\nDown + Jump drops back down.",
			"Ledges: jump up through them.\nStick down + Jump drops back down.")
	pickup("flight", "1", Vector2(4255, 160))


func _ledge_pit() -> void:
	water(4300, 5650)
	for l: Array in [[4480, 300, 150], [4720, 230, 140], [4980, 310, 160], [5230, 240, 140], [5470, 300, 160]]:
		ledge(l[0], l[1], l[2])
	rock(4700, -10, 120, 40)
	rock(5150, 0, 140, 46)
	acorn(Vector2(5150, -55))
	pickup("heal", "", Vector2(4980, 140))
	bat(4760, 90)
	bat(5260, 100)


func _forest() -> void:
	ground([Vector2(5650, 300), Vector2(6000, 300), Vector2(6150, 270), Vector2(6300, 300), Vector2(6450, 300)])
	water(6450, 6850)
	bridge(6450, 6850, 300)
	pickup("relic", "thorn_sap", Vector2(6650, 175))
	ground([Vector2(6850, 300), Vector2(7100, 300), Vector2(7250, 260), Vector2(7450, 260), Vector2(7600, 300), Vector2(8000, 300)])
	checkpoint(5760, 300)
	for t: Array in [[5900, 460], [6250, 380], [6950, 420], [7350, 500], [7800, 380]]:
		tree(t[0], 300 if t[0] != 7350 else 260, t[1])
	pickup("weapon", "leaf_blade", Vector2(6150, 220))
	slime(6100, 300)
	crate(6230, 280)
	# Plate and gated hut: someone (or something) has to hold the plate down.
	sign_post(6300, 300, "Press F to tell your companion to wait.\nLeave them on the plate!",
			"Tap Stay to tell your companion to wait.\nLeave them on the plate!")
	var p := plate(6380, 300)
	solid(PackedVector2Array([Vector2(6900, 140), Vector2(7040, 140), Vector2(7040, 300), Vector2(7022, 300),
			Vector2(7022, 218), Vector2(6900, 218)]))
	gate(6911, 218, 82, [p])
	acorn(Vector2(6965, 282))
	spitter(7150, 300)
	hopper(7450, 260)
	spitter(7720, 300)
	pickup("flight", "2", Vector2(7880, 250))
	sign_post(7950, 300, "A long way across!\nGlide, double jump, or swing.")
	# The wide gap, with a couple of rocks to swing from.
	water(8000, 9000)
	rock(8320, 20, 110, 40)
	rock(8680, 60, 110, 40)


func _canyon() -> void:
	ground([Vector2(9000, 520), Vector2(9780, 520)])
	checkpoint(9090, 520)
	tree(9060, 520, 420)
	island(9130, 9280, 170)
	acorn(Vector2(9205, 130))
	companion("mossy", 9330, 520)
	sign_post(9200, 520, "Mossy grows bounce mushrooms.\nRight-click where you want one.",
			"Mossy grows bounce mushrooms.\nDrag Skill to aim where one goes.")
	slime(9450, 520)
	pickup("relic", "stone_heart", Vector2(9715, 476))
	sign_post(9480, 520, "Chimney! Jump from wall to wall\nto climb it.")
	# A hanging rock column and the canyon wall make a chimney to climb.
	solid(PackedVector2Array([Vector2(9560, -350), Vector2(9625, -350), Vector2(9620, 120), Vector2(9628, 400),
			Vector2(9590, 410), Vector2(9556, 390), Vector2(9562, 100)]))
	ground([Vector2(9780, -350), Vector2(10600, -350)])
	checkpoint(9830, -350)
	tree(10420, -350, 340)
	pickup("armour", "shell", Vector2(10120, -400))
	# Heavy plate: Bruno alone, or a companion plus both crates.
	var heavy := plate(9950, -350, 3.0)
	crate(10010, -370)
	crate(10055, -370)
	sign_post(10100, -350, "HEAVY plate. Bruno could do it...\nor pile on the crates.")
	solid(PackedVector2Array([Vector2(10200, -510), Vector2(10340, -510), Vector2(10340, -350), Vector2(10322, -350),
			Vector2(10322, -432), Vector2(10200, -432)]))
	gate(10211, -432, 82, [heavy])
	acorn(Vector2(10265, -372))
	hopper(10160, -350)
	pickup("flight", "3", Vector2(10500, -400))


func _sky_islands() -> void:
	water(10600, 12400)
	island(10950, 11180, -450)
	island(11560, 11800, -560)
	island(12180, 12420, -470)
	pickup("weapon", "seed_cannon", Vector2(11680, -610))
	pickup("armour", "crystal", Vector2(12300, -520))
	pickup("heal", "", Vector2(11060, -490))
	pickup("relic", "glow_spores", Vector2(11130, -496))
	slime(11640, -560)
	bat(11350, -700)
	bat(11980, -680)
	rock(11380, -760, 120, 40)
	acorn(Vector2(11380, -820))


func _arena() -> void:
	ground([Vector2(12400, 300), Vector2(14300, 300)])
	solid(_box(13900, -1500, 400, 1820))
	checkpoint(12480, 300)
	pickup("weapon", "thorn_hammer", Vector2(12600, 250))
	pickup("heal", "", Vector2(12680, 250))
	sign_post(12760, 300, "Beware: the Bramble King\nlurks ahead.")
	for t: Array in [[13000, 480], [13450, 560], [13800, 420]]:
		tree(t[0], 300, t[1])
	boss = BossScript.new()
	boss.position = Vector2(13500, 300 - 48)
	boss.set("arena_left", 12900.0)
	boss.set("arena_right", 13900.0)
	add_child(boss)


## Hazy groves behind the action, fireflies in the dark places and shafts of
## sunlight through the canopy.
func _atmosphere() -> void:
	grove(-150, 1900, 600)
	grove(1950, 4300, 240, 200.0)
	grove(5650, 6450, 300, 110.0)
	grove(6850, 8000, 300, 110.0)
	grove(9000, 9780, 520, 150.0)
	grove(9800, 10600, -350, 180.0)
	grove(12400, 13900, 300, 140.0)
	for t: Array in [[5760, 300, 520], [6080, 300, 420], [7180, 300, 560], [7620, 300, 470], [9700, 520, 300]]:
		tree(t[0], t[1], t[2])
	for f: Array in [[4900, 200], [5900, 180], [6400, 200], [6700, 150], [7300, 150], [7850, 200],
			[9300, 420], [9700, 300], [10300, -450], [13050, 180], [13550, 160], [12700, 200]]:
		fireflies(f[0], f[1])
	for s: Array in [[5850, -320], [6640, -280], [7450, -330], [9380, -60]]:
		shafts(s[0], s[1])


# --- Builders ---------------------------------------------------------------

## A static terrain polygon. The terrain shader paints its soil, stones and
## moss; its light occluder casts the sun's shadows and feeds the distance
## field the shader reads; TerrainArt grows plants on it.
func solid(points: PackedVector2Array, dressed := true) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = Game.L_TERRAIN
	body.collision_mask = 0
	var cp := CollisionPolygon2D.new()
	cp.polygon = points
	body.add_child(cp)
	var poly := Polygon2D.new()
	poly.polygon = points
	poly.material = Art.terrain_material()
	poly.light_mask = Art.LIGHT_TERRAIN
	poly.z_index = -1
	body.add_child(poly)
	var occ := LightOccluder2D.new()
	var op := OccluderPolygon2D.new()
	op.polygon = points
	occ.occluder = op
	occ.sdf_collision = true
	body.add_child(occ)
	if dressed:
		var decor := TerrainArt.new()
		decor.polygon = points
		body.add_child(decor)
	add_child(body)
	return body


## Ground from a list of surface points, filled down to the bottom.
func ground(surface: Array) -> StaticBody2D:
	var pts := PackedVector2Array(surface)
	pts.append(Vector2(surface[-1].x, BOTTOM))
	pts.append(Vector2(surface[0].x, BOTTOM))
	return solid(pts)


## A floating island with a tapered, vine-hung underside.
func island(x0: float, x1: float, top: float) -> void:
	var cx := (x0 + x1) * 0.5
	var w := x1 - x0
	solid(PackedVector2Array([Vector2(x0, top), Vector2(x0 + w * 0.3, top - 6), Vector2(x1 - w * 0.25, top - 4), Vector2(x1, top),
			Vector2(x1 - 14, top + 50), Vector2(cx + w * 0.2, top + 120), Vector2(cx + 10, top + 190),
			Vector2(cx - w * 0.15, top + 130), Vector2(x0 + 12, top + 45)]))
	tree(cx - w * 0.15, top, 220)


## A small mossy rock hanging in the air: something for Ivy to swing from.
func rock(cx: float, cy: float, w: float, h: float) -> void:
	var hw := w * 0.5
	solid(PackedVector2Array([Vector2(cx - hw, cy), Vector2(cx - hw * 0.4, cy - h * 0.45), Vector2(cx + hw * 0.5, cy - h * 0.4),
			Vector2(cx + hw, cy + h * 0.05), Vector2(cx + hw * 0.6, cy + h * 0.6), Vector2(cx - hw * 0.5, cy + h * 0.55)]))


func acorn(at: Vector2) -> void:
	pickup("acorn", "", at)
	Game.acorn_total += 1


func plate(x: float, ground_y: float, required := 1.0) -> Plate:
	var p := Plate.new()
	p.position = Vector2(x, ground_y)
	p.required = required
	add_child(p)
	return p


## A gate hanging from `top`, `height` tall, opened by all of `plates`.
func gate(x: float, top: float, height: float, plates: Array) -> void:
	var g := Gate.new()
	g.size = Vector2(20, height)
	g.position = Vector2(x, top + height * 0.5)
	for p: Plate in plates:
		g.plates.append(p)
	add_child(g)


func rubble(x: float, ground_y: float, size: Vector2) -> void:
	var r := Rubble.new()
	r.size = size
	r.position = Vector2(x, ground_y - size.y * 0.5)
	add_child(r)


func ledge(cx: float, y: float, width: float) -> void:
	var l := Ledge.new()
	l.width = width
	l.position = Vector2(cx, y)
	add_child(l)


func water(x0: float, x1: float) -> void:
	var w := Water.new()
	w.rect = Rect2(x0, WATER_TOP, x1 - x0, 1300.0 - WATER_TOP)
	add_child(w)


func tree(x: float, ground_y: float, height: float, haze := 0.0) -> void:
	var t := DecorTree.new()
	t.position = Vector2(x, ground_y)
	t.height = height
	t.haze = haze
	var shade := Lighting.shade_at(x)
	t.palette = Flora.LEAVES_DEEP if shade > 0.5 else Flora.LEAVES
	if shade < 0.3 and int(x) % 7 == 3:
		t.palette = Flora.LEAVES_AUTUMN
	add_child(t)


## Hazy trees further back, filling out a stretch of ground.
func grove(x0: float, x1: float, ground_y: float, spacing := 170.0) -> void:
	var x := x0
	var i := 0
	while x < x1:
		tree(x, ground_y + 6.0, 300.0 + float((i * 137) % 260), 0.35 + 0.1 * (i % 2))
		x += spacing * (0.7 + 0.6 * float((i * 61) % 10) / 10.0)
		i += 1


func fireflies(x: float, y: float, radius := 120.0) -> void:
	var f := Fireflies.new()
	f.position = Vector2(x, y)
	f.radius = radius
	add_child(f)


func shafts(x: float, top: float, height := 600.0) -> void:
	var s := LightShafts.new()
	s.position = Vector2(x, top)
	s.height = height
	add_child(s)


## `touch_text` is the sign's wording for the touch controls, if it differs.
func sign_post(x: float, ground_y: float, text: String, touch_text := "") -> void:
	var s := SignPost.new()
	s.position = Vector2(x, ground_y)
	s.text = text
	s.touch_text = touch_text
	add_child(s)


func checkpoint(x: float, ground_y: float) -> void:
	var c := Checkpoint.new()
	c.position = Vector2(x, ground_y)
	add_child(c)


func pickup(kind: String, id: String, at: Vector2) -> void:
	add_child(Pickup.make(kind, id, at))


func companion(id: String, x: float, ground_y: float) -> Hero:
	var h: Hero = Vine.new() if id == "ivy" else Hero.new()
	h.setup(id)
	h.mode = Hero.Mode.IDLE
	h.facing = -1
	h.position = Vector2(x, ground_y - h.size.y * 0.5 - 1.0)
	add_child(h)
	recruitables.append(h)
	return h


func crate(x: float, y: float) -> Prop:
	var p := Prop.new()
	p.size = Vector2(40, 40)
	p.position = Vector2(x, y)
	add_child(p)
	return p


func boulder(x: float, y: float) -> void:
	var p := Prop.new()
	p.style = "boulder"
	p.size = Vector2(72, 72)
	p.position = Vector2(x, y)
	add_child(p)


## A plank on a pivot, with a crate sat on one end.
func seesaw(x: float, ground_y: float) -> void:
	var pivot := StaticBody2D.new()
	pivot.position = Vector2(x, ground_y - 22)
	pivot.collision_layer = Game.L_TERRAIN
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 6.0
	cs.shape = c
	pivot.add_child(cs)
	var stand := Polygon2D.new()
	stand.polygon = PackedVector2Array([Vector2(0, -4), Vector2(20, 22), Vector2(-20, 22)])
	stand.color = Color(0.45, 0.45, 0.42)
	pivot.add_child(stand)
	add_child(pivot)
	var plank := Prop.new()
	plank.style = "plank"
	plank.size = Vector2(280, 14)
	plank.position = pivot.position + Vector2(0, -10)
	add_child(plank)
	var pin := PinJoint2D.new()
	pin.position = pivot.position
	add_child(pin)
	pin.node_a = pin.get_path_to(pivot)
	pin.node_b = pin.get_path_to(plank)
	crate(x - 110, ground_y - 70)


## A rope bridge of pinned planks hung between two anchors.
func bridge(x0: float, x1: float, y: float) -> void:
	var count := int((x1 - x0) / 40.0)
	var plank_w := (x1 - x0) / count
	var prev: PhysicsBody2D = _anchor(Vector2(x0, y))
	for i in count:
		var p := Prop.new()
		p.style = "plank"
		p.size = Vector2(plank_w - 4.0, 12)
		p.position = Vector2(x0 + plank_w * (i + 0.5), y + 6.0)
		add_child(p)
		_pin(prev, p, Vector2(x0 + plank_w * i, y + 6.0))
		prev = p
	_pin(prev, _anchor(Vector2(x1, y)), Vector2(x1, y + 6.0))


func _anchor(at: Vector2) -> StaticBody2D:
	var a := StaticBody2D.new()
	a.position = at
	a.collision_layer = 0
	add_child(a)
	return a


func _pin(a: Node2D, b: Node2D, at: Vector2) -> void:
	var pin := PinJoint2D.new()
	pin.position = at
	pin.softness = 0.2
	add_child(pin)
	pin.node_a = pin.get_path_to(a)
	pin.node_b = pin.get_path_to(b)


func _box(x: float, y: float, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)])


func _spawn_mob(script: GDScript, x: float, ground_y: float) -> Mob:
	var m: Mob = script.new()
	add_child(m)
	m.position = Vector2(x, ground_y - m.size.y * 0.5 - 1.0)
	return m


func slime(x: float, y: float) -> void:
	_spawn_mob(SlimeScript, x, y)


func hopper(x: float, y: float) -> void:
	_spawn_mob(HopperScript, x, y)


func spitter(x: float, y: float) -> void:
	_spawn_mob(SpitterScript, x, y)


func bat(x: float, y: float) -> void:
	var m: Mob = BatScript.new()
	m.position = Vector2(x, y)
	add_child(m)
