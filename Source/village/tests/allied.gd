extends SceneTree
const S=preload("res://settlement.gd")
const A=preload("res://coalition.gd")
const Save=preload("res://checkpoint.gd")
func _initialize():call_deferred("run")
func run():
	var v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	var rules:=S.Rules.new()
	rules.teams=3
	v.restart(60811,null,rules,0)
	v.activate("play")
	var g:S=v.g
	var w:Dictionary=A.wing(g)
	var base:S.Piece=g.forces[w.base]
	var ids:Array=v.ids(S.GUARD)
	var target:Vector2i=g.land.blue.gate
	assert(not A.request(g,3,g.land.red.gate,ids))
	v.activate("allies")
	assert(v.confirm=="allies")
	v.activate("wing_3")
	v.signal_ally(target)
	assert(w.directive==3 and w.party.size()==1)
	var helper:S.Piece=g.forces[w.party.front()]
	for i in 140:
		g.step()
		if helper.near(w.point)<=3: break
	assert(helper.near(w.point)<=3,str([helper.at,w.point]))
	assert(A.request(g,5,target,ids))
	var restored=Save.restore(Save.capture(v))
	assert(restored and A.wing(restored).sync==w.sync)
	g.order([ids[0]],g.land.blue.rank(1))
	for i in 16: g.step()
	assert(not w.sync and g.forces[ids[0]].task!="advance")
	assert(A.request(g,4,target,ids))
	assert(A.request(g,6,base.at,[]))
	for i in 150:
		g.step()
		if base.near(helper.at)<=3: break
	assert(base.near(helper.at)<=3)
	var threat:=g.add(S.RAIDER,g.destination(base.at,{}),true)
	g.update_sight()
	assert(not A.request(g,3,target,ids))
	print("Wing reached waypoint, synced, recalled and refused under fire PASS")
	v.queue_free()
	quit()
