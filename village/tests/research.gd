extends SceneTree
const S=preload("res://settlement.gd")
const Save=preload("res://checkpoint.gd")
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
		g.gold=5000
		g.wood=5000
		var town:S.Piece=g.forces[v.ids(S.HALL)[0]]
		var smith:=g.add(S.FARM,g.land.blue.farm)
		smith.variant=1
		var other:=g.add(S.FARM,g.land.blue.camp)
		other.variant=1
		g.refresh_graph()
		smith.progress=.5
		assert(not g.research.start(g,smith,1))
		smith.progress=1
		var enemy:S.Piece=g.forces.values().filter(func(b):return b.red and b.kind==S.HALL)[0]
		assert(not g.research.start(g,enemy,0))
		v.selected=[smith.id,other.id]
		key(KEY_Q)
		assert(not g.research.jobs)
		v.selected=[town.id]
		await frame()
		assert(hit("research_0").x>=0 and hit("research_1").x<0 and hit("industry").x<0)
		key(KEY_Q,true)
		key(KEY_Q,false,true)
		assert(not g.research.jobs)
		press(hit("research_0"))
		assert(g.research.busy(town) and not g.tech[0] and town.variant==0)
		key(KEY_T)
		v.activate("role_0")
		assert(not town.queue and g.gold==4760 and g.wood==4840)
		await frame()
		assert(hit("role_0").x<0 and hit("cancel_research").x>=0)
		press(hit("cancel_research"))
		assert(not g.research.jobs and g.gold==5000 and g.wood==5000)
		key(KEY_T)
		key(KEY_Q)
		assert(town.queue and not g.research.busy(town))
		g.cancel_recruit(town,0)
		key(KEY_Q)
		v.selected=[smith.id]
		await frame()
		assert(hit("research_0").x<0 and hit("research_1").x>=0 and hit("research_2").x>=0)
		key(KEY_W)
		key(KEY_Q)
		v.selected=[other.id]
		key(KEY_W)
		assert(g.research.jobs.size()==2 and not g.tech[2] and g.gold==4615 and g.wood==4750)
		v.activate("production")
		await frame()
		assert(hit("find_"+str(smith.id)).x>=0 and hit("open_"+str(town.id)).x<0)
		press(hit("find_"+str(smith.id)))
		assert(v.selected==[smith.id] and not v.confirm)
		v.activate("workers")
		for j in 31: g.step()
		assert(g.research.remaining(g,smith)==14)
		v.activate("pause")
		v._process(.55)
		assert(v.paused and g.tick==31)
		v.activate("pause")
		var data:=Save.capture(v)
		var saved:=Save.restore(bytes_to_var(var_to_bytes(data)))
		assert(saved and saved.research.jobs==g.research.jobs)
		assert(saved.gold==g.gold and saved.wood==g.wood)
		for bad in [Vector2i(2,g.tick+1),Vector2i(3,0),Vector2i(99,0),"bad"]:
			data.research[smith.id]=bad
			assert(not Save.restore(data))
		data.research[smith.id]=g.research.jobs[smith.id]
		data.research[other.id]=data.research[smith.id]
		assert(not Save.restore(data))
		for j in 68: saved.step()
		assert(not saved.tech[2] and not saved.tech[0])
		saved.step()
		assert(saved.tech[2] and not saved.tech[0])
		for j in 50: saved.step()
		assert(saved.tech[0] and saved.forces[town.id].variant==1 and not saved.research.jobs)
		assert(not saved.research.start(saved,saved.forces[other.id],2))
		var legacy:=Save.capture(v)
		legacy.erase("research")
		legacy.version=14
		legacy.tech[0]=true
		legacy.tech[3]=true
		var old:=Save.restore(legacy)
		assert(old and not old.research.jobs and old.forces[town.id].variant==2)
		g.destroy(smith)
		assert(not g.research.busy(smith) and g.gold==4615)
		for j in 119: g.step()
		assert(g.tech[0] and town.variant==1 and not g.tech[2])
		assert(g.research.start(g,other,2))
		g.research.cancel(g,other)
		var outpost:=g.add(S.HALL,Vector2i(41,54))
		assert(not g.research.start(g,outpost,3))
		var hosts:=[g.add(S.BARRACKS,Vector2i(43,64))]
		for variant in [9,15,3 if rules.clan else 4,2,2]:
			var b:=g.add(S.FARM,Vector2i(44+hosts.size()*6,72))
			b.variant=variant
			hosts.append(b)
		assert(not g.research.start(g,hosts[0],4))
		assert(g.research.start(g,town,3))
		for j in 225: g.step()
		assert(town.variant==2 and g.tech[3] and outpost.variant==0)
		for i in hosts.size(): assert(g.research.start(g,hosts[i],i+4))
		for j in 74: g.step()
		assert(hosts[4].variant==2 and hosts[5].variant==2)
		g.step()
		assert(hosts[4].variant==7 and hosts[5].variant==2)
		for j in 75: g.step()
		assert(hosts[5].variant==8 and not g.research.jobs)
		for i in range(4,8): assert(g.tech[i])
		g.gold=0
		assert(not g.research.start(g,other,1))
		print("Per-building research, concurrent jobs, refunds, save/restore, timers, combat tech and towers PASS  classic=",classic)
	v.queue_free()
	quit()
