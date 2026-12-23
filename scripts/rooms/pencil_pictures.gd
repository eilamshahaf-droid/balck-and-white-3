class_name PencilPictures
extends Node
## Rooms as pencil drawings on tracing paper: made from their photographs (RoomPictures) by
## a shader, each once, when somebody first asks for it.

## The drawing of a room is ready.
signal drawn

const SHADER := preload("res://shaders/pencil.gdshader")

var settings: DollhouseSettings
var photos: RoomPictures

var _done := {}    # room kind id -> ImageTexture
var _asked := {}   # and those being drawn (used as a set)


func _init(s: DollhouseSettings, p: RoomPictures) -> void:
	settings = s
	photos = p


## The drawing of `kind`, over the same box as its photograph, or null while there is none yet.
func picture(kind: RoomKind) -> Texture2D:
	if not _asked.has(kind.id):
		var photo := photos.picture(kind)
		if photo:
			_asked[kind.id] = true
			_draw(kind.id, photo)
	return _done.get(kind.id)


func _draw(id: StringName, photo: Texture2D) -> void:
	var viewport := SubViewport.new()
	viewport.size = photo.get_size()
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	var sheet := TextureRect.new()
	sheet.texture = photo
	var pencil := ShaderMaterial.new()
	pencil.shader = SHADER
	pencil.set_shader_parameter(&"photo", photo)
	pencil.set_shader_parameter(&"paper", settings.tracing_paper)
	pencil.set_shader_parameter(&"press", settings.pencil_press)
	sheet.material = pencil
	viewport.add_child(sheet)
	add_child(viewport)
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	image.generate_mipmaps()
	_done[id] = ImageTexture.create_from_image(image)
	viewport.queue_free()
	drawn.emit()
