extends SceneTree
## Run both controllers through the actual payment, production and combat paths.
const S=preload("res://settlement.gd")
const Save=preload("res://checkpoint.gd")

func _initialize(): call_deferred("run")

func compare_training(g:S,b:S.Piece,role:int):
	var red:=b.red
	var cost:=g.train_cost(b,role)
	var wallet:=Vector2i(g.red_gold,g.red_wood) if red else Vector2i(g.gold,g.wood)
	if red: assert(g.red_recruit(b,role))
	else: g.recruit(b,false,role)
	var after:=Vector2i(g.red_gold,g.red_wood) if red else Vector2i(g.gold,g.wood)
	assert(b.queue==1 and wallet-after==Vector2i(cost[0],cost[1]))
	var ticks:=roundi(S.Corps.duration(g,b,role)/S.STEP)
	for i in ticks:
		assert(b.queue==1 and b.trained==i)
		if red: g.red_train(b)
		else: g.train(b)
	var recruit:S.Piece=g.forces[g.uid]
	assert(not b.queue and recruit.variant==role and recruit.red==red)
	var life:int=S.HEALTH[S.WORKER] if b.kind==S.HALL else S.Corps.LIFE[role]
	assert(recruit.hp==life and recruit.total==life)
	g.destroy(recruit)

func check_combat(g:S):
	g.forces.clear()
	g.things.clear()
	g.occupied.clear()
	g.airspace.clear()
	for row in g.terrain: row.fill(0)
	g.refresh_graph()
	g.tick=100
	for red in [false,true]:
		for role in S.Corps.LIFE.size():
			var b:=g.add(S.RAIDER if red else S.GUARD,Vector2i(30,30))
			if role: g.equip(b,role)
			var reach:int=S.Corps.REACH[role]
			var target:=g.add(S.WORKER,Vector2i(30+reach,30),not red)
			b.deployed=1
			g.engage(b,target)
			assert(b.wait-g.tick==S.Corps.RATE[role])
			g.tick+=6
			g.resolve_shots()
			assert(target.total-target.hp==S.Corps.POWER[role])
			g.destroy(target)
			g.destroy(b)

# Compare actual first hits (including armour, counters and airborne targets).
const ROSTERS:=[[0,1,2,4,8,3,7,5,6,11],[0,1,2,4,9,3,10,5,6,11]]
var hits:={}
func check_hits(g:S):
	for side in 2:
		var red:bool=g.rules.clan!=bool(side)
		for role in ROSTERS[side]:
			var row:=[]
			for foe in ROSTERS[1-side]:
				var p:=g.add(S.RAIDER if red else S.GUARD,Vector2i(30,30))
				var target:=g.add(S.GUARD if red else S.RAIDER,Vector2i(30+S.Corps.REACH[role],30))
				g.equip(p,role)
				g.equip(target,foe)
				p.deployed=1
				g.engage(p,target)
				g.tick+=6
				g.resolve_shots()
				var hit:=target.total-target.hp
				assert((hit>0)==(foe!=11 or role in [1,5,6,8,11]))
				row.append(hit)
				g.destroy(target)
				g.destroy(p)
			var pair:=Vector2i(side,role)
			if hits.has(pair):
				assert(hits[pair]==row)
				if "--matrix" in OS.get_cmdline_user_args(): print("Hit ",side," ",role," ",row)
			else: hits[pair]=row

func run():
	var v=preload("res://village.tscn").instantiate()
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
		g.gold=9000
		g.red_gold=9000
		g.wood=9000
		g.red_wood=9000
		var camp:=g.add(S.BARRACKS,g.land.blue.camp)
		var enemy:=g.find_red(S.BARRACKS)
		var foe:=g.find_red(S.RAIDER)
		g.add(S.FARM,g.land.red.farm,true)
		g.add(S.FARM,g.land.blue.farm)
		var old:=Save.capture(v)
		old.version=15
		for row in old.units:
			if row[0]==foe.id: row[Save.PIECE.find("hp")]=58
			if row[0]==enemy.id:
				row[Save.PIECE.find("queue")]=1
				row[Save.PIECE.find("trained")]=20
		old.works.queues[enemy.id]=[4]
		var loaded:=Save.restore(old)
		assert(loaded and loaded.forces[foe.id].hp==80 and loaded.forces[enemy.id].trained==37)
		for red in [false,true]:
			var base=g.land.red if red else g.land.blue
			var hall:S.Piece=g.find_red(S.HALL) if red else g.forces[v.ids(S.HALL)[0]]
			var school:=g.add(S.FARM,base.entrance,red)
			for id in [4,6,15]:
				g.add(S.FARM,Vector2i(8+6*id,40+int(red)*10),red).variant=id
			compare_training(g,hall,0)
			for site in [0,3,5,16]:
				school.variant=site
				var facility:S.Piece=school if site else (enemy if red else camp)
				for role in S.Industry.roles(g,facility): compare_training(g,facility,role)
		check_combat(g)
		check_hits(g)
	assert(hits.size()==20)
	print("Recruitment fees, timings, legacy HP and progress, 12 health and hit profiles on both sides PASS")
	v.queue_free()
	await process_frame
	quit()
