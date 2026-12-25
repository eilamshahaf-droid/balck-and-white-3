extends SceneTree
## Packs what the browser may fetch while the player is at the title (HeadStart): the furniture, the
## props of the street and the lawns, wallpapers and floors. The preset "Web" leaves the same
## folders out. Run after an import:
##   godot --headless --path . -s tools/pack_later.gd -- build/web/later.pck

const FOLDERS: Array[String] = ["res://assets/models/artist_furniture", "res://assets/models/kenney_furniture",
		"res://assets/models/meshy", "res://assets/models/plots", "res://assets/models/street", "res://assets/textures/room_finishes"]


func _init() -> void:
	var packer := PCKPacker.new()
	var file: String = OS.get_cmdline_user_args()[0]
	if packer.pck_start(file) != OK:
		quit(1)
		return
	for folder in FOLDERS:
		_add(packer, folder)
	quit(0 if packer.flush() == OK else 1)


func _add(packer: PCKPacker, folder: String) -> void:
	for inner in DirAccess.get_directories_at(folder):
		_add(packer, folder.path_join(inner))
	for file in DirAccess.get_files_at(folder):
		var path := folder.path_join(file)
		if path.ends_with(".json"):
			packer.add_file(path, path)
		elif path.ends_with(".import"):
			packer.add_file(path, path)
			var about := ConfigFile.new()
			about.load(path)
			for made: String in about.get_value("deps", "dest_files", []):
				packer.add_file(made, made)
