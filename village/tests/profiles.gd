extends SceneTree
const S=preload("res://settlement.gd")
func _initialize():
	var rules:=S.Rules.new()
	var times:=[]
	for i in 6:
		rules.style=i
		var g:=S.new(60811,1,rules)
		times.append(g.ai.next_scout)
		assert(g.ai.profile==i)
		if i==3:
			g.red_gold=940
			g.red_wood=700
			g.tick=100
			var site=g.ai.fortify(g)
			assert(site and site.variant==7 and g.red_gold==845)
			site.progress=1
			site.hp=site.total
			assert(not g.ai.fortify(g) and g.red_gold==845)
		if i==5: assert(g.ai.recruit_role(g)==3)
		if i==4: assert(g.ai.recruit_role(g)==1)
	assert(times[1]>times[2] and times[3]>times[0])
	rules.teams=3
	var sim:=S.new(60811,1,rules)
	sim.wings[0].directive=2
	S.Coalition.plan(sim)
	for p in sim.forces.values():
		if p.banner==1 and p.kind==S.GUARD: assert(p.goal==sim.land.red.gate)
	var scout:=sim.find_red(S.RAIDER)
	var tower:=sim.add(S.FARM,sim.land.blue.farm)
	tower.variant=7
	scout.at=tower.at+Vector2i(1,-1)
	assert(sim.graph.open(scout.at))
	assert(sim.ai.survey(sim,scout) and sim.ai.counter==4)
	sim.tick=500
	assert(sim.ai.recruit_role(sim)==4)
	print("Six profiles, paid tower, ally orders, scouted counter PASS")
	quit()
