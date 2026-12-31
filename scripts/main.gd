extends Node2D
## Entry point: builds the world, the party, the camera and the HUD, and
## handles party-level input (switching, recruiting, restart, pause).

var level: Level
var hud: Hud
var camera: Camera2D

var _look := 0.0
## The size the game is laid out at: 1280x720, or smaller on a phone so
## everything is drawn bigger. Half resolution renders at half of this.
var _base := Vector2i(1280, 720)
var _half := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.reset()

	var bg := CanvasLayer.new()
	bg.layer = -10
	bg.add_child(Backdrop.new())
	add_child(bg)

	var world := Node2D.new()
	world.name = "World"
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	Game.world = world

	if Game.level == 1:
		level = Level.new()
	else:
		var gen := LevelGen.new()
		gen.number = Game.level
		level = gen
	world.add_child(level)
	level.build()
	if level.boss:
		level.boss.connect("defeated", _on_boss_defeated)

	var boxy := Hero.new().setup("boxy")
	boxy.mode = Hero.Mode.CONTROLLED
	boxy.position = level.spawn_point
	world.add_child(boxy)
	Game.party.append(boxy)
	Game.controlled = boxy
	Game.checkpoint = level.spawn_point
	_bring_party(boxy)
	for h in level.recruitables:
		h.died.connect(_on_hero_died)
	boxy.died.connect(_on_hero_died)

	camera = Camera2D.new()
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 6.0
	camera.limit_left = level.camera_limits.position.x
	camera.limit_top = level.camera_limits.position.y
	camera.limit_right = level.camera_limits.end.x
	camera.limit_bottom = 1150
	camera.position = boxy.position
	world.add_child(camera)
	camera.make_current()
	Game.camera = camera
	_ambient_particles()

	var fg := CanvasLayer.new()
	fg.layer = 2
	fg.add_child(Foreground.new())
	add_child(fg)

	var lighting := Lighting.new()
	add_child(lighting)
	lighting.setup(world, [bg, fg])

	var ui := CanvasLayer.new()
	ui.layer = 10
	hud = Hud.new()
	ui.add_child(hud)
	add_child(ui)
	var touch_ui := CanvasLayer.new()
	touch_ui.layer = 11
	touch_ui.add_child(TouchControls.new())
	add_child(touch_ui)
	Input.set_default_cursor_shape(Input.CURSOR_CROSS)
	get_window().size_changed.connect(_fit_screen)
	_fit_screen()
	Audio.music("explore")
	Game.say("Level %d: %s! %d Golden Acorns are hidden here." % [Game.level, Game.LEVEL_NAMES[Game.level - 1], Game.acorn_total])


func _physics_process(delta: float) -> void:
	var t := Game.controlled
	if t and not t.dead and not get_tree().paused:
		_look = lerpf(_look, clampf(t.velocity.x * 0.35, -220.0, 220.0), delta * 2.0)
		camera.global_position = t.global_position + Vector2(_look, -50.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_tree().paused = not get_tree().paused
	elif event.is_action_pressed("restart"):
		get_tree().paused = false
		get_tree().reload_current_scene()
	elif event.is_action_pressed("new_game") and get_tree().paused:
		Game.new_game()
		get_tree().paused = false
		get_tree().reload_current_scene()
	elif Game.level_complete and (event.is_action_pressed("next") or event.is_action_pressed("interact")):
		_next_level()
	elif event.is_action_pressed("help"):
		hud.show_help = not hud.show_help
	elif event.is_action_pressed("render_scale"):
		_toggle_half_res()
	elif event.is_action_pressed("fullscreen"):
		_toggle_fullscreen()
	elif event.is_action_pressed("mute"):
		Game.say(Audio.cycle_mute())
	elif get_tree().paused:
		return
	elif event.is_action_pressed("switch"):
		_switch()
	elif event.is_action_pressed("interact"):
		_recruit()
	elif event.is_action_pressed("command"):
		_command()


func _switch() -> void:
	if Game.party.size() < 2:
		Game.say("No companion yet. Find one and %s." % Game.keys("press E", "tap Use"))
		return
	var other: Hero = Game.party[1] if Game.controlled == Game.party[0] else Game.party[0]
	if other.dead:
		Game.say("%s is knocked out." % other.display_name)
		return
	_take_control(other)


## Tell whoever you're not playing as to wait here, or to follow again.
func _command() -> void:
	var c := Game.partner_of(Game.controlled)
	if c == null or c.dead:
		return
	c.set_holding(not c.holding)


## F2: render the whole game at half resolution and scale it up.
func _toggle_half_res() -> void:
	_half = not _half
	_apply_resolution()
	Game.say("Half resolution" if _half else "Full resolution")


## Phones get a smaller layout size, so signs, text and buttons come out
## bigger. Measured in CSS pixels on the web (window size / pixel ratio).
func _fit_screen() -> void:
	var win := get_window()
	var css := Vector2(win.size) / maxf(DisplayServer.screen_get_scale(), 1.0)
	var base := Vector2i(854, 480) if minf(css.x, css.y) < 600.0 else Vector2i(1280, 720)
	if base != _base:
		_base = base
		_apply_resolution()


func _apply_resolution() -> void:
	var win := get_window()
	if _half:
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
		win.content_scale_size = _base / 2
	else:
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		win.content_scale_size = _base


func _toggle_fullscreen() -> void:
	var win := get_window()
	if win.mode == Window.MODE_FULLSCREEN or win.mode == Window.MODE_EXCLUSIVE_FULLSCREEN:
		win.mode = Window.MODE_WINDOWED
	else:
		win.mode = Window.MODE_FULLSCREEN


func _take_control(h: Hero) -> void:
	if Game.controlled and Game.controlled != h:
		Game.controlled.holding = false
		Game.controlled.set_mode(Hero.Mode.FOLLOW)
	h.holding = false
	h.set_mode(Hero.Mode.CONTROLLED)
	Game.controlled = h
	Game.burst(h.global_position, Color(1, 1, 1, 0.9), 10, 120.0)
	Audio.ui("switch")


func _recruit() -> void:
	var me := Game.controlled
	if me == null or me.dead:
		return
	for h in level.recruitables:
		if h.mode == Hero.Mode.IDLE and not h.dead \
				and h.global_position.distance_to(me.global_position) < Hero.RECRUIT_RANGE:
			_swap_in(h)
			return


## Only one companion at a time: recruiting a new one leaves the old one
## waiting where the new one stood.
func _swap_in(h: Hero) -> void:
	var spot := h.global_position + Vector2(0, h.size.y * 0.5)
	var take_control := false
	if Game.party.size() > 1:
		var old: Hero = Game.party[1]
		take_control = old == Game.controlled
		old.set_mode(Hero.Mode.IDLE)
		var at := spot - Vector2(0, old.size.y * 0.5 + 1.0)
		if old.dead:
			old.respawn(at)
		else:
			old.global_position = at
			old.velocity = Vector2.ZERO
			old.call("_on_teleported")
		old.holding = false
		Game.party[1] = h
		Game.say("%s joined the party! %s will wait here." % [h.display_name, old.display_name])
	else:
		Game.party.append(h)
		Game.say("%s joined the party! %s to play as %s." % [h.display_name, Game.keys("Press Tab", "Tap Swap"), h.display_name])
	h.bubble(h.quips.pick_random())
	if take_control:
		_take_control(h)
	else:
		h.set_mode(Hero.Mode.FOLLOW)
	Game.burst(h.global_position, h.body_color, 14, 160.0)
	Audio.ui("recruit")


func _on_hero_died(h: Hero) -> void:
	if h == Game.controlled:
		for other in Game.party:
			if other != h and not other.dead:
				_take_control(other)
				break
	get_tree().create_timer(2.5, false).timeout.connect(_respawn.bind(h))


func _respawn(h: Hero) -> void:
	if not h.dead or not Game.party.has(h):
		return
	h.respawn(Game.checkpoint - Vector2(0, h.size.y * 0.5 - 18.0))
	if Game.controlled == null or Game.controlled.dead:
		_take_control(h)


func _on_boss_defeated() -> void:
	Game.level_complete = true
	Game.say("%s is defeated!" % level.boss.get("title"))


## On to the next level with the party and everyone's gear, or back to the
## start after the last one.
func _next_level() -> void:
	if Game.level >= Game.LEVEL_COUNT:
		Game.new_game()
	else:
		var heroes: Array = Game.party.duplicate()
		for h in level.recruitables:
			if not heroes.has(h):
				heroes.append(h)
		Game.advance(heroes)
	get_tree().paused = false
	get_tree().reload_current_scene()


## Gear carried over from the last level, and the companion who came along,
## standing just behind Boxy.
func _bring_party(boxy: Hero) -> void:
	var gear: Dictionary = Game.carry.get("gear", {})
	var party: Array = Game.carry.get("party", [])
	if party.size() > 1:
		var h := level.companion(party[1], level.spawn_point.x - 50.0, level.spawn_point.y + 30.0)
		Game.party.append(h)
		h.set_mode(Hero.Mode.FOLLOW)
	for h: Hero in [boxy] + level.recruitables:
		if gear.has(h.hero_id):
			h.weapon_id = gear[h.hero_id][0]
			h.armour_id = gear[h.hero_id][1]
			h.max_hp = h.base_hp + float(Game.ARMOURS[h.armour_id].hp)
			h.hp = h.max_hp


func _ambient_particles() -> void:
	var pollen := CPUParticles2D.new()
	pollen.amount = 60
	pollen.lifetime = 8.0
	pollen.preprocess = 8.0
	pollen.local_coords = false
	pollen.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	pollen.emission_rect_extents = Vector2(900, 520)
	pollen.direction = Vector2(1, -0.3)
	pollen.spread = 70.0
	pollen.gravity = Vector2(0, -4)
	pollen.initial_velocity_min = 6.0
	pollen.initial_velocity_max = 22.0
	pollen.scale_amount_min = 0.5
	pollen.scale_amount_max = 1.2
	pollen.texture = _dot_texture(4)
	pollen.color_ramp = _fade_ramp(Color(1.0, 0.97, 0.7, 0.8))
	pollen.z_index = 6
	camera.add_child(pollen)

	var leaves := CPUParticles2D.new()
	leaves.amount = 16
	leaves.lifetime = 10.0
	leaves.preprocess = 10.0
	leaves.local_coords = false
	leaves.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	leaves.emission_rect_extents = Vector2(900, 60)
	leaves.position = Vector2(0, -420)
	leaves.direction = Vector2(1, 0.4)
	leaves.spread = 30.0
	leaves.gravity = Vector2(0, 22)
	leaves.initial_velocity_min = 20.0
	leaves.initial_velocity_max = 50.0
	leaves.angular_velocity_min = -120.0
	leaves.angular_velocity_max = 120.0
	leaves.angle_min = 0.0
	leaves.angle_max = 360.0
	leaves.scale_amount_min = 0.9
	leaves.scale_amount_max = 1.5
	leaves.texture = _leaf_texture()
	var tint := Gradient.new()
	tint.set_color(0, Color(0.45, 0.75, 0.3))
	tint.set_color(1, Color(0.85, 0.75, 0.3))
	leaves.color_initial_ramp = tint
	leaves.z_index = 6
	camera.add_child(leaves)


func _fade_ramp(c: Color) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
	g.colors = PackedColorArray([Color(c, 0.0), c, c, Color(c, 0.0)])
	return g


func _dot_texture(r: int) -> ImageTexture:
	var img := Image.create_empty(r * 2, r * 2, false, Image.FORMAT_RGBA8)
	for y in r * 2:
		for x in r * 2:
			var d := Vector2(x - r + 0.5, y - r + 0.5).length() / r
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


func _leaf_texture() -> ImageTexture:
	var img := Image.create_empty(12, 7, false, Image.FORMAT_RGBA8)
	for y in 7:
		for x in 12:
			var u := (x - 5.5) / 6.0
			var v := (y - 3.0) / 3.2
			img.set_pixel(x, y, Color(1, 1, 1, 1.0 if u * u + v * v < 1.0 else 0.0))
	return ImageTexture.create_from_image(img)
