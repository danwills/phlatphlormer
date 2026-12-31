class_name Hud
extends Control
## Party panel, flight and sprint meters, the power-ups panel, pickup
## announcements, messages, boss health bar and the controls cheat sheet.

const HELP := [
	"Move  A/D or Left/Right        Jump  Space / W / Z   (hold: glide or jetpack)",
	"Attack  J / X / left-click (aims at the cursor)     Drop through a ledge  Down + Jump",
	"Ability  right-click / Shift   (as Boxy: your companion uses theirs at the cursor)",
	"Recruit  E     Play as the other one  Tab / Q     Companion wait/follow  F",
	"Team boost: jump while above your companion's head",
	"Ivy: jump in mid-air to swing (Up arrow / wheel reels), jump lets go",
	"Restart level  R     Next level (after the boss)  Enter     Pause  Esc     Half resolution  F2     Full screen  F11     Sound  M     Hide this  F1",
]
const TOUCH_HELP := [
	"Move: slide a thumb on the left half     Hold Jump to glide or fly",
	"Hit: tap or hold     Skill: tap, or drag to aim and let go",
	"Use: recruit     Swap: play as them     Stay: tell them to wait",
	"II: pause menu, with restart, sound and this help",
]

var show_help := true:
	set(v):
		show_help = v
		if _help:
			_help.visible = v
			_help.modulate.a = 1.0
			_help_pinned = true
var _messages: Array[Dictionary] = []
var _help: Label
var _help_age := 0.0
var _help_pinned := false
var _banner := {}
var _help_touch := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.message_posted.connect(_on_message)
	Game.power_up.connect(_on_power_up)
	# A Label caches its text, unlike draw_string every frame.
	_help = Label.new()
	_help.text = "\n".join(HELP)
	_help.add_theme_font_size_override("font_size", 13)
	_help.add_theme_constant_override("outline_size", 4)
	_help.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	_help.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	_help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_help.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_help.position.x = 16.0
	_help.offset_bottom = -10.0
	add_child(_help)


func _on_power_up(title: String, text: String, color: Color, kind: String, id: String) -> void:
	_banner = {title = title, text = text, color = color, kind = kind, id = id, t = 0.0}


func _on_message(text: String) -> void:
	_messages.append({text = text, t = 4.0})
	Audio.ui("tick")
	if _messages.size() > 4:
		_messages.pop_front()


func _process(delta: float) -> void:
	var vs := get_viewport_rect().size
	if size != vs:
		size = vs
	if _help_touch != Game.touch:
		_help_touch = Game.touch
		_help.text = "\n".join(TOUCH_HELP if Game.touch else HELP)
	# The cheat sheet fades out after a while unless F1 brought it back.
	_help_age += delta
	if show_help and not _help_pinned and _help_age > 30.0:
		_help.modulate.a = maxf(0.0, 1.0 - (_help_age - 30.0) / 2.0)
		if _help.modulate.a <= 0.0:
			show_help = false
	if not _banner.is_empty():
		_banner.t += delta
		if _banner.t > 5.0:
			_banner = {}
	for m in _messages:
		m.t -= delta
	_messages = _messages.filter(func(m: Dictionary) -> bool: return m.t > 0.0)
	queue_redraw()


func _draw() -> void:
	var view := get_viewport_rect().size
	var y := 14.0
	for h in Game.party:
		_party_row(h, Vector2(14, y))
		y += 66.0

	var me := Game.controlled
	_text(Vector2(18, y + 12.0), "Flight: %s" % Game.FLIGHT[Game.flight_level].name, 13, Color(0.9, 0.95, 1.0))
	if me and Game.flight_level >= 3:
		_bar(Rect2(110, y + 3.0, 100, 8), me.fuel / Hero.FUEL_MAX, Color(1.0, 0.65, 0.2))
	if me:
		_text(Vector2(18, y + 30.0), "Sprint", 13, Color(0.9, 0.95, 1.0))
		_bar(Rect2(110, y + 21.0, 100, 8), me.momentum, Color(0.5, 0.85, 1.0).lerp(Color(1, 1, 1), me.momentum))
		var other := Game.partner_of(me)
		if other:
			_text(Vector2(18, y + 50.0), ("Swap: play as %s     %s" if Game.touch else "Tab: play as %s     F: %s") % [other.display_name,
					("Follow: call back" if other.holding else "Stay: tell to wait") if Game.touch else
					"call back" if other.holding else "tell to wait"], 13, Color(1, 1, 0.8))
		var user := me if me.ability_name != "" else other
		if user and user.ability_name != "":
			var who := "" if user == me else "%s's " % user.display_name
			_text(Vector2(18, y + 68.0), "%s: %s%s" % ["Skill" if Game.touch else "Right-click", who, user.ability_name], 13,
					Color(0.8, 1.0, 0.8) if user._ability_cd <= 0.0 else Color(0.6, 0.65, 0.6))
	_acorn_counter(view)
	_powerups(Vector2(view.x - 304.0, 58.0))
	_draw_banner(view)

	_text(Vector2(0, 18.0), "Level %d of %d: %s" % [Game.level, Game.LEVEL_COUNT, Game.LEVEL_NAMES[Game.level - 1]],
			13, Color(1, 1, 1, 0.75), HORIZONTAL_ALIGNMENT_CENTER, view.x)
	var my := 44.0
	for m in _messages:
		var a := clampf(float(m.t), 0.0, 1.0)
		_text(Vector2(0, my), m.text, 18, Color(1, 1, 0.9, a), HORIZONTAL_ALIGNMENT_CENTER, view.x)
		my += 26.0

	var boss := Game.boss
	if boss and is_instance_valid(boss) and boss.get("awake"):
		var w := minf(560.0, view.x - 40.0)
		var r := Rect2((view.x - w) * 0.5, view.y - 54.0, w, 16)
		_text(Vector2(0, r.position.y - 8.0), boss.get("title"), 16, Color(1.0, 0.85, 0.75), HORIZONTAL_ALIGNMENT_CENTER, view.x)
		_bar(r, boss.hp / boss.max_hp, Color(0.85, 0.25, 0.2))


	if Game.level_complete:
		draw_rect(Rect2(0, view.y * 0.35, view.x, 110), Color(0, 0, 0, 0.45))
		var last := Game.level >= Game.LEVEL_COUNT
		var next := ("Tap Play again below." if Game.touch else "Press Enter to play again from level 1.") if last \
				else ("Tap Next level below." if Game.touch else "Press Enter for level %d." % (Game.level + 1))
		_text(Vector2(0, view.y * 0.35 + 50.0), "You beat all %d levels!" % Game.LEVEL_COUNT if last else "Level complete!",
				36, Color(1.0, 0.9, 0.45), HORIZONTAL_ALIGNMENT_CENTER, view.x)
		_text(Vector2(0, view.y * 0.35 + 86.0), "Golden Acorns: %d / %d. %s" % [Game.acorns, Game.acorn_total, next],
				16, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, view.x)
	if get_tree().paused:
		draw_rect(Rect2(Vector2.ZERO, view), Color(0, 0, 0, 0.4))
		_text(Vector2(0, view.y * 0.5), "Paused", 40, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, view.x)
		if not Game.touch:
			_text(Vector2(0, view.y * 0.5 + 36.0), "N: new game from level 1", 15, Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_CENTER, view.x)


func _acorn_counter(view: Vector2) -> void:
	var c := Vector2(view.x - 110.0, 30.0)
	draw_rect(Rect2(c - Vector2(24, 22), Vector2(120, 40)), Color(0, 0, 0, 0.3))
	draw_circle(c + Vector2(0, 4), 9.0, Color(1.0, 0.8, 0.25))
	draw_rect(Rect2(c + Vector2(-11, -9), Vector2(22, 7)), Color(0.6, 0.42, 0.2))
	_text(c + Vector2(18, 9), "%d / %d" % [Game.acorns, Game.acorn_total], 18, Color(1.0, 0.9, 0.5))


func _party_row(h: Hero, pos: Vector2) -> void:
	var active := h == Game.controlled
	draw_rect(Rect2(pos - Vector2(4, 4), Vector2(236, 58)), Color(0, 0, 0, 0.35 if active else 0.22))
	if active:
		draw_rect(Rect2(pos - Vector2(4, 4), Vector2(236, 58)), Color(1, 1, 1, 0.7), false, 2.0)
	var face := Rect2(pos + Vector2(2, 6), Vector2(36, 36))
	if h is Vine:
		draw_circle(face.get_center(), 17.0, h.body_color)
	else:
		draw_rect(face, h.body_color)
		draw_rect(face, h.body_color.darkened(0.5), false, 2.0)
	for s: float in [-1.0, 1.0]:
		var e := face.get_center() + Vector2(s * 7.0, -3.0)
		if h.dead:
			draw_line(e - Vector2(3, 3), e + Vector2(3, 3), Hero.INK, 2.0)
			draw_line(e + Vector2(-3, 3), e + Vector2(3, -3), Hero.INK, 2.0)
		else:
			draw_circle(e, 4.0, Color.WHITE)
			draw_circle(e + Vector2(1, 0), 2.2, Hero.INK)
	_text(pos + Vector2(46, 14), h.display_name + ("   (you)" if active else ""), 15)
	_bar(Rect2(pos + Vector2(46, 20), Vector2(176, 9)), h.hp / h.max_hp, Color(0.4, 0.85, 0.35).lerp(Color(0.9, 0.3, 0.25), 1.0 - h.hp / h.max_hp))
	if h.dead:
		_text(pos + Vector2(46, 46), "knocked out...", 12, Color(0.85, 0.9, 0.85))
		return
	# Gear and relic as icons.
	var x := pos.x + 54.0
	Pickup.draw_icon(self, "weapon", h.weapon_id, Vector2(x, pos.y + 40.0), 0.6)
	_text(Vector2(x + 12.0, pos.y + 46.0), Game.WEAPONS[h.weapon_id].name, 12, Color(0.9, 0.92, 0.85))
	x += 22.0 + ThemeDB.fallback_font.get_string_size(Game.WEAPONS[h.weapon_id].name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	if h.armour_id != "none":
		Pickup.draw_icon(self, "armour", h.armour_id, Vector2(x, pos.y + 40.0), 0.55)
	var relic := Game.relic_for(h.hero_id)
	if Game.relics.has(relic):
		Pickup.draw_icon(self, "relic", relic, Vector2(pos.x + 214.0, pos.y + 12.0), 0.55)


## Everything the party has picked up that changes how they play: the
## flight upgrade and each relic, with whether its hero is in the party.
func _powerups(pos: Vector2) -> void:
	var missing: Array[String] = []
	for id: String in Game.RELICS:
		if not Game.relics.has(id):
			missing.append(Game.HEROES[Game.RELICS[id].hero].name)
	var h := 30.0 + 36.0 + Game.relics.size() * 30.0 + (24.0 if not missing.is_empty() else 0.0)
	draw_rect(Rect2(pos, Vector2(290, h)), Color(0, 0, 0, 0.34))
	draw_rect(Rect2(pos, Vector2(290, h)), Color(1, 1, 1, 0.12), false, 1.0)
	_text(pos + Vector2(10, 18), "POWER-UPS", 13, Color(1.0, 0.92, 0.6))
	_text(pos + Vector2(110, 18), "Relics %d / %d" % [Game.relics.size(), Game.RELICS.size()], 12, Color(0.85, 0.85, 0.8))
	var y := pos.y + 30.0
	var fl := Game.flight_level
	if fl > 0:
		Pickup.draw_icon(self, "flight", str(fl), Vector2(pos.x + 22.0, y + 16.0), 0.8)
		_text(Vector2(pos.x + 44.0, y + 14.0), "Flight: " + Game.FLIGHT[fl].name, 13, Color(0.75, 0.9, 1.0))
		_text(Vector2(pos.x + 44.0, y + 29.0), Game.FLIGHT[fl].hint, 11, Color(0.8, 0.85, 0.9), HORIZONTAL_ALIGNMENT_LEFT, 240.0)
	else:
		_text(Vector2(pos.x + 44.0, y + 20.0), "Flight: none yet", 13, Color(0.6, 0.62, 0.65))
	y += 36.0
	for id: String in Game.RELICS:
		var r: Dictionary = Game.RELICS[id]
		var who: String = Game.HEROES[r.hero].name
		if Game.relics.has(id):
			var active := false
			for m in Game.party:
				active = active or m.hero_id == r.hero
			Pickup.draw_icon(self, "relic", id, Vector2(pos.x + 22.0, y + 13.0), 0.75)
			_text(Vector2(pos.x + 44.0, y + 11.0), r.name, 13, r.color)
			_text(Vector2(pos.x + 214.0, y + 11.0), "ACTIVE" if active else "need " + who, 11,
					Color(0.5, 1.0, 0.5) if active else Color(0.7, 0.7, 0.7))
			_text(Vector2(pos.x + 44.0, y + 25.0), r.short, 11, Color(0.85, 0.88, 0.82) if active else Color(0.6, 0.62, 0.6))
			y += 30.0
	if not missing.is_empty():
		draw_circle(Vector2(pos.x + 22.0, y + 11.0), 8.0, Color(1, 1, 1, 0.08))
		_text(Vector2(pos.x + 18.0, y + 16.0), "?", 13, Color(1, 1, 1, 0.4))
		_text(Vector2(pos.x + 44.0, y + 16.0), "Hidden: " + ", ".join(missing), 12, Color(0.65, 0.65, 0.65), HORIZONTAL_ALIGNMENT_LEFT, 240.0)


## The big card that pops up when something new is picked up.
func _draw_banner(view: Vector2) -> void:
	if _banner.is_empty():
		return
	var t: float = _banner.t
	var a := clampf(t * 5.0, 0.0, 1.0) * clampf((5.0 - t) * 2.0, 0.0, 1.0)
	var pop := 1.0 + 0.12 * maxf(0.0, 1.0 - t * 4.0)
	var w := minf(620.0, view.x - 40.0) * pop
	var rect := Rect2((view.x - w) * 0.5, view.y * 0.2, w, 92.0 * pop)
	var col: Color = _banner.color
	draw_rect(rect, Color(0.04, 0.06, 0.05, 0.82 * a))
	draw_rect(rect, Color(col, 0.9 * a), false, 3.0)
	draw_rect(Rect2(rect.position, Vector2(6, rect.size.y)), Color(col, a))
	var icon := rect.position + Vector2(52, rect.size.y * 0.5)
	draw_circle(icon, 34.0, Color(col, 0.2 * a))
	draw_circle(icon, 26.0, Color(col, 0.25 * a))
	if a > 0.5:
		Pickup.draw_icon(self, _banner.kind, _banner.id, icon, 1.9)
	_text(rect.position + Vector2(100, 34), _banner.title, 22, Color(col.lerp(Color.WHITE, 0.3), a))
	var font := ThemeDB.fallback_font
	var tp := rect.position + Vector2(100, 58)
	draw_multiline_string_outline(font, tp, _banner.text, HORIZONTAL_ALIGNMENT_LEFT, w - 116.0, 14, 2, 4, Color(0, 0, 0, 0.6 * a))
	draw_multiline_string(font, tp, _banner.text, HORIZONTAL_ALIGNMENT_LEFT, w - 116.0, 14, 2, Color(1, 1, 1, 0.92 * a))


func _bar(r: Rect2, frac: float, col: Color) -> void:
	draw_rect(r.grow(1.0), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(frac, 0.0, 1.0), r.size.y)), col)


func _text(pos: Vector2, text: String, font_size := 14, color := Color.WHITE,
		align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	var font := ThemeDB.fallback_font
	draw_string_outline(font, pos, text, align, width, font_size, 4, Color(0, 0, 0, 0.6 * color.a))
	draw_string(font, pos, text, align, width, font_size, color)
