class_name SoundBank
extends RefCounted
## Recipes for every sound effect and ambience loop, built with Synth.
## `effects()` returns name -> Array of variants (one is picked at random
## each time it plays).



static func effects() -> Dictionary:
	var bank := {}
	var recipes := {
		step = _step, jump = _jump, air_jump = _air_jump, wall_jump = _wall_jump, land = _land,
		boost = _boost, bounce = _bounce, swing = _swing, swing_heavy = _swing_heavy, hit = _hit,
		shoot = _shoot, shot_hit = _shot_hit, splat = _splat, hurt = _hurt, ko = _ko,
		respawn = _respawn, heal = _heal, equip = _equip, pickup = _pickup, acorn = _acorn,
		relic = _relic, flight = _flight, checkpoint = _checkpoint, plate_on = _plate_on,
		plate_off = _plate_off, gate = _gate, rubble_tap = _rubble_tap, smash = _smash,
		pound_up = _pound_up, pound = _pound, zip = _zip, tendril = _tendril, attach = _attach,
		release = _release, splash = _splash, switch = _switch, recruit = _recruit, order = _order,
		hold = _hold, bloom = _bloom, knock = _knock, thud = _thud, plop = _plop, tick = _tick,
		deny = _deny, mob_hit = _mob_hit, mob_die = _mob_die, spit = _spit, boss_roar = _boss_roar,
		boss_hurt = _boss_hurt, boss_slam = _boss_slam, boss_leap = _boss_leap,
		boss_die = _boss_die, bird = _bird, owl = _owl,
	}
	for key: String in recipes:
		var variants: Array[AudioStreamWAV] = []
		var count := 4 if key == "bird" else (3 if key in ["step", "hit", "knock", "mob_hit", "plop", "swing"] else 1)
		for v in count:
			var s: Synth = recipes[key].call(v)
			variants.append(s.wav())
		bank[key] = variants
	return bank


## Looping beds that fade in and out with the area.
static func ambience() -> Dictionary:
	return {wind = _wind().wav(true, 0.8), insects = _insects().wav(true, 0.8),
			drone = _drone().wav(true, 0.8), jet = _jet().wav(true, 0.8), rush = _rush().wav(true, 0.8)}


# --- Movement ---------------------------------------------------------------

static func _step(v: int) -> Synth:
	var s := Synth.new(0.08, 11 + v)
	s.noise(0.0, 0.06, 0.55, 2200.0 - v * 400.0, 350.0, 0.002, 5.0, 120.0)
	s.tone(0.0, 0.05, 150.0 + v * 15.0, 80.0, 0.45, Synth.SINE, 0.002, 4.0)
	return s


static func _jump(_v: int) -> Synth:
	var s := Synth.new(0.18, 21)
	s.tone(0.0, 0.13, 300.0, 640.0, 0.4, Synth.SOFT, 0.004, 3.0)
	s.noise(0.0, 0.14, 0.18, 700.0, 3000.0, 0.01, 2.0, 300.0)
	return s


static func _air_jump(_v: int) -> Synth:
	var s := Synth.new(0.3, 22)
	s.tone(0.0, 0.16, 520.0, 1100.0, 0.3, Synth.TRI, 0.004, 2.5)
	s.bell(0.03, 0.25, 1760.0, 0.15, 2.0, 1.0)
	s.noise(0.0, 0.2, 0.25, 1500.0, 5000.0, 0.02, 2.0, 800.0)
	return s


static func _wall_jump(_v: int) -> Synth:
	var s := Synth.new(0.2, 23)
	s.noise(0.0, 0.08, 0.5, 3500.0, 700.0, 0.002, 4.0, 500.0)
	s.tone(0.02, 0.12, 360.0, 720.0, 0.35, Synth.SOFT, 0.004, 3.0)
	return s


static func _land(_v: int) -> Synth:
	var s := Synth.new(0.16, 24)
	s.noise(0.0, 0.1, 0.7, 1000.0, 150.0, 0.002, 4.0)
	s.tone(0.0, 0.12, 120.0, 50.0, 0.65, Synth.SINE, 0.002, 3.0)
	return s


static func _boost(_v: int) -> Synth:
	var s := Synth.new(0.45, 25)
	s.tone(0.0, 0.4, 180.0, 900.0, 0.4, Synth.SOFT, 0.004, 2.0, 0.05)
	s.tone(0.0, 0.3, 360.0, 1800.0, 0.12, Synth.TRI, 0.004, 3.0)
	s.noise(0.0, 0.3, 0.2, 800.0, 5000.0, 0.02, 2.0, 400.0)
	return s


static func _bounce(_v: int) -> Synth:
	var s := Synth.new(0.5, 26)
	s.tone(0.0, 0.45, 160.0, 520.0, 0.55, Synth.SINE, 0.003, 2.0, 0.07)
	s.tone(0.0, 0.3, 320.0, 1040.0, 0.15, Synth.TRI, 0.003, 3.0, 0.07)
	s.noise(0.0, 0.05, 0.3, 1200.0, 300.0, 0.001, 4.0)
	return s


# --- Combat -----------------------------------------------------------------

static func _swing(v: int) -> Synth:
	var s := Synth.new(0.2, 31 + v)
	s.noise(0.0, 0.16 + v * 0.02, 0.5, 600.0 + v * 150.0, 3600.0, 0.05, 1.5, 450.0, 0.1)
	return s


static func _swing_heavy(_v: int) -> Synth:
	var s := Synth.new(0.3, 34)
	s.noise(0.0, 0.26, 0.6, 300.0, 1600.0, 0.08, 1.5, 150.0, 0.14)
	s.tone(0.03, 0.2, 90.0, 140.0, 0.2, Synth.SINE, 0.05, 1.0)
	return s


static func _hit(v: int) -> Synth:
	var s := Synth.new(0.16, 35 + v)
	s.noise(0.0, 0.08, 0.7, 3500.0 - v * 500.0, 500.0, 0.001, 5.0)
	s.tone(0.0, 0.1, 200.0 + v * 20.0, 70.0, 0.75, Synth.SINE, 0.001, 3.0)
	return s


static func _shoot(_v: int) -> Synth:
	var s := Synth.new(0.14, 38)
	s.tone(0.0, 0.11, 950.0, 300.0, 0.3, Synth.SQUARE, 0.002, 3.0)
	s.tone(0.0, 0.09, 1900.0, 600.0, 0.15, Synth.SINE, 0.002, 3.0)
	s.noise(0.0, 0.05, 0.2, 5000.0, 2000.0, 0.001, 4.0, 1000.0)
	return s


static func _shot_hit(_v: int) -> Synth:
	var s := Synth.new(0.1, 39)
	s.noise(0.0, 0.07, 0.45, 2800.0, 600.0, 0.001, 5.0)
	s.tone(0.0, 0.06, 650.0, 200.0, 0.3, Synth.SINE, 0.001, 3.0)
	return s


static func _splat(_v: int) -> Synth:
	var s := Synth.new(0.18, 40)
	s.noise(0.0, 0.14, 0.55, 1800.0, 250.0, 0.002, 3.0)
	s.tone(0.0, 0.1, 260.0, 110.0, 0.4, Synth.SINE, 0.002, 3.0, 0.1)
	return s


static func _hurt(_v: int) -> Synth:
	var s := Synth.new(0.3, 41)
	s.noise(0.0, 0.05, 0.5, 3000.0, 800.0, 0.001, 4.0)
	s.tone(0.0, 0.24, 400.0, 200.0, 0.3, Synth.SQUARE, 0.005, 1.5, 0.06)
	s.tone(0.0, 0.24, 600.0, 300.0, 0.15, Synth.SINE, 0.005, 1.5, 0.06)
	return s


static func _ko(_v: int) -> Synth:
	var s := Synth.new(0.9, 42)
	s.tone(0.0, 0.12, 300.0, 120.0, 0.6, Synth.SINE, 0.001, 3.0)
	s.noise(0.0, 0.08, 0.5, 2500.0, 400.0, 0.001, 4.0)
	s.tone(0.08, 0.75, 520.0, 110.0, 0.35, Synth.TRI, 0.01, 1.0, 0.09)
	return s


static func _respawn(_v: int) -> Synth:
	var s := Synth.new(0.8, 43)
	var notes := [72, 76, 79, 84]
	for i in notes.size():
		s.bell(i * 0.06, 0.5, Synth.midi(notes[i]), 0.25, 2.0, 1.2, 4.0)
	s.noise(0.0, 0.6, 0.12, 3000.0, 9000.0, 0.2, 1.0, 2500.0)
	return s


static func _heal(_v: int) -> Synth:
	var s := Synth.new(0.5, 44)
	s.bell(0.0, 0.4, 880.0, 0.3, 2.0, 0.8, 4.0, 0.01)
	s.bell(0.07, 0.4, 1320.0, 0.25, 2.0, 0.8, 4.0, 0.01)
	return s


static func _mob_hit(v: int) -> Synth:
	var s := Synth.new(0.16, 45 + v)
	s.noise(0.0, 0.1, 0.5, 1600.0, 300.0, 0.002, 3.0)
	s.tone(0.0, 0.12, 320.0 + v * 40.0, 150.0, 0.5, Synth.SINE, 0.002, 2.5, 0.12)
	return s


static func _mob_die(_v: int) -> Synth:
	var s := Synth.new(0.35, 48)
	s.tone(0.0, 0.16, 650.0, 90.0, 0.6, Synth.SINE, 0.001, 2.0)
	s.noise(0.02, 0.25, 0.55, 2200.0, 200.0, 0.002, 3.0)
	return s


static func _spit(_v: int) -> Synth:
	var s := Synth.new(0.18, 49)
	s.tone(0.0, 0.12, 180.0, 520.0, 0.45, Synth.SINE, 0.003, 2.0, 0.1)
	s.noise(0.04, 0.1, 0.3, 2500.0, 900.0, 0.002, 3.0, 300.0)
	return s


# --- Items and the world ----------------------------------------------------

static func _equip(_v: int) -> Synth:
	var s := Synth.new(0.4, 51)
	s.bell(0.0, 0.35, 1250.0, 0.4, 2.76, 3.0, 6.0)
	s.bell(0.05, 0.3, 1870.0, 0.25, 2.76, 2.0, 6.0)
	return s


static func _pickup(_v: int) -> Synth:
	var s := Synth.new(1.0, 52)
	for i in 3:
		s.bell(i * 0.08, 0.7, Synth.midi([67, 71, 74][i]), 0.3, 2.0, 1.0, 4.0)
	s.bell(0.24, 0.6, Synth.midi(79), 0.2, 3.0, 1.5, 4.0)
	return s


static func _acorn(_v: int) -> Synth:
	var s := Synth.new(1.0, 53)
	var notes := [84, 88, 91, 96, 91, 96]
	for i in notes.size():
		s.bell(i * 0.055, 0.55, Synth.midi(notes[i]), 0.22, 2.0, 1.4, 4.5)
	s.noise(0.0, 0.7, 0.08, 5000.0, 10000.0, 0.05, 2.0, 4000.0)
	return s


static func _relic(_v: int) -> Synth:
	var s := Synth.new(2.4, 54)
	for note: int in [62, 69, 74, 78]:
		s.tone(0.0, 2.2, Synth.midi(note), Synth.midi(note), 0.1, Synth.SOFT, 0.5, 1.0, 0.006, 1.0)
	var arp := [74, 78, 81, 86, 90, 93, 98]
	for i in arp.size():
		s.bell(0.1 + i * 0.09, 1.0, Synth.midi(arp[i]), 0.2, 2.0, 1.2, 3.5)
	s.noise(0.0, 2.0, 0.1, 4000.0, 9000.0, 0.4, 1.5, 3000.0)
	return s


static func _flight(_v: int) -> Synth:
	var s := Synth.new(1.4, 55)
	s.noise(0.0, 0.7, 0.4, 400.0, 6000.0, 0.15, 1.0, 300.0, 0.3)
	for i in 4:
		s.bell(0.3 + i * 0.1, 0.8, Synth.midi([74, 79, 83, 86][i]), 0.22, 2.0, 1.0, 3.5)
	return s


static func _checkpoint(_v: int) -> Synth:
	var s := Synth.new(2.0, 56)
	s.bell(0.0, 1.9, Synth.midi(79), 0.4, 3.5, 2.5, 3.0)
	s.bell(0.0, 1.5, Synth.midi(86), 0.15, 2.0, 1.0, 3.5)
	s.bell(0.25, 1.5, Synth.midi(83), 0.2, 3.5, 1.5, 3.5)
	return s


static func _plate_on(_v: int) -> Synth:
	var s := Synth.new(0.3, 57)
	s.noise(0.0, 0.12, 0.6, 900.0, 200.0, 0.002, 4.0)
	s.tone(0.0, 0.18, 95.0, 60.0, 0.6, Synth.SINE, 0.002, 3.0)
	s.bell(0.05, 0.25, 660.0, 0.12, 1.5, 0.6, 3.0, 0.01)
	return s


static func _plate_off(_v: int) -> Synth:
	var s := Synth.new(0.2, 58)
	s.noise(0.0, 0.08, 0.4, 1300.0, 300.0, 0.002, 4.0)
	s.tone(0.0, 0.12, 130.0, 90.0, 0.4, Synth.SINE, 0.002, 3.0)
	return s


static func _gate(_v: int) -> Synth:
	var s := Synth.new(1.6, 59)
	s.tone(0.0, 1.4, 55.0, 48.0, 0.4, Synth.SAW, 0.15, 0.5, 0.04, 0.4)
	s.noise(0.0, 1.5, 0.7, 450.0, 200.0, 0.1, 0.5, 60.0, 0.5)
	s.noise(0.05, 1.3, 0.25, 2500.0, 1500.0, 0.2, 0.5, 900.0, 0.4)
	s.lowpass(2500.0)
	s.tone(1.3, 0.25, 90.0, 50.0, 0.6, Synth.SINE, 0.002, 3.0)
	return s


static func _rubble_tap(_v: int) -> Synth:
	var s := Synth.new(0.14, 60)
	s.noise(0.0, 0.06, 0.5, 3500.0, 900.0, 0.001, 5.0, 300.0)
	s.tone(0.0, 0.06, 420.0, 300.0, 0.25, Synth.TRI, 0.001, 4.0)
	return s


static func _smash(_v: int) -> Synth:
	var s := Synth.new(1.3, 61)
	s.tone(0.0, 0.5, 80.0, 35.0, 0.9, Synth.SINE, 0.002, 2.5)
	s.noise(0.0, 0.5, 0.8, 2500.0, 200.0, 0.002, 3.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 61
	for i in 14:
		var t := 0.08 + rng.randf() * 0.9
		s.noise(t, 0.07, 0.35 * (1.0 - t), rng.randf_range(1500.0, 4500.0), 500.0, 0.001, 5.0, 200.0)
	return s


static func _pound_up(_v: int) -> Synth:
	var s := Synth.new(0.35, 62)
	s.noise(0.0, 0.3, 0.4, 300.0, 2500.0, 0.05, 1.0, 150.0, 0.12)
	s.tone(0.0, 0.25, 150.0, 300.0, 0.25, Synth.SOFT, 0.02, 1.0)
	return s


static func _pound(_v: int) -> Synth:
	var s := Synth.new(0.9, 63)
	s.tone(0.0, 0.6, 95.0, 32.0, 1.0, Synth.SINE, 0.001, 2.5)
	s.tone(0.0, 0.2, 190.0, 60.0, 0.4, Synth.TRI, 0.001, 3.0)
	s.noise(0.0, 0.5, 0.85, 1400.0, 90.0, 0.001, 3.0)
	s.noise(0.0, 0.08, 0.4, 5000.0, 1500.0, 0.001, 5.0, 800.0)
	return s


static func _zip(_v: int) -> Synth:
	var s := Synth.new(0.3, 64)
	s.noise(0.0, 0.22, 0.5, 2000.0, 7000.0, 0.01, 1.5, 1200.0, 0.1)
	s.tone(0.0, 0.16, 600.0, 1600.0, 0.18, Synth.SAW, 0.003, 2.0)
	s.lowpass(6000.0)
	return s


static func _tendril(_v: int) -> Synth:
	var s := Synth.new(0.2, 65)
	s.noise(0.0, 0.06, 0.3, 800.0, 3000.0, 0.03, 1.0, 300.0)
	s.noise(0.055, 0.05, 0.7, 7000.0, 2000.0, 0.0005, 6.0, 1500.0)
	s.tone(0.055, 0.08, 1300.0, 300.0, 0.25, Synth.SINE, 0.001, 3.0)
	return s


static func _attach(_v: int) -> Synth:
	var s := Synth.new(0.25, 66)
	s.noise(0.0, 0.05, 0.5, 4500.0, 1500.0, 0.001, 5.0, 600.0)
	s.tone(0.0, 0.2, 420.0, 340.0, 0.35, Synth.TRI, 0.001, 4.0)
	s.tone(0.0, 0.15, 210.0, 170.0, 0.25, Synth.SINE, 0.001, 4.0)
	return s


static func _release(_v: int) -> Synth:
	var s := Synth.new(0.3, 67)
	s.noise(0.0, 0.25, 0.45, 900.0, 4500.0, 0.03, 1.5, 400.0, 0.12)
	s.tone(0.0, 0.18, 400.0, 800.0, 0.2, Synth.SOFT, 0.01, 2.0)
	return s


static func _splash(_v: int) -> Synth:
	var s := Synth.new(1.0, 68)
	s.noise(0.0, 0.6, 0.8, 3500.0, 350.0, 0.005, 2.5, 150.0)
	s.tone(0.0, 0.15, 200.0, 80.0, 0.4, Synth.SINE, 0.002, 3.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 68
	for i in 9:
		var f := rng.randf_range(700.0, 1800.0)
		s.tone(0.1 + rng.randf() * 0.6, 0.05, f, f * 1.6, 0.18, Synth.SINE, 0.002, 3.0)
	return s


# --- Party and interface ----------------------------------------------------

static func _switch(_v: int) -> Synth:
	var s := Synth.new(0.22, 71)
	s.tone(0.0, 0.08, Synth.midi(76), Synth.midi(76), 0.3, Synth.TRI, 0.003, 3.0)
	s.tone(0.07, 0.12, Synth.midi(83), Synth.midi(83), 0.3, Synth.TRI, 0.003, 3.0)
	return s


static func _recruit(_v: int) -> Synth:
	var s := Synth.new(1.0, 72)
	var notes := [67, 71, 74, 79]
	for i in notes.size():
		s.tone(i * 0.1, 0.16 if i < 3 else 0.6, Synth.midi(notes[i]), Synth.midi(notes[i]), 0.3, Synth.TRI, 0.004, 2.0, 0.0 if i < 3 else 0.008)
		s.bell(i * 0.1, 0.4, Synth.midi(notes[i] + 12), 0.1, 2.0, 1.0, 4.0)
	return s


## Boxy's whistle when giving an order.
static func _order(_v: int) -> Synth:
	var s := Synth.new(0.4, 73)
	s.tone(0.0, 0.12, 1500.0, 2100.0, 0.35, Synth.SINE, 0.01, 0.5, 0.0, 0.03)
	s.tone(0.13, 0.2, 2100.0, 1600.0, 0.35, Synth.SINE, 0.01, 1.0, 0.02, 0.08)
	s.noise(0.0, 0.33, 0.05, 4000.0, 4000.0, 0.02, 0.5, 2500.0)
	return s


static func _hold(_v: int) -> Synth:
	var s := Synth.new(0.25, 74)
	s.tone(0.0, 0.1, Synth.midi(79), Synth.midi(79), 0.3, Synth.TRI, 0.003, 3.0)
	s.tone(0.09, 0.14, Synth.midi(72), Synth.midi(72), 0.3, Synth.TRI, 0.003, 3.0)
	return s


static func _bloom(_v: int) -> Synth:
	var s := Synth.new(0.4, 75)
	s.tone(0.0, 0.22, 180.0, 720.0, 0.45, Synth.SINE, 0.005, 2.0, 0.05)
	s.noise(0.15, 0.06, 0.25, 2000.0, 600.0, 0.001, 4.0)
	s.bell(0.17, 0.2, 1440.0, 0.12, 2.0, 0.6)
	return s


static func _knock(v: int) -> Synth:
	var s := Synth.new(0.16, 76 + v)
	s.tone(0.0, 0.1, 230.0 + v * 30.0, 190.0, 0.5, Synth.TRI, 0.001, 4.0)
	s.tone(0.0, 0.06, 480.0 + v * 50.0, 440.0, 0.25, Synth.SINE, 0.001, 5.0)
	s.noise(0.0, 0.04, 0.4, 2800.0, 800.0, 0.001, 5.0, 200.0)
	return s


static func _thud(_v: int) -> Synth:
	var s := Synth.new(0.3, 79)
	s.tone(0.0, 0.25, 75.0, 42.0, 0.8, Synth.SINE, 0.001, 3.0)
	s.noise(0.0, 0.18, 0.6, 700.0, 100.0, 0.001, 3.0)
	return s


static func _plop(v: int) -> Synth:
	var s := Synth.new(0.1, 80 + v)
	s.tone(0.0, 0.07, 260.0 + v * 40.0, 120.0, 0.45, Synth.SINE, 0.001, 3.0)
	s.noise(0.0, 0.03, 0.3, 2000.0, 600.0, 0.001, 4.0)
	return s


static func _tick(_v: int) -> Synth:
	var s := Synth.new(0.06, 83)
	s.bell(0.0, 0.05, 1700.0, 0.3, 1.0, 0.3, 4.0)
	return s


static func _deny(_v: int) -> Synth:
	var s := Synth.new(0.3, 84)
	s.tone(0.0, 0.11, 170.0, 165.0, 0.3, Synth.SQUARE, 0.003, 1.0)
	s.tone(0.13, 0.15, 130.0, 125.0, 0.3, Synth.SQUARE, 0.003, 1.0)
	s.lowpass(1800.0)
	return s


# --- The boss ---------------------------------------------------------------

static func _boss_roar(_v: int) -> Synth:
	var s := Synth.new(1.8, 91)
	s.tone(0.0, 1.6, 78.0, 52.0, 0.4, Synth.SAW, 0.18, 0.8, 0.12, 0.5)
	s.tone(0.0, 1.6, 117.0, 80.0, 0.25, Synth.SAW, 0.2, 0.8, 0.15, 0.5)
	s.tone(0.0, 1.5, 58.0, 40.0, 0.3, Synth.SQUARE, 0.15, 0.8, 0.1, 0.5)
	s.noise(0.0, 1.6, 0.45, 900.0, 400.0, 0.15, 0.8, 120.0, 0.5)
	s.lowpass(1400.0)
	return s


static func _boss_hurt(_v: int) -> Synth:
	var s := Synth.new(0.4, 92)
	s.tone(0.0, 0.35, 140.0, 85.0, 0.4, Synth.SAW, 0.02, 1.5, 0.15)
	s.noise(0.0, 0.1, 0.5, 2500.0, 500.0, 0.001, 4.0)
	s.lowpass(1600.0)
	return s


static func _boss_slam(_v: int) -> Synth:
	var s := Synth.new(1.2, 93)
	s.tone(0.0, 0.9, 70.0, 26.0, 1.0, Synth.SINE, 0.001, 2.0)
	s.noise(0.0, 0.8, 0.9, 1100.0, 70.0, 0.001, 2.5)
	s.noise(0.0, 0.1, 0.4, 4500.0, 1200.0, 0.001, 5.0, 600.0)
	return s


static func _boss_leap(_v: int) -> Synth:
	var s := Synth.new(0.6, 94)
	s.noise(0.0, 0.5, 0.5, 200.0, 1500.0, 0.05, 1.0, 60.0, 0.25)
	s.tone(0.0, 0.4, 90.0, 140.0, 0.3, Synth.SAW, 0.05, 1.0, 0.1)
	s.lowpass(1500.0)
	return s


static func _boss_die(_v: int) -> Synth:
	var s := Synth.new(3.2, 95)
	s.tone(0.0, 2.4, 110.0, 30.0, 0.4, Synth.SAW, 0.05, 1.0, 0.15, 1.0)
	s.tone(0.0, 2.4, 165.0, 40.0, 0.25, Synth.SAW, 0.05, 1.0, 0.2, 1.0)
	for i in 4:
		s.tone(0.3 + i * 0.55, 0.6, 80.0, 30.0, 0.7, Synth.SINE, 0.001, 2.5)
		s.noise(0.3 + i * 0.55, 0.5, 0.6, 1500.0, 100.0, 0.001, 3.0)
	s.lowpass(2000.0)
	return s


# --- Ambience ---------------------------------------------------------------

static func _bird(v: int) -> Synth:
	var s := Synth.new(1.0, 101 + v)
	var rng := RandomNumberGenerator.new()
	rng.seed = 101 + v * 17
	var t := 0.0
	var base := rng.randf_range(2600.0, 3800.0)
	var kind := v % 4
	var count: int = [3, 7, 2, 4][kind]
	for i in count:
		match kind:
			0:  # tweet tweet tweet
				s.tone(t, 0.08, base, base * 1.35, 0.4, Synth.SINE, 0.005, 2.0)
				t += 0.14
			1:  # a fast trill
				s.tone(t, 0.035, base * 1.15, base, 0.35, Synth.SINE, 0.003, 1.5)
				t += 0.045
			2:  # a falling whistle, twice
				s.tone(t, 0.25, base * 1.3, base * 0.8, 0.4, Synth.SINE, 0.02, 1.0, 0.02)
				t += 0.35
			_:  # chirrup
				var f := base * (1.0 + 0.15 * (i % 2))
				s.tone(t, 0.06, f * 0.9, f * 1.2, 0.4, Synth.SINE, 0.004, 2.0, 0.04)
				t += 0.09
	return s


static func _owl(_v: int) -> Synth:
	var s := Synth.new(1.6, 102)
	s.tone(0.0, 0.32, 390.0, 360.0, 0.4, Synth.SINE, 0.06, 0.5, 0.0, 0.15)
	s.tone(0.55, 0.22, 400.0, 380.0, 0.3, Synth.SINE, 0.05, 0.5, 0.0, 0.1)
	s.tone(0.85, 0.5, 395.0, 350.0, 0.4, Synth.SINE, 0.06, 0.5, 0.01, 0.25)
	s.noise(0.0, 1.4, 0.03, 600.0, 600.0, 0.1, 0.5, 300.0)
	return s


## A slow swelling breeze. Loop lengths divide the LFO periods so they wrap.
static func _wind() -> Synth:
	var length := 8.0
	var s := Synth.new(length + 1.0, 111)
	s.noise(0.0, length + 1.0, 1.0, 380.0, 380.0, 0.001, 0.0, 40.0, 0.001)
	var g := Synth.new(length + 1.0, 112)
	g.noise(0.0, length + 1.0, 0.25, 1400.0, 1400.0, 0.001, 0.0, 700.0, 0.001)
	for i in s.buf.size():
		var t := float(i) / Synth.RATE
		var swell := 0.55 + 0.3 * sin(TAU * t / 8.0) + 0.15 * sin(TAU * t / 2.0 + 1.0)
		s.buf[i] = s.buf[i] * swell + g.buf[i] * swell * swell
	s.fold(length, true)
	return s


## Crickets and a distant katydid.
static func _insects() -> Synth:
	var length := 4.4
	var s := Synth.new(length, 113)
	for c in 2:
		var f := 4300.0 if c == 0 else 5100.0
		var period := 0.55 if c == 0 else 0.7333
		var t := 0.1 if c == 0 else 0.33
		var amp := 0.35 if c == 0 else 0.2
		while t < length - 0.1:
			for p in 3:
				s.tone(t + p * 0.03, 0.018, f, f, amp, Synth.SINE, 0.003, 0.5, 0.0, 0.006)
			t += period
	var buzz := Synth.new(length + 0.5, 114)
	buzz.noise(0.0, length + 0.5, 0.06, 7000.0, 7000.0, 0.001, 0.0, 5000.0, 0.001)
	for i in buzz.buf.size():
		buzz.buf[i] *= 0.5 + 0.5 * sin(TAU * float(i) / Synth.RATE * 45.0)
	buzz.fold(length, true)
	s.mix(buzz)
	return s


## A low unsettling hum for the boss arena.
static func _drone() -> Synth:
	var length := 8.0
	var s := Synth.new(length + 1.0, 115)
	s.tone(0.0, length + 1.0, 55.0, 55.0, 0.3, Synth.SOFT, 0.001, 0.0, 0.0, 0.001)
	s.tone(0.0, length + 1.0, 55.25, 55.25, 0.25, Synth.SOFT, 0.001, 0.0, 0.0, 0.001)
	s.tone(0.0, length + 1.0, 82.4, 82.4, 0.12, Synth.SINE, 0.001, 0.0, 0.0, 0.001)
	s.noise(0.0, length + 1.0, 0.2, 250.0, 250.0, 0.001, 0.0, 40.0, 0.001)
	s.fold(length, true)
	return s


static func _jet() -> Synth:
	var s := Synth.new(1.3, 116)
	s.noise(0.0, 1.3, 0.8, 2500.0, 2500.0, 0.001, 0.0, 300.0, 0.001)
	s.noise(0.0, 1.3, 0.5, 300.0, 300.0, 0.001, 0.0, 40.0, 0.001)
	s.fold(1.0, true)
	return s


static func _rush() -> Synth:
	var s := Synth.new(2.5, 117)
	s.noise(0.0, 2.5, 0.8, 900.0, 900.0, 0.001, 0.0, 150.0, 0.001)
	for i in s.buf.size():
		s.buf[i] *= 0.8 + 0.2 * sin(TAU * float(i) / Synth.RATE * 1.5)
	s.fold(2.0, true)
	return s
