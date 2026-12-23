class_name KeyMarkers
extends Node3D
## Marks each key building (where inspectors come from) with a signboard on its roof
## carrying its name. Placeholder look until the Artist gives key buildings their own.

const S: DistrictSettings = preload("res://data/districts.tres")

@export var districts: Districts
@export var decrees: Decrees

var _board := StandardMaterial3D.new()
var _boards := {}   # key building (Node3D) -> its board


func _ready() -> void:
	_board.albedo_color = S.key_board_color
	districts.layout_ready.connect(_on_layout_ready)
	decrees.roof_moved.connect(_on_roof_moved)


func _on_layout_ready() -> void:
	for k in districts.keys:
		var b := districts.buildings[k]
		var size := BuildingBox.size_of(b)
		var width := minf(size.x, S.key_board_width)
		var board := MeshInstance3D.new()
		board.mesh = SharedMeshes.box(Vector3.ONE)
		board.material_override = _board
		board.scale = Vector3(width, S.key_board_height, 0.3)
		add_child(board)
		_boards[b] = board
		# Along the roof's street edge, clear of the water tank or whatever stands on the roof.
		board.global_transform = b.global_transform * Transform3D(Basis.IDENTITY,
				Vector3(0.0, (size.y + S.key_board_height) / 2.0, -size.z / 2.0 + 0.3))
		board.scale = Vector3(width, S.key_board_height, 0.3)
		for side: float in [1.0, -1.0]:
			var label := Label3D.new()
			label.text = districts.key_name(k).to_upper()
			label.font_size = S.key_label_font_size
			label.pixel_size = width * 0.9 / (label.text.length() * S.key_label_font_size * 0.6)
			label.modulate = S.key_label_color
			label.outline_size = 0
			board.add_child(label)
			label.scale = Vector3.ONE / board.scale
			label.position = Vector3(0.0, 0.0, side * 0.55)
			label.rotation.y = 0.0 if side > 0.0 else PI


## Only the board of `building` for now; null: all of them again (the end of the district).
func show_alone(building: Node3D) -> void:
	for b: Node3D in _boards:
		(_boards[b] as Node3D).visible = building == null or b == building


## A key building of yours that gets more floors keeps its board on the roof.
func _on_roof_moved(building: Node3D, drop: float) -> void:
	if _boards.has(building):
		(_boards[building] as Node3D).global_position.y = building.global_position.y - drop \
				+ (BuildingBox.size_of(building).y + S.key_board_height) / 2.0
