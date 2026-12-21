extends SceneTree
const S=preload("res://settlement.gd")
const Rig=preload("res://strike_rig.gd")
const Combat=preload("res://combat_motion.gd")
const M=preload("res://motion.gd")
const Store=preload("res://checkpoint.gd")
func _initialize(): call_deferred("run")

func check_pose(rig:Rig,cycle:Vector3)->PackedVector2Array:
	var pose:=rig.motion(cycle,0.)
	var points:=rig.skin_pose(pose[0],pose[1],pose[2])
	assert(not points.is_empty() and points.size()==rig.uvs.size())
	for i in points.size():
		assert(points[i].is_finite())
		var uv:=rig.uvs[i]
		assert(uv.x>=0 and uv.y>=0 and uv.x<=1 and uv.y<=1)
		if rig.vertices[i].y>=81 and rig.bones[i]==Rig.CORE:
			assert(rig.vertices[i].is_equal_approx(points[i]))
	return points

func timing(role:int,rate:int):
	var end:=Rig.cycle(role,rate,rate,false,true)
	var begin:=Rig.cycle(role,0.,rate,false,true)
	assert(begin.is_equal_approx(end))
	assert(Rig.cycle(role,rate,rate,false,false)==Vector3.ZERO)
	assert(Rig.cycle(role,Rig.release(role),rate,true,false).is_equal_approx(Vector3.UP))
	assert(Rig.cycle(role,Rig.release(role),rate,false,true).is_equal_approx(Vector3.UP))

func run():
	var combat:=Combat.new()
	var checks:=0
	for army in 2:
		for role in 12:
			var rate:int=6 if role==11 else S.Corps.RATE[role]
			timing(role,rate)
			for heading in S.Flow.STEPS:
				var col:=M.direction_column(heading)
				var rig:=combat.rig_for(army,role,col)
				assert(rig.indices.size()>0 and rig.indices.size()%3==0)
				for i in rig.indices: assert(i>=0 and i<rig.vertices.size())
				var ready:=check_pose(rig,Vector3.RIGHT)
				var blow:=check_pose(rig,Vector3.UP)
				var move:=0.
				for j in ready.size(): move=maxf(move,ready[j].distance_to(blow[j]))
				assert(move>1.,str([army,role,col]))
				var a:=rig.local(Vector2.ZERO,1.)*rig.muzzle()
				var b:=rig.local(Vector2.ZERO,-1.)*rig.muzzle()
				assert(a.is_finite() and a==b*Vector2(-1,1))
				if role==1 and col==2:
					var draw:=rig.motion(Vector3.RIGHT,0.)
					var rest:=rig.motion(Vector3.ZERO,0.)
					var hand:Vector2=rig.joints[Rig.OFF][2]
					assert(rig.socket(rest,hand,Rig.OFF).x>rig.socket(draw,hand,Rig.OFF).x+6.)
				checks+=1
	timing(9,3)
	timing(5,8)
	assert(combat.rigs.size()==120)
	var v=preload("res://main.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.activate("play")
	var g:S=v.g
	var p:S.Piece=g.forces[v.ids(S.GUARD)[0]]
	var foe:=g.add(S.RAIDER,p.at+Vector2i(4,0))
	for clan in [false,true]:
		g.rules.clan=clan
		for role in [1,4,5,6,8,S.Corps.AIR]:
			v.gait.reset()
			g.equip(p,role)
			g.tick+=15
			p.last_strike=g.tick
			p.wait=g.tick+S.Corps.RATE[role]
			p.facing=foe.at-p.at
			g.launch(p,foe,12,role)
			var shot:Array=g.shots.back()
			var before:=Store.capture(v)
			v.gait.sample(g)
			assert(v.gait.combat.openings[p.id])
			var offset:Vector3=v.gait.combat.flight(v,shot)
			assert(offset.z>0 and offset.z<shot[3] and offset.x>0)
			p.facing=-p.facing
			assert(v.gait.combat.flight(v,shot)==offset)
			p.facing=-p.facing
			assert(before==Store.capture(v))
			g.tick=p.wait
			p.last_strike=g.tick
			p.wait+=S.Corps.RATE[role]
			v.gait.sample(g)
			assert(not v.gait.combat.openings[p.id])
			v.gait.reset()
			assert(v.gait.combat.flight(v,shot)==Vector3.ZERO)
	print(checks," facings, planted boots, mirrored grip, cycle continuity, launch points and saves PASS")
	v.queue_free()
	await process_frame
	quit()
