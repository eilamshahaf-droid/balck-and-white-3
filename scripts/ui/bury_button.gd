class_name BuryButton
extends Control
## "Bury the file": a hundred papers take a quarter of the exposure away. It hangs under the
## Fixer's cards when too many eyes stop him (FixerCards) and under the exposure dial as long as it would send
## fewer inspectors, or while the hand is on that. While the hand is on it the dial shows what would go.

const Sfx := preload("res://scripts/sfx.gd")
const S: UiSettings = preload("res://data/ui.tres")
const I: InspectorSettings = preload("res://data/inspectors.tres")

## The file was buried.
signal pressed

var inspectors: Inspectors
var faith: Faith
var dial: ExposureDial
## Only "Bury it" and the price: the dial over it says the rest.
var is_brief := false:
	set(brief):
		is_brief = brief
		size = S.bury_brief if brief else S.bury_size

var _hot := false
var _spent := false   # it was pressed: the next one is shown when the hand has been away
var _timer := 0.0


func _init() -> void:
	size = S.bury_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func _ready() -> void:
	visibility_changed.connect(_on_shown)


func _process(delta: float) -> void:
	var there := is_visible_in_tree() and Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position())
	_spent = _spent and there
	var hot := there and not _spent
	_timer -= delta
	if hot == _hot and _timer > 0.0:
		return
	_timer = S.refresh
	if hot or _hot:
		dial.foresee(maxf(faith.exposure - I.bury_exposure, 0.0) if hot else -1.0)
	_hot = hot
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		press()


## The hand is at `at` on the screen: look at once whether that is on it.
func look(at: Vector2) -> void:
	_hot = has_point(at) and not _spent


## Is the hand on it.
func is_hot() -> bool:
	return visible and _hot


func has_point(at: Vector2) -> bool:
	return is_visible_in_tree() and get_global_rect().has_point(at)


## Bury the file, if it can be.
func press() -> void:
	var done := inspectors.bury()
	Sfx.ui(get_tree(), &"choose" if done else &"error")
	_timer = 0.0
	if done:
		_spent = true
		_hot = false
		dial.foresee(-1.0)
		pressed.emit()


func _on_shown() -> void:
	_timer = 0.0
	if not is_visible_in_tree() and _hot:
		_hot = false
		dial.foresee(-1.0)


func _draw() -> void:
	var cost := roundi(I.bury_paperwork)
	if is_brief:
		PayButton.draw(self, Rect2(Vector2.ZERO, size), S.bury_it % cost, inspectors.why_not_bury() == "", _hot, S.yellow if _hot else S.help_kraft)
		return
	var short := faith.belief_pool < I.bury_paperwork
	PayButton.draw(self, Rect2(Vector2.ZERO, size), S.bury_short % [cost, floori(faith.belief_pool)] if short
			else S.bury_words % [cost, roundi(faith.exposure * 100.0),
			roundi(maxf(faith.exposure - I.bury_exposure, 0.0) * 100.0)], inspectors.why_not_bury() == "", _hot)
