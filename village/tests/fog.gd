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
	crossing(false)
	crossing(true)
	scouting_route(false)
	scouting_route(true)
	print("Fog and navigation ", "FAIL" if failed else "PASS")
	quit(int(failed))
