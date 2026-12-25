class_name UnderPaper
extends Control
## What lies under all paper of the desk, whoever draws it: the sticks signs stand on and the lines round houses. A
## paper hands them over while it draws, and they are drawn anew whenever it is.

const NAME := ^"UnderPaper"

var _parts: Array[Callable] = []


## Draw `how` (func(on: CanvasItem)) for `paper`, which is drawing just now.
static func add(paper: Control, how: Callable) -> void:
	var under := paper.get_node_or_null(NAME) as UnderPaper
	if under == null:
		under = UnderPaper.new()
		paper.add_child(under)
	under._parts.append(how)
	under.queue_redraw()


func _init() -> void:
	name = NAME.get_concatenated_names()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = -1


func _ready() -> void:
	(get_parent() as Control).draw.connect(func() -> void:   # before it draws itself
		_parts.clear()
		queue_redraw())


func _draw() -> void:
	for how in _parts:
		how.call(self)
