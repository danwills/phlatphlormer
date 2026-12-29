class_name Pickup
extends Area2D
## Something floating in the level for a hero to grab: a weapon, armour, a
## flight upgrade or a healing berry. Gear is only taken if it's better than
## what that hero already has.

var kind := "weapon"  # weapon | armour | flight | heal | acorn | relic
var item_id := ""
var dropped := false

var _t := 0.0
var _ignore := 0.0
var _nag := 0.0
var _pull: Node2D
var _light: PointLight2D


static func make(kind_: String, id: String, at: Vector2) -> Pickup:
	var p := Pickup.new()
	p.kind = kind_
	p.item_id = id
	p.position = at
	return p


## Puts down an item a hero just swapped out.
static func drop(kind_: String, id: String, at: Vector2) -> void:
	var p := make(kind_, id, at + Vector2(0, -24))
	p.dropped = true
	p._ignore = 1.0
	Game.world.add_child.call_deferred(p)


func _ready() -> void:
	z_index = 1
	collision_layer = Game.L_ITEMS
	collision_mask = Game.L_HEROES
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 20.0
	cs.shape = c
	add_child(cs)
	_t = randf() * 6.0
	# Pickups shine: unaffected by the gloom, and lighting things around them.
	material = Art.unshaded()
	var special := kind == "acorn" or kind == "relic"
	_light = Art.light(glow_color(), 190.0 if special else 150.0, 1.1 if kind == "relic" else 0.9, special)
	add_child(_light)


func glow_color() -> Color:
	match kind:
		"weapon":
			return Color(1.0, 0.92, 0.7)
		"armour":
			return (Game.ARMOURS[item_id].color as Color).lerp(Color.WHITE, 0.3)
		"flight":
			return Color(0.65, 0.85, 1.0)
		"acorn":
			return Color(1.0, 0.8, 0.3)
		"relic":
			return Game.RELICS[item_id].color
	return Color(1.0, 0.5, 0.6)


func _physics_process(delta: float) -> void:
	_t += delta
	_ignore -= delta
	_nag -= delta
	if is_instance_valid(_pull):
		global_position = global_position.move_toward(_pull.global_position, 700.0 * delta)
	if not Game.near_camera(global_position, 200.0):
		return
	_light.energy = 0.8 + 0.2 * sin(_t * 4.0)
	_light.position.y = sin(_t * 2.5) * 4.0
	queue_redraw()
	if _ignore > 0.0:
		return
	for body in get_overlapping_bodies():
		var h := body as Hero
		if h and not h.dead and _offer(h):
			Game.burst(global_position, Color(1, 1, 0.7), 14, 160.0)
			queue_free()
			return


## Ivy's tendril drags the item over to her.
func pull_to(who: Node2D) -> void:
	_pull = who
	_ignore = 0.0


func title() -> String:
	match kind:
		"weapon":
			return Game.WEAPONS[item_id].name
		"armour":
			return Game.ARMOURS[item_id].name
		"flight":
			return Game.FLIGHT[int(item_id)].name
		"acorn":
			return "Golden Acorn"
		"relic":
			return Game.RELICS[item_id].name
	return "Berry"


func _offer(h: Hero) -> bool:
	match kind:
		"weapon", "armour":
			if h.try_equip(kind, item_id):
				Game.power_up.emit("%s: %s" % [h.display_name, title()], _gear_text(), glow_color(), kind, item_id)
				Audio.ui("pickup")
				return true
			if h.mode == Hero.Mode.CONTROLLED and not dropped and _nag <= 0.0:
				_nag = 4.0
				Audio.ui("deny")
				Game.say("%s already has better gear than the %s" % [h.display_name, title()])
		"flight":
			var lvl := int(item_id)
			if Game.flight_level < lvl:
				Game.flight_level = lvl
				Game.power_up.emit("Flight: " + title(), Game.FLIGHT[lvl].hint + " (Everyone in the party can.)", glow_color(), kind, item_id)
				Audio.ui("flight")
				return true
		"heal":
			if h.hp < h.max_hp:
				h.heal(45.0)
				return true
		"acorn":
			Game.acorns += 1
			Game.say("Golden Acorn! %d of %d found" % [Game.acorns, Game.acorn_total])
			h.bubble("Ooh, shiny!")
			Audio.ui("acorn")
			Game.burst(global_position, Color(1.0, 0.85, 0.3), 24, 220.0, 0.8, 5.0)
			return true
		"relic":
			var r: Dictionary = Game.RELICS[item_id]
			Game.relics[item_id] = true
			var owner_name: String = Game.HEROES[r.hero].name
			var note := "" if _in_party(r.hero) else "  (Recruit %s to use it.)" % owner_name
			Game.power_up.emit("Relic for %s: %s" % [owner_name, r.name], String(r.effect) + note, r.color, kind, item_id)
			Game.burst(global_position, r.color, 30, 260.0, 0.9, 5.0)
			Audio.ui("relic")
			for member in Game.party:
				if member.hero_id == r.hero:
					member.bubble("I feel stronger!")
			return true
	return false


func _in_party(hero_id: String) -> bool:
	for member in Game.party:
		if member.hero_id == hero_id:
			return true
	return false


func _gear_text() -> String:
	if kind == "weapon":
		var w: Dictionary = Game.WEAPONS[item_id]
		var extra := "ranged, %d shot%s" % [w.get("shots", 1), "s" if int(w.get("shots", 1)) > 1 else ""] if w.kind == "ranged" else "melee"
		return "Damage %d, %s. Tier %d of 5." % [int(w.damage), extra, int(w.tier)]
	var a: Dictionary = Game.ARMOURS[item_id]
	return "Takes %d%% less damage, +%d max health. Tier %d of 3." % [int(float(a.reduction) * 100.0), int(a.hp), int(a.tier)]


func _draw() -> void:
	var bob := sin(_t * 2.5) * 4.0
	var c := Vector2(0, bob)
	var g := glow_color()
	draw_circle(c, 26.0, Color(g, 0.1 + 0.05 * sin(_t * 4.0)))
	draw_circle(c, 17.0, Color(g.lerp(Color.WHITE, 0.5), 0.16))
	if kind == "relic":
		for i in 6:
			var a := _t * 1.5 + i * TAU / 6.0
			draw_circle(c + Vector2.from_angle(a) * 22.0, 1.8, Color(g, 0.8))
	draw_icon(self, kind, item_id, c, 1.0)
	var font := ThemeDB.fallback_font
	var label := title()
	draw_string_outline(font, c + Vector2(-110, -32), label, HORIZONTAL_ALIGNMENT_CENTER, 220, 15, 4, Color(0, 0, 0, 0.6))
	draw_string(font, c + Vector2(-110, -32), label, HORIZONTAL_ALIGNMENT_CENTER, 220, 15, Color(1, 1, 0.85))


## Draws an item's icon centred on `c` onto any canvas item (the HUD uses it
## too).
static func draw_icon(ci: CanvasItem, kind_: String, id: String, c: Vector2, s := 1.0) -> void:
	var ink := Hero.INK
	match kind_:
		"weapon":
			var w: Dictionary = Game.WEAPONS[id]
			if w.kind == "melee":
				var a := c + Vector2(-10, 10) * s
				var b := c + Vector2(10, -12) * s
				if id == "leaf_blade":
					ci.draw_colored_polygon(PackedVector2Array([a, b + Vector2(-5, 3) * s, b, b + Vector2(-2, 6) * s]), w.color)
					ci.draw_line(a, a + Vector2(5, -5) * s, Color(0.4, 0.28, 0.15), 4.0 * s)
				else:
					ci.draw_line(a, b, Color(w.color).darkened(0.4), (float(w.width) + 2.0) * s)
					ci.draw_line(a, b, w.color, float(w.width) * s)
				if w.get("head", false):
					ci.draw_rect(Rect2(b - Vector2(8, 6) * s, Vector2(16, 12) * s), Color(0.45, 0.45, 0.5))
					ci.draw_rect(Rect2(b - Vector2(8, 6) * s, Vector2(16, 12) * s), ink, false, 1.5)
					for k in 3:
						ci.draw_line(b + Vector2(-6 + k * 6, -6) * s, b + Vector2(-6 + k * 6, -10) * s, Color(0.3, 0.5, 0.25), 2.0)
			else:
				ci.draw_rect(Rect2(c - Vector2(11, 5) * s, Vector2(22, 10) * s), w.color)
				ci.draw_rect(Rect2(c - Vector2(11, 5) * s, Vector2(22, 10) * s), ink, false, 1.5)
				ci.draw_circle(c + Vector2(13, 0) * s, 3.0 * s, Color(w.color).lightened(0.4))
				if int(w.get("shots", 1)) > 1:
					for k in 3:
						ci.draw_circle(c + Vector2(-6 + k * 6, -9) * s, 2.0 * s, Color(1.0, 0.85, 0.3))
		"armour":
			var ac: Color = Game.ARMOURS[id].color
			var shield := PackedVector2Array([c + Vector2(-11, -11) * s, c + Vector2(11, -11) * s, c + Vector2(11, 2) * s, c + Vector2(0, 13) * s, c + Vector2(-11, 2) * s])
			ci.draw_colored_polygon(shield, ac)
			ci.draw_colored_polygon(PackedVector2Array([shield[0], c + Vector2(0, -11) * s, c + Vector2(0, 13) * s, shield[4]]), ac.lightened(0.18))
			shield.append(shield[0])
			ci.draw_polyline(shield, ac.darkened(0.55), 2.0)
		"flight":
			var lvl := int(id)
			if lvl >= 3:
				ci.draw_rect(Rect2(c - Vector2(7, 10) * s, Vector2(14, 18) * s), Color(0.55, 0.55, 0.6))
				ci.draw_rect(Rect2(c - Vector2(7, 10) * s, Vector2(14, 18) * s), ink, false, 1.5)
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-5, 8) * s, c + Vector2(5, 8) * s, c + Vector2(0, 17) * s]), Color(1.0, 0.6, 0.2))
			elif lvl == 2:
				ci.draw_arc(c + Vector2(0, 6) * s, 14.0 * s, PI + 0.35, TAU - 0.35, 12, Color(0.35, 0.75, 0.3), 6.0 * s)
				ci.draw_line(c + Vector2(0, -8) * s, c + Vector2(0, 8) * s, Color(0.35, 0.25, 0.12), 2.0 * s)
			else:
				for side: float in [-1.0, 1.0]:
					var wing := PackedVector2Array([c, c + Vector2(side * 16, -10) * s, c + Vector2(side * 13, 2) * s, c + Vector2(side * 6, 6) * s])
					ci.draw_colored_polygon(wing, Color(1, 1, 1))
					wing.append(wing[0])
					ci.draw_polyline(wing, Color(0.5, 0.6, 0.8), 1.5)
		"acorn":
			var gold := Color(1.0, 0.8, 0.25)
			ci.draw_circle(c + Vector2(0, 4) * s, 10.0 * s, gold)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-8, 8) * s, c + Vector2(8, 8) * s, c + Vector2(0, 18) * s]), gold)
			ci.draw_circle(c + Vector2(-3, 2) * s, 3.0 * s, Color(1, 0.95, 0.7))
			ci.draw_rect(Rect2(c + Vector2(-12, -8) * s, Vector2(24, 8) * s), Color(0.6, 0.42, 0.2))
			ci.draw_line(c + Vector2(0, -8) * s, c + Vector2(3, -14) * s, Color(0.45, 0.3, 0.15), 3.0 * s)
		"relic":
			var r: Dictionary = Game.RELICS[id]
			var col: Color = r.color
			var gem := PackedVector2Array([c + Vector2(0, -13) * s, c + Vector2(11, -3) * s, c + Vector2(0, 13) * s, c + Vector2(-11, -3) * s])
			ci.draw_colored_polygon(gem, col)
			ci.draw_colored_polygon(PackedVector2Array([gem[0], gem[1], c + Vector2(0, -1) * s]), col.lightened(0.45))
			ci.draw_colored_polygon(PackedVector2Array([gem[2], gem[3], c + Vector2(0, -1) * s]), col.darkened(0.3))
			gem.append(gem[0])
			ci.draw_polyline(gem, col.darkened(0.6), 1.5)
			# A badge with the hero it's for.
			var hc: Color = Game.HEROES[r.hero].color
			var badge := c + Vector2(10, 9) * s
			ci.draw_rect(Rect2(badge - Vector2(6, 6) * s, Vector2(12, 12) * s), hc)
			ci.draw_rect(Rect2(badge - Vector2(6, 6) * s, Vector2(12, 12) * s), hc.darkened(0.6), false, 1.5)
			ci.draw_circle(badge + Vector2(-2.5, -1) * s, 1.4 * s, ink)
			ci.draw_circle(badge + Vector2(2.5, -1) * s, 1.4 * s, ink)
		"heal":
			ci.draw_circle(c + Vector2(-4, 2) * s, 7.0 * s, Color(0.85, 0.2, 0.3))
			ci.draw_circle(c + Vector2(5, 3) * s, 6.0 * s, Color(0.75, 0.15, 0.25))
			ci.draw_circle(c + Vector2(-6, 0) * s, 2.0 * s, Color(1, 0.7, 0.7))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -4) * s, c + Vector2(8, -12) * s, c + Vector2(3, -2) * s]), Color(0.35, 0.7, 0.3))
