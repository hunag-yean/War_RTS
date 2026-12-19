extends SceneTree
## Test manual starts in both layouts, legacy saves, and player-issued orders.
const Scene=preload("res://village.tscn")
const Sim=preload("res://settlement.gd")
var failed:=false

func check(value:bool,label:String) -> void:
	if not value:
		push_error(label)
		failed=true

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game=Scene.instantiate()
	game.saves.enabled=false
	root.add_child(game)
	game.set_process(false)
	for classic in [true,false]:
		game.layout(classic)
		game.restart(60811)
		game.muted=true
		game.activate("play")
		var g:Sim=game.g
		var balance:=Vector2i(g.gold,g.wood)
		var at:={}
		for id in game.ids(Sim.GUARD)+game.ids(Sim.WORKER): at[id]=g.forces[id].at
		game.point=Vector2(640,500)
		game.refresh_display(0,[])
		await process_frame
		await process_frame
		check(game.battle_status()=="","quiet start")
		for i in 50: g.step()
		game.refresh_display(0,[])
		await process_frame
		await process_frame
		check(game.selected.is_empty() and not game.front_open and not game.following,"no startup action")
		check(g.jobs().idle.size()==3 and g.plans.is_empty() and g.delivered==0,"no unpaid work")
		check(balance==Vector2i(g.gold,g.wood) and g.recruited==0,"no spend")
		for id in at: check(g.forces[id].at==at[id] and g.forces[id].task=="idle","unit remained in place")
		check(game.battle_status() in ["主路補給抵達","側路補給抵達"],"supply event without tactical advice")
		for key in ["workers","guards","toggle_front"]:
			check(game.zones.any(func(z):return z[1]==key),"manual control "+key)
		for z in game.zones:
			check(not z[1].begins_with("quick_") and z[1] not in ["pair","gather_all","toggle_guide","autoplay"],"no guided actions")
		game.activate("toggle_front")
		check(game.front_open,"open battlefield info")
		game.activate("toggle_front")
		game.activate("workers")
		var w:Sim.Piece=g.forces[game.selected.front()]
		var mine:=g.closest(w,Sim.MINE)
		game.point=game.avatar_bounds(mine).get_center()*game.zoom+game.offset
		game.command()
		for i in 50: g.step()
		check(g.delivered_gold>0 and g.delivered_gold==g.delivered,"manual gathering")
		game.activate("workers")
		game.activate("site1")
		game.point=game.loc(g.land.blue.farm+Vector2i(2,1))*game.zoom+game.offset
		game.click(false,false)
		for i in 85: g.step()
		check(g.count(Sim.FARM,true)==1 and g.plans.is_empty() and g.count(Sim.BARRACKS)==0,"only chosen site built")
		var save:Dictionary=game.Checkpoint.capture(game)
		save.erase("manual")
		save.ui[1]=true
		save.works.safety=true
		save.field_orders.cooperate=true
		save.simulation=game.Checkpoint.restore(save)
		game.pending_save=save
		game.resume_game()
		check(game.paused and not game.front_open and not game.g.works.auto_shelter and not game.g.field_orders.cooperate,"legacy settings")
		check(game.g.tick==g.tick and game.g.gold==g.gold,"legacy economy unchanged")
	game.queue_free()
	await process_frame
	print("Manual opening, chosen work, legacy UI ", "FAIL" if failed else "PASS")
	quit(int(failed))
