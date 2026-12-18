extends SceneTree
const S=preload("res://settlement.gd")
const F=preload("res://front.gd")
var failed:=false

func check(ok:bool,reason:String) -> void:
	if not ok:
		failed=true
		push_error(reason)

func neutral_and_sight() -> void:
	var g:=S.new()
	var cell:=g.land.posts[1]
	var post:=g.front.posts[1]
	var scout:=g.add(S.GUARD,cell)
	g.front.begin(g.tick)
	for i in 7: g.front.update(g)
	var foe:=g.add(S.RAIDER,g.spaces(scout.area,true)[0])
	for i in 10: g.front.update(g)
	check(post.contested and post.progress==7 and not post.side,"pause on contest")
	g.destroy(foe)
	for i in F.CAPTURE-7: g.front.update(g)
	g.destroy(scout)
	g.update_sight()
	check(post.side==F.BLUE and g.sight.visible(cell),"persistent vision after leaving")
	check(not g.valid_site(S.FARM,cell),"protected beacon footprint")
	g.add(S.RAIDER,cell)
	for i in F.CAPTURE: g.front.update(g)
	g.update_sight()
	check(post.side==F.RED and not g.sight.visible(cell),"vision removed on enemy capture")
	check(g.gold==280 and g.wood==210,"no income from objectives")

func supply() -> void:
	for red in [false,true]:
		var g:=S.new()
		var f:=g.front
		var at:=g.land.stops[0]
		var unit:=g.add(S.RAIDER if red else S.GUARD,at)
		unit.hp-=75
		var ally:=g.add(S.WORKER,g.spaces(unit.area,true)[0],red)
		ally.hp-=20
		f.begin(g.tick)
		for i in F.WARNING-1:
			g.tick+=1
			f.update(g)
		check(f.phase==F.DUE and f.collecting==0,"no early pickup")
		var enemy:=g.add(S.GUARD if red else S.RAIDER,g.spaces(unit.area,true)[0])
		for i in 15:
			g.tick+=1
			f.update(g)
		check(f.blocked and unit.hp==unit.total-75,"contested supplies")
		g.destroy(enemy)
		for i in F.PICKUP:
			g.tick+=1
			f.update(g)
		check(unit.hp==unit.total-15 and ally.hp==ally.total and f.phase==F.AWAY,"nearby healing")
		g.hit(unit,10)
		check(unit.hp==unit.total-21,"armour active")
		for i in 75:
			g.tick+=1
			f.update(g)
		g.hit(unit,10)
		check(unit.hp==unit.total-31 and f.supplies[int(red)]==1,"one use and armour expiry")
		check(f.lane==1 and f.phase==F.DUE,"alternating delivery")
		for i in F.WARNING+F.WINDOW-75+F.REST:
			g.tick+=1
			f.update(g)
		check(f.phase==F.AWAY and f.last=="補給已離開","unclaimed wagon expires")

func dispatch(number:int) -> void:
	var g:=S.new(number)
	check(g.front.phase==F.DUE,"objectives active immediately")
	# Do not let home defenders chase raiders into the supply circle on short maps.
	for p:S.Piece in g.things.values():
		if p.kind==S.GUARD: p.task="hold"
	var goals:=[]
	for p:S.Piece in g.things.values():
		if p.task=="secure" and p.red: goals.append(p.goal)
	check(goals.has(g.land.posts[0]) and goals.has(g.land.posts[1]),"separate patrols")
	for i in 125: g.step()
	print(number," captured ",g.front.posts[0].side," ",g.front.posts[1].side," supplies ",g.front.supplies)
	check(g.front.posts.all(func(post):return post.side==F.RED),"both patrols reach objectives")
	check(g.front.supplies[1]>0,"raider collects supply")
	check(g.result=="" and g.front.phase!=F.OFF,"ongoing objectives")
	g.hit(g.find_red(S.HALL),1200)
	check(g.front.phase==F.OFF and g.conquered and g.result=="won","early conquest")

func _initialize() -> void:
	neutral_and_sight()
	supply()
	dispatch(60811)
	dispatch(60812)
	print("Front objectives ", "FAIL" if failed else "PASS")
	quit(int(failed))
