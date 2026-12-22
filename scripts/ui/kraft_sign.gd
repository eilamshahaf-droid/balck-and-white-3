class_name KraftSign
extends Control
## A window sign of kraft card with two holes for its string: what hangs over the desk
## while the city stands still. Lines are added with `write`, from the top down.

const S: UiSettings = preload("res://data/ui.tres")

var _lines := VBoxContainer.new()


func _init(sign_size: Vector2) -> void:
	size = sign_size
	pivot_offset = sign_size / 2.0
	_lines.size = sign_size
	_lines.alignment = BoxContainer.ALIGNMENT_CENTER
	_lines.add_theme_constant_override(&"separation", 0)
	add_child(_lines)


## One more line, in the middle of the sign.
func write(line: String, look: StringName) -> void:
	var label := Label.new()
	label.text = line
	label.theme_type_variation = look
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lines.add_child(label)


## The middle of its left (0) or right (1) hole, in the parent's space.
func hole(side: int) -> Vector2:
	var at := Vector2(S.sign_hole.x if side == 0 else size.x - S.sign_hole.x, S.sign_hole.y)
	return get_transform() * at


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	for k in 4:
		draw_rect(Rect2(Vector2(3.0, 4.0 + 5.0 * k), size), Color(S.paper_shadow, 0.12))
	draw_texture_rect(S.kraft_texture, r, true, S.kraft_tint)
	draw_rect(r, S.kraft_edge, false, 1.5)
	for side in 2:
		draw_circle(Vector2(S.sign_hole.x if side == 0 else size.x - S.sign_hole.x, S.sign_hole.y),
				S.sign_hole_size, S.ink)
