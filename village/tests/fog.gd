extends SceneTree
const S=preload("res://settlement.gd")
const Land=preload("res://wilderness.gd")
const Fog=preload("res://vision.gd")
var failed:=false

func check(value:bool, reason:String) -> void:
	if not value:
		push_error(reason)
		failed=true

func crossing(dry:bool) -> void:
	var g:=S.new()
	var c:=g.land.bridge.get_center()
	var start:=c+Vector2i.LEFT*3
	var end:=c+Vector2i.RIGHT*3
	var unit:=g.add(S.GUARD,start)
	g.avoid_bridge=dry
	g.order([unit.id],end)
	var used:=false
	var steps:=0
	for i in 220:
		g.step()
		steps+=1
		used=used or g.land.bridge.has_point(unit.at)
		if unit.at==end: break
	check(unit.at==end and used!=dry,"deck vs dry command")
	check(not g.valid_site(S.FARM,c-Vector2i(2,1)),"cannot build on bridge")
	print("Dry" if dry else "Bridge"," travel ",steps," ticks, crossed bridge ",used)

func fog() -> void:
	var g:=S.new()
	var red:=g.find_red(S.HALL)
	var raider:=g.find_red(S.RAIDER)
	var home:=g.land.blue.center
	var enemy:=g.land.red.center
	check(g.sight.visible(home) and not g.seen(red) and not g.seen(raider),"initial fog")
	check(not g.keep_found and not g.known.has(red.id),"enemy must be scouted")
	check(not g.valid_site(S.FARM,g.land.red.farm),"unseen building")
	var unit:=g.add(S.GUARD,g.land.blue.gate+Vector2i.RIGHT)
	g.order([unit.id],raider.at,raider.id)
	check(unit.task=="idle","hidden enemy target")
	g.assault([unit.id])
	check(unit.task=="scout" and unit.target==0,"no attack lock on hidden keep")
	var before:=g.sight.discovered
	var scout:=g.add(S.GUARD,g.land.red.gate)
	g.update_sight()
	check(g.keep_found and g.known.has(red.id) and g.seen(raider),"enemy discovery")
	g.destroy(scout)
	g.update_sight()
	check(not g.sight.visible(enemy) and g.sight.explored[enemy.x+enemy.y*S.W],"explored memory")
	check(g.sight.discovered>before and g.known.has(red.id) and not g.seen(red),"building memory")
	check(not g.known.has(raider.id) and not g.seen(raider),"never retain mobile enemies")
	for rect:Rect2i in [g.land.ridges[0],g.land.cliffs[0]]:
		var origin:=Vector2i(rect.get_center().x,rect.position.y-1)
		var view:=Fog.new(g.land)
		view.update({Vector3i(origin.x,origin.y,10):true})
		check(view.visible(origin+Vector2i.DOWN),"near face visible")
		check(not view.visible(Vector2i(origin.x,rect.end.y)),"blocked line of sight")
		check(not g.graph.open(rect.get_center()),"blocked movement")

func watchtowers() -> void:
	var g:=S.new()
	var c:=Vector2i(g.land.side/2,g.land.side/2)
	var view:=Fog.new(g.land)
	var observers:={}
	var soldier:=g.add(S.GUARD,c)
	g.add_observer(observers,soldier)
	check(observers.has(Vector3i(c.x,c.y,10)),"ordinary soldier sight")
	g.destroy(soldier)
	var radius:=Fog.TOWER_RADIUS
	check(radius==30 and radius==3*Fog.SOLDIER_RADIUS,"tower radius")
	var source:=Vector3i(c.x,c.y,radius)
	view.update({source:false})
	for y in range(-31,32):
		for x in range(-31,32):
			var d:=Vector2i(x,y)
			check(view.visible(c+d)==(d.length_squared()<=900),"circular tower boundary")
	view.update({Vector3i(0,0,radius):false})
	check(view.visible(Vector2i(30,0)) and not view.visible(Vector2i(31,0)) and not view.visible(Vector2i(g.land.side-1,0)),"corner clipping")
	for rect:Rect2i in [g.land.ridges[0],g.land.cliffs[0]]:
		var origin:=Vector2i(rect.get_center().x,rect.position.y-1)
		var behind:=Vector2i(origin.x,rect.end.y)
		var key:=Vector3i(origin.x,origin.y,radius)
		view.update({key:true})
		check(not view.visible(behind),"ordinary sight blocked by ridge")
		view.update({key:false})
		check(view.visible(behind),"tower sees past rock with same observer coordinates")
		view.update({key:true})
		check(not view.visible(behind),"tower stamp never reused for regular sight")
	# Woodland adds tree cover to the terrain mask. Only rock may be ignored.
	var rock:=c+Vector2i(4,0)
	var tree:=c+Vector2i(8,0)
	g.land.opaque[rock]=true
	g.land.opaque.erase(tree)
	view.opaque=g.land.opaque.duplicate()
	view.opaque[tree]=true
	view.update({source:false})
	check(view.visible(tree) and not view.visible(tree+Vector2i.RIGHT),"watchtower cannot see through dense forest")
	var tower:=g.add(S.FARM,c-S.SIZE[S.FARM]/2)
	tower.variant=2
	tower.progress=.8
	var target:=g.add(S.RAIDER,c+Vector2i(24,0),true)
	g.update_sight()
	check(not g.seen(target),"foundation does not reveal enemy")
	for kind in [2,7,8]:
		tower.progress=1
		tower.variant=kind
		g.update_sight()
		check(g.seen(target),"tower and upgrades reveal enemy across ridge")
		S.Industry.tower(g,tower)
		check(g.shots.is_empty(),"extended sight does not extend weapon reach")
	g.destroy(tower)
	g.update_sight()
	check(not g.seen(target) and g.sight.explored[target.at.x+target.at.y*g.land.side],"destroyed tower leaves only exploration memory")
	print("Tower radius, rock, forest, upgrades, weapon reach and loss of vision checked")

func scouting_route(dry:bool) -> void:
	# The 60811 land route is now shorter than its bridge detour. Exercise
	# both preferences on a sheltered map with a genuine bridge shortcut.
	var g:=S.new(60816)
	check(g.land.scout_path.size()<g.land.main_path.size(),"shorter bridge route")
	g.avoid_bridge=dry
	# Use a full formation so the defenders at the far bank cannot stop a lone scout.
	var guards:=[]
	for p:S.Piece in g.things.values():
		if p.kind==S.GUARD: guards.append(p.id)
	for i in 7:
		guards.append(g.add(S.GUARD,g.land.blue.center+Vector2i(i*2-6,10)).id)
	g.assault(guards)
	var used:=false
	for i in g.land.main_path.size()+90:
		g.step()
		for id in guards:
			if g.things.has(id) and g.land.bridge.has_point(g.things[id].at): used=true
		if g.keep_found: break
	print("scout dry=",dry," used deck=",used," discovered=",g.keep_found," tick=",g.tick)
	check(g.keep_found and dry!=used,"scout should respect the selected route")

func _initialize() -> void:
	fog()
	watchtowers()
	crossing(false)
	crossing(true)
	scouting_route(false)
	scouting_route(true)
	print("Fog and navigation ", "FAIL" if failed else "PASS")
	quit(int(failed))
