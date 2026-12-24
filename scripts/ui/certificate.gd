class_name Certificate
extends Control
## City Hall's certificate of occupancy, issued under protest: whose the district is, the row
## of blocks with the key of the last office at its end, the god's signature and a seal with
## the way it was won. Freedom has crooked strips of tape round it, as the free blocks have,
## and a rosette; Control a straight gold border and a gold star. Between them the player's own
## line and the six stamps (StampRow). `play` lands it, presses the seal on, and thumps in the
## stamps that are new.

const F: FarewellSettings = preload("res://data/farewell.tres")
const S: UiSettings = preload("res://data/ui.tres")
const D: DistrictSettings = preload("res://data/districts.tres")
const FRAME := 24.0       # from the paper's edge to its border
const STRIP := Vector2(34, 11)
const SEAL := Rect2(434, 484, 176, 176)
const SEAL_MID := Vector2(88, 81)
const SIGN_LINE := Rect2(84, 594, 250, 26)

var _is_free := true
var _paper := GradientTexture2D.new()
var _gold := GradientTexture2D.new()
var _row := BlockRow.new(F.row_height)
var _seal := Control.new()
var _stamps: StampRow


## `played` is the player's line; `before` the stamps earlier cities had, `fresh` those of this one.
func _init(district: String, free: int, taken: int, played: String, before: Array[Stamps.Stamp],
		fresh: Array[Stamps.Stamp]) -> void:
	size = F.sheet.size
	position = F.sheet.position
	pivot_offset = size / 2.0
	rotation_degrees = F.sheet_tilt
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_is_free = StageProfile.now().free_to_win > 0 and free >= StageProfile.now().free_to_win
	_shade(_paper, [F.paper, F.paper_edge])
	_shade(_gold, [Color("fff0b0"), Color("e0ad3c"), Color("9a6a14")])
	_line(48.0, &"CertHeader", F.header)
	_line(74.0, &"CertHeader", F.form)
	_line(108.0, &"CertName", district)
	_line(176.0, &"CertTitle", F.is_free if _is_free else F.is_yours)
	_row.shows_key = true
	_row.show_blocks(free, taken)
	_row.size = _row.get_combined_minimum_size()
	_row.position = Vector2((size.x - _row.size.x) / 2.0, 264.0)
	add_child(_row)
	var parts := PackedStringArray()
	if free > 0:
		parts.append(F.count_free % free)
	if taken > 0:
		parts.append(F.count_taken % taken)
	parts.append(F.count_last)
	_line(316.0, &"CardLine", ", ".join(parts)).add_theme_font_size_override(&"font_size", 24)
	_line(346.0, &"CardLine", played)
	_stamps = StampRow.new(before, fresh)
	_stamps.position = Vector2((size.x - _stamps.size.x) / 2.0, F.stamps_at - _stamps.size.y / 2.0)
	add_child(_stamps)
	var name_line := _line(SIGN_LINE.position.y - 46.0, &"Handwriting", F.signature)
	name_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_line.position.x = SIGN_LINE.position.x + 24.0
	name_line.rotation_degrees = -4.0
	_seal.position = SEAL.position
	_seal.size = SEAL.size
	_seal.pivot_offset = SEAL_MID
	_seal.scale = Vector2.ONE * F.seal_scale
	_seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_seal.draw.connect(_draw_seal)
	add_child(_seal)


func is_freedom() -> bool:
	return _is_free


## Land on the desk, then the seal.
func play() -> void:
	var tilt := rotation
	scale = Vector2.ONE * 1.5
	modulate.a = 0.0
	rotation = tilt - 0.12
	_seal.scale = Vector2.ONE * F.seal_scale * 2.0
	_seal.modulate.a = 0.0
	var tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(self, ^"scale", Vector2.ONE, F.lands)
	tween.parallel().tween_property(self, ^"rotation", tilt, F.lands)
	tween.parallel().tween_property(self, ^"modulate:a", 1.0, F.lands * 0.5)
	tween.tween_property(_seal, ^"scale", Vector2.ONE * F.seal_scale, F.steps)
	tween.parallel().tween_property(_seal, ^"modulate:a", 1.0, F.steps * 0.5)
	tween.tween_callback(_stamps.play)


static func _shade(out: GradientTexture2D, colors: PackedColorArray) -> void:
	out.gradient = Gradient.new()
	out.gradient.colors = colors
	var offsets := PackedFloat32Array()
	for k in colors.size():
		offsets.append(k / (colors.size() - 1.0))
	out.gradient.offsets = offsets
	out.fill = GradientTexture2D.FILL_RADIAL
	out.fill_from = Vector2(0.38, 0.3)
	out.fill_to = Vector2(1.0, 1.0)


func _line(y: float, look: StringName, text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = look
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position.y = y
	label.size.x = size.x
	add_child(label)
	return label


func _draw() -> void:
	for k in 5:
		draw_rect(Rect2(Vector2(3.0 + k, 6.0 + 5.0 * k), size), Color(S.paper_shadow, 0.12))
	draw_texture_rect(_paper, Rect2(Vector2.ZERO, size), false)
	var border := Rect2(Vector2.ZERO, size).grow(-FRAME)
	if _is_free:
		_draw_strips(border)
	else:
		draw_rect(Rect2(border.position + Vector2(1.0, 3.0), border.size), Color(0.24, 0.16, 0.04, 0.45), false, 11.0)
		draw_rect(border, D.halo_color.darkened(0.08), false, 9.0)
		draw_rect(border.grow(1.5), Color(1.0, 0.94, 0.75, 0.6), false, 2.0)
		draw_rect(border.grow(-14.0), F.line_color, false, 1.5)
	var from := SIGN_LINE.position
	draw_line(from, from + Vector2(SIGN_LINE.size.x, 0.0), S.ink, 1.5)
	draw_string(get_theme_font(&"font", &"Label"), from + Vector2(0.0, 20.0), F.signed,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, S.ink)


## Tape that everybody stuck on by himself, as round a free block: always the same strips.
func _draw_strips(border: Rect2) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	var corners: Array[Vector2] = [border.position, Vector2(border.end.x, border.position.y),
			border.end, Vector2(border.position.x, border.end.y)]
	var n := 0
	for side in 4:
		var way := corners[(side + 1) % 4] - corners[side]
		var count := roundi(way.length() / STRIP.x)
		for k in count:
			var at := corners[side] + way * ((k + 0.5) / count)
			draw_set_transform(at + Vector2(0.0, dice.randf_range(-2.5, 2.5)),
					way.angle() + deg_to_rad(dice.randf_range(-8.0, 8.0)))
			var strip := Rect2(-STRIP / 2.0, STRIP).grow_individual(dice.randf() * 3.0, 0.0, 2.0, 0.0)
			draw_rect(Rect2(strip.position + Vector2(1.0, 3.0), strip.size), S.paper_shadow)
			draw_rect(strip, D.free_color(n))
			if n % 2 == 1:
				for stripe in 3:
					draw_rect(Rect2(strip.position + Vector2(6.0 + stripe * 10.0, 0.0), Vector2(4.0, STRIP.y)),
							Color(1.0, 1.0, 1.0, 0.5))
			n += 1
	draw_set_transform(Vector2.ZERO)


func _draw_seal() -> void:
	var ribbons: Array[Color] = [S.blue, S.blue]
	if _is_free:
		ribbons = [S.free_colors[1], S.free_colors[0]]
	for side in 2:
		var way := -1.0 if side == 0 else 1.0
		var foot := PackedVector2Array()
		for p: Vector2 in [Vector2(6, 40), Vector2(38, 40), Vector2(54, 92), Vector2(29, 80), Vector2(16, 94)]:
			foot.append(SEAL_MID + Vector2(p.x * way, p.y))
		_seal.draw_colored_polygon(foot, ribbons[side])
	if _is_free:
		for k in 15:
			_seal.draw_set_transform(SEAL_MID, TAU * k / 15.0)
			var petal := Rect2(-13.0, -68.0, 26.0, 42.0)
			_seal.draw_rect(petal, D.free_color(k))
			_seal.draw_rect(petal, Color(S.ink, 0.4), false, 1.0, true)
		_seal.draw_set_transform(Vector2.ZERO)
	else:
		var star := PackedVector2Array()
		for k in 36:
			star.append(SEAL_MID + Vector2.from_angle(TAU * k / 36.0) * (70.0 if k % 2 == 0 else 61.0))
		_seal.draw_colored_polygon(star, S.taken_gold.darkened(0.12))
		star.append(star[0])
		_seal.draw_polyline(star, S.taken_edge, 2.0, true)
	var disc := PackedVector2Array()
	var uvs := PackedVector2Array()
	for k in 40:
		var out := Vector2.from_angle(TAU * k / 40.0)
		disc.append(SEAL_MID + out * 44.0)
		uvs.append(Vector2(0.5, 0.5) + out * 0.5)
	_seal.draw_colored_polygon(disc, Color.WHITE, uvs, _gold)
	_seal.draw_arc(SEAL_MID, 44.0, 0.0, TAU, 40, S.taken_edge, 1.5, true)
	_seal.draw_set_transform(SEAL_MID + Vector2(0.0, -17.0), 0.0, Vector2(1.0, 0.32))
	_seal.draw_arc(Vector2.ZERO, 20.0, 0.0, TAU, 32, Color("fff6c8"), 5.0, true)
	_seal.draw_set_transform(Vector2.ZERO)
	_seal.draw_string(get_theme_font(&"font", &"Number"), Vector2(SEAL_MID.x - 60.0, SEAL_MID.y + 15.0),
			F.freedom if _is_free else F.control, HORIZONTAL_ALIGNMENT_CENTER, 120.0, 17, S.ink)
