extends RefCounted
## Normalized over the existing nine-tick lifetime. The point of impact is
## in world coordinates, separate from selection, movement and occupancy.
const A=preload("res://action_art.gd")
const M=preload("res://motion.gd")
const R=preload("res://regiment.gd")
const Pose=preload("res://joint_motion.gd")
const Boots=preload("res://march.gd")
const Mounts=preload("res://mounts.gd")
const Marks=preload("res://sole_marks.gd").MARKS
const CONTACT=[.36,.31,.35,.415,.34,.345,.35,.43,.34,.345,.49,.305]
const MASS=[1.,.73,.93,1.42,1.18,.72,.75,1.55,.93,1.08,1.85,.68]
# Each fallen frame shares an atlas with raised weapons to its left.
# Trim those tips and the otherwise empty margin above the casualty.
const TOP=[
	[.43,.39,.52,.42,.34,.49,.46,.53,.53,.56,.35,.44],
	[.36,.42,.05,.18,.37,.40,.43,.53,.53,.56,.35,.50]]
static var INDICES:=PackedInt32Array([0,1,4,0,4,3,1,2,5,1,5,4,3,4,7,3,7,6,4,5,8,4,8,7])

static func fade(t:float)->float:
	return 1.-smoothstep(.69,1.,t)

static func tint_at(t:float)->Color:
	var tint:=Color.WHITE.lerp(Color("c0b8ae"),smoothstep(.42,.82,t)*.64)
	tint.a=fade(t)
	return tint

static func fallback(v,army:int,role:int,facing:Vector2i,at:Vector2,mirror:float)->Array:
	var col:=M.direction_column(facing)
	var src:=R.region(army,role,col)
	var tex:=R.sheet(R.SETS[army][role])
	var scale:float=R.HEIGHT[role]/src.size.y
	var size:=src.size*scale
	var rect:=Rect2(at-Vector2(.5,.96)*size,size)
	var points:=Pose.skeleton(rect,at,at.y-size.y*.12,Vector4.ZERO)
	var uv:=PackedVector2Array()
	for point in points:
		var q:=(point-rect.position)/size
		if mirror<0.: q.x=1.-q.x
		uv.append((src.position+src.size*q)/tex.get_size())
	return [tex,Pose.indices,uv,points]

# Resolve backwards recoil, the loaded knee and the forward turn of the
# ribcage separately. The planted boot stays fixed until the knee gives way.
static func collapse(pt:Vector2,h:float,side:float,force:Vector2,u:float,mounted:bool,arm:bool)->Vector2:
	var recoil:=Pose.pulse(u,.165,.62)
	var buckle:=smoothstep(.13,.86,u)
	var pitch:=smoothstep(.37,1.18,u)
	var level:=clampf(-pt.y/h,0.,1.)
	var hip_height:=h*(.40 if mounted else .36)
	var hip:=Vector2(0,-hip_height)
	var shift:=Vector2(-side*h*.105*buckle,h*(.205 if mounted else .152)*buckle)
	shift+=force*Vector2(5.,2.)*recoil
	var angle:=force.x*.17*recoil+side*pitch*(.41 if mounted else 1.02)
	var carried:=hip+shift+(pt-hip).rotated(angle)
	# Head trails the shoulder on the first snap, then tucks at the collar.
	var collar:=hip+shift+(Vector2(0,-.68*h)-hip).rotated(angle)
	var tuck:=side*.18*smoothstep(.19,.60,u)-force.x*.095*Pose.pulse(u,.28,.57)
	if not arm:
		carried=carried.lerp(collar+(carried-collar).rotated(tuck),smoothstep(.62,.82,level))
		var knee:=pt+Vector2(side*h*.082*buckle,h*.064*buckle)*smoothstep(.04,.17,level)
		carried=knee.lerp(carried,smoothstep(.09,.35,level))
	return Vector2(carried.x,minf(carried.y,maxf(1.,pt.y)))

# Reuse the exact gait at impact. The supporting foot stays planted, while
# the foot in flight finishes its step as the hip (or saddle) gives way.
static func legs_at(v,state:Array,at:Vector2,side:float,h:float,force:Vector2,u:float,mounted:bool,color:Color):
	var legs:Array=state[0]
	var d:Vector2=state[1]
	var kind:int=state[2]
	var settle:=smoothstep(.03,.56,u)
	for i in legs.size():
		var leg:Array=legs[i]
		var hip:=at+collapse(leg[0]-at,h,side,force,u,mounted,false)
		if mounted:
			var hue:=Color("b5ac9f") if leg[4]<0 else Color.WHITE
			Mounts.limb(v,hip,leg[1],leg[2]*(1.-settle),kind,d,leg[3],color*hue)
		else:
			var phase:=lerpf(state[4],1.,settle)
			Boots.limb(v.surface,state[5],kind,hip,leg[1],d,state[3],leg[2],phase,color*(Color(.72,.7,.68) if not i else Color.WHITE))

static func standing(v,at:Vector2,side:float,role:int,force:Vector2,u:float,mesh:Array,opacity:float):
	var tex:Texture2D=mesh[0]
	var points:PackedVector2Array=mesh[3]
	var h:float=R.HEIGHT[role]
	var mounted:=role in [3,7,10]
	var rig=mesh[4] if mesh.size()>4 else null
	# The knocked hand follows the shoulder late. Let the grip turn back
	# towards the chest as the elbow folds, keeping the weapon rigid.
	if rig and rig.col==2 and role!=4:
		var pose:Array=mesh[5]
		var transform:Transform2D=mesh[6]
		var arms:Array=pose[2].duplicate(true)
		var fold:=smoothstep(.16,.84,u)
		for bone in [1,2]:
			if not arms[bone]: continue
			var joint=rig.joints[bone]
			var brace:=.10*Pose.pulse(u,.18,.48)
			var aim:=.23 if role in [5,6] else (.11 if mounted else -.18)
			var wrist:Transform2D=arms[bone][2]
			var lower:=Transform2D(aim-fold*.34-wrist.get_rotation(),Vector2.ZERO)
			lower.origin=joint[2]-lower.basis_xform(joint[2])
			for i in 3:
				var lift:=Vector2(-3.*fold,3.0*fold)
				var a:Transform2D=rig.J.hinge(joint[0],brace-.28*fold,lift)
				arms[bone][i]=a*arms[bone][i]
			arms[bone][2]=arms[bone][2]*Transform2D.IDENTITY.interpolate_with(lower,fold*.83)
		points=transform*rig.skin_pose(pose[0],pose[1],arms)
	var dst:=PackedVector2Array()
	dst.resize(points.size())
	for i in points.size():
		var pt:=points[i]-at
		if role==4:
			var upper:=smoothstep(.15,.43,-pt.y/h)
			var hinge:=Vector2(0,-h*.34)
			var sag:=smoothstep(.1,1.,u)
			var q:=hinge+(pt-hinge).rotated(side*sag*.54)+Vector2(force.x*4.,sag*h*.24)
			dst[i]=at+pt.lerp(q,upper*sag)
		else:
			var arm:bool=rig!=null and rig.bones[i]!=0
			dst[i]=at+collapse(pt,h,side,force,u,mounted,arm)
	var color:=Color("ffd9bc").lerp(Color.WHITE,smoothstep(.02,.24,u))
	color.a=opacity
	if mesh.size()==6: legs_at(v,mesh[5],at,side,h,force,u,mounted,color)
	RenderingServer.canvas_item_add_triangle_array(v.surface.get_canvas_item(),mesh[1],dst,PackedColorArray([color]),mesh[2],PackedInt32Array(),PackedFloat32Array(),tex.get_rid())

static func frame(army:int,role:int)->Array:
	var page:int=R.SETS[army][role]
	var row:int=R.ROW[army][role]
	var tex:Texture2D=M.SHEETS[page]
	var src:=M.source(page,row,4)
	var scale:float=float(R.HEIGHT[role])/M.BODY[page][row]
	var marks:Vector4i=Marks[4+page][row][4]
	if role==0:
		tex=A.AXE if army else A.GUARD
		src=A.region(army,3,3)
		scale=A.SCALE[army]
		marks=Marks[15+army][3][3]
	var bottom:=maxi(marks.y,marks.w)
	var crop:=floorf(src.size.y*TOP[army][role])
	src.position.y+=crop
	src.size.y-=crop
	return [tex,src,scale,(bottom-crop)*scale]

static func grounded(s,art:Array,at:Vector2,side:float,role:int,age:float,tint:Color):
	var tex:Texture2D=art[0]
	var src:Rect2=art[1]
	var size:=src.size*float(art[2])
	var weight:float=MASS[role]
	# The trailing boot lands first. Shoulders and equipment follow,
	# compress on contact, then settle without moving the contact plane.
	var chest:=1.-smoothstep(-.115,.007,age)
	var bounce:=Pose.pulse(age,.039,.095)*(.86/weight)
	var settle:=Pose.pulse(age-.058,.045,.13)
	var uv:=PackedVector2Array()
	var dst:=PackedVector2Array()
	# The beast and the builder share a corner with the preceding pose.
	# Bevel just that edge, preserving the wheel, boots and tusks below.
	for y in [0.,.62,1.]:
		for x in [0.,.48,1.]:
			if x==0.:
				if role==10 and y==0.: x=.25
				if role==11 and y<1.: x=.20 if y==0. else .10
			var point:=Vector2((x-.5)*size.x*side,y*size.y-art[3])
			var upper:=maxf(0.,-point.y)
			var lift:float=chest*(.08+.27*x)+bounce*.102-settle*.035
			point.y-=upper*lift+maxf(0.,x-.31)*chest*13.
			point.x-=side*chest*upper*.16
			uv.append((src.position+src.size*Vector2(x,y))/tex.get_size())
			dst.append(at+point)
	RenderingServer.canvas_item_add_triangle_array(s.get_canvas_item(),INDICES,dst,PackedColorArray([tint]),uv,PackedInt32Array(),PackedFloat32Array(),tex.get_rid())

static func dust(v,at:Vector2,age:float,weight:float):
	if not v.enhanced or age<0. or age>.235: return
	var f:=age/.235
	for i in 6:
		var sign_x:=-1. if i%2 else 1.
		var point:=at+Vector2(sign_x*(9.+2.*i+(15.+i)*f),-3.-(5.+i)*4.*f*(1.-f))*weight
		var radius:=(4.+f*10.)*weight
		var size:=Vector2(radius,radius*.57)
		v.surface.draw_texture_rect(v.gait.shade,Rect2(point-size,2.*size),false,Color(.81,.69,.48,.30*(1.-f)))

static func ground(v,at:Vector2,side:float,army:int,role:int,facing:Vector2i,force:Vector2,t:float,mesh:Array):
	var weight:float=MASS[role]
	var u:=t/float(CONTACT[role])
	var age:=t-float(CONTACT[role])
	var tint:=tint_at(t)
	var mix:=smoothstep(.79,.98,u) if role in [5,6] else smoothstep(.85,1.005,u)
	var travel:=force*Vector2(6.,2.4)/weight
	var end:=at+travel*smoothstep(.27,1.22,u)+Vector2(side*5.*smoothstep(.63,1.25,u),0)
	var r:=lerpf(24.,36.,smoothstep(.22,1.,u))*sqrt(weight)
	v.gait.soft(v.surface,end+Vector2(2,-3),Vector2(r,8.*weight),.63*tint.a)
	v.gait.soft(v.surface,end-Vector2(0,1),Vector2(r*.77,4.*weight),.6*tint.a)
	if mix<1.:
		if not mesh: mesh=fallback(v,army,role,facing,at,side)
		standing(v,at,side,role,force/weight,u,mesh,1.-mix)
	if mix>0.:
		tint.a*=mix
		grounded(v.surface,frame(army,role),end,side,role,age,tint)
	dust(v,end,age,weight)

static func airship(v,at:Vector2,side:float,army:int,force:Vector2,t:float,id:int,pose:Array):
	var u:=minf(1.,t/.54)
	var age:=t-.54
	var drift:=force*Vector2(22.,9.)*smoothstep(.01,.62,t)
	var ground_point:=at+drift
	var bank:=side*(.76*u*u-.27*Pose.pulse(age,.065,.19))
	var bounce:=Pose.pulse(age,.058,.145)
	var h:=78.-u*u*40.+bounce*5.
	if pose:
		var release:=1.-smoothstep(0.,.52,u)
		bank+=pose[1]*release
		ground_point+=(pose[0]+Vector2(0,78))*release
	var tint:=tint_at(t)
	v.gait.soft(v.surface,ground_point,Vector2(36.+9.*u,9.+3.*u),(.48+.39*u)*tint.a)
	var center:=ground_point-Vector2(0,h)
	var s=v.surface
	s.draw_set_transform(v.display_origin+center*v.zoom,bank,Vector2.ONE*v.zoom)
	var box:=Rect2(-50,-32,100*side,65)
	v.Sim.Corps.airship(s,army==1,box,tint)
	var hub:=Vector2(-34*side,17)
	var spin:float=id+26.*((v.g.tick+v.elapsed/v.Sim.STEP-9.*t)*v.Sim.STEP+.972*(u-.5*u*u))
	var blade:=Vector2(4.*cos(spin),13.*sin(spin))
	s.draw_line(hub-blade,hub+blade,Color("e2ac62",tint.a),2.8,true)
	s.draw_circle(hub,3,Color("764224",tint.a))
	s.draw_set_transform(v.display_origin,0.,Vector2.ONE*v.zoom)
	dust(v,ground_point,age,1.32)
