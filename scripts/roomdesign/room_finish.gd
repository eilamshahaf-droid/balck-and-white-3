class_name RoomFinish
extends Resource
## One wallpaper or one floor on offer in the room designer. Room files hold its `id`.

@export var id: StringName
@export var title := ""
@export var texture: Texture2D
## Its little hills and joints; may be empty.
@export var normal: Texture2D
## Metres of the room one picture covers. A wallpaper is a whole floor high, skirting and all.
@export var metres := Vector2(4.0, 4.0)
## Drawn in the colour of the room's kind: the picture is in greys.
@export var in_kind_color := false
@export var tint := Color.WHITE
