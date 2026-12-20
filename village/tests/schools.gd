extends SceneTree
const S=preload("res://settlement.gd")
const Save=preload("res://checkpoint.gd")
var v

func _initialize(): call_deferred("run")

func run():
	v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.muted=true
	for clan in [false,true]:
		var rules:=S.Rules.new()
		rules.clan=clan
		rules.practice=true
		v.restart(60811,null,rules,1)
		v.activate("play")
		var g:S=v.g
		var home=g.land.blue
		g.gold=9000
		g.wood=8000
		g.add(S.FARM,home.farm)
		g.add(S.FARM,home.entrance)
		var camp:=g.add(S.BARRACKS,home.camp)
		var stable:=g.add(S.FARM,home.local_site(-11,-4,5))
		stable.variant=3
		var magic:=g.add(S.FARM,home.local_site(-6,-7,5))
		magic.variant=5
		var site:Vector2i=home.local_site(0,-7,5)
		g.refresh_graph()
		g.update_sight()
		assert(not g.build(S.FARM,site,v.ids(S.WORKER),16))
		g.tech.fill(true)
		assert(g.build(S.FARM,site,v.ids(S.WORKER),16))
		var port:S.Piece=g.forces[g.uid]
		g.recruit(port,false,11)
		assert(not port.queue)
		for n in 90: g.step()
		assert(port.progress==1)
		assert(S.Industry.roles(g,camp)==[0,1,2,4,9 if clan else 8])
		assert(S.Industry.roles(g,stable)==[3,10 if clan else 7])
		assert(S.Industry.roles(g,magic)==[5,6] and S.Industry.roles(g,port)==[11])
		var gold:=g.gold
		var wood:=g.wood
		v.selected=[camp.id]
		v.activate("batch")
		v.activate("repeat")
		for role in [3,4,5,6,7,8,9,10,11]: v.activate("role_"+str(role))
		assert(not camp.queue and not camp.repeating and gold==g.gold and wood==g.wood)
		var old:=Save.capture(v)
		old.version=12
		old.rules.append(false)
		for row in old.units:
			if row[0]!=camp.id: continue
			row[Save.PIECE.find("queue")]=2
			row[Save.PIECE.find("variant")]=3
			row[Save.PIECE.find("repeating")]=true
		old.works.queues[camp.id]=[3,1]
		var migrated:=Save.restore(old)
		assert(migrated and migrated.gold==gold+130 and migrated.wood==wood+40)
		assert(migrated.forces[camp.id].recruits==[1] and not migrated.forces[camp.id].repeating)
		for role in [0,1,2,0,1]: v.activate("role_"+str(role))
		gold=g.gold
		wood=g.wood
		v.activate("role_0")
		assert(camp.recruits==[0,1,2,0,1] and gold==g.gold and wood==g.wood)
		for i in 7: g.step()
		g.promote_recruit(camp,2)
		g.promote_recruit(camp,1)
		assert(camp.recruits==[0,2,1,0,1] and camp.trained==7)
		v.activate("cancel_job_1")
		assert(g.gold==gold+70 and g.wood==wood+25 and camp.trained==7)
		v.activate("cancel_job_0")
		assert(camp.trained==0 and camp.recruits==[1,0,1])
		v.selected=[stable.id,magic.id,port.id]
		v.activate("role_3")
		v.activate("role_3")
		assert(stable.recruits==[3,3] and not port.queue and not magic.queue)
		v.selected=[magic.id]
		v.activate("role_5")
		v.activate("production")
		v.activate("open_"+str(port.id))
		assert(v.selected==[port.id] and v.confirm=="corps")
		v.activate("role_11")
		v.activate("close")
		assert(port.recruits==[11] and magic.recruits==[5])
		for classic in [false,true]:
			v.layout(classic)
			v.refresh_display(0,[])
			await process_frame
			await process_frame
			assert(v.zones.any(func(z):return z[1]=="role_11"))
			assert(not v.zones.any(func(z):return z[1] in ["batch","repeat","role_0"]))
		g.order([port.id],home.gate)
		for i in 8: g.step()
		g=Save.restore(Save.capture(v))
		assert(g and g.forces[port.id].trained==8 and g.forces[port.id].rally==home.gate)
		v.g=g
		g.rules.practice=true
		for i in 69: g.step()
		for b in [camp,stable,magic,port]: assert(g.forces[b.id].queue==b.queue-1)
		var air:S.Piece=g.forces.values().filter(func(p):return p.flying())[0]
		var tree:Vector2i=home.back_trees[0]
		assert(not g.graph.open(tree))
		g.order([port.id],tree)
		assert(g.forces[port.id].rally==tree)
		g.order([air.id],tree)
		v.selected=[air.id]
		v.refresh_display(0,[])
		await process_frame
		await process_frame
		for i in 50: g.step()
		assert(air.at==tree and g.airspace[tree]==air.id and not g.occupied.has(tree))
		var loaded:=Save.restore(Save.capture(v))
		assert(loaded and loaded.airspace[tree]==air.id and not loaded.graph.open(tree))
		var guard:S.Piece=g.forces[v.ids(S.GUARD)[0]]
		g.equip(guard,0)
		assert(not g.can_hit(guard,air))
		g.equip(guard,1)
		assert(g.can_hit(guard,air))
		var enemy:=g.add(S.RAIDER,tree+Vector2i(2,0),true)
		g.equip(enemy,11)
		enemy.task="hold"
		g.update_sight()
		g.order([air.id],enemy.at,enemy.id)
		for i in 5: g.step()
		assert(enemy.hp<enemy.total and air.hp<air.total)
		g.hit(enemy,999)
		assert(not g.airspace.has(enemy.at) and g.airspace[tree]==air.id)
		v.refresh_display(0,[])
		await process_frame
		await process_frame
		for role in [3,5,11]:
			assert(not g.arena.red_ready(g,role))
			var building:=g.add(S.FARM,g.land.red.local_site(role-10,-6,5),true)
			building.variant=S.Industry.FACILITY[role]
			building.progress=.4
			assert(not g.arena.red_ready(g,role))
			building.progress=1
			assert(g.arena.red_ready(g,role)==building)
	print("Both factions, four production buildings, queues, legacy refunds, flight and AI PASS")
	v.queue_free()
	quit()
