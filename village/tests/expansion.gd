extends SceneTree
const S=preload("res://settlement.gd")
func _initialize():
	var g=S.new(60811,2)
	g.tick=750
	g.red_gold=500
	g.red_wood=300
	var b=g.ai.expansion(g)
	assert(b and b.progress==0 and g.red_gold==380 and g.red_wood==240)
	var p=g.find_red(S.RAIDER)
	p.task="raid"
	p.hp=10
	g.ai.act(g,p)
	assert(p.task=="withdraw")
	# The AI finishes its home farm before sending the builder to the outpost.
	var work_ticks:=ceili((S.build_seconds(S.FARM)+S.build_seconds(S.FARM,10))/S.STEP)
	for i in work_ticks+110:
		g.step()
		if b.progress>=1: break
	assert(b.progress==1 and g.find_red(S.FARM)!=b)
	var guard=null
	for i in 125:
		g.step()
		for u in g.forces.values():
			if u.task=="protect" and u.target==b.id: guard=u
		if guard: break
	assert(guard and guard.red)
	g.destroy(b)
	g.ai.act(g,guard)
	assert(guard.task=="withdraw")
	print("Paid enemy outpost, economic defence and retreat PASS")
	quit()
