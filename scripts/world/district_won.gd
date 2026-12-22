class_name DistrictWon
extends CanvasLayer
## A district is yours: the city goes out of focus, City Hall's certificate lands on the
## desk among the bits of the hole punch, sealed with the way it was won, and the
## Secretary's minutes are pegged beside it. The city goes on behind. The slice ends here:
## the next stage is not built yet, so the player can only keep playing.

const S: DistrictSettings = preload("res://data/districts.tres")
const UI: UiSettings = preload("res://data/ui.tres")
const THEME: Theme = preload("res://data/ui_theme.tres")
const BACKDROP: Shader = preload("res://shaders/won_backdrop.gdshader")
const DESK := Vector2(1600, 900)   # laid out at this size, in the middle of any screen
const CERTIFICATE := Rect2(380, 70, 840, 600)
const FOOT := Rect2(560, 690, 480, 130)   # the button and the line under it
const MINUTES := Rect2(1040, 500, 430, 150)

@export var districts: Districts
@export var progress: DistrictProgress

var _screen := Control.new()
var _blur := ShaderMaterial.new()
var _dots := PunchedDots.new()
var _certificate := Certificate.new(CERTIFICATE.size)
var _minutes := PanelContainer.new()
var _minute := Label.new()
var _foot := VBoxContainer.new()


func _ready() -> void:
	_build()
	districts.district_controlled.connect(open)


func open(d: int) -> void:
	var free := progress.freedom(d) >= 1.0   # both at once: it is freedom
	_certificate.tell(districts.district_name(d), S.won_freedom if free else S.won_control,
			S.won_freedom_seal if free else S.won_control_seal)
	_minute.text = S.minute_for(d)
	_screen.show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_certificate.play()
	_dots.clear_of = Rect2(FOOT.position + (_dots.size - DESK) / 2.0, FOOT.size)
	_dots.throw()
	var tween := create_tween()
	tween.tween_method(_set_blur, 0.0, 1.0, UI.won_land_seconds)
	tween.tween_interval(UI.won_step_seconds)
	for item: Control in [_minutes, _foot]:
		item.modulate.a = 0.0
		tween.tween_property(item, ^"modulate:a", 1.0, UI.won_step_seconds)


func close() -> void:
	_screen.hide()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


func _unhandled_input(event: InputEvent) -> void:
	if _screen.visible and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _set_blur(amount: float) -> void:
	_blur.set_shader_parameter(&"amount", amount)


func _build() -> void:
	_screen.theme = THEME
	_screen.hide()
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_screen)
	_blur.shader = BACKDROP
	_blur.set_shader_parameter(&"blur", UI.won_blur)
	_blur.set_shader_parameter(&"dim", UI.won_dim)
	var back := ColorRect.new()
	back.material = _blur
	_screen.add_child(back)
	_screen.add_child(_dots)
	for item: Control in [back, _dots]:
		item.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var desk := Control.new()
	desk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(desk)
	desk.set_anchors_preset(Control.PRESET_CENTER)
	desk.offset_left = -DESK.x / 2.0
	desk.offset_top = -DESK.y / 2.0
	_certificate.position = CERTIFICATE.position
	_certificate.rotation_degrees = -1.2
	desk.add_child(_certificate)
	_build_minutes(desk)
	_build_foot(desk)


func _build_minutes(desk: Control) -> void:
	_minutes.theme_type_variation = &"Slip"
	_minutes.position = MINUTES.position
	_minutes.custom_minimum_size = MINUTES.size
	_minutes.rotation_degrees = 2.0
	_minutes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desk.add_child(_minutes)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minutes.add_child(box)
	var header := Label.new()
	header.text = S.won_minutes
	header.theme_type_variation = &"Caption"
	box.add_child(header)
	_minute.theme_type_variation = &"SlipTitle"
	_minute.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_minute)
	_minutes.draw.connect(func() -> void:
		_minutes.draw_texture_rect(UI.peg_texture, Rect2(Vector2(_minutes.size.x * 0.62,
				-UI.peg_size.y * 0.55), UI.peg_size), false))


func _build_foot(desk: Control) -> void:
	_foot.position = Vector2(0.0, 716.0)
	_foot.size.x = DESK.x
	_foot.add_theme_constant_override(&"separation", 10)
	_foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desk.add_child(_foot)
	var button := Button.new()
	button.text = S.keep_playing_label
	button.theme_type_variation = &"TapeButtonBig"
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(close)
	_foot.add_child(button)
	var next := Label.new()
	next.text = S.next_stage_note
	next.theme_type_variation = &"DimNote"
	next.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_foot.add_child(next)
