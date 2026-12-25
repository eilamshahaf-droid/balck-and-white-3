class_name QuietDesk
extends RefCounted
## Everything on the desk lies down while something hangs from the god's finger, but for the papers that
## speak of just that: they fade, and neither the hand nor a click meets them until they come back.

var _desk: Control
var _shares := {}    # a paper -> how solid it was
var _filters := {}   # whatever took the mouse -> its filter
var _turn: Tween


func _init(desk: Control) -> void:
	_desk = desk


func is_hushed() -> bool:
	return not _shares.is_empty()


## All but those that `stay` fade, in so many seconds, and of those that stay the `parts`.
func hush(stay: Array[Control], seconds: float, parts: Array[Control] = []) -> void:
	if is_hushed():
		return
	_begin()
	for paper: Control in _desk.get_children().filter(func(child: Node) -> bool: return child is Control and not stay.has(child)):
		_lay_down(paper, seconds)
		for part: Control in paper.find_children("*", "Control", true, false):
			if part.top_level:   # it doesn't fade with what it hangs from
				_lay_down(part, seconds)
			else:
				_deafen(part)
	for part in parts:
		_lay_down(part, seconds)
	_turn.chain().tween_callback(func() -> void:   # one that fades by itself would come back
		for paper: Variant in _shares:
			if is_instance_valid(paper):
				(paper as Control).visibility_layer = 0)


## They are back, in so many seconds.
func speak(seconds: float) -> void:
	if not is_hushed():
		return
	_begin()
	for paper: Variant in _shares:   # untyped: one of them may be gone
		if is_instance_valid(paper):
			(paper as Control).visibility_layer = 1
			_turn.tween_property(paper as Control, ^"modulate:a", _shares[paper], seconds)
	for part: Variant in _filters:
		if is_instance_valid(part):
			(part as Control).mouse_filter = _filters[part]
	_shares.clear()
	_filters.clear()


## They are what they are going to be now: somebody else may want them to lie down (what they remember then is how
## solid they are).
func settle() -> void:
	if _turn and _turn.is_running():
		_turn.custom_step(60.0)


func _lay_down(paper: Control, seconds: float) -> void:
	_shares[paper] = paper.modulate.a
	_turn.tween_property(paper, ^"modulate:a", 0.0, seconds)
	_deafen(paper)


func _deafen(part: Control) -> void:
	if part.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		_filters[part] = part.mouse_filter
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _begin() -> void:
	if _turn:
		_turn.kill()
	_turn = _desk.create_tween().set_parallel().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
