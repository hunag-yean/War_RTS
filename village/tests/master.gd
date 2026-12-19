extends SceneTree
const S=preload("res://settlement.gd")
func _initialize():
	var g:=S.new(60811,4)
	assert(g.ai.level==4 and g.ai.FIRST[4]<g.ai.FIRST[3])
	var scout=g.find_red(S.RAIDER)
	var tower=g.add(S.FARM,g.land.blue.farm)
	tower.variant=15
	assert(not g.ai.survey(g,scout))
	var patrol=g.add(S.RAIDER,tower.at+Vector2i(1,-1),true)
	assert(g.graph.open(patrol.at))
	assert(g.ai.survey(g,patrol) and g.ai.counter==4 and g.ai.objective==tower.area.get_center())
	g.tick=340
	g.red_wood=200
	assert(g.ai.recruit_role(g)==4)
	patrol.task="raid"
	var threat=g.add(S.GUARD,g.land.red.gate)
	assert(g.ai.defend(g) and patrol.task=="withdraw")
	g.destroy(threat)
	assert(not g.ai.defend(g))
	print("Scout intel, siege readiness and threatened home recall PASS")
	quit()
