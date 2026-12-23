class_name FinishSwatch
extends BaseButton
## A cut piece of a wallpaper or a floor in the room designer's drawer, with a toothed
## edge: the foot of the paper with its skirting, which is what a low room shows. Under the
## hand it has a yellow frame and says "trying"; the one the room has wears a blue tick.

const S: UiSettings = preload("res://data/ui.tres")

const TOOTH := 8.0
const FRAME := 4.0
const TICK := 17.0   # radius

var finish: RoomFinish
var is_kept := false
## The hand can rest on it to try it: a finger can't.
var can_try := true

var _settings: RoomDesignerSettings
var _tint: Color
var _paper: Vector2
var _name := Label.new()


func _init(f: RoomFinish, tint: Color, layout: DesignerLayout, s: RoomDesignerSettings) -> void:
	finish = f
	_tint = tint
	_settings = s
	_paper = layout.swatch
	can_try = not layout.touch
	name = f.id
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_PASS   # a finger's drag is the list's
	custom_minimum_size = _paper + Vector2(0.0, layout.swatch_foot)
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_name.text = f.title
	_name.theme_type_variation = layout.swatch_look
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name.position = Vector2(-4.0, _paper.y + 5.0)
	_name.size = Vector2(_paper.x + 8.0, 0.0)
	add_child(_name)


func _draw() -> void:
	var edge := _edge()
	var shade := PackedVector2Array()
	for p in edge:
		shade.append(p + Vector2(1.0, 3.0))
	draw_colored_polygon(shade, S.paper_shadow)
	var shown := Vector2(_settings.swatch_metres, _settings.swatch_metres * _paper.y / _paper.x)
	var places := PackedVector2Array()
	for p in edge:
		var up := (_paper.y - p.y) / _paper.y * shown.y
		places.append(Vector2(p.x / _paper.x * shown.x / finish.metres.x, 1.0 - up / finish.metres.y))
	draw_polygon(edge, PackedColorArray([_tint]), places, finish.texture)
	if can_try and is_hovered():
		draw_rect(Rect2(Vector2.ZERO, _paper).grow(FRAME / 2.0 + 1.0), S.yellow, false, FRAME)
		if not is_kept:
			_write_trying()
	if is_kept:
		var at := Vector2(_paper.x - 10.0, 8.0)
		draw_circle(at, TICK, S.blue, true, -1.0, true)
		draw_circle(at, TICK - 3.0, S.house_empty, true, -1.0, true)
		draw_polyline(PackedVector2Array([at + Vector2(-7, 0), at + Vector2(-2, 6), at + Vector2(8, -6)]),
				S.blue, 4.0, true)


func _write_trying() -> void:
	var font := _name.get_theme_font(&"font")
	var tall := _name.get_theme_font_size(&"font_size")
	var wide := font.get_string_size(_settings.trying, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x
	var r := Rect2((_paper.x - wide) / 2.0 - 6.0, _name.position.y + tall + 3.0, wide + 12.0, tall + 3.0)
	draw_rect(r, S.yellow)
	draw_string(font, Vector2(r.position.x + 6.0, r.end.y - 4.0), _settings.trying,
			HORIZONTAL_ALIGNMENT_LEFT, -1, tall, S.ink)


## Round the paper, with teeth along its top and its foot.
func _edge() -> PackedVector2Array:
	var teeth := roundi(_paper.x / TOOTH)
	var step := _paper.x / teeth
	var top := PackedVector2Array()
	var foot := PackedVector2Array()
	for i in teeth:
		top.append(Vector2(i * step, TOOTH / 2.0))
		top.append(Vector2((i + 0.5) * step, 0.0))
		foot.append(Vector2(_paper.x - i * step, _paper.y - TOOTH / 2.0))
		foot.append(Vector2(_paper.x - (i + 0.5) * step, _paper.y))
	top.append(Vector2(_paper.x, TOOTH / 2.0))
	foot.append(Vector2(0.0, _paper.y - TOOTH / 2.0))
	return top + foot
