class_name RaceCard
extends Control
## City Hall's appeal on its pink paper in the room editor, while your homes can answer it: whose
## house it wants back, how soon, and how much pull is still missing, with what the room in the
## hand would leave of that. This is where the player builds, so here it has to be seen.

const U: UiSettings = preload("res://data/ui.tres")
const A: AppealSettings = preload("res://data/appeals.tres")

var settings: DollhouseSettings
var appeals: Appeals

var _more := 0.0   # points the room in the hand would add

@onready var _number: Font = get_theme_font(&"font", &"Number")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(settings.card_width, A.card_height)
	visible = false


func refresh(more: float) -> void:
	_more = maxf(more, 0.0)
	visible = appeals.clerk != null and appeals.is_free()
	if visible:
		queue_redraw()


func _draw() -> void:
	Ink.paper(self, Rect2(Vector2.ZERO, size), U.pink, Color(U.red, 0.5))
	var left := settings.card_left
	var name_of := appeals.districts.block_name(appeals.districts.block_of(appeals.districts.appealed))
	draw_string(_number, Vector2(left, 27.0), name_of, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, U.ink)
	var seconds := ceili(appeals.seconds_left())
	draw_string(_number, Vector2(left + _number.get_string_size(name_of + " ", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18).x, 27.0),
			"%d:%02d" % [floori(seconds / 60.0), seconds % 60], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18,
			U.freedom_ink if appeals.is_too_late() else U.red)
	var to_be := appeals.economy.points_to_be - appeals.economy.points
	Ink.bar(self, Rect2(left, 38.0, size.x - left * 2.0, 18.0), appeals.race_share(), appeals.race_share(to_be + _more), U.freedom)
	var now := appeals.points_missing()
	var then := appeals.points_missing(_more)
	var words := A.race_moving if now == 0 else A.card_missing % (str(now) if then == now else "%d → %d" % [now, then])
	IconText.draw(self, Vector2(left, 78.0), words, _number, 18, U.ink)
