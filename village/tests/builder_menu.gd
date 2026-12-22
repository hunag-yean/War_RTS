extends SceneTree
const S=preload("res://settlement.gd")
const B=preload("res://builder_menu.gd")
var v

func _initialize(): call_deferred("run")

func frame():
	v.refresh_display(0,[])
	await process_frame
	await process_frame

func hit(key:String)->Vector2:
	for zone in v.zones:
		if zone[1]==key: return zone[0].get_center()
	return Vector2(-1,-1)

func press(at:Vector2,right:=false,shift:=false):
	assert(at.x>=0)
	var e:=InputEventMouseButton.new()
	e.position=at
	e.button_index=MOUSE_BUTTON_RIGHT if right else MOUSE_BUTTON_LEFT
	e.shift_pressed=shift
	for state in [true,false]:
		e.pressed=state
		v._input(e)

func key(k:int,ctrl:=false,echo:=false):
	var e:=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	e.ctrl_pressed=ctrl
	e.echo=echo
	v._input(e)

func check_shortcuts(farmer:S.Piece)->bool:
	var g:S=v.g
	var balance:=Vector2i(g.gold,g.wood)
	key(KEY_E)
	assert(v.place<0 and not v.builder_page)
	key(KEY_B)
	key(KEY_E,true)
	key(KEY_E,false,true)
	assert(v.place<0 and v.builder_page==1)
	key(KEY_W)
	assert(B.current(v)=="site1")
	key(KEY_Z)
	assert(B.current(v)=="site1" and v.builder_page==1)
	key(KEY_X)
	key(KEY_Q)
	assert(v.place<0 and v.builder_page==2)
	key(KEY_C)
	assert(v.builder_page==1)
	g.tech[0]=true
	g.tech[3]=true
	for page in [1,2]:
		if page==2: key(KEY_X)
		var entries:Array=B.BASIC if page==1 else B.ADVANCED
		for i in entries.size():
			if not B.PURPOSE.has(entries[i]): continue
			key("QWEADFRXC".unicode_at(i))
			assert(v.builder_page==page and B.current(v)==entries[i])
			assert(v.selected==[farmer.id] and farmer.task=="idle")
	key(KEY_P)
	assert(v.plan_mode and v.special==10)
	key(KEY_R)
	assert(v.special==14 and not v.plan_mode and v.builder_page==2)
	key(KEY_C)
	assert(v.place<0 and v.builder_page==1)
	key(KEY_C)
	assert(v.place<0 and not v.builder_page)
	g.tech[0]=false
	g.tech[3]=false
	# A swapped command letter must match the badge without stealing Stop.
	var original:String=v.controls.keys
	v.controls.keys=v.controls.BASE.replace("F","_").replace("S","F").replace("_","S")
	key(KEY_B)
	key(KEY_S)
	assert(v.special==2)
	key(KEY_F)
	assert(v.place<0 and v.builder_page==1)
	v.controls.keys=original
	key(KEY_4,true)
	assert(v.members(KEY_4)==[farmer.id] and not v.builder_page)
	v.groups.erase(KEY_4)
	assert(balance==Vector2i(g.gold,g.wood) and g.plans.is_empty() and farmer.task=="idle")
	return true

func check_movement(farmer:S.Piece)->bool:
	var g:S=v.g
	var b=g.land.blue
	var start:=farmer.at
	var a:Vector2i=b.camp+Vector2i(3,2)
	var dest:Vector2=v.loc(a)*v.zoom+v.offset
	# The first right click while browsing must move, not just dismiss the palette.
	key(KEY_B)
	await frame()
	press(dest,true)
	assert(farmer.task=="move" and v.builder_page==1)
	v._process(.25)
	await frame()
	assert(farmer.at!=start and hit("site2").x>=0)
	press(hit("build_next"))
	await frame()
	press(hit("plan_mode"))
	var other:Vector2i=b.farm+Vector2i(2,1)
	var map_point:Vector2=v.map_to_overview(v.loc(other))
	press(dest,true,true)
	assert(farmer.waypoints.size()==1 and v.builder_page==2)
	press(map_point,true)
	assert(farmer.task=="move" and farmer.goal==other and farmer.waypoints.is_empty())
	assert(v.builder_page==2 and v.plan_mode)
	key(KEY_M)
	await frame()
	assert(v.action=="move" and hit("place_10").x>=0)
	press(dest)
	assert(farmer.goal==a and v.action=="" and v.builder_page==2 and v.plan_mode)
	key(KEY_M)
	press(map_point)
	assert(farmer.goal==other and v.action=="" and v.builder_page==2)
	key(KEY_M)
	key(KEY_ESCAPE)
	assert(v.action=="" and v.builder_page==2 and v.plan_mode)
	key(KEY_S)
	assert(farmer.task=="idle" and v.builder_page==2)
	await frame()
	press(hit("place_10"))
	assert(v.special==10 and v.plan_mode)
	key(KEY_M)
	press(dest)
	assert(farmer.task=="move" and v.place<0 and v.special==0 and v.builder_page==2)
	assert(g.gold==280 and g.wood==210 and g.plans.is_empty())
	key(KEY_B)
	assert(not v.builder_page)
	key(KEY_S)
	return true

func run():
	v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.muted=true
	for classic in [true,false]:
		var rules:=S.Rules.new()
		rules.practice=true
		rules.clan=not classic
		v.restart(60811,null,rules,1)
		v.layout(classic)
		v.activate("play")
		var g:S=v.g
		v.zoom=.88
		v.focus_at(v.loc(g.land.blue.center))
		var crew:Array=v.ids(S.WORKER)
		var farmer:S.Piece=g.forces[crew[0]]
		var idle:S.Piece=g.forces[crew[1]]
		for group in [[],v.ids(S.GUARD),v.ids(S.HALL),[g.find_red(S.HALL).id]]:
			v.selected=group
			key(KEY_B)
			v.activate("site1")
			v.activate("place_1")
			assert(v.place<0 and not v.builder_page and v.confirm=="")
			await frame()
			assert(hit("build").x<0 and hit("assign").x<0)
		v.selected=[farmer.id]
		assert(check_shortcuts(farmer))
		assert(await check_movement(farmer))
		await frame()
		press(hit("build"))
		assert(v.builder_page==1 and v.confirm=="" and not v.paused)
		var before:=g.tick
		v._process(.25)
		assert(g.tick>before and farmer.task=="idle")
		await frame()
		for k in B.BASIC: assert(hit(k).x>=0)
		assert(v.zones.filter(func(z):return z[1]==B.ROAD).size()==1)
		assert(hit("place_11").x<0 and hit("place_12").x<0)
		press(hit("site2"))
		assert(v.place==S.BARRACKS)
		press(hit(B.ROAD))
		assert(v.special==14 and v.builder_page==1)
		press(hit("build_next"))
		await frame()
		for k in B.ADVANCED: assert(hit(k).x>=0)
		assert(v.zones.filter(func(z):return z[1]==B.ROAD).size()==1)
		assert(hit("place_11").x<0 and hit("place_12").x<0)
		press(hit("place_3"))
		assert(v.place<0 and v.builder_page==2)
		g.tech[0]=true
		press(hit("place_3"))
		assert(v.special==3)
		assert(v.build_hint().contains("1 人施工約 33 秒") and B.detail(v,"place_3")[2].ends_with("33 秒"))
		v.selected=crew
		assert(v.build_hint().contains("3 人施工約 11 秒") and B.detail(v,"place_3")[2].ends_with("11 秒"))
		v.plan_mode=true
		assert(v.build_hint().contains("1 人施工約 33 秒") and B.detail(v,"place_3")[2].ends_with("33 秒"))
		v.plan_mode=false
		v.selected=[farmer.id]
		press(hit("place_16"))
		assert(v.place<0)
		key(KEY_ESCAPE)
		assert(v.builder_page==1)
		key(KEY_ESCAPE)
		assert(not v.builder_page and v.selected==[farmer.id])
		key(KEY_B)
		await frame()
		press(hit("site2"))
		var b=g.land.blue
		var bad:Vector2=v.loc(b.center)*v.zoom+v.offset
		var good:Vector2=v.loc(b.camp+Vector2i(3,2))*v.zoom+v.offset
		var gold:=g.gold
		assert(B.problem(v,b.hall,false)!="")
		press(bad)
		assert(g.gold==gold and g.count(S.BARRACKS)==0)
		press(good,true)
		assert(not v.builder_page and v.place<0 and farmer.task=="idle")
		key(KEY_B)
		await frame()
		key(KEY_E)
		g.gold=0
		assert(B.problem(v,b.camp,false)=="資源不足" and B.problem(v,b.camp,true)=="")
		press(good)
		assert(g.gold==0 and v.place==S.BARRACKS and g.count(S.BARRACKS)==0)
		g.gold=gold
		await frame()
		press(good)
		assert(g.gold==gold-S.COST[S.BARRACKS][0] and farmer.task=="build" and idle.task=="idle")
		assert(not v.builder_page and v.place<0)
		for i in ceili(S.build_seconds(S.BARRACKS)/S.STEP)+45:
			g.step()
			if farmer.task!="build": break
		assert(g.count(S.BARRACKS,true)==1)
		farmer.cargo=6
		farmer.cargo_kind=S.TREE
		var wood:=g.wood
		v.activate("deliver")
		for i in 50: g.step()
		assert(farmer.task=="idle" and farmer.cargo==0 and g.wood==wood+6)
		key(KEY_O)
		await frame()
		assert(v.confirm=="" and hit("industry").x<0 and hit("research_1").x<0)
		v.activate("plan_mode")
		key(KEY_B)
		assert(v.plan_mode)
		v.activate("site1")
		v.point=v.loc(b.farm+Vector2i(2,1))*v.zoom+v.offset
		v.click(false,false)
		assert(g.plans.size()==1 and g.plans[0].crew==[farmer.id])
		key(KEY_B)
		v.selected=[]
		v._process(.25)
		assert(not v.builder_page)
	print("Both palettes, slot keys, remapping, locks, movement, construction, delivery and planning PASS")
	quit()
