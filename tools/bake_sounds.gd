extends SceneTree
## Renders all the sound (or reuses user://sound_cache if it's up to date)
## and copies it into res://sound_cache, which exports ship with.
## Run it after changing any sound recipe, before exporting:
##   godot --headless -s tools/bake_sounds.gd

const SOURCES := {
	effects = ["audio", "synth", "sound_bank"],
	ambience = ["audio", "synth", "sound_bank"],
	explore = ["audio", "synth", "music"],
	boss = ["audio", "synth", "music"],
	victory = ["audio", "synth", "music"],
}

var _audio: Node


func _process(_delta: float) -> bool:
	if _audio == null:
		_audio = root.get_node("Audio")
	for t: int in _audio.get("_tasks"):
		if not WorkerThreadPool.is_task_completed(t):
			return false
	DirAccess.make_dir_recursive_absolute("res://sound_cache")
	for name: String in SOURCES:
		var key: int = _audio.call("_cache_key", SOURCES[name])
		var baked := "res://sound_cache/%s.bin" % name
		if _key_of(baked) == key:
			print("up to date ", name)
			continue
		# Not baked yet, so the Audio autoload just rendered it into user://.
		var fresh := "user://sound_cache/%s.bin" % name
		if _key_of(fresh) != key:
			push_error("no up-to-date render of " + name)
			continue
		DirAccess.copy_absolute(fresh, baked)
		print("baked ", name)
	quit()
	return true


func _key_of(path: String) -> int:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return -1
	var stored = f.get_var()
	return stored.get("key", -1) if stored is Dictionary else -1
