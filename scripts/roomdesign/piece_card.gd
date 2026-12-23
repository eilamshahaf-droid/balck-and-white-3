class_name PieceCard
extends PanelContainer
## The room designer's index card about the piece of furniture that is picked: how much
## floor it takes, sliders for its size, height and depth, and what can be done with it.
## It changes nothing itself; the designer listens to its signals.

## A slider was taken hold of, and let go.
signal grabbed
signal let_go
signal depth_set(z: float)
signal height_set(y: float)
signal size_set(scale: float)
signal slot_chosen(slot: int)   # back, middle, front
signal turned
signal duplicated
signal removed
signal rested

const SLIDER_STEP := 0.05
const HEIGHT_MAX := 3.0
const SCALE_MIN := 0.5
const SCALE_MAX := 3.0
const FOOT := 10.0
const SLOTS: Array[String] = ["Back", "Middle", "Front"]

var settings: RoomDesignerSettings
var catalog: FurnitureCatalog

var _box := VBoxContainer.new()


func _ready() -> void:
	theme_type_variation = &"Slip"
	add_child(_box)


func show_piece(item: RoomDesign.Item) -> void:
	for child in _box.get_children():
		child.queue_free()
	visible = item != null
	if item == null:
		return
	var type := FurnitureSpots.type_of(item, catalog)
	_line(FurnitureCatalog.name_of(item.model), &"Heading")
	if type == FurnitureCatalog.Place.Type.FLOOR:
		var n := FurnitureSpots.squares(item, catalog)
		_line("Takes %d x %d floor squares" % [n.x, n.y], &"Label")
	if type == FurnitureCatalog.Place.Type.SMALL:
		var slots := HBoxContainer.new()
		var now := RoomDesign.depth_slot(item.z, settings.depth_band)
		for i in SLOTS.size():
			var tab := _button(slots, SLOTS[i], slot_chosen.emit.bind(i), &"PageTab")
			tab.toggle_mode = true
			tab.button_pressed = i == now
		_box.add_child(slots)
		var reach := settings.depth / 2.0 - settings.wall_margin
		_slider("Depth %.2f m", -reach, reach, item.z, depth_set)
	if type != FurnitureCatalog.Place.Type.FLOOR:
		_slider("Height %.2f m", 0.0, HEIGHT_MAX, item.y, height_set)
	_slider("Size x %.2f", SCALE_MIN, SCALE_MAX, item.scale, size_set)
	var row := HFlowContainer.new()
	if type != FurnitureCatalog.Place.Type.WALL:
		_button(row, "Turn (R)", turned.emit)
	_button(row, "Copy", duplicated.emit)
	_button(row, "Remove", removed.emit)
	if type == FurnitureCatalog.Place.Type.SMALL:
		_button(row, "Rest on what is below", rested.emit)
	_box.add_child(row)
	var foot := Control.new()   # the slip's torn edge comes close under the last row
	foot.custom_minimum_size.y = FOOT
	_box.add_child(foot)


func _line(text: String, look: StringName) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = look
	_box.add_child(label)
	return label


## A slider that changes the piece while it moves; letting go keeps the change.
func _slider(words: String, low: float, high: float, value: float, change: Signal) -> void:
	var label := _line(words % value, &"Label")
	var slider := HSlider.new()
	slider.theme_type_variation = &"PageSlider"
	slider.min_value = low
	slider.max_value = high
	slider.step = SLIDER_STEP
	slider.value = value
	slider.focus_mode = Control.FOCUS_NONE
	slider.drag_started.connect(grabbed.emit)
	slider.value_changed.connect(func(now: float) -> void:
		change.emit(now)
		label.text = words % now)
	slider.drag_ended.connect(func(_changed: bool) -> void: let_go.emit())
	_box.add_child(slider)


func _button(parent: Control, text: String, action: Callable, look := &"PageButton") -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = look
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	parent.add_child(button)
	return button
