extends SceneTree
const S=preload("res://settlement.gd")
const Save=preload("res://checkpoint.gd")
const Scene=preload("res://village.tscn")
var failed:=false

func check(ok:bool,label:String) -> void:
	if not ok:
		failed=true
		push_error(label)

func _initialize() -> void:
	call_deferred("run")

func key(v,code:Key) -> void:
	var e:=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	v._input(e)

func click(v,action:String) -> void:
	v.queue_redraw()
	await process_frame
	await process_frame
	for zone in v.zones:
		if zone[1]!=action: continue
		var click_event:=InputEventMouseButton.new()
		click_event.button_index=MOUSE_BUTTON_LEFT
		click_event.position=zone[0].get_center()
		click_event.pressed=true
		v._input(click_event)
		return
	check(false,"missing button "+action)

func menu(v) -> void:
	var prior:S=v.g
	await click(v,"setup")
	check(v.confirm=="setup" and v.setup.digits=="60811","edit initial seed")
	await click(v,"sample_1")
	check(v.setup.terrain.bridge.has_area() and v.setup.terrain.bridge_variant==0,"stone bridge")
	await click(v,"level_2")
	await click(v,"mode_1")
	await click(v,"stock_0")
	await click(v,"army_0")
	key(v,KEY_ESCAPE)
	check(v.g==prior and prior.ai.level==1 and not prior.rules.beacons and prior.gold==280,"cancel draft")
	key(v,KEY_O)
	for k in [KEY_0,KEY_1,KEY_9,KEY_0,KEY_2,KEY_ENTER]: key(v,k)
	check(v.confirm=="setup" and not v.setup.error.is_empty() and v.g==prior,"leading zero")
	for k in [KEY_6,KEY_0,KEY_8,KEY_1,KEY_ENTER]: key(v,k)
	check(v.confirm=="setup" and v.groups.is_empty() and not v.started,"incomplete does not launch")
	for k in [KEY_6,KEY_0,KEY_8,KEY_1,KEY_3,KEY_BACKSPACE,KEY_KP_2]: key(v,k)
	check(v.setup.digits=="60812" and not v.setup.terrain.bridge.has_area(),"edit and keypad")
	await click(v,"random")
	check(v.setup.valid() and v.setup.digits!="60812","new draft seed")
	await click(v,"default")
	check(v.setup.digits=="60811" and v.setup.terrain.bridge_variant==1,"restore defaults")
	for i in [1,0,0,0,0]: await click(v,"digit_"+str(i))
	var map:S.Map=v.setup.terrain
	await click(v,"mode_1")
	await click(v,"stock_2")
	await click(v,"army_0")
	await click(v,"level_2")
	await click(v,"apply")
	var g:S=v.g
	check(not v.started and v.atlas and map.number==10000 and g.land.number==10000,"preview first")
	check(g.land.trees==map.trees and g.land.water==map.water and g.land.posts==map.posts and g.land.blue.center==map.blue.center,"matching terrain")
	check(g.count(S.GUARD)==3 and g.count(S.RAIDER,false,true)==4 and g.gold==500 and g.wood==360 and g.red_gold>prior.red_gold,"custom opening")
	check(g.ai.level==2 and g.rules.beacons and not v.front_open,"rules applied")
	key(v,KEY_ENTER)
	key(v,KEY_O)
	check(v.started and v.confirm=="","settings locked during play")
	for i in 16: v._process(S.STEP)
	var data:=Save.capture(v).duplicate(true)
	var loaded:=Save.restore(data)
	check(loaded!=null and loaded.rules.label()==g.rules.label() and loaded.ai.level==2,"persist options")
	data.rules[1]=99
	check(Save.restore(data)==null,"bad army rejected")
	data.version=5
	data.erase("rules")
	data.erase("control")
	var old:=Save.restore(data)
	check(old!=null and not old.rules.beacons and old.rules.army==1 and old.rules.stock==1,"standard rules for previous versions")
	v.activate("restart")
	v.activate("yes")
	check(v.atlas and v.g.land.mines==map.mines and v.g.land.number==10000 and v.g.ai.level==2 and v.g.rules.label()==g.rules.label(),"restart matches")
	v.activate("new_map")
	check(v.g.land.number!=10000 and v.g.rules.label()==g.rules.label(),"roll keeps rules")
	key(v,KEY_O)
	for i in 5: key(v,KEY_9)
	v.activate("stock_0")
	key(v,KEY_ENTER)
	check(v.g.land.number==99999 and v.g.gold==180 and v.g.wood==130,"upper bound and low stock")

func control(v) -> void:
	var options:=S.Rules.new()
	options.beacons=true
	v.restart(60812,null,options,1)
	v.activate("play")
	v.activate("split")
	var g:S=v.g
	for i in 500:
		g.step()
		if g.front.control>40: break
	check(g.front.control>40,"legitimate split secures both")
	var data:=Save.capture(v).duplicate(true)
	var copy:=Save.restore(data)
	check(copy!=null and copy.front.control==g.front.control,"resume hold timer")
	data.control=301
	check(Save.restore(data)==null,"reject excess hold time")
	copy.front.posts[0].contested=true
	var time:int=copy.front.control
	copy.front.advance_control(copy)
	check(copy.front.control==time,"freeze while contested")
	copy.front.posts[0].side=S.Front.RED
	copy.front.advance_control(copy)
	check(copy.front.control==0,"loss resets timer")
	# A longer march leaves the first patrols exposed. Send one of the two
	# reserve guards to each beacon via the same commands available to a player.
	var reserves:Array=v.selected.duplicate()
	for i in 2:
		v.selected=[reserves[i]]
		v.activate("main" if i==0 else "flank")
		check(g.things[reserves[i]].goal==g.land.posts[i],"reinforcement dispatched")
	var victory_replay:=Save.restore(Save.capture(v))
	for i in 500:
		g.step()
		victory_replay.step()
		if g.result!="": break
	print("Control at ",g.tick," ticks ",g.front.control,"  ",g.result)
	check(g.result==victory_replay.result and g.front.control==victory_replay.front.control,"same result after reload")
	check(g.result=="won" and g.front.control==300 and not g.find_red(S.HALL),"60 second win")
	check(Save.restore(Save.capture(v)).conquered,"persist victory")
	v.activate("close")
	for i in 10: g.step()
	check(g.conquered and g.result=="" and g.front.phase==S.Front.OFF,"continue after control win")
	v.restart(60811,null,options,1)
	v.activate("play")
	g=v.g
	for id in v.ids(S.GUARD): g.things[id].task="hold"
	for i in 500:
		g.step()
		if g.result!="": break
	check(g.front.control==-300 and g.result=="lost","enemy wins by control")
	v.activate("rematch")
	check(v.started and v.g.rules.beacons and v.g.front.control==0 and v.g.land.number==60811,"rematch resets timer")
	v.g.hit(v.g.find_red(S.HALL),1200)
	check(v.g.result=="won" and not v.g.front.objective_won(),"keep remains a victory route")

func run() -> void:
	var v=Scene.instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.muted=true
	v.open_skirmish("?seed=23456&mode=beacons&army=small&stock=high&level=easy")
	check(v.g.land.number==23456 and v.g.gold==500 and v.g.count(S.GUARD)==3,"configured link")
	check(v.g.rules.beacons and v.g.ai.level==0 and not v.started,"link opens preview")
	v.open_skirmish("?seed=wrong&mode=invalid&level=invalid")
	check(v.g.land.number==60811 and not v.g.rules.beacons and v.g.ai.level==1,"invalid link fallback")
	await menu(v)
	control(v)
	v.queue_free()
	await process_frame
	print("Skirmish setup, seeds, control, rematches and saves ", "FAIL" if failed else "PASS")
	quit(int(failed))
