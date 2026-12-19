extends SceneTree
const S=preload("res://settlement.gd")
const Scene=preload("res://village.tscn")
var bad:=false

func check(ok:bool,label:String) -> void:
	if not ok:
		bad=true
		push_error(label)

func labour() -> void:
	var g:=S.new()
	check(g.jobs().idle.size()==3,"initial workers")
	g.change_job(S.MINE,true)
	g.change_job(S.MINE,true)
	g.change_job(S.TREE,true)
	check(g.jobs()[S.MINE].size()==2 and g.jobs()[S.TREE].size()==1,"split collectors")
	for i in 80: g.step()
	check(g.income().x==g.gold-280 and g.income().y==g.wood-210 and g.income().y>0,"only deposited income")
	var id:int=g.jobs()[S.MINE][0]
	check(g.build(S.FARM,g.land.blue.farm,[id]),"farm placement")
	g.change_job(S.TREE,true)
	check(g.jobs().build==[id],"do not steal builders")
	for i in 130: g.step()
	check(g.jobs()[S.MINE].has(id),"resume mining after construction")
	for k in [S.MINE,S.TREE]:
		while not g.jobs()[k].is_empty(): g.change_job(k,false)
	check(g.jobs().idle.size()==3,"release labour")
	for i in 300: g.step()
	check(g.income()==Vector2i.ZERO,"income expires after one minute")

func production() -> void:
	var g:=S.new()
	var hall:S.Piece=g.things[1]
	g.recruit(hall,false,5)
	check(hall.queue==1 and g.gold==225,"batch respects population")
	g.recruit(hall,true)
	g.add(S.FARM,g.land.blue.farm)
	var camp:=g.add(S.BARRACKS,g.land.blue.camp)
	g.refresh_graph()
	g.recruit(camp,false,5)
	check(camp.queue==3 and g.gold==40 and g.wood==180,"batch respects costs")
	g.gold=1000
	g.recruit(camp,false,5)
	check(camp.queue==5 and g.gold==840,"queue limit")
	while camp.queue>0: g.recruit(camp,true)
	camp.repeating=true
	g.gold=0
	for i in 5: g.step()
	check(camp.queue==0 and g.gold==0,"no free reinforcements")
	g.gold=160
	for i in 50: g.step()
	check(camp.queue==1 and g.recruited==1 and g.gold==0,"automatic training and resupply")
	g.recruit(camp,true)
	check(camp.queue==0 and g.gold==80 and not camp.repeating,"cancel automatic training")

func _initialize():
	labour()
	production()
	call_deferred("alerts")

func alerts():
	var v=Scene.instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.muted=true
	v.activate("play")
	var g:S=v.g
	var hall:S.Piece=g.things[1]
	check(v.CommandHud.location(v,hall.area.get_center())=="我方","home alert")
	check(v.CommandHud.location(v,g.land.red.center)!="敵營","no hidden landmark")
	var foe:=g.add(S.RAIDER,hall.area.position+Vector2i(4,-1))
	foe.task="raid"
	# Opening selection is empty in manual play. Preserve an actual move order.
	v.activate("guards")
	var current:Array=v.selected.duplicate()
	v._process(.21)
	check(g.incidents.size()==1 and hall.hp<hall.total and g.warning_tick==1,"real attack raises alarm")
	for i in 6: v._process(.2)
	check(g.incidents.size()==1 and g.warning_tick==1,"nearby alerts coalesced")
	v.following=true
	v.activate("move")
	v.activate("alert_0")
	check(not v.following and v.action=="move" and v.selected==current and v.tag_pos==v.loc(hall.area.get_center()),"alert focuses without new orders")
	v.activate("idle")
	check(v.selected.size()==1 and g.jobs().idle.has(v.selected[0]),"idle shortcut")
	g.destroy(foe)
	for i in S.REPORT_TIME: v._process(.2)
	check(g.incidents.is_empty(),"alarms expire")
	v.queue_free()
	await process_frame
	print("Labour, training and alerts ", "FAIL" if bad else "PASS")
	quit(int(bad))
