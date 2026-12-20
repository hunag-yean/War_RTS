extends RefCounted
## Additional joint rotations for the painted poses. Angles are radians and
## offsets are world pixels. All clocks come from the fractional simulation tick.
static var indices:=PackedInt32Array([0,1,2, 2,1,3, 2,3,4, 4,3,5, 4,5,6, 6,5,7, 6,7,8, 8,7,9, 8,9,10, 10,9,11])

static func pulse(t:float,peak:float,end:float)->float:
	return smoothstep(0.,peak,t)*(1.-smoothstep(peak,end,t))

static func hit(v,p)->float:
	if not p.flash: return 0.
	var age:float=v.g.tick-p.flash+1+v.elapsed/v.Sim.STEP
	return pulse(age,.28,1.45)-.16*pulse(age,1.5,2.05)

static func work_phase(v,p)->float:
	var span:=4 if p.task=="build" else 5
	# Stagger co-workers without accumulating timing drift between swings.
	var fraction:float=(posmod(p.work-1,span)+v.elapsed/v.Sim.STEP)/span
	return fraction+.042*(posmod(p.id,5)-2)*sin(PI*fraction)

# Chest angle, hip drop, neck angle relative to chest, weight shift.
static func sample(v,p,stopping:bool)->Vector4:
	var part:float=v.elapsed/v.Sim.STEP
	var t:float=v.g.tick+part
	var worker:bool=p.kind==v.WORKER
	var role:int=-1 if worker else p.variant
	var mount:=role in [3,7,10]
	var dir:=Vector2(p.facing).normalized()
	var side:=dir.x
	var rhythm:float=t*v.Sim.STEP*(1.85+.087*posmod(p.id,7))+p.id*2.39996
	var inhale:=sin(rhythm)+.14*sin(2.*rhythm-.65)
	var drift:=sin(rhythm*.53+.33)
	var bearing:=.011*drift+.009*side*inhale
	var drop:=-(1.15 if mount else .84)*inhale
	var neck:=-bearing*.54+.013*sin(rhythm-.63)
	var shift:=.53*drift
	if stopping:
		var brake:=pulse(part,.28,1.)
		bearing+=side*.043*brake
		drop+=1.95*brake
		neck-=side*.03*brake
	if worker and p.work>0 and p.task in ["gather","build"]:
		var phase:=work_phase(v,p)
		var metal:bool=p.task=="gather" and p.cargo_kind==v.MINE
		var strike:=.74 if metal and absi(p.facing.y)<.414214*absi(p.facing.x) and p.red==v.g.rules.clan else .53
		var lift:=pulse(phase,strike*.62,strike)
		var drive:=pulse(phase-strike+.16,.20,1.13-strike)
		bearing+=side*(.095*drive-.073*lift)
		drop+=3.1*drive-1.6*lift
		neck+=side*(.035*lift-.048*drive)
		shift+=side*1.5*(drive-lift)
	elif p.last_strike>=0:
		var age:float=t-p.last_strike
		var remaining:float=p.wait-t
		var prep:=smoothstep(0.,1.,1.-remaining/1.55) if remaining>0 and age>1.4 and age<13. else 0.
		var swing:=pulse(age,.41,1.88)
		var settle:=pulse(age-.95,1.,2.02)
		if role in [1,8]:
			# Draw against the bow and absorb the release with the shoulder.
			bearing+=side*(.027*prep-.067*swing+.019*settle)
			drop+=.85*prep+.8*swing
		elif role in [5,6]:
			bearing+=side*(.054*swing-.033*prep)
			drop+=1.55*swing-2.15*prep-.75*settle
			neck+=.028*side*settle
		else:
			var reach:=.114 if role==2 else (.061 if mount else .082)
			bearing+=side*reach*(swing-.59*prep-.26*settle)
			drop+=(2.4+1.35*dir.y)*swing-.9*prep-.6*settle
			shift+=side*(1.65*swing-.86*prep)
		neck-=side*(.042*swing-.025*settle)
	var impact:=hit(v,p)*(.55 if mount else 1.)
	return Vector4(bearing-.064*side*impact,drop+1.45*impact,neck+.038*side*impact,shift-1.1*side*impact)

# The boots and lower shins stay in the painted contact plane. The spine
# turns around the belt, the helmet around the collar. Adjacent triangles
# share the exact same joints, including when the facing is mirrored.
static func skeleton(rect:Rect2,pt:Vector2,high_sole:float,m:Vector4)->PackedVector2Array:
	var h:=pt.y-rect.position.y
	var belt:=pt-Vector2(0,h*.36)
	var collar:=pt-Vector2(0,h*.71)
	var shift:=Vector2(m.w,m.y)
	var chest:=Transform2D(m.x,belt+shift)
	var head:=Transform2D(m.x+m.z,chest*(collar-belt))
	var points:=PackedVector2Array()
	for y in [rect.position.y,collar.y,pt.y-h*.52,belt.y,minf(pt.y-3.,high_sole),rect.end.y]:
		for x in [rect.position.x,rect.end.x]:
			var point:=Vector2(x,y)
			if y<collar.y: point=head*(point-collar)
			elif y<=belt.y: point=chest*(point-belt)
			points.append(point)
	return points

static func draw(s:Node2D,tex:Texture2D,rect:Rect2,src:Rect2,tint:Color,pt:Vector2,a:Vector2,b:Vector2,m:Vector4):
	var reverse:=rect.size.x<0
	rect.size.x=absf(rect.size.x)
	var height:=pt.y-rect.position.y
	var fixed:=clampf(minf(a.y,b.y)-1.,pt.y-.21*height,pt.y-3.)
	var points:=skeleton(rect,pt,fixed,m)
	var uv:=PackedVector2Array()
	var atlas:=tex.get_size()
	var start:=src.position/atlas
	var span:=src.size/atlas
	var left:=start.x+span.x if reverse else start.x
	var right:=start.x if reverse else start.x+span.x
	for y in [rect.position.y,pt.y-height*.71,pt.y-height*.52,pt.y-height*.36,fixed,rect.end.y]:
		var row:float=start.y+span.y*(y-rect.position.y)/rect.size.y
		uv.append(Vector2(left,row))
		uv.append(Vector2(right,row))
	RenderingServer.canvas_item_add_triangle_array(s.get_canvas_item(),indices,points,PackedColorArray([tint]),uv,PackedInt32Array(),PackedFloat32Array(),tex.get_rid())
