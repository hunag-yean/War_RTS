extends "res://tests/review304.gd"
## Run headless, or pass a directory after -- to capture actual HUD frames.
func key(code:int,ctrl:=false):
	var e:=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	e.ctrl_pressed=ctrl
	v._input(e)

func bounds(action:String)->Rect2:
	for z in v.zones:
		if z[1]==action and z[0].position.y>=480: return z[0]
	return Rect2()

func click(action:String):
	var r:=bounds(action)
	assert(r.has_area() and r.end.x<264)
	var e:=InputEventMouseButton.new()
	e.position=r.get_center()
	e.button_index=MOUSE_BUTTON_LEFT
	for state in [true,false]:
		e.pressed=state
		v._input(e)

func draw_panel(label:=""):
	v.refresh_display(0.,[])
	await process_frame
	await process_frame
	if folder and label: await snap(label)

func check(clan:bool):
	reset(clan)
	var troops:Array=v.ids(S.GUARD)
	for i in troops.size():
		g.equip(g.forces[troops[i]],[0,5,6,1,3,5][i])
	camera(g.land.blue.center+Vector2i(0,2),1.53,-25.)
	v.point=Vector2(345,314)
	var lead:S.Piece=g.forces[troops[1]]
	for role in range(S.Corps.BLUE.size()):
		if role in ([7,8] if clan else [9,10]): continue
		g.equip(lead,role)
		v.selected=[lead.id]
		await draw_panel()
		assert(v.deck.skills.roles==[role])
		assert(not bounds("power").has_area())
		var boxes:=[]
		for code in ["move","attack","patrol","hold","stop","defend","assault","power_0","power_1"]:
			var box:=bounds(code)
			assert(box.size.x>=50 and box.size.y>=49 and box.position.y>=480 and box.end.y<706 and box.end.x<254,code)
			for other in boxes: assert(not box.intersects(other))
			boxes.append(box)
	g.equip(lead,5)
	v.selected=[lead.id]
	await draw_panel("Shaman" if clan else "Priest")
	v.selected=troops.slice(0,4)
	v.by_role=true
	await draw_panel("FangGroup" if clan else "CrownGroup")
	assert(v.deck.skills.roles==[0,5,6,1])
	v.selected=troops.duplicate()
	v.selected.append(v.ids(S.WORKER)[0])
	await draw_panel()
	assert(v.deck.skills.roles==[0,5,6,1,3])
	assert(bounds("skill_page").has_area())
	click("skill_page")
	await draw_panel()
	assert(bounds("filter_3").has_area() and not bounds("filter_5").has_area())
	click("skill_page")
	await draw_panel()
	click("filter_5")
	assert(v.selected==[lead.id,troops[5]])
	v.selected=[troops[2]]
	await draw_panel("Warlock" if clan else "Mage")
	assert(v.deck.skills.page==0)
	var t:=g.command_tick
	v.confirm="menu"
	key(KEY_W)
	v.confirm=""
	key(KEY_W,true)
	assert(t==g.command_tick)
	click("power_1")
	assert(g.command_tick==g.tick and g.field_orders.alternate)
	v.point=Vector2(345,314)
	key(KEY_Q)
	assert(g.field_orders.alternate)
	await draw_panel("FangPower" if clan else "CrownPower")
	assert(not bounds("power_0").has_area() and not bounds("power_1").has_area())
	g.tick+=40
	key(KEY_Q)
	assert(g.field_orders.alternate and g.tick-g.command_tick==40)
	g.tick+=185
	key(KEY_Q)
	assert(not g.field_orders.alternate and g.command_tick==g.tick)
	g.tick+=225
	v.selected=v.ids(S.WORKER)
	assert(not v.deck.skills.available(v))
	key(KEY_B)
	key(KEY_W)
	assert(v.Builder.current(v)=="site1")
	v.cancel()
	v.selected=v.ids(S.HALL)
	g.gold=2000
	g.wood=2000
	key(KEY_Q)
	assert(g.research.busy(g.forces[v.selected[0]]))
	assert(g.tick-g.command_tick==225)
	v.selected=[lead.id]
	v.layout(false)
	key(KEY_W)
	assert(g.tick-g.command_tick==225)
	v.layout(true)
	key(KEY_W)
	assert(g.tick==g.command_tick and g.field_orders.alternate)
	print("Skill cards, mixed roster, cooldown, shortcuts and research PASS clan=",clan)

func run():
	var args:=OS.get_cmdline_user_args()
	if args: folder=args[0]+"/"
	v=load("res://main.tscn").instantiate()
	v.lobby.config="user://skill_review_%s.cfg"%Time.get_ticks_usec()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	for clan in [false,true]: await check(clan)
	v.queue_free()
	await process_frame
	quit()
