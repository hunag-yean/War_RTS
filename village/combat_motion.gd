extends RefCounted
## Presentation only. Never retime a simulation event or append data to a save.
const Rig=preload("res://strike_rig.gd")
const M=preload("res://motion.gd")
const Pose=preload("res://joint_motion.gd")
var rigs:={}
var periods:={}
var openings:={}
var launches:={}

func reset():
	periods.clear()
	openings.clear()
	launches.clear()

func sample(g):
	for id in periods.keys():
		if periods[id]<g.tick or not g.forces.has(id):
			periods.erase(id)
			openings.erase(id)
	for key in launches.keys():
		if g.tick-key.z>6: launches.erase(key)

func strike(p,tick:int,soldier:bool):
	openings[p.id]=periods.get(p.id,-1)!=tick
	periods[p.id]=p.wait
	if soldier and p.variant in [1,4,5,6,8,11]:
		launches[Vector4i(p.at.x,p.at.y,tick,p.variant)]=p.facing

func rig_for(army:int,role:int,heading:int)->Rig:
	var key:=Vector3i(army,role,heading)
	if not rigs.has(key): rigs[key]=Rig.new(army,role,heading)
	return rigs[key]

func active(v,p)->bool:
	if p.last_strike<0 or v.g.tick>=p.wait or v.gait.stride(v,p)!=Vector2i.ZERO: return false
	if p.variant==4 and p.wait-p.last_strike>v.Sim.Corps.RATE[4]: return false
	if p.kind==v.WORKER and (p.work or p.task in ["gather","build","repair"]): return false
	return true

func draw(v,p,at:Vector2,tint:Color)->bool:
	if not active(v,p): return false
	var role:int=11 if p.kind==v.WORKER else p.variant
	var army:=int(p.red!=v.g.rules.clan)
	var mirror:=-1. if p.facing.x<0 else 1.
	var rig:=rig_for(army,role,M.heading(p))
	var period:int=p.wait-p.last_strike
	var age:float=v.g.tick-p.last_strike+v.elapsed/v.Sim.STEP
	var heal:=role==5 and period==8
	var repeat:=true
	if period-age<3.5:
		# Auto-acquired opponents do not necessarily have an order id.
		var cell:Vector2i=p.at+p.facing
		var target=v.g.forces.get(v.g.occupied.get(cell))
		if not target: target=v.g.forces.get(v.g.airspace.get(cell))
		repeat=(target!=null and target.hp>0 and (target.red==p.red)==heal) or (p.target and v.g.forces.has(p.target))
	var m:=Rig.cycle(role,age,period,openings.get(p.id,true),repeat)
	var origin:=at
	if role==4:
		origin-=Vector2(p.facing).normalized()*Pose.pulse(age-.47,.39,1.75)*3.6
	var recoil:Vector4=v.gait.reactions.response(v,p)
	# Keep the grip aligned with the outgoing shot at the release instant.
	if role in [1,4,5,6,8]:
		recoil*=smoothstep(0.,.40,absf(age-Rig.release(role)))
	var pose:=rig.draw(v,origin,mirror,tint,m,recoil,p.id)
	var transform:=rig.local(origin,mirror)
	if role==1 and rig.col==2:
		bow(v.surface,rig,transform,pose,age,m)
	elif role in [5,6]:
		var focus:Vector2=transform*rig.socket(pose,rig.end)
		spell(v,focus,m,age,heal,army,role)
	elif role==4:
		preload("res://mounts.gd").braces(v,p,at,tint)
	return true

func bow(s,rig:Rig,local:Transform2D,pose:Array,age:float,m:Vector3):
	var marks=rig.joints[Rig.OFF]
	var a:Vector2=local*rig.socket(pose,marks[3])
	var b:Vector2=local*rig.socket(pose,marks[4])
	var grip:Vector2=local*rig.socket(pose,rig.end)
	var hand:Vector2=local*rig.socket(pose,marks[2],Rig.OFF)
	var f:=age-Rig.release(1)
	var loaded:=f<0. or m.x>0.
	var loose:=smoothstep(-.21,0.,f) if f<0. else (1.-smoothstep(0.,.45,m.x))
	var rest:=a.lerp(b,.47)
	var bounce:=0. if f<0. else sin(18.*f)*exp(-5.*f)
	var nock:=hand.lerp(rest,loose)+(grip-rest)*.32*bounce
	for tip in [a,b]: s.draw_line(tip,nock,Color("f6e2bbc2"),.78,true)
	if loaded:
		var tip:=grip+(grip-hand).normalized()*5.
		var alpha:=maxf(m.x,1.-smoothstep(-.21,-.02,f))
		s.draw_line(nock,tip,Color("362010",alpha),2.45,true)
		s.draw_line(nock,tip,Color("ecc38a",alpha),1.18,true)
		var head:Vector2=(tip-nock).normalized()
		s.draw_colored_polygon([tip+head*3.,tip-head*2.+head.orthogonal()*2.,tip-head*2.-head.orthogonal()*2.],Color(Color.WHITE,alpha))

func spell(v,focus:Vector2,m:Vector3,age:float,heal:bool,army:int,role:int):
	var s=v.surface
	var energy:=maxf(m.x,.95*Pose.pulse(age,.69,1.34))
	if energy<.02: return
	var color:=Color("7bffb2") if heal else preload("res://projectile_art.gd").palette(role,bool(army))
	v.gait.soft_glow(s,focus,energy,color)
	if not v.enhanced: return
	for i in 3:
		var dir:=Vector2.from_angle(4.*age+i*TAU/3)
		s.draw_circle(focus+dir*(14.-8.*energy),1.5*energy,Color(color,energy),true,-1.,true)
	if heal:
		for axis in [Vector2.UP,Vector2.RIGHT]:
			s.draw_line(focus-axis*6.,focus+axis*6.,Color(Color.WHITE,energy),2.,true)

# The simulation has already launched the shot. Hold it on the string until
# release, then cover the remaining path in the original flight time.
func flight(v,shot:Array)->Vector3:
	var cell:Vector2i=shot[0]
	var role:int=shot[7]
	var dir:Vector2i=launches.get(Vector4i(cell.x,cell.y,shot[2],role),Vector2i.ZERO)
	if dir==Vector2i.ZERO: return Vector3.ZERO
	var offset:Vector2
	if role==v.Sim.Corps.AIR:
		offset=Vector2(0,-70)+Vector2(dir).normalized()*31.
		return Vector3(offset.x,offset.y,.15)
	var rig:=rig_for(int(shot[4]!=v.g.rules.clan),role,M.direction_column(dir))
	offset=rig.local(Vector2.ZERO,-1. if dir.x<0 else 1.)*rig.muzzle()
	return Vector3(offset.x,offset.y,Rig.release(role))
