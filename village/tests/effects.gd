extends SceneTree
## Exercise the playable scene, including toggles and visible/suppressed contacts.
const Scene=preload("res://village.tscn")
const Sim=preload("res://settlement.gd")
var failed:=false

func check(valid:bool,label:String) -> void:
	if not valid:
		push_error(label)
		failed=true

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var game=Scene.instantiate()
	root.add_child(game)
	game.set_process(false)
	await process_frame
	var g:Sim=game.g
	var deck:=g.land.bridge.get_center()
	check(game.tiles.get_used_cells().size()==16384,"missing map tiles")
	check(game.tiles.describe(deck)=="橋面" and game.tiles.describe(g.land.cliffs[0].position)=="懸崖","terrain classes")
	check(g.dry_graph.edges==Sim.Flow.new(g.dry_graph.terrain).edges,"dry flow topology")
	check(game.rig.get_bone_count()==8,"missing bones")
	check(game.rig.clips.swing[1].Blade!=game.rig.clips.swing[8].Blade,"wrist swing")
	check(game.rig.clips.stride[0].LeftBoot!=game.rig.clips.stride[12].LeftBoot,"stride")
	game.activate("play")
	var mine:Sim.Piece=g.things[game.ids(Sim.MINE)[0]]
	var bounds:Rect2=game.avatar_bounds(mine)
	check(bounds.size==Vector2(172,148) and game.pick(bounds.get_center())==mine,"smaller mine and mouse hit")
	var guard:Sim.Piece=g.things[game.ids(Sim.GUARD)[0]]
	var foe:=g.add(Sim.RAIDER,guard.at+Vector2i.RIGHT,true)
	var fixed:Vector2=game.offset
	game._process(.21)
	check(foe.hp<foe.total and guard.last_strike==1,"guard strike")
	check(game.fx.emitted>=1 and not game.fx.heat.is_empty(),"visible particle contact")
	check(game.audio.channels[0].stream is AudioStreamOggVorbis,"impact sample")
	check(game.audio.channels[10].playing and game.audio.channels[10].stream==game.audio.samples.warning[0],"alarm alongside impact")
	game._process(.038)
	check(game.display_origin==fixed and game.fx.position==fixed and game.fx.lights.any(func(l):return l.enabled),"camera and lights")
	# Let the audio mixer process the impact before the next synchronous simulation.
	await create_timer(.35).timeout
	game.activate("sound")
	game._process(.04)
	check(game.display_origin==fixed and game.enhanced and game.audio.channels.all(func(c): return not c.playing),"mute all channels and keep camera steady")
	var count:int=game.fx.emitted
	game.fx.impact({"pos":g.land.red.center},Rect2(0,0,32,24),0)
	check(game.fx.emitted==count,"offscreen impact")
	game.activate("pause")
	var old_clock:float=game.fx.clock
	game._process(.21)
	check(game.fx.clock==old_clock,"paused shader clock")
	game.activate("effects")
	game._process(.02)
	check(not game.fx.visible and game.fx.heat.is_empty() and game.g==g and g.tick==1,"switch without resetting match")
	game.activate("effects")
	game.activate("overview")
	game._process(.21)
	check(not game.fx.visible and g.tick==1,"atlas pause")
	game.restart(60812)
	game._process(.2)
	await process_frame
	check(game.tiles.get_used_cells().size()==16384 and game.fx.heat.is_empty(),"fresh map")
	game.activate("play")
	g=game.g
	for i in 4: g.step()
	game.activate("pause")
	game._process(.4)
	check(g.tick==4 and game.selected.is_empty(),"quiet restart and pause")
	await create_timer(.4).timeout
	game.queue_free()
	await process_frame
	await process_frame
	print("Presentation and dry flow ", "FAIL" if failed else "PASS")
	quit(int(failed))
