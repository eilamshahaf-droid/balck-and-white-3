class_name StreetPhoto
extends Control
## A photograph beside the certificate, held by a peg: the street with the player's own decree in it, or else the one in which
## most is to be seen of what the free blocks did to theirs. What it is stands on its edge, by hand.

const F: FarewellSettings = preload("res://data/farewell.tres")
const S: UiSettings = preload("res://data/ui.tres")

var _photo: HousePhoto
var _sights: Array[Sight] = []
var _decree: Sight
var _caption := ""


func _init(sights: Array[Sight], decree: Sight = null) -> void:
	size = F.photo.size
	position = F.photo.position
	pivot_offset = size / 2.0
	rotation_degrees = F.photo_tilt
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_photo = HousePhoto.new(_picture().size)
	add_child(_photo)
	_sights = sights
	_decree = decree


## The best view of all: taken now, and again once everything stands that has only begun.
func _ready() -> void:
	var best := 0
	var chosen: Sight = null
	if _decree and _photo.frame(_decree, _decree.middle()) > 0.0:
		chosen = _decree
	for sight in _sights if chosen == null else ([] as Array[Sight]):
		var seen := roundi(_photo.frame(sight, sight.middle()) * F.photo_own)
		for other in _sights:
			for spot in other.spots:
				seen += int(_photo.shows(spot, F.photo_reach))
		if seen > best:
			best = seen
			chosen = sight
	visible = chosen != null
	if not chosen:
		return
	_photo.frame(chosen, chosen.middle())
	_caption = chosen.caption
	_photo.render_target_update_mode = SubViewport.UPDATE_ONCE
	get_tree().create_timer(F.photo_again).timeout.connect(func() -> void:
		if is_instance_valid(_photo):
			_photo.render_target_update_mode = SubViewport.UPDATE_ONCE)


func _picture() -> Rect2:
	return Rect2(Vector2.ONE * F.photo_edge, size - Vector2(2.0, 4.0) * F.photo_edge)


func _draw() -> void:
	Ink.paper(self, Rect2(Vector2.ZERO, size), F.paper)
	draw_texture_rect(_photo.get_texture(), _picture(), false)
	var pen := get_theme_font(&"font", &"Handwriting")
	draw_string(pen, Vector2(F.photo_edge * 1.5, size.y - F.photo_edge * 0.75), _caption, HORIZONTAL_ALIGNMENT_LEFT, -1.0, F.photo_font, S.blue)
	draw_texture_rect(S.peg_texture, Rect2(Vector2(size.x * 0.4, -S.peg_size.y * 0.55), S.peg_size), false)
