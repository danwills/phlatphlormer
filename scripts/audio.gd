extends Node
## Autoload: plays everything you hear. Sounds are synthesised in the
## background at startup (SoundBank, Music), so there are no audio files.
##   play(name, pos)  a positional effect in the world
##   ui(name)         an interface sound, the same everywhere
##   music(track)     "explore", "boss" or "victory" (then back to explore)
## Ambience (wind, birdsong, crickets, owls, the arena's drone) and a little
## reverb follow the area the camera is in; see Lighting.ZONES.
## M cycles: everything on, music off, all sound off.

## Volume (dB) and random pitch spread for each effect, and the shortest gap
## between two plays of it.
const SPEC := {
	step = [-14.0, 0.12], jump = [-10.0, 0.06], air_jump = [-9.0, 0.04], wall_jump = [-10.0, 0.06],
	land = [-9.0, 0.08], boost = [-6.0, 0.03], bounce = [-6.0, 0.04], swing = [-11.0, 0.1],
	swing_heavy = [-9.0, 0.08], hit = [-6.0, 0.1], shoot = [-12.0, 0.08], shot_hit = [-12.0, 0.12],
	splat = [-11.0, 0.12], hurt = [-6.0, 0.05], ko = [-5.0, 0.0], respawn = [-8.0, 0.0],
	heal = [-17.0, 0.05, 0.9], equip = [-6.0, 0.02], pickup = [-6.0, 0.0], acorn = [-5.0, 0.0],
	relic = [-4.0, 0.0], flight = [-5.0, 0.0], checkpoint = [-6.0, 0.0], plate_on = [-6.0, 0.03],
	plate_off = [-10.0, 0.03], gate = [-4.0, 0.0], rubble_tap = [-8.0, 0.1], smash = [-3.0, 0.03],
	pound_up = [-12.0, 0.05], pound = [-3.0, 0.05], zip = [-8.0, 0.06], tendril = [-9.0, 0.08],
	attach = [-9.0, 0.08], release = [-10.0, 0.06], splash = [-5.0, 0.08], switch = [-10.0, 0.0],
	recruit = [-6.0, 0.0], order = [-15.0, 0.03], hold = [-10.0, 0.0], bloom = [-10.0, 0.05],
	knock = [-10.0, 0.12, 0.08], thud = [-6.0, 0.1, 0.12], plop = [-14.0, 0.15, 0.06],
	tick = [-20.0, 0.0, 0.15], deny = [-15.0, 0.0, 0.4], mob_hit = [-8.0, 0.1], mob_die = [-7.0, 0.1],
	spit = [-11.0, 0.1], boss_roar = [-4.0, 0.03], boss_hurt = [-7.0, 0.08, 0.25],
	boss_slam = [-1.0, 0.04], boss_leap = [-7.0, 0.05], boss_die = [-1.0, 0.0], bird = [-19.0, 0.1],
	owl = [-17.0, 0.04],
}
const VOICES := 32
const HEARING := 2000.0

var muted := 0  # 0 all on, 1 music off, 2 everything off

var _bank := {}
var _loops := {}
var _last := {}
var _pool: Array[AudioStreamPlayer2D] = []
var _ui: Array[AudioStreamPlayer] = []
var _next := 0
var _tracks := {}
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _track := ""
var _want := "explore"
var _beds := {}
var _jet: AudioStreamPlayer2D
var _rush: AudioStreamPlayer
var _bird_t := 2.0
var _owl_t := 12.0
var _reverb: AudioEffectReverb
var _muffle: AudioEffectLowPassFilter
var _tasks: Array[int] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_buses()
	for i in VOICES:
		var p := AudioStreamPlayer2D.new()
		p.bus = &"Sfx"
		p.max_distance = HEARING
		p.attenuation = 1.3
		p.panning_strength = 0.6
		add_child(p)
		_pool.append(p)
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.bus = &"Ui"
		add_child(p)
		_ui.append(p)
	_music_a = _music_player()
	_music_b = _music_player()
	for bed in ["wind", "insects", "drone"]:
		var p := AudioStreamPlayer.new()
		p.bus = &"Ambience"
		p.volume_db = -80.0
		add_child(p)
		_beds[bed] = p
	_jet = AudioStreamPlayer2D.new()
	_jet.bus = &"Sfx"
	_jet.max_distance = HEARING
	_jet.volume_db = -80.0
	add_child(_jet)
	_rush = AudioStreamPlayer.new()
	_rush.bus = &"Sfx"
	_rush.volume_db = -80.0
	add_child(_rush)
	# Build everything off the main thread while the level is being made.
	_tasks.append(WorkerThreadPool.add_task(_build_effects))
	_tasks.append(WorkerThreadPool.add_task(_build_track.bind("explore")))
	_tasks.append(WorkerThreadPool.add_task(_build_track.bind("boss")))
	_tasks.append(WorkerThreadPool.add_task(_build_track.bind("victory")))


func _exit_tree() -> void:
	for t in _tasks:
		WorkerThreadPool.wait_for_task_completion(t)
	for c in get_children():
		if c is AudioStreamPlayer or c is AudioStreamPlayer2D:
			c.stop()
			c.stream = null


func _music_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = &"Music"
	p.volume_db = -80.0
	add_child(p)
	return p


func _setup_buses() -> void:
	for bus: String in ["Sfx", "Ui", "Music", "Ambience"]:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, bus)
		AudioServer.set_bus_send(i, &"Master")
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(&"Music"), -11.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(&"Ambience"), -6.0)
	_reverb = AudioEffectReverb.new()
	_reverb.room_size = 0.6
	_reverb.damping = 0.6
	_reverb.spread = 0.8
	_reverb.dry = 1.0
	_reverb.wet = 0.05
	AudioServer.add_bus_effect(AudioServer.get_bus_index(&"Sfx"), _reverb)
	# Muffles the music while paused.
	_muffle = AudioEffectLowPassFilter.new()
	_muffle.cutoff_hz = 700.0
	var music := AudioServer.get_bus_index(&"Music")
	AudioServer.add_bus_effect(music, _muffle)
	AudioServer.set_bus_effect_enabled(music, 0, false)
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -0.5
	AudioServer.add_bus_effect(0, limiter)


func _build_effects() -> void:
	var packed = _load_cache("effects", ["audio", "synth", "sound_bank"])
	if packed == null:
		var bank := SoundBank.effects()
		packed = {}
		for key: String in bank:
			packed[key] = bank[key].map(_pack)
		_save_cache("effects", ["audio", "synth", "sound_bank"], packed)
	var bank := {}
	for key: String in packed:
		bank[key] = packed[key].map(_unpack)
	_install.call_deferred(bank)
	packed = _load_cache("ambience", ["audio", "synth", "sound_bank"])
	if packed == null:
		var loops := SoundBank.ambience()
		packed = {}
		for key: String in loops:
			packed[key] = _pack(loops[key])
		_save_cache("ambience", ["audio", "synth", "sound_bank"], packed)
	var loops := {}
	for key: String in packed:
		loops[key] = _unpack(packed[key])
	_install_loops.call_deferred(loops)


func _build_track(track: String) -> void:
	var packed = _load_cache(track, ["audio", "synth", "music"])
	if packed == null:
		var w: AudioStreamWAV
		match track:
			"explore":
				w = Music.explore()
			"boss":
				w = Music.boss()
			_:
				w = Music.victory()
		packed = _pack(w)
		_save_cache(track, ["audio", "synth", "music"], packed)
	_install_track.call_deferred(track, _unpack(packed))


# Rendering takes a few seconds of GDScript, so the results are kept in
# user://sound_cache and rebuilt only when the recipes' source changes.
# tools/bake_sounds.gd copies them into res://sound_cache to ship with an
# export, so the web build (which has no threads to render in) starts quickly.

## A hash of the recipes' source, or 0 in an export, where the scripts are
## compiled and their source can't be read.
func _cache_key(scripts: Array) -> int:
	var text := ""
	for script: String in scripts:
		text += FileAccess.get_file_as_string("res://scripts/%s.gd" % script)
	return hash(text) if text != "" else 0


func _load_cache(name: String, scripts: Array) -> Variant:
	var key := _cache_key(scripts)
	for dir in ["res://sound_cache", "user://sound_cache"]:
		var f := FileAccess.open("%s/%s.bin" % [dir, name], FileAccess.READ)
		if f == null:
			continue
		var stored = f.get_var()
		if stored is Dictionary and (key == 0 or stored.get("key") == key):
			return stored.data
	return null


func _save_cache(name: String, scripts: Array, data: Variant) -> void:
	DirAccess.make_dir_recursive_absolute("user://sound_cache")
	var f := FileAccess.open("user://sound_cache/%s.bin" % name, FileAccess.WRITE)
	if f:
		f.store_var({key = _cache_key(scripts), data = data})


func _pack(w: AudioStreamWAV) -> Dictionary:
	return {data = w.data, loop = w.loop_mode == AudioStreamWAV.LOOP_FORWARD}


func _unpack(d: Dictionary) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = Synth.RATE
	w.data = d.data
	if d.loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = w.data.size() / 2
	return w


func _install(bank: Dictionary) -> void:
	_bank = bank


func _install_loops(loops: Dictionary) -> void:
	_loops = loops
	for bed: String in _beds:
		_beds[bed].stream = loops[bed]
		_beds[bed].play()
	_jet.stream = loops.jet
	_rush.stream = loops.rush


func _install_track(track: String, w: AudioStreamWAV) -> void:
	_tracks[track] = w
	if track == _want:
		music(track)


# --- Playing ----------------------------------------------------------------

## A sound at a place in the world. Far-off sounds are skipped.
func play(sound: String, pos: Vector2, db := 0.0, pitch := 1.0) -> void:
	if muted == 2 or not _ready_to(sound):
		return
	if Game.camera and is_instance_valid(Game.camera) \
			and pos.distance_to(Game.camera.get_screen_center_position()) > HEARING:
		return
	var p := _pool[_next]
	for i in VOICES:
		var c := _pool[(_next + i) % VOICES]
		if not c.playing:
			p = c
			_next = (_next + i + 1) % VOICES
			break
	_start(p, sound, db, pitch)
	p.global_position = pos


func ui(sound: String, db := 0.0, pitch := 1.0) -> void:
	if muted == 2 or not _ready_to(sound):
		return
	var p := _ui[0]
	for c in _ui:
		if not c.playing:
			p = c
			break
	_start(p, sound, db, pitch)


func _ready_to(sound: String) -> bool:
	if not _bank.has(sound):
		return false
	var now := Time.get_ticks_msec() * 0.001
	var spec: Array = SPEC.get(sound, [0.0, 0.0])
	var gap: float = spec[2] if spec.size() > 2 else 0.035
	if now - float(_last.get(sound, -9.0)) < gap:
		return false
	_last[sound] = now
	return true


func _start(p: Node, sound: String, db: float, pitch: float) -> void:
	var spec: Array = SPEC.get(sound, [0.0, 0.0])
	var variants: Array = _bank[sound]
	p.stream = variants[randi() % variants.size()]
	p.volume_db = float(spec[0]) + db
	p.pitch_scale = maxf(0.05, pitch * (1.0 + randf_range(-1.0, 1.0) * float(spec[1])))
	p.play()


## Switches the soundtrack with a crossfade. "victory" plays once, then the
## exploring music comes back.
func music(track: String) -> void:
	_want = track
	if track == _track or not _tracks.has(track):
		return
	_track = track
	var old := _music_a
	_music_a = _music_b
	_music_b = old
	_music_a.stream = _tracks[track]
	_music_a.volume_db = -40.0
	_music_a.play()
	var tw := create_tween().set_parallel()
	tw.tween_property(_music_a, "volume_db", 0.0, 1.5 if track == "explore" else 0.6)
	tw.tween_property(_music_b, "volume_db", -80.0, 1.2)
	tw.chain().tween_callback(_music_b.stop)
	if track == "victory":
		_music_a.finished.connect(func() -> void: music("explore"), CONNECT_ONE_SHOT)


## M key: everything on, music off, then silence.
func cycle_mute() -> String:
	muted = (muted + 1) % 3
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Music"), muted >= 1)
	for bus: StringName in [&"Sfx", &"Ui", &"Ambience"]:
		AudioServer.set_bus_mute(AudioServer.get_bus_index(bus), muted == 2)
	return ["Sound on", "Music off", "All sound off"][muted]


# --- Ambience ---------------------------------------------------------------

func _process(delta: float) -> void:
	AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index(&"Music"), 0, get_tree().paused)
	if not Game.camera or not is_instance_valid(Game.camera) or _loops.is_empty():
		return
	var centre := Game.camera.get_screen_center_position()
	var z := Lighting.zone_at(centre.x)
	# Higher up it's windier and quieter on the ground.
	var height := clampf((200.0 - centre.y) / 900.0, 0.0, 1.0)
	_bed("wind", float(z.wind) * 0.8 + height * 0.4, delta)
	_bed("insects", float(z.insects) * 0.5 * (1.0 - height * 0.7), delta)
	_bed("drone", float(z.drone) * 0.35, delta)
	_reverb.wet = lerpf(_reverb.wet, float(z.echo), delta)
	if get_tree().paused:
		return
	_bird_t -= delta
	if _bird_t <= 0.0:
		_bird_t = randf_range(1.5, 5.0) / maxf(0.2, float(z.birds))
		if randf() < float(z.birds):
			var at := centre + Vector2(randf_range(-700.0, 700.0), randf_range(-400.0, -100.0))
			play("bird", at, 0.0, randf_range(0.85, 1.2))
	_owl_t -= delta
	if _owl_t <= 0.0:
		_owl_t = randf_range(14.0, 30.0)
		if float(z.insects) > 0.6:
			play("owl", centre + Vector2(randf_range(-800.0, 800.0), -300.0), 0.0, randf_range(0.95, 1.05))
	_movement_loops(delta)


func _bed(bed: String, level: float, delta: float) -> void:
	var p: AudioStreamPlayer = _beds[bed]
	var target := linear_to_db(maxf(level, 0.0001))
	p.volume_db = move_toward(p.volume_db, target, delta * 20.0)


## The jetpack's hiss, and wind rushing past when you go really fast.
func _movement_loops(delta: float) -> void:
	var jetting: Hero = null
	for h in Game.party:
		if is_instance_valid(h) and h.jet_active:
			jetting = h
			if h == Game.controlled:
				break
	if jetting:
		_jet.global_position = jetting.global_position
		if not _jet.playing:
			_jet.play()
		_jet.volume_db = move_toward(_jet.volume_db, -12.0, delta * 120.0)
	elif _jet.playing:
		_jet.volume_db = move_toward(_jet.volume_db, -50.0, delta * 150.0)
		if _jet.volume_db <= -50.0:
			_jet.stop()
	var h := Game.controlled
	var fast := 0.0
	if h and is_instance_valid(h) and not h.dead:
		fast = clampf((h.velocity.length() - 480.0) / 500.0, 0.0, 1.0)
	if fast > 0.01 and not _rush.playing:
		_rush.play()
	var target := linear_to_db(maxf(fast * 0.35, 0.0001))
	_rush.volume_db = move_toward(_rush.volume_db, target, delta * 60.0)
	_rush.pitch_scale = 0.8 + fast * 0.5
	if _rush.playing and fast <= 0.0 and _rush.volume_db < -60.0:
		_rush.stop()
