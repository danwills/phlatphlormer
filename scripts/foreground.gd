class_name Foreground
extends Node2D
## Dark, out-of-focus ferns and leaves drifting past in front of the action,
## for depth. A handful of meshes painted once are slid around from a
## CanvasLayer above the world.

const FACTOR := 1.35
const SPACING := 650.0
const VARIANTS := 4
const SLOTS := 5

var _meshes: Array[ArrayMesh] = []
var _slots: Array[MeshInstance2D] = []


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var dark: Array = [Color(0.02, 0.06, 0.04), Color(0.04, 0.1, 0.06), Color(0.07, 0.15, 0.08), Color(0.1, 0.2, 0.1)]
	for v in VARIANTS:
		var p := Paint.new()
		if v % 2 == 0:
			Flora.fern(p, rng, Vector2.ZERO, rng.randf_range(130.0, 190.0), dark)
		else:
			for k in rng.randi_range(4, 7):
				var dir := Vector2.from_angle(-PI * 0.5 + rng.randf_range(-1.1, 1.1))
				var length := rng.randf_range(70.0, 130.0)
				p.stroke(PackedVector2Array([Vector2.ZERO, dir * length * 0.5, dir * length]), 4.0, 2.0, dark[0], dark[1], 0.0, 0.3)
				p.leaf(dir * length * 0.9, dir, rng.randf_range(60.0, 100.0), rng.randf_range(26.0, 40.0), dark[rng.randi() % 3], 0.3, 1.0)
		_meshes.append(p.build())
	for i in SLOTS:
		var mi := MeshInstance2D.new()
		mi.material = Art.sway_material()
		add_child(mi)
		_slots.append(mi)


func _process(_delta: float) -> void:
	if Game.camera == null or not is_instance_valid(Game.camera):
		return
	var view := get_viewport_rect().size
	var cam := Game.camera.get_screen_center_position()
	var ox := cam.x * FACTOR
	var u := floorf((ox - 300.0) / SPACING) * SPACING
	var used := 0
	while u < ox + view.x + 300.0 and used < SLOTS:
		var h := hash(int(u))
		if h % 100 < 55:
			var mi := _slots[used]
			mi.visible = true
			mi.mesh = _meshes[h % VARIANTS]
			mi.position = Vector2(u + float(h % 200) - ox, view.y + 30.0 + clampf(300.0 - cam.y, -200.0, 200.0) * 0.15)
			var s := 0.8 + float((h >> 8) % 50) / 100.0
			mi.scale = Vector2(s if (h >> 4) % 2 == 0 else -s, s)
			used += 1
		u += SPACING
	for i in range(used, SLOTS):
		_slots[i].visible = false
