extends SceneTree
const Art=preload("res://frontier_art.gd")
const S=preload("res://settlement.gd")
func _initialize(): call_deferred("run")
func run():
	for army in 2:
		var atlas:=Rect2(Vector2.ZERO,Art.SHEETS[army].get_size())
		var boxes:=[]
		for row in 3:
			for stage in 5:
				var crop:Rect2=Art.CUTS[army][row][stage]
				assert(atlas.encloses(crop) and crop.has_area())
				for r in boxes: assert(not crop.intersects(r))
				boxes.append(crop)
	assert(Art.stage(.1,.15)==0 and Art.stage(.52,.48)==1 and Art.stage(.8,.8)==2)
	assert(Art.stage(1.,.58)==3 and Art.stage(1.,.88)==2)
	var v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.activate("play")
	var g:S=v.g
	g.tech[0]=true
	g.gold=1800
	g.wood=1800
	for kind in Art.TRADES:
		var pos:Vector2i=g.land.blue.camp
		assert(g.build(S.FARM,pos,v.ids(S.WORKER),kind))
		var b:S.Piece=g.forces[g.uid]
		for n in ceili(S.build_seconds(S.FARM,kind)/S.STEP)+30:
			g.step()
			if b.progress==1.: break
		assert(b.progress==1.)
		g.hit(b,210)
		assert(Art.stage(b.progress,float(b.hp)/b.total)==3)
		g.hit(b,b.hp)
		assert(not g.forces.has(b.id) and g.effects.back().variant==kind and g.effects.back().style=="ruin")
	v.activate("guards")
	var before:Array=v.selected.duplicate()
	var time:=g.tick
	var key:=InputEventKey.new()
	key.keycode=KEY_F9
	key.ctrl_pressed=true
	key.pressed=true
	for expected in [false,true]:
		v._input(key)
		await process_frame
		await process_frame
		assert(v.refined_art()==expected and v.selected==before and g.tick==time)
	print("Thirty sprites, construction, ruin identity and Ctrl+F9 PASS")
	v.audio.stop_all()
	await create_timer(.35).timeout
	v.queue_free()
	await process_frame
	quit()
