class_name Synth
extends RefCounted
## A tiny offline synthesiser. Every sound in the game is built from these
## few primitives into a sample buffer at startup, then turned into an
## AudioStreamWAV, so there are no audio files at all.
##   tone   an oscillator note with a pitch glide, vibrato and an envelope
##   bell   a two-operator FM note: chimes, clinks, plucks
##   noise  filtered white noise with a sweeping cutoff: whooshes, thuds, hiss
## Envelopes: a linear attack, then an exponential decay (`curve`), then a
## linear release over the last `rel` seconds (the whole note by default).

const RATE := 24000

enum { SINE, TRI, SQUARE, SAW, SOFT }

var buf := PackedFloat32Array()
var _seed := 1


func _init(seconds: float, seed_ := 1) -> void:
	buf.resize(int(seconds * RATE))
	_seed = seed_


static func midi(note: float) -> float:
	return 440.0 * pow(2.0, (note - 69.0) / 12.0)


func tone(t0: float, dur: float, f0: float, f1: float, amp: float, wave := SINE,
		attack := 0.004, curve := 3.0, vib := 0.0, rel := -1.0) -> void:
	var start := int(t0 * RATE)
	var full := maxi(1, int(dur * RATE))
	var n := mini(full, buf.size() - start)
	if n <= 0 or start < 0:
		return
	var na := maxi(1, int(attack * RATE))
	var nr := full if rel < 0.0 else maxi(1, int(rel * RATE))
	var ratio := pow(f1 / f0, 1.0 / full)
	var k := exp(-curve / full)
	var inv := 1.0 / RATE
	var vstep := 5.5 * inv
	var f := f0
	var env := amp
	var p := 0.0
	var vp := 0.0
	for i in n:
		var ff := f
		if vib > 0.0:
			ff *= 1.0 + vib * sin(TAU * vp)
			vp += vstep
		p += ff * inv
		p -= floorf(p)
		var s: float
		if wave == SINE:
			s = sin(TAU * p)
		elif wave == TRI:
			s = 4.0 * absf(p - 0.5) - 1.0
		elif wave == SQUARE:
			s = clampf(sin(TAU * p) * 3.0, -1.0, 1.0)
		elif wave == SAW:
			s = 2.0 * p - 1.0
		else:
			var x := TAU * p
			s = sin(x) + 0.3 * sin(2.0 * x) + 0.12 * sin(3.0 * x)
		var a := env
		if i < na:
			a *= float(i) / na
		var left := full - i
		if left < nr:
			a *= float(left) / nr
		buf[start + i] += s * a
		env *= k
		f *= ratio


func bell(t0: float, dur: float, f: float, amp: float, ratio := 3.5, index := 2.0,
		curve := 5.0, attack := 0.002) -> void:
	var start := int(t0 * RATE)
	var full := maxi(1, int(dur * RATE))
	var n := mini(full, buf.size() - start)
	if n <= 0 or start < 0:
		return
	var na := maxi(1, int(attack * RATE))
	var k := exp(-curve / full)
	var step := f / RATE
	var mstep := f * ratio / RATE
	var env := 1.0
	var p := 0.0
	var pm := 0.0
	for i in n:
		p += step
		pm += mstep
		var s := sin(TAU * p + index * env * env * sin(TAU * pm))
		var a := env * amp * float(full - i) / full
		if i < na:
			a *= float(i) / na
		buf[start + i] += s * a
		env *= k


## White noise through two one-pole lowpasses (cutoff gliding from `cut0`
## to `cut1`), minus a lowpass at `hp` if given. `amp` is the peak level.
func noise(t0: float, dur: float, amp: float, cut0: float, cut1: float, attack := 0.003,
		curve := 4.0, hp := 0.0, rel := -1.0) -> void:
	var start := int(t0 * RATE)
	var full := maxi(1, int(dur * RATE))
	var n := mini(full, buf.size() - start)
	if n <= 0 or start < 0:
		return
	var tmp := PackedFloat32Array()
	tmp.resize(n)
	var na := maxi(1, int(attack * RATE))
	var nr := full if rel < 0.0 else maxi(1, int(rel * RATE))
	var ratio := pow(cut1 / cut0, 1.0 / full)
	var k := exp(-curve / full)
	var w := TAU / RATE
	var ah := 1.0 - exp(-w * hp) if hp > 0.0 else 0.0
	var fc := cut0
	var env := 1.0
	var y1 := 0.0
	var y2 := 0.0
	var yh := 0.0
	var s := _seed
	var peak := 0.0
	for i in n:
		s = (s * 1103515245 + 12345) & 0x7fffffff
		var x := float(s) / 1073741823.5 - 1.0
		var a := 1.0 - exp(-w * fc)
		y1 += a * (x - y1)
		y2 += a * (y1 - y2)
		var y := y2
		if hp > 0.0:
			yh += ah * (y - yh)
			y -= yh
		var e := env
		if i < na:
			e *= float(i) / na
		var left := full - i
		if left < nr:
			e *= float(left) / nr
		y *= e
		tmp[i] = y
		peak = maxf(peak, absf(y))
		env *= k
		fc *= ratio
	_seed = s
	if peak <= 0.0:
		return
	var g := amp / peak
	for i in n:
		buf[start + i] += tmp[i] * g


## A gentle one-pole lowpass over the whole buffer.
func lowpass(cutoff: float) -> void:
	var a := 1.0 - exp(-TAU * cutoff / RATE)
	var y := 0.0
	for i in buf.size():
		y += a * (buf[i] - y)
		buf[i] = y


## Mixes another buffer in (same rate), starting at `t0` seconds.
func mix(other: Synth, gain := 1.0, t0 := 0.0) -> void:
	var start := int(t0 * RATE)
	var n := mini(other.buf.size(), buf.size() - start)
	for i in n:
		buf[start + i] += other.buf[i] * gain


## Makes the buffer loop seamlessly: whatever ran past `length` seconds (note
## tails, or extra noise) is folded back onto the start.
func fold(length: float, crossfade := false) -> void:
	var n := int(length * RATE)
	var tail := buf.size() - n
	for i in tail:
		if crossfade:
			var t := float(i) / tail
			buf[i] = buf[i] * sqrt(t) + buf[n + i] * sqrt(1.0 - t)
		else:
			buf[i] += buf[n + i]
	buf.resize(n)


func wav(loop := false, peak := 0.9) -> AudioStreamWAV:
	var m := 0.0
	for v in buf:
		m = maxf(m, absf(v))
	var g := peak / m if m > 0.0 else 1.0
	var bytes := PackedByteArray()
	bytes.resize(buf.size() * 2)
	for i in buf.size():
		bytes.encode_s16(i * 2, int(buf[i] * g * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = buf.size()
	return w
