class_name PeopleMarks
extends Control
## Marks over the people who matter out in the street: a red push pin over every Rep (it
## never means anything else), a scrap of tape with a name over the Fixer and the
## Secretary, by which the hand can take them.

const S: UiSettings = preload("res://data/ui.tres")
const U: UnitSettings = preload("res://data/units.tres")
const CHEST := 1.2

@export var population: Population
@export var camera: Camera3D
@export var breaches: Breaches
@export var hand: GodHand
@export var quiet: QuietWatch
@export var frame: DeskFrame

var _marked: Array[Resident] = []
var _names: Dictionary[Resident, Rect2] = {}   # where they lie on the screen
var _timer := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hand.handles.append(_named_at)


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = S.refresh
		_look()
	# They walk, and the camera moves under them.
	queue_redraw()


## Who has a mark: nobody behind a building, as a pin on a roof would say that a Rep is
## at work on it. Only a Fixer keeps his while he is out, so he can be found, and the Secretary
## with a hand up.
func _look() -> void:
	_marked.clear()
	var space := camera.get_world_3d().direct_space_state
	for r in population.residents:
		if r.rank <= Resident.Rank.BELIEVER or not is_instance_valid(r.body):
			continue
		if not _asks(r) and (r.rank != Resident.Rank.AGENT or breaches.is_at_work(r)):
			# To the chest: a pin held high clears a roof that hides the one it is about.
			var chest := r.body.global_position + Vector3.UP * CHEST
			var sight := PhysicsRayQueryParameters3D.create(camera.global_position, chest, 1)
			if space.intersect_ray(sight):
				continue
		_marked.append(r)


## Whose name is at `at`.
func _named_at(at: Vector2) -> Node3D:
	for r in _names:
		if _names[r].has_point(at) and is_instance_valid(r.body):
			return r.body
	return null


func _head(r: Resident) -> Vector3:
	return r.body.global_position + Vector3.UP * U.mark_lift


func _draw() -> void:
	var scraps: Array[Rect2] = []
	_names.clear()
	for r in _marked:
		if is_instance_valid(r.body) and r.rank != Resident.Rank.MISSIONARY and _on_screen(r.body.global_position):
			scraps.append(_draw_scrap(camera.unproject_position(r.body.global_position), _title_of(r),
					S.yellow if _asks(r) else S.tape_color, scraps))
			_names[r] = scraps[-1]
	var pin := S.pin_texture.get_size() * (S.head_pin / S.pin_texture.get_width())
	for r in _marked:
		if not is_instance_valid(r.body) or r.rank != Resident.Rank.MISSIONARY or not _on_screen(_head(r)):
			continue
		var spot := Rect2(camera.unproject_position(_head(r)) - Vector2(pin.x / 2.0, pin.y), pin)
		for scrap in scraps:   # off somebody else's name, to the nearer side
			if spot.intersects(scrap):
				spot.position.x = scrap.end.x if spot.get_center().x > scrap.get_center().x \
						else scrap.position.x - pin.x
		draw_texture_rect(S.pin_texture, spot, false)


func _title_of(r: Resident) -> String:
	return S.quiet_words % U.title(r.rank) if _asks(r) else U.title(r.rank)


## The Secretary with a hand up.
func _asks(r: Resident) -> bool:
	return r == population.priest and quiet.is_asking()


func _on_screen(p: Vector3) -> bool:
	return not camera.is_position_behind(p) and get_rect().has_point(camera.unproject_position(p))


## A name on the street under the feet at `at`, clear of the building behind them and
## under the names already there (`others`).
func _draw_scrap(at: Vector2, line: String, color: Color, others: Array[Rect2]) -> Rect2:
	var font := get_theme_font(&"font", &"Label")
	var wide := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16).x + 18.0
	var scrap := Rect2(at + Vector2(-wide / 2.0, S.scrap_below), Vector2(wide, S.scrap_height))
	for other in others:
		if scrap.intersects(other):
			scrap.position.y = other.end.y + 2.0
	scrap = frame.outline.off(scrap)
	draw_rect(Rect2(scrap.position + Vector2(1, 3), scrap.size), S.paper_shadow)
	draw_rect(scrap, color)
	draw_string(font, scrap.position + Vector2(9.0, 17.0), line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, S.ink)
	return scrap
