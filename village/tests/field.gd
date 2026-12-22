extends SceneTree
## Resource layout, ownership checks and production at the actual enemy camp.
const S=preload("res://settlement.gd")
var ok:=true

func check(test:bool, label:String) -> void:
	if not test:
		push_error(label)
		ok=false

func _initialize() -> void:
	var g:=S.new()
	var blocked:={}
	var paths:=g.route(Rect2i(g.defense_point(),Vector2i.ONE),true)
	var mines:=0
	for p:S.Piece in g.things.values():
		for c in g.cells(p.area):
			check(g.terrain[c.y][c.x]==0 and not blocked.has(c),"occupied or invalid tile %s"%c)
			blocked[c]=true
		if p.kind==S.MINE:
			mines+=1
			check(p.area.size==Vector2i(5,3) and p.hp==2200,"compact mine with full reserves")
			check(g.spaces(p.area).any(func(c):return paths.distance_at(c)<S.Flow.INF_COST),"mine access")
	check(mines==18 and g.count(S.TREE)>=540,"mines and forest")
	var camp:=g.find_red(S.BARRACKS)
	var peon:=g.find_red(S.WORKER)
	var assignment:=peon.task
	g.order([peon.id],g.defense_point())
	g.destroy(camp,true)
	g.recruit(camp)
	check(peon.task==assignment and g.things.has(camp.id) and not camp.queue,"enemy ownership")
	check(not g.build(S.FARM,g.land.blue.farm,[peon.id]),"cannot use enemy builders")
	for i in ceili(S.build_seconds(S.FARM)/S.STEP)-1: g.step()
	check(g.count(S.FARM,true,true)==0,"single enemy builder cannot finish early")
	for i in 75:
		g.step()
		if g.count(S.FARM,true,true): break
	check(g.count(S.FARM,true,true)==1 and g.red_delivered>0,"red construction and harvest")
	check(g.gold==280 and g.wood==210 and g.pop()==9 and g.cap()==10,"independent economies")
	check(g.count(S.RAIDER,false,true)==7+g.red_trained,"paid soldiers only")
	for i in 5+ceili(S.Corps.TIME[0]/S.STEP): g.step()
	check(g.red_trained>0,"paid reinforcements")
	var trained:=g.red_trained
	g.hit(camp,camp.hp)
	g.destroy(g.find_red(S.RAIDER))
	for i in 90: g.step()
	check(not g.find_red(S.BARRACKS) and g.red_trained==trained,"camp loss stops production")
	# Allow time to travel, rebuild and train a new raider.
	for i in ceili(S.build_seconds(S.BARRACKS)/S.STEP)+150:
		g.step()
		if g.red_trained>trained: break
	check(g.count(S.BARRACKS,true,true)==1 and g.red_trained>trained,"builders restored camp production")
	print("Terrain and enemy economy ", "PASS" if ok else "FAIL")
	quit(int(not ok))
