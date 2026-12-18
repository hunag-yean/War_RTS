extends SceneTree
## Exercise the actual GLBs, timeline controls and land army factory after import.
const Catalog = preload("res://army/catalog.gd")
const Actor = preload("res://guard/guard.gd")
const Battle = preload("res://battle.gd")
var failed := false
var clips := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(label)

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event,true)

func check_rig(view, id: String) -> void:
	var actor: Actor = view.guard
	var sk := actor.skeleton
	check(actor.unit_id == id and not view.unit_title.is_empty(),id+" identity")
	check(not actor.parts.is_empty() and sk.get_bone_count() >= 3,id+" rig")
	for mesh in actor.parts:
		check(mesh.skin != null and mesh.skin.get_bind_count() > 1,id+" skin")
		for surface in mesh.mesh.get_surface_count():
			check(mesh.get_surface_override_material(surface) is ShaderMaterial,id+" enamel")
	for j in Actor.CLIPS.size():
		var name: StringName = Actor.CLIPS[j]
		var label := id+" / "+str(name)
		check(actor.player.has_animation(name),label)
		if not actor.player.has_animation(name):
			continue
		view.choose(j)
		var duration: float = view.duration
		if j in [2,3]:
			check(is_equal_approx(duration,1.1 if id in Catalog.LARGE else 0.75),label+" duration")
		view.scrub(0.0)
		var rest: Array[Transform3D] = []
		for i in sk.get_bone_count():
			rest.append(sk.get_bone_global_pose(i))
		var moved := false
		for phase in [0.21,0.45,0.83]:
			view.scrub(phase*duration)
			for i in sk.get_bone_count():
				var pose := sk.get_bone_global_pose(i)
				check(pose.is_finite(),label+" bone "+str(i))
				moved = moved or not rest[i].is_equal_approx(pose)
		check(moved and actor.motion==name,label+" movement")
		clips += 1
		if j in [2,3] and id in ["blue_ranger","red_spear","blue_catapult","red_catapult"]:
			var joint := "Arrow" if id == "blue_ranger" else ("Sword" if id == "red_spear" else "Load")
			var index := sk.find_bone(joint)
			view.scrub(0.25)
			check(sk.get_bone_pose_scale(index).x > 0.96,label+" armed")
			view.scrub(Catalog.contact(id))
			check(sk.get_bone_pose_scale(index).x < 0.01,label+" release")
			view.choose(0)
			check(sk.get_bone_pose_scale(index).x > 0.96,label+" rearmed after interrupt")
	if id == "blue_ranger":
		view.choose(2)
		view.scrub(0.20)
		var nock := sk.get_bone_global_pose(sk.find_bone("Draw")).origin
		var fingers := sk.get_bone_global_pose(sk.find_bone("Sword")).origin
		check(fingers.distance_to(nock) < 0.025,"archer string reaches hand")

func run() -> void:
	var view = load("res://guard/showcase.tscn").instantiate()
	root.add_child(view)
	view.set_process(false)
	await process_frame
	var seen := {}
	for id in Catalog.IDS:
		check(not seen.has(id),id+" duplicate")
		seen[id] = true
		check_rig(view,id)
		key(KEY_RIGHT)
	check(clips == 154 and view.guard.unit_id == "blue_guard","complete cycle")
	key(KEY_LEFT)
	check(view.guard.unit_id == "red_tanker","wrap")
	key(KEY_TAB)
	check(view.guard.unit_id == "blue_tanker","opposing unit")
	view.free()
	var level = load("res://crossing.tscn").instantiate()
	root.add_child(level)
	level.set_process(false)
	var deployed := {}
	for u in level.battle.troops:
		var actor: Actor = level.units[u.id]
		deployed[actor.unit_id] = true
		check(actor.unit_id == u.sprite and seen.has(u.sprite),u.sprite+" deployed")
		check(is_equal_approx(Catalog.contact(u.sprite),u.windup*Battle.TICK),u.sprite+" combat timing")
		for swing in [1,2]:
			u.swings = swing
			actor.animate(u,"attack",u.windup*Battle.TICK,0,false,1)
			check(actor.motion == Actor.CLIPS[1+swing],u.sprite+" alternating attacks")
	check(deployed.size() == 16,"all land classes")
	level.selected.assign([2])
	key(KEY_G)
	check(level.inspection.guard.unit_id == level.units[2].unit_id,"inspect selected soldier")
	key(KEY_ESCAPE)
	await process_frame
	print("3D roster: ",seen.size()," units, ",clips," animations, ",deployed.size()," deployed classes. ", "FAILED" if failed else "Passed.")
	quit(int(failed))
