extends SceneTree
## The Web export cannot rely on fonts installed on the developer's computer.
const Face=preload("res://art/Village.otf")
func _initialize():
	var glyphs=Face.get_supported_chars()
	var missing:={}
	for file in DirAccess.get_files_at("res://"):
		if not file.ends_with(".gd"): continue
		var code:=FileAccess.get_file_as_string("res://"+file)
		for c in code:
			if c.unicode_at(0)>31 and not c in glyphs: missing[c]=file
	if missing: push_error(str(missing))
	print("Embedded UI glyphs ", "FAIL" if missing else "PASS")
	quit(int(not missing.is_empty()))
