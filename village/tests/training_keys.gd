extends SceneTree
const S=preload("res://settlement.gd")
var v
func _initialize(): call_deferred("run")

func key(letter:String,ctrl:=false,echo:=false):
	var e:=InputEventKey.new()
	e.keycode=letter.unicode_at(0)
	e.pressed=true
	e.ctrl_pressed=ctrl
	e.echo=echo
	v._input(e)

func frame():
	v.refresh_display(0,[])
	await process_frame
	await process_frame

func check_facility(b:S.Piece):
	var g:S=v.g
	v.selected=[b.id]
	var roles:=S.Industry.roles(g,b)
	await frame()
	if b.kind==S.FARM and b.variant==3 and g.rules.clan:
		assert(v.zones.any(func(z):return z[1]=="research_7"))
	for i in roles.size():
		var role:int=roles[i]
		var shortcut:String=v.controls.label("TASDE"[i])
		var found:=false
		for zone in v.zones:
			if zone[1]=="role_"+str(role):
				v.point=zone[0].get_center()
				found=true
				break
		assert(found,str([g.rules.clan,v.classic,b.kind,b.variant,role]))
		await frame()
		assert(v.hover.contains("["+shortcut+"]") and v.hover.contains(S.Corps.label(g,b,role)))
		var before:=Vector2i(g.gold,g.wood)
		key(shortcut,true)
		key(shortcut,false,true)
		assert(b.queue==0)
		key(shortcut)
		var price:=g.train_cost(b,role)
		assert(b.recruits==[role] and v.confirm=="" and v.action=="")
		assert(before-Vector2i(g.gold,g.wood)==Vector2i(price[0],price[1]))
		v.activate("cancel_job_0")
		assert(b.queue==0 and before==Vector2i(g.gold,g.wood))

func run():
	v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.muted=true
	await process_frame
	for clan in [false,true]:
		var rules:=S.Rules.new()
		rules.clan=clan
		rules.practice=true
		v.restart(60811,null,rules,1)
		v.activate("play")
		var g:S=v.g
		g.gold=6000
		g.wood=6000
		var home=g.land.blue
		var hall:S.Piece=g.forces[v.ids(S.HALL)[0]]
		var camp:=g.add(S.BARRACKS,home.camp)
		g.add(S.FARM,home.farm)
		v.selected=[camp.id]
		key("D")
		key("E")
		assert(not camp.queue and g.gold==6000)
		var facilities:=[hall,camp]
		for site in [3,4,5,6,15,16]:
			var building:=g.add(S.FARM,Vector2i(12+6*site,65))
			building.variant=site
			if site in [3,5,16]: facilities.append(building)
		for classic in [true,false]:
			v.layout(classic)
			for b in facilities: await check_facility(b)
		v.selected=[camp.id]
		for letter in "TASDE": key(letter)
		assert(camp.recruits==S.Industry.roles(g,camp))
		var paid:=g.gold
		key("A")
		assert(camp.queue==5 and g.gold==paid)
		while camp.queue: g.cancel_recruit(camp,0)
		v.controls.keys=v.controls.BASE.replace("A","_").replace("G","A").replace("_","G")
		await check_facility(camp)
		v.controls.keys=v.controls.BASE
		key("T")
		key("Q")
		assert(camp.queue==1 and not g.research.jobs)
		g.cancel_recruit(camp,0)
		var unit:S.Piece=g.forces[v.ids(S.GUARD)[0]]
		v.selected=[unit.id]
		key("A")
		assert(v.action=="attack")
		key("S")
		assert(not v.action and not camp.queue)
		v.selected=[camp.id,unit.id]
		key("S")
		assert(not camp.queue)
	print("Both factions and HUDs, slot keys, costs, locks, full queue, remap and unit orders PASS")
	v.queue_free()
	await process_frame
	quit()
