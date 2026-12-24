class_name GladWave
extends Node3D
## A house that waited for its wish signs: a window lights up, somebody waves the signed sheet
## out of it and a few scraps of paper fall. The first of a block does it largest. Nothing waits
## for it and it frees itself.

const S: UiSettings = preload("res://data/ui.tres")
const SHEET: Texture2D = preload("res://assets/ui/wishes/signed.svg")
const OUT := 0.2       # share of the time the sheet takes to come out, and to go in
const WAVES := 3.0     # to and fro in all
const FALL := 5.0      # metres a second, a second

static var _paint: StandardMaterial3D
static var _light: StandardMaterial3D
static var _scrap_paints: Array[StandardMaterial3D] = []

var _large := 1.0
var _clock := 0.0
var _pane: MeshInstance3D
var _sheet: MeshInstance3D
var _scraps: Array[MeshInstance3D] = []
var _speeds: PackedVector3Array = []


## Let `building` wave, the `first` of its block.
static func at(building: Node3D, first: bool) -> void:
	var camera := building.get_viewport().get_camera_3d()
	if camera == null:
		return
	var wave := GladWave.new()
	wave._large = (S.wave_first if first else 1.0) * clampf(
			camera.global_position.distance_to(building.global_position) / S.wave_distance, 1.0, S.wave_most)
	var half := BuildingBox.size_of(building) / 2.0
	var to_camera := (camera.global_position - building.global_position) * building.global_basis
	# On the wall the player sees most of; there the node's z points out of the wall.
	var out := Vector3(0.0, 0.0, signf(to_camera.z))
	var far := half.z
	if absf(to_camera.x) / half.x > absf(to_camera.z) / half.z:
		out = Vector3(signf(to_camera.x), 0.0, 0.0)
		far = half.x
	building.get_parent().add_child(wave)
	wave.global_transform = Transform3D(building.global_basis * Basis.looking_at(-out),
			building.global_transform * (out * far + Vector3.UP * half.y * S.wave_height))
	wave._make(S.wave_scraps.x if first else S.wave_scraps.y)


func _make(scraps: int) -> void:
	_make_paints()
	_pane = _piece(SharedMeshes.box(Vector3(S.wave_sheet.x, S.wave_sheet.y, 0.1)), _light)
	_sheet = _piece(SharedMeshes.box(Vector3(S.wave_sheet.x, S.wave_sheet.y, 0.05)), _paint)
	for k in scraps:
		var scrap := _piece(SharedMeshes.box(Vector3(0.45, 0.03, 0.3)), _scrap_paints[k % _scrap_paints.size()])
		scrap.position = Vector3(randf_range(-1.0, 1.0), randf_range(0.0, 1.0), 0.5) * _large
		scrap.scale = Vector3.ONE * _large
		_scraps.append(scrap)
		_speeds.append(Vector3(randf_range(-2.5, 2.5), randf_range(0.5, 4.0), randf_range(1.0, 3.5)) * _large)
	_process(0.0)


func _process(delta: float) -> void:
	_clock += delta
	var t := _clock / S.wave_seconds
	if t >= 1.0:
		queue_free()
		return
	var out := smoothstep(0.0, OUT, t) * (1.0 - smoothstep(1.0 - OUT, 1.0, t))
	_pane.scale = Vector3(1.0, maxf(out, 0.01), 1.0) * _large
	_sheet.scale = Vector3.ONE * _large * maxf(out, 0.01)
	_sheet.position = Vector3(0.0, 0.3, 1.1) * _large * out
	_sheet.rotation = Vector3(-0.25, 0.0, sin(t * TAU * WAVES) * 0.35)
	for k in _scraps.size():
		_speeds[k].y -= FALL * _large * delta
		_scraps[k].position += _speeds[k] * delta
		_scraps[k].rotation += Vector3(3.0, 2.0, 4.0) * delta * (1.0 + k % 3)
		_scraps[k].scale = Vector3.ONE * _large * (1.0 - smoothstep(0.8, 1.0, t))


func _piece(mesh: Mesh, paint: Material) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = paint
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece)
	return piece


static func _make_paints() -> void:
	if _paint:
		return
	_paint = StandardMaterial3D.new()
	_paint.albedo_texture = SHEET
	_paint.uv1_scale = Vector3(3.0, 2.0, 1.0)   # one sheet on each face of the box
	_light = StandardMaterial3D.new()
	_light.albedo_color = S.wave_light
	_light.emission_enabled = true
	_light.emission = S.wave_light
	for k in S.free_colors.size():
		var paint := StandardMaterial3D.new()
		paint.albedo_color = S.scrap_color(k, true)
		_scrap_paints.append(paint)
