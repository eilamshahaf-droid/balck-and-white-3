class_name JoinLights
extends MultiMeshInstance3D
## A house has come over: its windows light up floor after floor from the ground, stay warm for a
## moment and go out together. Seen from far out, where nothing on it can be read.

const S: DistrictSettings = preload("res://data/districts.tres")
const G: GrowthSettings = preload("res://data/growth.tres")
const BuildingVisual := preload("res://scripts/building_visual.gd")

var _paint := StandardMaterial3D.new()


## Light the windows of `building`. Returns the seconds until the last floor is lit.
static func over(building: Node3D) -> float:
	var size := BuildingBox.size_of(building)
	var floors := BuildingVisual.floors_of(size) - 2   # not the ground floor and not the top one
	if floors < 1:
		return 0.0
	var lights := JoinLights.new()
	lights.multimesh = BuildingVisual.panes(size, hash(building.position), building.get_meta("surface") == &"glass", 1, floors + 1)
	building.add_child(lights)
	lights._show(floors)
	return floors * S.join_light_step


## Light only floor `f` of `building`, where there are windows to light, and let it stay a good while.
static func on_floor(building: Node3D, f: int) -> void:
	var size := BuildingBox.size_of(building)
	if f < 1 or f > BuildingVisual.floors_of(size) - 2:
		return
	var lights := JoinLights.new()
	lights.multimesh = BuildingVisual.panes(size, hash(building.position), building.get_meta("surface") == &"glass", f, f + 1)
	building.add_child(lights)
	lights._go_out_after(S.floor_light_holds)


func _init() -> void:
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_HASH
	_paint.albedo_color = G.light_color
	material_override = _paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_to_group(&"no_toon")


func _show(floors: int) -> void:
	multimesh.visible_instance_count = 0
	var each := multimesh.instance_count / float(floors)
	var tween := create_tween()
	for f in floors:
		tween.tween_interval(S.join_light_step)
		tween.tween_callback(func() -> void: multimesh.visible_instance_count = roundi(each * (f + 1)))
	tween.tween_callback(_go_out_after.bind(S.join_light_holds))


func _go_out_after(seconds: float) -> void:
	var tween := create_tween()
	tween.tween_interval(seconds)
	tween.tween_property(_paint, ^"albedo_color:a", 0.0, S.join_light_fades)
	tween.tween_callback(queue_free)
