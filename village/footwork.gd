extends RefCounted
## Presentation only. A piece and its orders always stay on the simulation grid.
const MARKS=preload("res://sole_marks.gd").MARKS
var enabled:=true
const Pose=preload("res://joint_motion.gd")

# One frame of travel history, in grid cells. No animation state is saved
# on simulation pieces. The slow formation step spans two simulation ticks.
var labor=preload("res://work_motion.gd").new()
var reactions=preload("res://reactions.gd").new()
var combat=preload("res://combat_motion.gd").new()
var walk_rigs:={}
var saddles:={}
var travel:={}
var previous:={}
var halves:={}
var in_melee:={}
var sampled_at:=-1

func reset():
	combat.reset()
	labor.reset()
	reactions.reset()
	travel={}
	previous={}
	halves.clear()
	in_melee.clear()
	sampled_at=-1

func sample(g):
	combat.sample(g)
	labor.sample(g)
	reactions.sample(g)
	previous=travel if sampled_at==g.tick-1 else {}
	travel={}
	var last_halves:=halves
	halves={}
	sampled_at=g.tick
	var contact:={}
	for p in g.forces.values():
		if p.kind<g.WORKER: continue
		if p.last_strike==g.tick: combat.strike(p,g.tick,p.kind>=g.GUARD)
		if p.kind>=g.GUARD and p.variant in [0,2,3,7,9,10] and g.tick-p.last_strike<=10:
			contact[p.id]=in_melee.get(p.id,p.last_strike) if p.prev==p.at else g.tick+1
		var step:Vector2i=p.at-p.prev
		if step!=Vector2i.ZERO:
			travel[p.id]=step
			if g.tick%2==0 and not p.flying() and (p.pace==2 or (p.kind>=g.GUARD and p.variant==4)):
				halves[p.id]=0
		elif g.tick%2==1 and previous.has(p.id) and last_halves.get(p.id)==0 and p.last_strike!=g.tick:
			travel[p.id]=previous[p.id]
			halves[p.id]=1
	in_melee=contact

func stride(v,p)->Vector2i:
	if sampled_at==v.g.tick and halves.has(p.id): return travel[p.id]
	return p.at-p.prev

func phase(v,p)->float:
	var f:=clampf(v.elapsed/v.Sim.STEP,0.,1.)
	if sampled_at!=v.g.tick: return f
	if halves.has(p.id): return (halves[p.id]+f)*.5
	# Ease away from rest, then meet a continuous stride at full velocity.
	if not previous.has(p.id): return f*f*(2.-f)
	return f

func landed(v,p)->bool:
	return sampled_at==v.g.tick and previous.has(p.id) and not travel.has(p.id)

func position(v,p)->Vector2:
	var delta:=stride(v,p)
	return v.loc(p.at)-Vector2(delta)*v.CELL*(1.-phase(v,p))

var shade:GradientTexture2D

func _init():
	var ramp:=Gradient.new()
	ramp.offsets=PackedFloat32Array([0.,.23,.49,.78,1.])
	ramp.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.89),Color(1,1,1,.6),Color(1,1,1,.17),Color.TRANSPARENT])
	shade=GradientTexture2D.new()
	shade.gradient=ramp
	shade.width=96
	shade.height=48
	shade.fill=GradientTexture2D.FILL_RADIAL
	shade.fill_from=Vector2(.5,.5)
	shade.fill_to=Vector2(1.,.5)

func active(v)->bool:
	return enabled and v.refined_art() and not v.atlas

func soft(canvas,c:Vector2,r:Vector2,opacity:float):
	canvas.draw_texture_rect(shade,Rect2(c-r,2.*r),false,Color(.027,.023,.015,opacity))

func soft_glow(canvas,at:Vector2,power:float,color:Color):
	var radius:=5.+power*12.
	canvas.draw_texture_rect(shade,Rect2(at-Vector2.ONE*radius,Vector2.ONE*2.*radius),false,Color(color,.72*power))
	canvas.draw_circle(at,power*3.,Color(Color.WHITE,power),true,-1.,true)

func contact(canvas,at:Vector2,weight:float,size:float):
	soft(canvas,at+Vector2(.9,-.6),Vector2(12.,4.7)*size,.83*weight)
	soft(canvas,at+Vector2(.3,-.9),Vector2(8.3,2.35)*size,.96*weight)

# Project the actual silhouette towards the far right, with a short penumbra.
# Only the shadow uses a projection. The sprite retains its native proportions.
func cast(v,tex:Texture2D,rect:Rect2,src:Rect2,pt:Vector2,factor:float,opacity:=1.):
	var s=v.surface
	var base:=Transform2D(0.,Vector2.ONE*v.zoom,0.,v.display_origin)
	var local:=Rect2(rect.position-pt,rect.size)
	if v.enhanced:
		for dx in [.36,.42]:
			var projection:=Transform2D(Vector2(.95,0),Vector2(-dx,.24),pt)
			s.draw_set_transform_matrix(base*projection)
			s.draw_texture_rect_region(tex,local,src,Color(.02,.024,.017,.165*opacity))
		s.draw_set_transform_matrix(base)
	soft(s,pt+Vector2(4,-3),Vector2(33,11)*factor,.52*opacity)
	soft(s,pt-Vector2(0,1),Vector2(23,6)*factor,.48*opacity)

func draw(v,p,tex:Texture2D,rect:Rect2,src:Rect2,tint:Color,page:int,row:int,col:int,fall_at=null):
	var pt:Vector2=v.foot(p) if fall_at==null else fall_at
	var a:Vector4i=MARKS[page][row][col]
	var scale:=rect.size.y/src.size.y
	var dir:=signf(rect.size.x)
	var anchor:=rect.position.x+(absf(rect.size.x) if dir<0 else 0.)
	var y:=maxi(a.y,a.w)
	# The near sole touches the foreground side of the grid cell. The far sole
	# retains its painted depth, including rear and diagonal poses.
	rect.position.y=pt.y+1.-float(y)*scale
	var boot_a:=Vector2(anchor+dir*a.x*scale,rect.position.y+a.y*scale)
	var boot_b:=Vector2(anchor+dir*a.z*scale,rect.position.y+a.w*scale)
	var k:=.78 if p.kind==v.WORKER else (1.25 if p.variant in [3,4,7,10] else 1.)
	cast(v,tex,rect,src,pt,k,tint.a)
	contact(v.surface,boot_a,tint.a,k)
	if boot_a.distance_squared_to(boot_b)>25:
		var weight:=.84 if fall_at!=null or p.prev==p.at else .48
		contact(v.surface,boot_b,weight*tint.a,k)
	if fall_at!=null:
		v.surface.draw_texture_rect_region(tex,rect,src,tint)
	else:
		var motion:=Vector4.ZERO if p.variant==4 else Pose.sample(v,p,landed(v,p))
		var resting:=Pose.draw(v.surface,tex,rect,src,tint,pt,boot_a,boot_b,motion)
		reactions.remember(p.id,v.g.tick,pt,resting)

const Ink=preload("res://battle_ink.gd")
var rings:={}
var ring_width:=-1.

func ring(v,p,pt:Vector2,color:Color):
	var k:=.74 if p.kind==v.WORKER else (1.25 if p.variant in [3,4,7,10] else 1.)
	var radius:=Vector2(29.,9.7)*k
	var width:=clampf(1.7/v.zoom,.9,2.3)
	if width!=ring_width:
		ring_width=width
		rings.clear()
	var key:=[k,color]
	if not rings.has(key):
		var shape:=Ink.new()
		shape.arc(radius,33,Color(.055,.087,.037,.75),width+1.3)
		shape.arc(radius,33,Color(color,.92),width)
		rings[key]=shape
	rings[key].draw(v.surface,pt-Vector2(0,2.))
