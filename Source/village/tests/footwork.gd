extends SceneTree
const March=preload("res://march.gd")
const Ranks=preload("res://regiment.gd")
const Royal=preload("res://royal_art.gd")
const S=preload("res://settlement.gd")
const Store=preload("res://checkpoint.gd")

func _initialize(): call_deferred("run")

func run():
	var v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.activate("play")
	var o:=Vector2(46,70)
	for heading in S.Flow.STEPS:
		var delta:Vector2=Vector2(heading)*v.CELL
		for i in 41:
			var t:=i/40.
			assert(March.ground(o,delta,t,true)==o+.5*delta)
			assert(March.foot_lift(t)>=0.)
		for loaded in [true,false]:
			assert(March.ground(o,delta,1.,loaded)==March.ground(o+delta,delta,0.,not loaded))
		assert(is_zero_approx(March.foot_lift(1.)) and is_zero_approx(March.foot_lift(0.)))
		assert(March.foot_lift(.5)>6.)
	var tested:=0
	for faction in 2:
		for role in March.SKIN[faction].size():
			var skin:String=March.SKIN[faction][role]
			if skin.is_empty(): continue
			for col in 5:
				var size:=Ranks.region(faction,role,col).size
				if skin=="guard": size=Vector2(Royal.X[col+1]-Royal.X[col],324)
				var poly:=March.outline(skin,col,size)
				assert(Geometry2D.triangulate_polygon(poly).size()==(poly.size()-2)*3,skin+str(col))
				tested+=1
	assert(tested==80)
	var p:S.Piece=v.g.forces[v.ids(S.GUARD)[0]]
	v.selected=[p.id]
	v.elapsed=.073
	var before:=Store.capture(v)
	var key:=InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_F8
	key.ctrl_pressed=true
	assert(v.gait.active(v))
	v._input(key)
	assert(not v.gait.active(v))
	v._input(key)
	assert(v.gait.active(v) and v.selected==[p.id] and v.elapsed==.073)
	assert(Store.capture(v)==before)
	v.atlas=true
	assert(not v.gait.active(v))
	v.atlas=false
	for side in 2:
		v.g.rules.clan=bool(side)
		for heading in S.Flow.STEPS:
			for id in [p.id,v.ids(S.WORKER)[0]]:
				var actor:S.Piece=v.g.forces[id]
				actor.prev=actor.at-heading
				actor.facing=heading
			for role in 11:
				p.variant=role
				v.refresh_display(0.,[])
				await process_frame
	# Death effects use a snapshot with no previous position. Render both
	# lateral and non-lateral falls, including a worker, as the shadow fades.
	v.g.effects.clear()
	for uid in [p.id,v.ids(S.WORKER)[0]]:
		var item:S.Piece=v.g.forces[uid]
		for role in [0,1,4]:
			if item.kind==S.WORKER and role: continue
			item.variant=role
			v.g.effect(item,"",Color.WHITE,"fall",9)
	for age in [0,2,6,8]:
		for e in v.g.effects: e.age=v.g.tick-age
		v.refresh_display(0.,[])
		await process_frame
	print("Eight headings, planted foot, swing handoff, 80 hems and live A/B PASS")
	v.queue_free()
	quit()
