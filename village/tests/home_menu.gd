extends SceneTree
## Run with a display and pass an output folder after -- for menu screenshots.
var v
var folder:=""

func _initialize(): call_deferred("run")

func draw_page(name_:String=""):
	v.queue_redraw()
	await process_frame
	await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		if folder and name_:
			assert(root.get_texture().get_image().save_png(folder.path_join(name_+".png"))==OK)

func click(code:String):
	var found:=false
	for zone in v.zones:
		if zone[1]!=code: continue
		found=true
		var event:=InputEventMouseButton.new()
		event.pressed=true
		event.button_index=MOUSE_BUTTON_LEFT
		event.position=zone[0].get_center()
		v._input(event)
		break
	assert(found,code)

func key(code:int):
	var e:=InputEventKey.new()
	e.pressed=true
	e.keycode=code
	v._input(e)

func run():
	if OS.get_cmdline_user_args(): folder=OS.get_cmdline_user_args()[0]
	v=preload("res://main.tscn").instantiate()
	v.saves.enabled=false
	v.lobby.config="user://home_test_%s.cfg"%Time.get_ticks_usec()
	root.add_child(v)
	v.muted=true
	var l=v.lobby
	await draw_page("Home")
	assert(l.page=="title" and not v.pending_save)
	assert(v.zones.map(func(z):return z[1])==["title_campaign","title_games","title_records","title_preferences","title_quit"])
	click("title_games")
	await draw_page("Games")
	assert(v.zones.map(func(z):return z[1])==["title_duel","title_custom","title_practice","title_back"])
	click("title_duel")
	await draw_page("Quick")
	assert(l.page=="duel" and v.duel.scenario==v.duel.STANDARD)
	click("arena_5")
	await draw_page()
	assert(v.duel.scenario==5)
	click("standard")
	click("level_2")
	click("red")
	key(KEY_ENTER)
	assert(v.started and not v.duel.active and v.g.rules.clan and v.g.ai.level==2)
	assert(v.g.land.number==v.Sim.Map.DEMO and not v.g.rules.practice)
	v.activate("main_menu")
	await draw_page()
	click("title_quit")
	await draw_page("Exit")
	assert(l.page=="exit")
	key(KEY_ESCAPE)
	assert(l.page=="title")
	key(KEY_O)
	assert(v.confirm=="setup")
	key(KEY_ESCAPE)
	assert(l.page=="title")
	key(KEY_DOWN)
	key(KEY_ENTER)
	assert(l.page=="games")
	key(KEY_ENTER)
	assert(l.page=="duel")
	key(KEY_ESCAPE)
	assert(l.page=="games")
	await draw_page()
	click("title_custom")
	assert(v.confirm=="setup" and not v.started)
	key(KEY_ESCAPE)
	assert(l.page=="games" and not v.started)
	key(KEY_O)
	key(KEY_ENTER)
	assert(v.atlas and not v.started and v.confirm=="")
	key(KEY_O)
	key(KEY_ESCAPE)
	assert(l.page=="" and v.atlas and not v.started)
	key(KEY_ESCAPE)
	assert(l.page=="games" and not v.started)
	key(KEY_ESCAPE)
	assert(l.page=="title")
	v.pending_save={"simulation":v.g}
	l.home("title")
	await draw_page("Continue")
	assert(v.zones[0][1]=="title_continue")
	v.pending_save={}
	v.queue_free()
	await process_frame
	print("Home, quick play, challenge selection, custom map return, quit cancel and resume entry PASS")
	quit()
