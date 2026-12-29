class_name SignPost
extends Node2D
## Wooden tutorial sign.

const WIDTH := 270.0
const FONT_SIZE := 17

var text := ""
## Shown instead while playing with the touch controls, if set.
var touch_text := ""
var _touch := false


func _ready() -> void:
	z_index = 1


func _process(_delta: float) -> void:
	if _touch != Game.touch and touch_text != "":
		_touch = Game.touch
		queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var shown := touch_text if _touch and touch_text != "" else text
	var text_size := font.get_multiline_string_size(shown, HORIZONTAL_ALIGNMENT_CENTER, WIDTH, FONT_SIZE)
	var board := Rect2(-WIDTH * 0.5 - 10.0, -56.0 - text_size.y - 14.0, WIDTH + 20.0, text_size.y + 14.0)
	# Post.
	draw_rect(Rect2(-5, board.end.y - 2.0, 10, -board.end.y + 2.0), Color(0.36, 0.25, 0.15))
	draw_rect(Rect2(1, board.end.y - 2.0, 4, -board.end.y + 2.0), Color(0.48, 0.35, 0.22))
	# Weathered planks.
	var planks := maxi(2, int(board.size.y / 18.0))
	var h := board.size.y / planks
	for i in planks:
		var r := Rect2(board.position + Vector2(0, h * i), Vector2(board.size.x, h))
		var wood := Color(0.7, 0.52, 0.32).darkened(0.06 * (i % 2))
		draw_rect(r, wood)
		draw_rect(Rect2(r.position, Vector2(r.size.x, 1.5)), wood.lightened(0.15))
		draw_rect(Rect2(r.position + Vector2(0, r.size.y - 1.5), Vector2(r.size.x, 1.5)), wood.darkened(0.35))
		for g in 2:
			var y := r.position.y + r.size.y * (0.35 + g * 0.3)
			draw_line(Vector2(r.position.x + 6.0 + g * 40.0, y), Vector2(r.end.x - 30.0 - g * 20.0, y + 1.0), wood.darkened(0.12), 1.0)
	for c: Vector2 in [board.position + Vector2(6, 6), Vector2(board.end.x - 6, board.position.y + 6),
			Vector2(board.position.x + 6, board.end.y - 6), board.end - Vector2(6, 6)]:
		draw_circle(c, 2.0, Color(0.3, 0.3, 0.32))
	draw_rect(board, Color(0.3, 0.19, 0.1), false, 2.5)
	# Moss creeping over the top edge.
	var x := board.position.x + 4.0
	var i := 0
	while x < board.end.x - 4.0 and i < 40:
		if (i * 7) % 5 < 2:
			draw_circle(Vector2(x, board.position.y + 1.0), 3.0 + (i % 3), Flora.MOSS[1 + i % 2])
		x += 6.0
		i += 1
	draw_multiline_string(font, Vector2(-WIDTH * 0.5, board.position.y + 7.0 + font.get_ascent(FONT_SIZE)), shown,
			HORIZONTAL_ALIGNMENT_CENTER, WIDTH, FONT_SIZE, -1, Color(0.2, 0.12, 0.06))
