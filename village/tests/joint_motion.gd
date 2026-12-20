extends SceneTree
const S=preload("res://settlement.gd")
const Pose=preload("res://joint_motion.gd")
const Store=preload("res://checkpoint.gd")

func _initialize(): call_deferred("run")

func check_bones(v,p:S.Piece):
	var box:=Rect2(-42,-83,84,88)
	var origin:=Vector2.ZERO
	for heading in S.Flow.STEPS:
		p.facing=heading
		for role in [0,1,2,3,5,6,7,8,9,10]:
			p.variant=role
			p.last_strike=0
			p.wait=S.Corps.RATE[role]
			p.flash=2
			for frame in 24:
				v.g.tick=frame/6
				v.elapsed=(frame%6)*S.STEP/6.
				var motion:=Pose.sample(v,p,false)
				var body:=Pose.skeleton(box,origin,-12.,motion)
				assert(body.size()==12 and motion.is_finite())
				assert(body[8]==Vector2(-42,-12) and body[9]==Vector2(42,-12))
				assert(body[10]==Vector2(-42,5) and body[11]==box.end)
				for i in range(0,Pose.indices.size(),3):
					var a:=body[Pose.indices[i]]
					var b:=body[Pose.indices[i+1]]
					var c:=body[Pose.indices[i+2]]
					assert((b-a).cross(c-a)>0.)

func check_travel(v,p:S.Piece,role:int):
	var g:S=v.g
	v.gait.reset()
	p.variant=role
	p.pace=2 if role==0 else 0
	p.last_strike=-100
	p.facing=Vector2i.RIGHT
	var start:Vector2=v.loc(p.at)
	# A formation with a siege engine advances on even ticks.
	for n in 6:
		g.tick=n+2
		p.prev=p.at
		if n%2==0: p.at+=Vector2i.RIGHT
		v.gait.sample(g)
		for j in 6:
			v.elapsed=j*S.STEP/6.
			var expected:Vector2=start+Vector2.RIGHT*v.CELL.x*(6*n+j)/12.
			assert(v.foot(p).is_equal_approx(expected))
			assert(v.gait.stride(v,p)==Vector2i.RIGHT)
	g.tick+=1
	p.prev=p.at
	v.gait.sample(g)
	assert(v.gait.landed(v,p) and v.foot(p)==v.loc(p.at))

func run():
	var v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.muted=true
	v.lobby.page=""
	v.activate("play")
	var p:S.Piece=v.g.forces[v.ids(S.GUARD)[0]]
	var save:=Store.capture(v)
	var idle:=Pose.sample(v,p,false)
	v.paused=true
	v._process(.12)
	assert(idle==Pose.sample(v,p,false) and Store.capture(v)==save)
	v.paused=false
	v.speed=2
	v._process(.05)
	var double_speed:=Pose.sample(v,p,false)
	assert(double_speed!=idle)
	v.elapsed=0
	v.speed=1
	v._process(.10)
	assert(Pose.sample(v,p,false).is_equal_approx(double_speed))
	check_bones(v,p)
	check_travel(v,p,0)
	check_travel(v,p,4)
	v.restart(60811)
	assert(v.gait.previous.is_empty() and v.gait.travel.is_empty() and v.gait.halves.is_empty())
	print("Pause, speed, fixed soles, all attack angles, slow-step continuity and reset PASS")
	v.queue_free()
	quit()
