class_name Music
extends RefCounted
## The soundtrack, composed and rendered in code with Synth.
##   explore  a gentle folk-ish loop in D major: soft pad, plucked bass,
##            twinkling arpeggios, a flute melody with an echo, light shaker
##   boss     a driving D minor loop: drums, a growling bass, dark strings,
##            and a lead that comes in the second time round
##   victory  a short fanfare after the boss falls


const MAJOR := [0, 4, 7]
const MINOR := [0, 3, 7]


static func explore() -> AudioStreamWAV:
	var beat := 60.0 / 92.0
	var bar := beat * 4.0
	var prog := ["D", "Bm", "G", "A", "D", "F#m", "G", "A", "Bm", "G", "D", "A", "Bm", "G", "Em", "A"]
	var length := bar * prog.size()
	var s := Synth.new(length + 3.0, 7)
	var rng := RandomNumberGenerator.new()
	rng.seed = 92
	var scale := [69, 71, 74, 76, 78, 81, 83, 86, 88]  # D major pentatonic, A4 to E6
	# One phrase of melody (rhythm and contour) for bars 3-8, played again
	# over the different chords in bars 11-16.
	var rhythms := [
		[[0, 1.5], [1.5, 0.5], [2, 2]],
		[[0, 1], [1, 1], [2, 1], [3, 1]],
		[[0, 3], [3, 1]],
		[[0, 0.5], [0.5, 0.5], [1, 1], [2, 2]],
		[[0, 2], [2, 1.5], [3.5, 0.5]],
	]
	var phrase := []
	var idx := 4
	for b in 6:
		var r: Array = rhythms[rng.randi() % rhythms.size()] if b < 5 else [[0, 4]]
		var notes := []
		for n: Array in r:
			idx = clampi(idx + [-2, -1, -1, 0, 1, 1, 2][rng.randi() % 7], 0, scale.size() - 1)
			notes.append([n[0], n[1], idx])
		phrase.append(notes)

	# Bars with the same chord sound the same apart from the melody, so each
	# is rendered once and mixed in wherever it's needed.
	var bars := {}
	var perc := _explore_perc(beat)
	for b in prog.size():
		var t0 := b * bar
		var chord := _chord(prog[b])
		var root: int = chord[0]
		var key: String = prog[b] + ("q" if b < 4 else "")
		if not bars.has(key):
			bars[key] = _explore_bar(chord, beat, b < 4)
		s.mix(bars[key], 1.0, t0)
		s.mix(perc, 1.0, t0)
		# Melody.
		var m := b - 2 if b < 8 else b - 10
		if m >= 0 and m < phrase.size():
			for n: Array in phrase[m]:
				var note := _fit(scale[n[2]], chord) if n[0] == 0 else int(scale[n[2]])
				if m == phrase.size() - 1:
					note = _fit(note, [root])
				var start := t0 + float(n[0]) * beat
				var dur := float(n[1]) * beat
				var f := Synth.midi(note)
				s.tone(start, dur + 0.1, f, f, 0.15, Synth.SINE, 0.05, 0.8, 0.006, minf(0.2, dur * 0.5))
				s.tone(start, dur + 0.1, f * 2.0, f * 2.0, 0.02, Synth.SINE, 0.05, 1.5, 0.006, minf(0.2, dur * 0.5))
				# Echo, three eighths later.
				s.tone(start + beat * 1.5, dur + 0.1, f, f, 0.05, Synth.SINE, 0.05, 1.0, 0.006, minf(0.2, dur * 0.5))
	s.fold(length)
	return s.wav(true, 0.85)


## Pad, plucked bass and arpeggio for one bar of a chord.
static func _explore_bar(chord: Array, beat: float, quiet: bool) -> Synth:
	var bar := beat * 4.0
	var s := Synth.new(bar + 1.0, chord[0])
	var tones := _voice(chord, 57, 69)
	for note: int in tones:
		s.tone(0.0, bar + 0.5, Synth.midi(note), Synth.midi(note), 0.07, Synth.SOFT, 0.5, 0.4, 0.004, 0.6)
	var bass: int = chord[0]
	while bass > 47:
		bass -= 12
	for hit: Array in [[0.0, 1.4, 0], [1.5, 0.5, 7], [2.0, 1.4, 0], [3.5, 0.5, 12]]:
		var f := Synth.midi(bass + hit[2])
		s.tone(hit[0] * beat, hit[1] * beat + 0.15, f, f, 0.28, Synth.SOFT, 0.01, 2.2)
	var arp: Array = tones.map(func(n: int) -> int: return n + 12)
	arp.append(tones[0] + 24)
	var amp := 0.05 if quiet else 0.085
	for i in 8:
		var note: int = arp[[0, 1, 2, 3, 1, 2, 3, 2][i]]
		s.bell(i * beat * 0.5, 0.6, Synth.midi(note), amp, 2.0, 0.7, 5.0)
	return s


## Shaker on the eighths, a soft kick and rim.
static func _explore_perc(beat: float) -> Synth:
	var s := Synth.new(beat * 4.0 + 0.2, 3)
	for i in 8:
		s.noise(i * beat * 0.5, 0.05, 0.03 if i % 2 == 0 else 0.05, 9000.0, 7000.0, 0.002, 4.0, 4000.0)
	for k in [0, 2]:
		s.tone(k * beat, 0.18, 120.0, 45.0, 0.3, Synth.SINE, 0.002, 4.0)
	for k in [1, 3]:
		s.noise(k * beat, 0.05, 0.06, 3200.0, 1800.0, 0.001, 4.0, 1200.0)
	return s


static func boss() -> AudioStreamWAV:
	var beat := 60.0 / 150.0
	var bar := beat * 4.0
	var prog := ["Dm", "Dm", "Bb", "C", "Dm", "Dm", "Gm", "A"]
	var bars := prog.size() * 2
	var length := bar * bars
	var s := Synth.new(length + 2.0, 13)
	var lead_notes := [[74, 0, 2], [77, 2, 1], [76, 3, 1], [74, 4, 3], [69, 7, 1],
			[70, 8, 2], [72, 10, 1], [74, 11, 1], [76, 12, 4],
			[74, 16, 2], [77, 18, 1], [81, 19, 1], [79, 20, 2], [77, 22, 1], [76, 23, 1],
			[74, 24, 2], [70, 26, 2], [73, 28, 4]]
	var lows := {}
	var drums := _boss_drums(beat)
	for b in bars:
		var t0 := b * bar
		var chord := _chord(prog[b % prog.size()])
		if not lows.has(prog[b % prog.size()]):
			lows[prog[b % prog.size()]] = _boss_low(chord, beat)
		s.mix(lows[prog[b % prog.size()]], 1.0, t0)
		s.mix(drums, 1.0, t0)
		# Stabbing arpeggio the first time round, the lead the second.
		if b < prog.size():
			for i in 4:
				var note: int = _voice(chord, 62, 74)[i % 3]
				var f := Synth.midi(note)
				s.tone(t0 + (i + 0.5) * beat, beat * 0.3, f, f, 0.06, Synth.SQUARE, 0.003, 3.0)
	for n: Array in lead_notes:
		var start: float = prog.size() * bar + float(n[1]) * beat
		var dur: float = float(n[2]) * beat
		var f := Synth.midi(n[0])
		s.tone(start, dur, f, f, 0.1, Synth.SQUARE, 0.02, 0.6, 0.01, minf(0.15, dur * 0.4))
		s.tone(start, dur, f * 0.5, f * 0.5, 0.06, Synth.SINE, 0.02, 0.6, 0.01, minf(0.15, dur * 0.4))
	s.lowpass(7000.0)
	s.fold(length)
	return s.wav(true, 0.85)


## Growling eighth-note bass and dark strings for one bar, muffled.
static func _boss_low(chord: Array, beat: float) -> Synth:
	var bar := beat * 4.0
	var s := Synth.new(bar + 0.5, chord[0])
	var bass: int = chord[0]
	while bass > 45:
		bass -= 12
	while bass < 33:
		bass += 12
	for i in 8:
		var f := Synth.midi(bass + [0, 0, 12, 0, 0, 7, 0, 12][i])
		s.tone(i * beat * 0.5, beat * 0.45, f, f, 0.3, Synth.SAW, 0.003, 2.5)
	for note: int in _voice(chord, 50, 62):
		s.tone(0.0, bar + 0.3, Synth.midi(note), Synth.midi(note), 0.08, Synth.SAW, 0.15, 0.3, 0.005, 0.3)
	s.lowpass(900.0)
	return s


static func _boss_drums(beat: float) -> Synth:
	var s := Synth.new(beat * 4.0 + 0.3, 5)
	for k in [0.0, 2.0, 2.5]:
		s.tone(k * beat, 0.25, 150.0, 40.0, 0.6, Synth.SINE, 0.001, 3.5)
		s.noise(k * beat, 0.012, 0.15, 4000.0, 2000.0, 0.0005, 3.0)
	for k in [1.0, 3.0]:
		s.noise(k * beat, 0.16, 0.3, 6000.0, 2000.0, 0.001, 4.0, 900.0)
		s.tone(k * beat, 0.08, 220.0, 170.0, 0.18, Synth.TRI, 0.001, 3.0)
	for i in 8:
		var open := i == 7
		s.noise(i * beat * 0.5, 0.15 if open else 0.03, 0.06 if open else 0.035, 10000.0, 9000.0, 0.001, 3.0 if open else 5.0, 6000.0)
	return s


static func victory() -> AudioStreamWAV:
	var s := Synth.new(4.0, 21)
	var beat := 0.25
	var run := [62, 66, 69, 74, 78, 81]
	for i in run.size():
		var f := Synth.midi(run[i])
		s.tone(i * beat * 0.5, beat, f, f, 0.15, Synth.SQUARE, 0.004, 2.0)
		s.bell(i * beat * 0.5, 0.5, f * 2.0, 0.08, 2.0, 1.0, 4.0)
	var t := run.size() * beat * 0.5
	for note: int in [62, 66, 69, 74, 78]:
		s.tone(t, 2.6, Synth.midi(note), Synth.midi(note), 0.09, Synth.SOFT, 0.02, 1.0, 0.006, 1.2)
	s.tone(t, 2.6, Synth.midi(86), Synth.midi(86), 0.08, Synth.SQUARE, 0.02, 1.0, 0.01, 1.2)
	s.tone(t, 0.6, 110.0, 40.0, 0.6, Synth.SINE, 0.001, 3.0)
	s.noise(t, 2.5, 0.12, 9000.0, 5000.0, 0.005, 3.0, 4000.0)
	s.lowpass(8000.0)
	return s.wav(false, 0.85)


## Root and tones of a chord name such as "F#m".
static func _chord(name: String) -> Array:
	var roots := {C = 48, D = 50, E = 52, F = 53, G = 55, A = 57, B = 59}
	var root: int = roots[name[0]]
	var rest := name.substr(1)
	if rest.begins_with("#"):
		root += 1
		rest = rest.substr(1)
	elif rest.begins_with("b"):
		root -= 1
		rest = rest.substr(1)
	var shape: Array = MINOR if rest == "m" else MAJOR
	return shape.map(func(i: int) -> int: return root + i)


## The chord's tones each moved into the octave range lo..hi.
static func _voice(chord: Array, lo: int, hi: int) -> Array:
	var out := []
	for n: int in chord:
		while n < lo:
			n += 12
		while n > hi:
			n -= 12
		out.append(n)
	out.sort()
	return out


## The chord tone nearest to `note`.
static func _fit(note: int, chord: Array) -> int:
	var best := note
	var best_d := 99
	for c: int in chord:
		for o in range(-24, 25, 12):
			var d := absi(c + o - note)
			if d < best_d:
				best_d = d
				best = c + o
	return best
