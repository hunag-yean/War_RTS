extends SceneTree
const Sim=preload("res://settlement.gd")
const Save=preload("res://checkpoint.gd")
const Scene=preload("res://village.tscn")
var failed:=false

func check(ok:bool,msg:String) -> void:
	if not ok:
		push_error(msg)
		failed=true

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var v=Scene.instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.muted=true
	var g:Sim=v.g
	check(v.WORLD==Vector2(4096,3072) and v.ground_layer.size==Vector2i(4096,3072),"terrain bake")
	check(v.tiles.get_used_rect()==Rect2i(0,0,128,128),"playable world")
	check(v.offset+v.WORLD*v.zoom==v.ATLAS.end,"world fits chart")
	v.activate("play")
	var reserved:Array[Rect2]=[Rect2(531,495,12,12),Rect2(538,475,12,12)]
	var lower:Rect2=v.FrontView.label_slot(Rect2(490,473,105,26),reserved,69.,708.,reserved[0].get_center())
	check(lower.position.y>=reserved[0].end.y,"leader points down clear of supply pin")
	reserved.append(lower.grow(5))
	var upper:Rect2=v.FrontView.label_slot(Rect2(490,453,105,26),reserved,69.,708.,reserved[1].get_center())
	check(upper.end.y<=reserved[1].position.y,"leader points up clear of beacon label")
	reserved.pop_back()
	for row in [473,453,458]:
		var slot:Rect2=v.FrontView.label_slot(Rect2(490,row,105,26),reserved,69.,708.)
		for r in reserved: check(not r.intersects(slot),"beacon and supply labels clear the pins")
		reserved.append(slot.grow(5))
	var home:=g.land.blue.center
	var far:=g.land.red.gate
	check(far.x>63 and far.y>63 and not g.sight.visible(far),"unseen far quarter")
	for corner:Vector2i in [Vector2i.ZERO,Vector2i(0,127),Vector2i(127,0),Vector2i(127,127)]:
		v.point=v.map_to_overview(v.loc(corner))
		v.activate("map")
		v.minimap_drag=false
		check(v.FIELD.has_point(v.loc(corner)*v.zoom+v.offset),"minimap reaches corner "+str(corner))
		check(v.tile(v.world(v.loc(corner)*v.zoom+v.offset))==corner,"pick corner")
	v.activate("home")
	check(v.FIELD.has_point(v.loc(home)*v.zoom+v.offset),"return to own village")
	var scout:=g.add(Sim.GUARD,far)
	g.update_sight()
	check(g.sight.visible(far) and g.sight.explored[far.y*128+far.x] and g.sight.percent()==floori(g.sight.discovered*100./16384),"fog indexing")
	g.destroy(scout)
	g.update_sight()
	var state:=Save.capture(v).duplicate(true)
	check(state.side==128 and state.explored.size()==16384,"save size")
	var restored:=Save.restore(state)
	check(restored!=null and restored.sight.explored==g.sight.explored and not restored.sight.visible(far),"distant memory after loading")
	state.side=64
	check(Save.restore(state)==null,"reject mismatched fog size")
	# Incremental edge updates should be identical to rebuilding the whole world.
	var tree:Sim.Piece=g.things[v.ids(Sim.TREE)[0]]
	g.destroy(tree)
	check(g.graph.open(tree.at) and g.graph.edges==Sim.Flow.new(g.graph.terrain).edges,"clear tree")
	check(g.build(Sim.FARM,g.land.blue.farm,v.ids(Sim.WORKER)),"place farm")
	check(not g.graph.open(g.land.blue.farm) and g.dry_graph.edges==Sim.Flow.new(g.dry_graph.terrain).edges,"dry graph after construction")
	# The old seed used different coordinates and a 4,096-byte exploration mask.
	var old:=Sim.new(Sim.Map.DEMO,1,null,64)
	check(old.land.blue.center==Vector2i(15,21) and old.land.red.center==Vector2i(47,42) and old.land.trees.size()==145,"V25.7 generation")
	v.restart(old.land.number,old)
	v.activate("play")
	var legacy:=Save.capture(v).duplicate(true)
	legacy.version=7
	legacy.erase("side")
	legacy.simulation=Save.restore(legacy)
	v.pending_save=legacy
	v.resume_game()
	check(v.paused and v.g.land.side==64 and v.tiles.get_used_cells().size()==4096 and v.WORLD==Vector2(2048,1536),"legacy map")
	check(Save.restore(Save.capture(v)).land.side==64,"preserve old dimensions when resaving")
	v.restart()
	check(v.g.land.side==128 and v.g.sight.explored.size()==16384,"new game uses 128")
	v.queue_free()
	await process_frame
	print("Large world, minimap, fog, obstacles and legacy roundtrip ", "FAIL" if failed else "PASS")
	quit(int(failed))
