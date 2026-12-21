extends RefCounted
## Painted combat cutouts. One mesh per weapon and view, reused across units.
const Parts=preload("res://strike_parts.gd")
const A=preload("res://action_art.gd")
const M=preload("res://motion.gd")
const R=preload("res://regiment.gd")
const MARKS=preload("res://sole_marks.gd").MARKS
const J=preload("res://walk_rig.gd")
enum { CORE, HAND, OFF }
const READY={"guard":-.30,"axe":-.70,"wolf":-.40,"knight":-.12,"paladin":-.14}
var role:int
var col:int
var skin:String
var tex:Texture2D
var src:Rect2
var size:Vector2
var feet:Vector4i
var pivot:Vector2
var joints:=[[],[],[]]
var end:Vector2
var vertices:=PackedVector2Array()
var uvs:=PackedVector2Array()
var indices:=PackedInt32Array()
var bones:=PackedInt32Array()
var weights:=PackedVector2Array()
var frame_poses:={}
var frame:=-1

func _init(army:int,unit:int,heading:int):
	role=unit
	col=heading
	skin=Parts.SKINS[army][role]
	var page:int=R.SETS[army][role]
	var row:int=R.ROW[army][role]
	var scale:float
	var base:=.5
	if role==4:
		src=R.region(army,role,col)
		tex=R.sheet(page)
		scale=R.HEIGHT[role]/src.size.y
		feet=MARKS[page][row][col]
	elif col==2 and role==0:
		tex=A.AXE if army else A.GUARD
		src=A.region(army,1,2)
		scale=A.SCALE[army]
		base=(A.PIVOTS[army][6]-1.)/src.size.x
		feet=MARKS[15+army][1][2]
	elif col==2 or skin=="guard":
		if skin=="guard":
			page=4
			row=1
		var cell:=col if col!=2 else (2 if role in [1,8] else 3)
		src=M.source(page,row,cell)
		tex=M.SHEETS[page]
		scale=float(R.HEIGHT[role])/M.BODY[page][row]
		feet=MARKS[4+page][row][cell]
		if col==2: base=clampf((feet.x+feet.z)*.5/src.size.x,.33,.55)
	else:
		src=M.strike(page,row,col)
		tex=M.STRIKES[page]
		scale=float(R.HEIGHT[role])*1.1/src.size.y
		feet=MARKS[page+10][row][col]
	size=src.size*scale
	pivot=Vector2(base*src.size.x,maxi(feet.y,feet.w))*scale-Vector2(0,1)
	if col==2: profile()
	else: angled()

static func shape(line:Array)->PackedVector2Array:
	var points:=PackedVector2Array()
	for i in range(0,line.size(),2): points.append(Vector2(line[i],line[i+1]))
	return points

func profile():
	var parts:Array=Parts.PROFILE[skin]
	var right:int=100+Parts.EXTRA.get(skin,0)
	var border:=[0,0,right,0,right,100,0,100]
	# Trim the neighbouring silhouettes in the irregular painted sheets.
	match skin:
		"fang": border=[0,0,100,0,100,72,81,72,81,100,-10,100,-10,75,0,71]
		"beast": border=[8,0,94,0,94,36,right,36,right,62,97,62,97,100,0,100,0,41,8,41]
		"rage": border=[1,0,right,0,right,81,82,81,82,100,1,100]
		"worker","cleric","mage","warlock","paladin","shaman":
			border=[1,0,right,0,right,69,94,69,94,100,1,100]
		"wolf": border=[0,0,100,0,100,61,93,61,93,100,0,100]
		"knight": border=[0,0,right,0,right,50,100,50,100,100,0,100]
		"pike": border=[0,0,100,0,100,65,74,65,74,100,0,100]
		"bow": border=[0,0,52,0,52,30,53,32,54,43,54,50,56,60,100,83,100,100,0,100]
		"hunt": border=[0,0,54,0,51,35,56,39,56,54,60,65,100,83,100,100,0,100]
	# Armour under each sleeve, sourced from the same tunic. This layer is
	# exposed as the nocking hand and raised elbow move clear of the chest.
	match skin:
		"bow": lining(Rect2(29,30,23,11),Rect2(38,40,12,8))
		"hunt": lining(Rect2(27,38,24,15),Rect2(35,51,16,8))
		"bolt": lining(Rect2(41,36,21,16),Rect2(35,48,18,7))
		"axe":
			lining(Rect2(46,52,21,20),Rect2(38,55,14,12))
			# The hidden knee and the closed far fist under the lifted axe.
			lining(Rect2(58,74,14,12),Rect2(59,80,12,10))
			lining(Rect2(69,62,9,11),Rect2(67,67,9,9))
		"guard": lining(Rect2(38,41,18,14),Rect2(33,53,13,6))
		"rage": lining(Rect2(50,43,16,13),Rect2(42,53,11,6))
		"shaman": lining(Rect2(53,46,10,10),Rect2(47,47,8,9))
	var layers:=[[],[],[]]
	var masks:=[]
	for i in range(0,parts.size(),2):
		joints[1+i/2]=shape(parts[i])
		masks.append(shape(parts[i+1]))
	end=joints[HAND][3]
	var hull:=shape(border)
	# Dividing before clipping allows the forearm to bend at the elbow.
	var rows:=[0,18,29,38,48,57,68,78,87,100]
	for i in rows.size()-1:
		var band:=shape([-11,rows[i],122,rows[i],122,rows[i+1],-11,rows[i+1]])
		var body:Array=Geometry2D.intersect_polygons(hull,band)
		for j in masks.size():
			var rest:=[]
			for poly in body: rest.append_array(Geometry2D.clip_polygons(poly,masks[j]))
			body=rest
			var limb:=Geometry2D.intersect_polygons(masks[j],band)
			if role in [1,4]:
				layers[j+1].append_array(limb)
			else:
				for poly in limb: layers[j+1].append_array(Geometry2D.intersect_polygons(hull,poly))
		layers[CORE].append_array(body)
	# Rear arm on the body, weapon in front. A bow's nocking hand is nearest.
	for bone in ([CORE,HAND,OFF] if role==1 else [CORE,OFF,HAND]):
		# Never let one triangle stretch from the shoulder to the blade tip.
		if bone!=CORE and layers[bone] and role!=4:
			var joint=joints[bone]
			var seams:=[-12.,joint[1].x,joint[2].x,123.]
			seams.sort()
			var split:=[]
			for j in seams.size()-1:
				var strip:=shape([seams[j],-1,seams[j+1],-1,seams[j+1],101,seams[j],101])
				for poly in layers[bone]: split.append_array(Geometry2D.intersect_polygons(poly,strip))
			layers[bone]=split
		var shared:={}
		for poly in layers[bone]:
			for index in Geometry2D.triangulate_polygon(poly):
				var pt:Vector2=poly[index]
				if not shared.has(pt):
					shared[pt]=vertices.size()
					bind(pt,bone)
				indices.append(shared[pt])

func lining(dst:Rect2,patch:Rect2):
	var i:=vertices.size()
	# An oval follows the shoulder inside the armour silhouette at full lift.
	for n in 10:
		var corner:=Vector2(.5,.5)+Vector2.from_angle(TAU*n/10.)*.54
		bind(dst.position+dst.size*corner,CORE)
		uvs[-1]=(src.position+(patch.position+patch.size*corner)*.01*src.size)/tex.get_size()
		if n>=2: indices.append_array(PackedInt32Array([i,i+n-1,i+n]))

func angled():
	var tips:Array=Parts.ENDS.get(skin,[[28,13],[30,12],[0,0],[70,12],[72,12]])
	end=Vector2(tips[col][0],tips[col][1])
	var root:=Vector2(50,39 if role not in [3,7] else 27)
	joints[HAND]=[root,root.lerp(end,.36),root.lerp(end,.65),end]
	# In foreshortened views the grip crosses the body. Skin the painted
	# silhouette continuously from shoulder to grip instead of cutting a hole.
	var rows:=[0,15,24,33,42,51,61,71,82,91,100]
	for y in rows.size():
		for x in 11:
			var i:=vertices.size()
			bind(Vector2(10*x,rows[y]),CORE)
			if y and x: indices.append_array(PackedInt32Array([i-12,i-11,i-1,i-1,i-11,i]))

func bind(pt:Vector2,bone:int):
	vertices.append(pt)
	bones.append(bone)
	uvs.append((src.position+pt*.01*src.size)/tex.get_size())
	var blend:=Vector2.ZERO
	if bone!=CORE:
		var chain=joints[bone]
		var axis:Vector2=chain[2]-chain[0]
		var along:float=(pt-chain[0]).dot(axis)/maxf(1.,axis.length_squared())
		blend=Vector2(smoothstep(.18,.58,along),smoothstep(.65,.96,along))
	elif col!=2:
		var root:Vector2=joints[HAND][0]
		var closest:=Geometry2D.get_closest_point_to_segment(pt,root,end)
		var w:=1.-smoothstep(6.,24.,closest.distance_to(pt))
		blend.x=w*smoothstep(2.,19.,root.distance_to(closest))
		if role==9: blend.x=maxf(blend.x,1.-smoothstep(15.,39.,pt.y))
	weights.append(blend)

func local(at:Vector2,mirror:float)->Transform2D:
	var flip:=Vector2(mirror,1)
	return Transform2D(0.,size*flip*.01,0.,at-pivot*flip)

func limb(bone:int,upper:float,lower:float,wrist:float,shift:Vector2)->Array:
	var chain=joints[bone]
	var a:=J.hinge(chain[0],upper,shift)
	var b:=a*J.hinge(chain[1],lower)
	return [a,b,b*J.hinge(chain[2],wrist)]

func skin_pose(chest:Transform2D,head:Transform2D,arms:Array)->PackedVector2Array:
	var result:=PackedVector2Array()
	result.resize(vertices.size())
	var saddle:=role in [3,7,10]
	for i in vertices.size():
		var pt:=vertices[i]
		var bone:=bones[i]
		var w:=weights[i]
		var point:Vector2
		if bone!=CORE:
			var arm:Array=arms[bone]
			point=chest*((arm[0]*pt).lerp(arm[1]*pt,w.x).lerp(arm[2]*pt,w.y))
		else:
			point=(head*pt).lerp(chest*pt,smoothstep(22.,38.,pt.y))
			if w.x>0.: point=point.lerp(chest*(arms[HAND][0]*pt),w.x)
			point=point.lerp(pt,smoothstep(47. if saddle else 60.,81.,pt.y))
		result[i]=point
	return result

## Timing in fractional simulation ticks. The anticipation for repeat blows
## belongs to the preceding cooldown, even for units without an explicit order.
static func release(kind:int)->float:
	match kind:
		1,8: return .85
		5,6: return .78
		4: return .57
		10: return .41
		_: return .29

static func cycle(kind:int,age:float,period:float,opening:bool,repeat:bool)->Vector3:
	var ranged:=kind in [1,4,5,6,8]
	var heavy:=kind in [4,10]
	var start:=-.58 if not ranged else .0
	var contact:=release(kind)
	var prep:=minf(period*.51,3.25 if ranged or heavy else 2.1)
	var trail:=minf(period-prep,2.65 if heavy else 1.92)
	var wind:=1.-smoothstep((contact*.51 if ranged else 0.) if opening else start,contact,age)
	var drive:=smoothstep(0. if opening else start,contact,age)*(1.-smoothstep(contact,trail,age))
	if opening and ranged: wind*=.24+.76*smoothstep(0.,contact*.52,age)
	var follow:=smoothstep(contact,contact+(trail-contact)*.42,age)*(1.-smoothstep(contact+(trail-contact)*.42,trail,age))
	if repeat:
		wind+=smoothstep(period-prep,period+start,age)*(1.-smoothstep(period+start,period+contact,age))
		drive+=smoothstep(period+start,period+contact,age)
	return Vector3(wind,drive,follow)

# Transform order is spine, shoulder, elbow, wrist. The blade and the grip
# stay together even while the elbow is still catching up to the shoulder.
func motion(m:Vector3,impact:float)->Array:
	var wind:=m.x
	var push:=m.y
	var lag:=m.z
	var side:=1. if col==2 else (.71 if col in [1,3] else 0.)
	var depth:=float(2-col)*.5
	var bend:=-.075+.13*push-.092*wind-.035*impact
	var shift:=Vector2((-1.8+3.4*push-1.7*wind-1.35*impact)*side,1.65*push-1.4*wind+impact)
	var pivot_y:=61.
	var arm:Array
	var off:=[]
	if role in [3,7,10]:
		pivot_y=49.
		bend*=.74
		shift*=.82
	elif role in [1,8]:
		bend=.026-.06*wind-.074*push+.025*lag-.034*impact
		shift=Vector2(-1.35*push*side,.85-1.2*wind+.9*impact)
	elif role in [5,6]:
		shift.y=2.25*push-3.1*wind+impact
	elif role==4:
		bend=0.
		shift=Vector2.ZERO
	if col!=2:
		var roll:=.15*push-.18*wind+.045*lag
		var reach:=push-.63*wind
		var travel:=Vector2((3.3*side+2.5*depth)*reach,4.*depth*reach-2.5*wind)
		if role in [1,8]:
			roll=.09*(1.-wind)+.045*lag
			travel=Vector2(side*(3.*wind-2.*push),depth*3.*wind+2.*lag)
		elif role in [2,5,6]:
			roll*=.65
			travel*=1.55
		elif role==4:
			travel=Vector2(6.*side*(push-wind),-7.*push+2.*wind)
		else:
			roll*=1.6
			travel.y+=3.*push
		arm=limb(HAND,roll,0.,0.,travel)
	elif role in [1,8]:
		# The lead arm braces; the fingers travel back towards the cheek.
		arm=limb(HAND,.14-.15*wind-.12*push+.075*lag,.06*(1.-wind),0.,Vector2(2.*wind-1.5*push,1.-wind))
		if role==1:
			off=limb(OFF,.13*(1.-wind)-.18*push,.08*(1.-wind),0.,Vector2(7.7*(1.-wind)-10.8*push,1.4*(1.-wind)))
	elif role in [5,6]:
		arm=limb(HAND,.09-.47*wind+.02*push,.14-.36*wind-.13*push,-.08*wind+.09*lag,Vector2(push,-wind))
	elif role==2:
		arm=limb(HAND,-.12-.19*wind+.11*push,.04*lag,0.,Vector2(-5.-5.5*wind+8.*push,2.6*wind))
	elif role==4:
		arm=limb(HAND,1.73*push-.27*wind+.11*lag,0.,0.,Vector2.ZERO)
	elif role==10:
		arm=limb(HAND,-.06+.24*wind-.35*push+.06*lag,0.,0.,Vector2(1.8*push,0.))
	elif role==9:
		arm=limb(HAND,-.24-.84*wind+.33*push,-.24-.35*wind+.27*push,.18*lag-.24*wind,Vector2.ZERO)
		off=limb(OFF,-.46*wind+.33*push,-.32*wind+.15*push,.17*lag,Vector2.ZERO)
	else:
		var raised:float=READY.get(skin,-.62)
		# The axe head hangs well below the grip in the original frame.
		var swing:=raised*(1.-push)-(.29*push if skin=="axe" else 0.)
		arm=limb(HAND,.53*swing-.82*wind+.17*lag,.34*swing-.45*wind+.14*lag,.46*swing-.49*wind+.24*lag,Vector2(0.,-wind))
	var chest:=J.hinge(Vector2(47,pivot_y),bend*side+.045*depth*(push-wind),shift)
	var head:=chest*J.hinge(Vector2(49,33),-.72*bend*side+.034*lag,-.32*shift)
	return [chest,head,[[],arm,off]]

func socket(pose:Array,pt:Vector2,bone:=HAND)->Vector2:
	return pose[0]*pose[2][bone][2]*pt

func muzzle()->Vector2:
	var shot:=motion(Vector3(0,1,0),0.)
	return socket(shot,end) if col==2 else shot[0]*shot[2][HAND][0]*end

func brace(pose:Array,mirror:float,j:Vector4)->Array:
	var pivot_y:=49. if role in [3,7,10] else 61.
	var recoil:=J.hinge(Vector2(47,pivot_y),mirror*j.x,Vector2(mirror*j.w,j.y)*100./size)
	var arms:Array=pose[2]
	if col==2:
		var reflex:=.47*mirror*j.x-.024*j.y
		if role in [1,8]: reflex*=.38
		for bone in [HAND,OFF]:
			if not arms[bone]: continue
			var arm:Array=arms[bone]
			var guard:=J.hinge(joints[bone][0],reflex)
			for i in 3: arm[i]=guard*arm[i]
	return [recoil*pose[0],recoil*pose[1]*J.hinge(Vector2(49,33),mirror*j.z),arms]

func draw(v,at:Vector2,mirror:float,tint:Color,m:Vector3,reaction:Vector4,id:int)->Array:
	var transform:=local(at,mirror)
	var dim:=Vector2(mirror,1)*size
	var rect:=Rect2(at-pivot,dim)
	if mirror<0.: rect.position.x=at.x-size.x+pivot.x
	var k:=1.22 if role in [3,4,7,10] else (.78 if role==11 else 1.)
	v.gait.cast(v,tex,rect,src,at,k,tint.a)
	var scale:=size/src.size
	for sole in [Vector2(feet.x,feet.y),Vector2(feet.z,feet.w)]:
		v.gait.contact(v.surface,transform.origin+sole*scale*Vector2(mirror,1),tint.a,k)
	if frame!=Engine.get_process_frames():
		frame=Engine.get_process_frames()
		frame_poses.clear()
	var cached:Array=frame_poses.get(m,[]) if reaction==Vector4.ZERO else []
	if not cached:
		var pose:=motion(m,0.)
		if reaction!=Vector4.ZERO: pose=brace(pose,mirror,reaction)
		cached=[skin_pose(pose[0],pose[1],pose[2]),pose]
		if reaction==Vector4.ZERO: frame_poses[m]=cached
	var points:PackedVector2Array=transform*cached[0]
	v.gait.reactions.remember(id,v.g.tick,at,[tex,indices,uvs,points,self,cached[1],transform])
	RenderingServer.canvas_item_add_triangle_array(v.surface.get_canvas_item(),indices,points,PackedColorArray([tint]),uvs,PackedInt32Array(),PackedFloat32Array(),tex.get_rid())
	return cached[1]
