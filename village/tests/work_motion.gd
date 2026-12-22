extends "res://tests/review31617.gd"
const Work=preload("res://work_motion.gd")
const Art=preload("res://work_art.gd")
const Store=preload("res://checkpoint.gd")

func check_rig():
	var count:=0
	for army in 2:
		var kit:=Art.new(army)
		assert(kit.torso.size()==5 and kit.cargo.size()==2)
		for patch in kit.torso+kit.tools+kit.cargo+[kit.upper,kit.lower,kit.fist]:
			assert(patch.indices.size()%3==0 and patch.indices.size()>=3)
			for uv in patch.uv: assert(Rect2(0,0,1,1).has_point(uv))
		for dir in S.Flow.STEPS:
			var d:Vector2=(Vector2(dir)*Vector2(32,24)).normalized()
			d.x=absf(d.x)
			for job in 3:
				var ready:=Work.swing(job,0.,d,1,army)
				var finish:=Work.swing(job,1.,d,1,army)
				assert(ready.head.is_equal_approx(finish.head))
				var apex:=Work.swing(job,.29,d,1,army)
				var impact:=Work.swing(job,Work.CONTACT,d,1,army)
				assert(apex.grip.y<impact.grip.y-6.)
				for n in 81:
					var a:=Work.swing(job,n/80.,d,1,army)
					assert(a.head.is_finite() and a.blade.y<=-.9999)
					assert(a.axis.is_normalized())
					assert(absf(a.axis.cross(a.head-a.grip))<.001)
					for side in [-1.,1.]:
						var hand:Vector2=a.grip+a.axis*minf(3.5,a.reach*5.2)*side
						var elbow:=Work.elbow(Vector2(6.*side,-36),hand,side,d.y)
						assert(elbow.is_finite() and (hand-a.grip).length()<a.head.distance_to(a.grip))
				count+=1
	for i in 24:
		assert(is_equal_approx(Work.phase(3,0.,i),Work.CONTACT))
		assert(is_equal_approx(Work.phase(11,0.,i),Work.CONTACT))
	print(count," faction, direction and tool combinations PASS")

func trip(clan:bool):
	yard(clan)
	g.add(S.HALL,CENTER+Vector2i(-12,1))
	var nodes:=[g.add(S.MINE,CENTER+Vector2i(4,-4)),g.add(S.TREE,CENTER+Vector2i(4,3))]
	var pair:=[g.add(S.WORKER,CENTER+Vector2i(3,-3)),g.add(S.WORKER,CENTER+Vector2i(3,3))]
	g.refresh_graph()
	g.update_sight()
	for i in 2: assert(g.order([pair[i].id],nodes[i].at,nodes[i].id))
	var rig:Work=v.gait.labor
	var drops:=0
	var initial:=g.delivered
	for n in range(1,24):
		g.cues.clear()
		g.step()
		v.gait.sample(g)
		if n<=12:
			for cue in ["pick","axe"]: assert(g.cues.has(cue)==(n in [3,7,11]))
		if n==8 or n==12:
			var snapshot:=Store.capture(v)
			rig.sample(g)
			assert(snapshot==Store.capture(v))
			var restored:=Store.restore(snapshot)
			assert(restored!=null)
			for p in pair:
				assert(restored.forces[p.id].work==p.work and restored.forces[p.id].cargo==p.cargo)
		if n==12:
			for i in 2:
				var p=pair[i]
				assert(p.cargo==20 and p.task=="return" and rig.pickup.has(p.id))
				assert(nodes[i].hp==nodes[i].total-20)
		for p in pair:
			if rig.unload.has(p.id):
				drops+=1
				assert(p.cargo==0 and rig.unload[p.id]==p.cargo_kind)
	assert(g.delivered-initial==40 and drops==2)
	v.gait.reset()
	assert(rig.pickup.is_empty() and rig.loads.is_empty() and rig.unload.is_empty())
	print("Clan ",clan," gathering, audio sync, snapshot and two deliveries PASS")

func construction(clan:bool):
	yard(clan)
	var a:=g.add(S.WORKER,CENTER+Vector2i(-3,1))
	var b:=g.add(S.WORKER,CENTER+Vector2i(3,1))
	g.update_sight()
	var gold:=g.gold
	var wood:=g.wood
	# Two builders finish a stable on a hammer contact tick, exercising the final pose.
	g.tech[0]=true
	assert(g.build(S.FARM,CENTER+Vector2i(-2,-1),[a.id,b.id],3))
	var stable:S.Piece=g.forces[g.uid]
	assert(g.gold==gold-S.Industry.PRICE[3][0] and g.wood==wood-S.Industry.PRICE[3][1])
	var ticks:=ceili(S.build_seconds(S.FARM,3)/(2*S.STEP))
	for i in range(1,ticks+1):
		g.cues.clear()
		g.step()
		v.gait.sample(g)
		assert(g.cues.has("mallet")==(i%4==3))
		assert((stable.progress>=1.)==(i==ticks))
	assert(stable.hp==stable.total and g.built==1)
	assert(v.gait.labor.finishing.get(a.id)==stable.id and v.gait.labor.finishing.get(b.id)==stable.id)
	g.hit(stable,24)
	assert(g.order([a.id],stable.at,stable.id))
	g.step()
	v.gait.sample(g)
	assert(v.gait.labor.finishing.is_empty() and stable.hp==stable.total)
	print("Clan ",clan," two workers, build cost, completion tick and repair PASS")

func run():
	check_rig()
	v=preload("res://main.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	for clan in [false,true]:
		trip(clan)
		construction(clan)
	v.queue_free()
	await process_frame
	quit()
