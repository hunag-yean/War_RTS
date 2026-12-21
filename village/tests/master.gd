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
	var post:=g.add(S.FARM,g.land.red.farm,true)
	post.variant=7
	post.progress=.5
	var c:=post.area.get_center()
	var toward_center:=Vector2i.RIGHT if c.x<g.land.side/2 else Vector2i.LEFT
	var enemy:=g.add(S.GUARD,c+toward_center*26)
	g.land.opaque[c+toward_center*5]=true
	g.arena.scene=1
	assert(not g.ai.defend(g) and not g.arena.observed(g,enemy))
	post.progress=1
	g.tick+=1
	assert(g.ai.defend(g) and g.arena.observed(g,enemy))
	g.destroy(post)
	g.tick+=1
	assert(not g.ai.defend(g) and not g.arena.observed(g,enemy))
	print("Scout intel, siege readiness, tower vision and threatened home recall PASS")
	quit()
