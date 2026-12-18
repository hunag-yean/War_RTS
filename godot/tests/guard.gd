extends SceneTree
## Guard rig, input and combat regression. Optional capture directory after --.
const Guard = preload("res://guard/guard.gd")
const Battle = preload("res://battle.gd")
var failed := false
var level
var view

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(label)

func capture(name: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(args[0]+"/"+name+".png")==OK,"capture")

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event,true)

func bone_position(actor: Guard, bone_name: String) -> Vector3:
	var sk := actor.skeleton
	return sk.get_bone_global_pose(sk.find_bone(bone_name)).origin

func preview() -> void:
	var before: Array = level.selected.duplicate()
	var tick: int = level.battle.time
	key(KEY_G)
	view = level.inspection
	check(view != null,"G opens the armory")
	view.set_process(false)
	level._process(0.25)
	check(level.battle.time == tick,"no hidden battle ticks")
	var actor: Guard = view.guard
	var sk := actor.skeleton
	check(sk.get_bone_count()==23 and actor.parts.size()==3,"skin and attachment count")
	for name in ["Hand.L","Hand.R","Sword","Shield","Crest","Streamer","Helm","Tabard"]:
		check(sk.find_bone(name) >= 0,"bone "+name)
	for item in actor.parts:
		check(item.skin != null and item.mesh.get_surface_count()==2,"deforming mesh "+item.name)
	for i in Guard.CLIPS.size():
		var clip: StringName = Guard.CLIPS[i]
		var anim := actor.player.get_animation(clip)
		check(anim != null and anim.get_track_count()>=18,"clip "+clip)
		key(KEY_1+i)
		view.scrub(0.0)
		var origin := bone_position(actor,"Helm")
		view.scrub(anim.length * 0.26)
		check(actor.motion==clip and origin.distance_to(bone_position(actor,"Helm"))>.001,"animated "+clip)
		if i in [2,3]:
			var wrist := bone_position(actor,"Sword")
			view.scrub(0.35)
			var contact := bone_position(actor,"Sword")
			check(contact.z>wrist.z+0.15 and contact.z>0.84,"forward strike "+clip)
			check(is_equal_approx(anim.length,0.75),"matches combat duration")
		if i==6:
			view.scrub(1.0)
			check(bone_position(actor,"Helm").y<0.58,"fallen")
	view.choose(0)
	view.scrub(2.1)
	key(KEY_2)
	check(view.running and view.clock == 0,"change to a shorter clip without scrubbing")
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = Vector2(800,360)
	root.push_input(press,true)
	var drag := InputEventMouseMotion.new()
	drag.position = Vector2(860,405)
	drag.relative = Vector2(60,45)
	root.push_input(drag,true)
	check(view.yaw > 0.5 and view.pitch > 0.25,"drag to orbit")
	press.double_click = true
	root.push_input(press,true)
	press.pressed = false
	root.push_input(press,true)
	check(view.yaw == 0.45,"restore viewing angle")
	check(before==level.selected,"preview number keys do not touch selection")
	view.choose(0)
	view.scrub(0.42)
	await capture("guard")
	view.choose(3)
	view.yaw = 1.08
	view.scrub(0.35)
	key(KEY_X)
	check(view.rig_visible,"skeleton switch")
	await capture("rig")
	key(KEY_X)
	view.choose(2)
	view.yaw = 0.85
	view.scrub(0.2)
	await capture("windup")
	view.choose(4)
	view.yaw = 0.30
	view.scrub(0.22)
	await capture("shield")
	key(KEY_ESCAPE)
	check(level.inspection == null and level.hud.visible and before == level.selected,"return to same match")
	await process_frame

func run() -> void:
	level = load("res://crossing.tscn").instantiate()
	root.add_child(level)
	level.set_process(false)
	await process_frame
	var hero: Guard = level.units[0]
	check(hero != null and level.units[12].unit_id == "red_raider","opposing 3D fighters")
	for heading in 8:
		level.battle.troops[0].heading = heading
		level.update_views()
		var dir := Vector2.from_angle(heading*PI/4.0)
		var facing := hero.model.basis.z.normalized()
		check(Vector2(facing.x,facing.z).distance_to(dir)<.001,"heading "+str(heading))
	key(KEY_C)
	level._process(0.14)
	check(hero.motion==&"Walk","march")
	await preview()
	key(KEY_R)
	hero = level.units[0]
	key(KEY_S)
	level._process(0.24)
	check(hero.motion==&"Brace","hold order raises shield")
	key(KEY_SPACE)
	var cursor := hero.cursor
	level._process(0.2)
	check(hero.cursor==cursor,"tactical pause")
	key(KEY_SPACE)
	level.camera.size=7.5
	level.pan(hero.position-level.camera_point(Vector2(640,360)))
	level.selected.assign([0])
	level.update_views()
	await capture("field")
	key(KEY_SPACE)
	key(KEY_G)
	key(KEY_G)
	check(level.inspection==null and level.paused,"return preserves paused state")
	await process_frame
	key(KEY_R)
	hero = level.units[0]
	var b: Battle = level.battle
	var target := b.troops[12]
	target.cell = Vector2i(3,9)
	target.dest = target.cell
	level.selected.assign([0])
	level.give_order(target.cell,true,12)
	var hp := target.hp
	for i in 8:
		level._process(Battle.TICK)
		if i<7:
			check(target.hp==hp,"swing before damage")
	check(hero.motion==&"Attack" and absf(hero.cursor-0.35)<.001 and target.hp<hp,"contact and damage")
	level.camera.size=7.5
	level.pan(hero.position-level.camera_point(Vector2(580,360)))
	level.update_views()
	await capture("duel")
	for i in 24:
		level._process(Battle.TICK)
	check(hero.motion==&"Thrust" and absf(hero.cursor-0.35)<.001,"second blow")
	key(KEY_R)
	hero = level.units[0]
	b = level.battle
	b.troops[12].cell = Vector2i(3,9)
	b.troops[12].dest = Vector2i(3,9)
	b.troops[0].ready_at = 100
	key(KEY_S)
	for i in 8:
		level._process(Battle.TICK)
	check(hero.motion==&"Hit" and hero.struck,"reaction")
	b.troops[0].hp=1
	for i in 24:
		level._process(Battle.TICK)
	check(hero.motion==&"Fall" and not level.selected.has(0),"death")
	for i in 30:
		level._process(Battle.TICK)
	check(not hero.visible,"corpse expires")
	key(KEY_TAB)
	check(level.units[0].unit_id == "red_raider" and level.units[12].unit_id == "blue_guard","enemy knight")
	level.change_size(96)
	var guards: Array = level.units.filter(func(item): return item.unit_id == "blue_guard")
	check(guards.size()==12 and guards[0].skeleton != guards[1].skeleton,"independent rigs")
	key(KEY_C)
	for step in 300:
		level._process(0.25)
		if level.battle.result != Battle.Outcome.PLAYING:
			break
	check(level.battle.result != Battle.Outcome.PLAYING, "96 vs 96 finishes with 3D guards")
	await process_frame
	print("Guard rig, seven clips, contact, camera, death and control integration: ", "failed" if failed else "passed")
	quit(int(failed))
