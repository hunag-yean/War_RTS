extends RefCounted
## Worker poses are sampled from the same clock as movement, even at 2x.
## Local space faces right. Keep the planted foot independent of the tool.
const Art=preload("res://work_art.gd")
const Pose=preload("res://joint_motion.gd")
const March=preload("res://march.gd")
const M=preload("res://motion.gd")
const R=preload("res://regiment.gd")
enum { PICK, AXE, HAMMER }
const CONTACT=.50
const REACH=[19.,19.,15.]
const EDGE=[Vector2(-2,9),Vector2(3,10),Vector2(1,7)]
const ARC=[-2.27,-2.05,-1.63]
const STRIKE=[.44,.08,.39]
const LIFT=[Vector2(9,-54),Vector2(6,-50),Vector2(12,-48)]
const LAND=[Vector2(19,-25),Vector2(19,-26),Vector2(19,-25)]
var art:={}
var loads:={}
var pickup:={}
var unload:={}
var raised:={}
var finishing:={}
var last_tick:=-1

func reset():
	loads.clear()
	raised.clear()
	finishing.clear()
	pickup.clear()
	unload.clear()
	last_tick=-1

func sample(g):
	if last_tick==g.tick: return
	if g.tick!=last_tick+1: reset()
	var next:={}
	var next_raised:={}
	finishing.clear()
	pickup.clear()
	unload.clear()
	for p in g.forces.values():
		if p.kind!=g.WORKER: continue
		# job completion can clear work and target on the exact contact tick
		if p.task=="build" and p.work%4==2:
			next_raised[p.id]=p.target
		elif raised.has(p.id) and not p.work and p.prev==p.at:
			var site=g.things.get(raised[p.id])
			if site and site.progress>=1. and site.hp==site.total:
				finishing[p.id]=site.id
		if p.cargo>0:
			next[p.id]=p.cargo_kind
			if last_tick>=0 and not loads.has(p.id): pickup[p.id]=true
		elif loads.has(p.id):
			unload[p.id]=loads[p.id]
	loads=next
	raised=next_raised
	last_tick=g.tick

static func phase(work:int,fraction:float,id:int)->float:
	var t:=(posmod(work-1,4)+fraction)*.25
	# Vary the recovery between neighbours while keeping contact on the beat.
	return t+sin(t*TAU)*.021*sin(id*3.81)

static func swing(job:int,t:float,d:Vector2,cycle:int,army:int)->Dictionary:
	var axe:=job==AXE
	var hammer:=job==HAMMER
	var stroke:=sin(2.53*cycle)
	var draw_back:=smoothstep(.01,.29,t)
	var drive:=smoothstep(.304 if not hammer else .342,CONTACT,t)
	var recover:=smoothstep(.61,1.,t)
	var load:=draw_back*(1.-drive)
	var hit:=drive*(1.-recover)
	var bounce:=Pose.pulse(t-CONTACT,.072,.16)
	var lag:=Pose.pulse(t-.32,.245,.56)
	var yaw:=(-.23 if axe else -.14)*load+(.21 if hammer else .33)*hit
	var up:Vector2=LIFT[job]+Vector2(stroke*1.8,army*2.)
	var ready:=Vector2(13,-31)
	var hand:Vector2=ready+(up-ready)*load+(LAND[job]-ready)*hit+Vector2(-1,-2.2)*bounce
	var angle:float=-.54+(ARC[job]+.12*stroke+.54)*load+(STRIKE[job]+.54)*hit-.095*bounce
	# Project a 3D swing plane onto the battlefield. Keep the hands apart
	# when the shaft points into the screen, and shorten the reach in depth.
	var across:=Vector2(-d.y,d.x*.16)
	var fwd:=Vector2(d.x,d.y*.59)
	var roll:=(-5.0*load+3.*hit) if axe else (-2.5*load+1.8*hit)
	var grip:=Vector2(0,hand.y)+fwd*hand.x+across*roll
	grip.x-=d.y*8.5*load
	grip.y-=4.3*absf(d.y)*load
	var pole:=Vector2(0,sin(angle))+fwd*cos(angle)+across*(.33+.12*load)
	var axis:=pole.normalized()
	var head:Vector2=grip+pole*REACH[job]
	var blade:Vector2=head+EDGE[job].rotated(axis.angle())
	# The edge cannot pass through the ground on a foreshortened stroke.
	var clearance:=maxf(0.,blade.y+1.)
	blade.y-=clearance
	head.y-=clearance
	grip.y-=clearance
	var lean:=yaw*d.x-.052*load*d.y+.053*hit*d.y
	var shift:=Vector2(d.x*(5.*hit-2.5*load),-2.*load+4.1*hit+1.5*lag+1.25*bounce)
	return {"tilt":lean,"shift":shift,"nod":.14*lag-.083*load,"grip":grip,
		"axis":axis,"head":head,"blade":blade,"reach":pole.length(),"twist":roll}

# The triangle between shoulder, elbow and grip is solved separately for
# each arm. At a foreshortened reach the elbows open out to the sides.
static func elbow(shoulder:Vector2,hand:Vector2,side:float,depth:float)->Vector2:
	var delta:=hand-shoulder
	var r:=delta.length()
	var flex:=sqrt(maxf(0.,11.6*11.6-r*r*.25))
	var normal:=Vector2(-delta.y,delta.x)/maxf(.001,r)
	if hand.x<shoulder.x and hand.y>shoulder.y-6.: normal.y=absf(normal.y)
	var bend:=normal.lerp(Vector2(side,.4),absf(depth)*.85)
	return shoulder.lerp(hand,.49)+bend*flex*.86

static func arm(s,skin:Art.Silhouette,root:Transform2D,kit:Art,shoulder:Vector2,hand:Vector2,side:float,depth:float,color:Color):
	var joint:=elbow(shoulder,hand,side,depth)
	kit.upper.segment(s,skin,root,shoulder,joint,color)
	kit.lower.segment(s,skin,root,joint,hand,color)

static func shaft(s,root:Transform2D,kit:Art,job:int,pose:Dictionary,color:Color):
	var grip:Vector2=pose.grip
	var axis:Vector2=pose.axis
	var head:Vector2=pose.head
	var a:=root*(grip-axis*8.)
	var b:=root*head
	var n:=root.basis_xform(Vector2(axis.y,-axis.x))*.79
	s.draw_line(a,b,Color("382013")*color,4.65,true)
	s.draw_line(a,b,Color("98582c")*color,3.,true)
	s.draw_line(a+n,b+n,Color("dfa963")*color,.82,true)
	kit.tools[job].show(s,root,head,axis.angle(),color)

static func chips(v,root:Transform2D,job:int,point:Vector2,t:float,key:int):
	if not v.enhanced or t<0. or t>=1.: return
	var s=v.surface
	var bright:=Color("ffe588") if job==PICK else Color("ffd495")
	if t<.28 and job!=AXE: v.gait.soft_glow(s,root*point,.68*(1.-t/.28),bright)
	for i in (5 if job!=HAMMER else 3):
		var seedling:=sin(key*9.4+i*17.6)
		var speed:=Vector2(-10.-10.*seedling,-17.-i*4.)
		var pos:=root*(point+speed*t+Vector2(0,40.*t*t))
		var axis:=Vector2.from_angle(i*1.6+t*7.)*(1.6 if job==AXE else .92)
		var color:=bright if i%2 else (Color("ae9f82") if job==PICK else Color("b57943"))
		s.draw_line(pos-axis,pos+axis,Color(color,1.-t),1.45,true)

# Return trip. One planted boot and one swinging boot use the same stride
# as an empty worker. The load follows the shoulder a fraction of a beat late.
func draw(v,p,at:Vector2,tint:Color)->bool:
	var heading:Vector2i=v.gait.stride(v,p)
	var moving:=heading!=Vector2i.ZERO
	var finish:=not moving and finishing.has(p.id)
	var working:bool=finish or (not moving and p.work>0 and p.task in ["gather","build"])
	var delivery:bool=unload.has(p.id) and not moving and not working
	if not working and not p.cargo and not delivery: return false
	if not moving: heading=p.facing
	if heading==Vector2i.ZERO: heading=Vector2i.DOWN
	var army:=int(p.red!=v.g.rules.clan)
	if not art.has(army): art[army]=Art.new(army)
	var kit:Art=art[army]
	var col:=M.direction_column(heading)
	var mirror:=-1. if heading.x<0 else 1.
	var dir:Vector2=(Vector2(heading)*v.CELL).normalized()
	var d:=Vector2(absf(dir.x),dir.y)
	var span:=Vector2(mirror,1)
	var root:=Transform2D(0.,span,0.,at)
	var s=v.surface
	var fraction:float=clampf(v.elapsed/v.Sim.STEP,0.,1.)
	var f:float=v.gait.phase(v,p) if moving else 0.
	var step:int=posmod((v.g.tick/2 if v.gait.halves.has(p.id) else v.g.tick)+p.id,2)
	var beat:=PI*(step+f)
	var roll:=cos(beat) if moving else 0.
	var tree:bool=unload.get(p.id,p.cargo_kind)==v.TREE
	var job:=HAMMER if finish or p.task=="build" else (AXE if tree else PICK)
	var t:=lerpf(CONTACT,1.,fraction) if finish else phase(p.work,fraction,p.id)
	var pose:Dictionary
	var tilt:float
	var nod:float
	var shift:Vector2
	var lifting:=pickup.has(p.id) or delivery
	var tuck:=smoothstep(0.,1.,fraction) if lifting else 1.
	if delivery: tuck=1.-tuck
	if working:
		pose=swing(job,t,d,p.id+p.work/4,army)
		tilt=pose.tilt
		shift=pose.shift
		nod=pose.nod
	else:
		var heave:=sin(tuck*PI)
		tilt=d.x*(.17+.28*(1.-tuck)+.038*roll)-d.y*.042*roll
		nod=-.64*tilt-.035*roll
		shift=Vector2(d.x*(2.+2.5*(1.-tuck))-1.6*roll*d.y,1.-1.65*pow(sin(PI*f),2)+5.4*(1.-tuck)-2.1*heave)
	var j:Vector4=v.gait.reactions.response(v,p)
	shift+=Vector2(j.w*mirror,j.y)
	tilt+=j.x*mirror
	nod+=j.z*mirror
	var hip:=Vector2(0,-20)+shift
	var body:=Transform2D(tilt,hip)
	var near:Vector2=body*kit.joints[col][0]
	var far:Vector2=body*kit.joints[col][1]
	var face_side:=-1. if dir.y>=0 else 1.
	var hand:Vector2
	var other:Vector2
	var wrist:=0.
	var cargo:Vector2
	var cant:=0.
	if working:
		var axis:Vector2=pose.axis
		var spread:=minf(3.5,pose.reach*5.2)
		hand=pose.grip-axis*spread
		other=pose.grip+axis*spread
		wrist=axis.angle()
		near+=Vector2(1.,.6)*pose.twist*.28
		far-=Vector2(1.,.6)*pose.twist*.28
	else:
		var lag:=sin(beat-.63) if moving else 0.
		var pickup_at:=Vector2(d.x*16.,-12.+d.y*7.)
		var back:=Vector2(-d.x*(14. if tree else 11.5)-d.y*10.,-39.-d.y*2.)+shift+Vector2(1.18*lag,1.1*lag)
		cargo=pickup_at.lerp(back,tuck)-Vector2(0,sin(tuck*PI)*15.)
		cant=-.09+.082*lag+.28*(1.-tuck)
		hand=cargo+Vector2(6.,5.5).rotated(cant)
		other=far+Vector2(9.*roll*d.x+3.,18.+3.*d.y*roll)
		other=other.lerp(cargo+Vector2(-4,6),1.-tuck)
		wrist=cant
	var skin:=Art.Silhouette.new()
	var dim:=Color(.77,.76,.74)*tint
	var under:bool=col>=3
	var hidden:bool=col<=1 and tuck>.64
	var pack=kit.cargo[int(tree)]
	v.gait.soft(s,at+Vector2(2,-2),Vector2(26,8),.64)
	v.gait.soft(s,at+Vector2(1,-1),Vector2(16,4),.62)
	var leather:Texture2D=R.sheet(army)
	var k:=58./77.
	var flank:=Vector2(-dir.y*7.4,dir.x*3.3)*k
	var legs:=[]
	var delta:Vector2=Vector2(heading)*v.CELL
	var start:=at-delta*f
	for index in 2:
		var n:=index if dir.x>=0 else 1-index
		var planted:=not moving or n==step
		var sole:Vector2
		var socket:=root*hip
		if moving:
			sole=March.ground(start,delta,f,planted)+flank*(2*n-1)
			socket+=flank*.78*(2*n-1)
		else:
			var split:=Vector2(10.2-2.*absf(dir.y),1.1+2.1*d.x)
			sole=at+split*(2*index-1)
			socket+=split*.45*(2*index-1)
		v.gait.contact(s,sole,1.-.11*(0. if planted else March.foot_lift(f)),k)
		legs.append([socket,sole,planted])
		March.limb(s,leather,1+army,socket,sole,dir,k,planted,f,dim if not index else tint)
	if not working and hidden: pack.show(s,root,cargo,cant,tint)
	var behind:=col!=0
	if behind:
		arm(s,skin,root,kit,far,other,-face_side,d.y,dim)
		if not working and col!=4: kit.fist.show(s,root,other,wrist,dim,Vector2.ONE,skin)
	if under and working:
		shaft(s,root,kit,job,pose,tint)
		kit.fist.show(s,root,other,wrist,dim,Vector2.ONE,skin)
	# The helmet and hair follow the collar, the hem stays attached to the hips.
	var shell=kit.torso[col]
	var collar:=Vector2(0,-21)
	var points:=PackedVector2Array()
	for vertex:Vector2 in shell.points:
		var local:=vertex.lerp(collar+(vertex-collar).rotated(nod),smoothstep(16.,27.,-vertex.y))
		points.append(root*(body*local))
	RenderingServer.canvas_item_add_triangle_array(s.get_canvas_item(),shell.indices,points,PackedColorArray([tint]),shell.uv,PackedInt32Array(),PackedFloat32Array(),leather.get_rid())
	skin.remember(shell,points)
	if not behind: arm(s,skin,root,kit,far,other,-face_side,d.y,dim)
	if not working and not hidden: pack.show(s,root,cargo,cant,tint)
	arm(s,skin,root,kit,near,hand,face_side,d.y,tint)
	if working and not under: shaft(s,root,kit,job,pose,tint)
	if (working and not under) or (not working and col in [0,4]): kit.fist.show(s,root,other,wrist,dim,Vector2.ONE,skin)
	kit.fist.show(s,root,hand,wrist,tint,Vector2.ONE,skin)
	v.gait.reactions.remember(p.id,v.g.tick,at,[skin,leather,[legs,dir,army+1,k,f,leather]])
	if working and t>=CONTACT and t<CONTACT+.29:
		var contact:=swing(job,CONTACT,d,0,army)
		chips(v,root,job,contact.blade,(t-CONTACT)*3.5,p.id+p.work/4)
	return true
