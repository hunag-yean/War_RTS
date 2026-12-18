extends SceneTree
const Flow = preload("res://flow_field.gd")
var failed := false

func check(ok: bool, note: String) -> void:
	if not ok:
		failed = true
		push_error(note)

func _initialize() -> void:
	var board: Array = load("res://world/terrain.json").data
	for right in [true,false]:
		for count in [12,48,96]:
			var f = Flow.new(board)
			var cells := Flow.formation(count,not right)
			for a in cells:
				check(f.open(a),"spawn "+str(a))
			var target := Vector2i(34 if right else 5,12)
			check(f.order(target) and f.order(target),"order")
			check(not f.order(Vector2i(19,10)) and f.goal == target,"water rejected")
			for tick in 80:
				var future: Array[Vector2i] = f.advance(cells)
				var seen := {}
				for i in count:
					check(f.can_step(cells[i],future[i]),"illegal movement")
					check(not seen.has(future[i]),"occupied cell")
					seen[future[i]] = true
				if cells == future:
					break
				cells = future
			var arrived := 0
			for cell in cells:
				if (cell.x > 21 if right else cell.x < 18):
					arrived += 1
				else:
					print("stuck ",cell," cost ",f.distance_at(cell))
			print("Crossing ",right," ",arrived,"/",count," using ",f.builds," field")
			check(arrived == count and f.builds == 1,"crossing failed")
	var blocked = Flow.new([[0,1,0],[1,0,0],[0,0,0]])
	blocked.order(Vector2i(1,1))
	check(blocked.distance_at(Vector2i.ZERO) == Flow.INF_COST,"corner clipping")
	var costumes := 0
	var clips := 0
	for file in DirAccess.get_files_at("res://units"):
		if not file.ends_with(".tres"):
			continue
		var frames := load("res://units/"+file) as SpriteFrames
		check(frames != null,"load "+file)
		if not frames:
			continue
		costumes += 1
		var unit := AnimatedSprite3D.new()
		unit.sprite_frames = frames
		for clip in frames.get_animation_names():
			unit.play(clip)
			clips += 1
			for i in frames.get_frame_count(clip):
				var texture := frames.get_frame_texture(clip,i) as AtlasTexture
				check(texture != null and texture.atlas != null,"texture "+file)
				if texture and texture.atlas:
					check(Rect2(Vector2.ZERO,texture.atlas.get_size()).encloses(texture.region),"outside sheet")
					check(texture.get_size()==Vector2(512,640),"pivot canvas")
		unit.free()
	print("Godot ",costumes," costumes and ",clips," clips")
	check(costumes == 22 and clips == 480,"animation set")
	quit(1 if failed else 0)
