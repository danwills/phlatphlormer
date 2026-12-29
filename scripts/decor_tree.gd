class_name DecorTree
extends Node2D
## A big leafy tree behind the action, painted once into a single mesh.
## `haze` fades it toward the sky for trees further back.

var height := 320.0
var haze := 0.0
var palette: Array = Flora.LEAVES


func _ready() -> void:
	z_index = -3 if haze < 0.1 else -4
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(position)
	var p := Paint.new()
	Flora.tree(p, rng, Vector2.ZERO, height, palette, haze)
	add_child(p.instance())
