extends RefCounted
## Presentation only. A piece and its orders always stay on the simulation grid.
const MARKS=preload("res://sole_marks.gd").MARKS
var enabled:=true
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
	v.surface.draw_texture_rect_region(tex,rect,src,tint)

func ring(v,p,pt:Vector2,color:Color):
	var k:=.74 if p.kind==v.WORKER else (1.25 if p.variant in [3,4,7,10] else 1.)
	var radius:=Vector2(29.,9.7)*k
	var width:=clampf(1.7/v.zoom,.9,2.3)
	var center:=pt-Vector2(0,2.)
	v.ellipse(center,radius,Color(.055,.087,.037,.75),width+1.3)
	v.ellipse(center,radius,Color(color,.92),width)
