extends SceneTree
const Battle = preload("res://battle.gd")
const Flow = preload("res://flow_field.gd")
const BOARD = preload("res://world/terrain.json")
var failed := false

func check(ok: bool, note: String) -> void:
	if not ok:
		failed = true
		push_error(note)

func check_positions(b: Battle) -> void:
	var seen := {}
	var paths := {}
	for u in b.troops:
		if u.hp <= 0:
			continue
		check(b.board.can_step(u.cell,u.dest), "illegal move")
		check(not seen.has(u.dest),"occupied cell")
		seen[u.dest] = true
		if u.cell != u.dest:
			check(not paths.has(u.cell + u.dest),"crossing diagonals")
			paths[u.cell + u.dest] = true

func _initialize() -> void:
	for x in [17,22]:
		for z in [4,8,15,19]:
			check(BOARD.data[z][x] == 1,"bridge brazier blocked")
	for red in [false,true]:
		for count in [12,48,96]:
			for shape in 3:
				var b := Battle.new(BOARD.data, count, red)
				# Exercise the live squad movement code with the far bank clear.
				b.troops.resize(count)
				var target := Vector2i(5 if red else 34,12)
				check(b.issue(range(count),target,Battle.Mode.MOVE,shape),"move order")
				var path := b.last_order.path
				check(path.order(target) and not path.order(Vector2i(19,10)) and path.goal == target,"reject water")
				for tick in 160:
					b.plan_stride()
					check_positions(b)
					if b.troops.all(func(u): return u.cell == u.dest):
						break
				var arrived := 0
				for u in b.troops:
					if b.last_order.slots.has(u.cell) and u.cell == u.dest and (u.cell.x < 18 if red else u.cell.x > 21):
						arrived += 1
				print("Crossing red=",red," shape=",shape," ",arrived,"/",count," using ",path.builds," field")
				check(arrived == count and path.builds == 1,"crossing failed")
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
