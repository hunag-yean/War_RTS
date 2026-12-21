extends RefCounted
## Articulated walking cutouts. Coordinates are in an unmirrored 100 x 100 frame.
## Build one indexed mesh per painted facing. No clipping or triangulation at draw time.
const Parts=preload("res://walk_parts.gd")
const Pose=preload("res://joint_motion.gd")
enum { BODY, NEAR_ARM, FAR_ARM }
enum { FREE, BRACED, POLE, SHIELD }
var skin:String
var column:int
var pivots:=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var style:=[FREE,FREE,FREE]
var vertices:=PackedVector2Array()
var uvs:=PackedVector2Array()
var indices:=PackedInt32Array()
var bones:=PackedInt32Array()
var blend:=PackedFloat32Array()
var grip:=PackedFloat32Array()
var frame_poses:={}
var last_frame:=-1

func grip_weight(point:Vector2)->float:
	if style[NEAR_ARM]==POLE:
		var marks:Array=Parts.POLES[skin][column]
		var axis:float=lerpf(marks[0],marks[2],clampf((point.y-12.)/80.,0.,1.))
		var width:float=lerpf(marks[3],6.,smoothstep(21.,39.,point.y))
		return 1.-smoothstep(width,width+17.,absf(point.x-axis))
	if style[NEAR_ARM]!=BRACED: return 0.
	var x:=point.x if skin!="hunt" or column!=4 else 100.-point.x
	var center:float=pivots[NEAR_ARM].y
	if skin=="hunt": center+=13.
	var hands:=1.-smoothstep(6.,20.,absf(point.y-center))
	return maxf(hands*smoothstep(16.,44.,x),smoothstep(48.,68.,x))


func _init(name_:String,col:int,outline:PackedVector2Array,src:Rect2,atlas:Vector2):
	skin=name_
	column=col
	var layers:=[[],Parts.main(skin,col),Parts.OFF[skin][col] if Parts.OFF.has(skin) else []]
	if Parts.POLES.has(skin): style[NEAR_ARM]=POLE
	if Parts.BRACED.has(skin): style[NEAR_ARM]=BRACED
	if skin=="guard": style[FAR_ARM]=SHIELD
	var masks:=[PackedVector2Array(),PackedVector2Array(),PackedVector2Array()]
	for j in [NEAR_ARM,FAR_ARM]:
		var line:Array=layers[j]
		if not line: continue
		pivots[j]=Vector2(line[0],line[1])
		for i in range(2,line.size(),2): masks[j].append(Vector2(line[i],line[i+1]))
	if style[NEAR_ARM]==FREE:
		# The raised arm uncovers a strip of coat on the camera side.
		# Use the same soldier's rear armour and belt as the hidden layer.
		var back:=Rect2(Vector2(1295,0),Vector2(324,324)) if skin=="guard" else Rect2(Vector2(1005,src.position.y),Vector2(247,src.size.y))
		var center:float=[53.,52.,49.,49.,49.][col]
		var width:float=[17.,15.,11.,14.,15.][col]
		var seam:=65. if skin in ["rage","axe"] else 69.
		for q in [Vector2(-.76,36),Vector2(.76,36),Vector2(1.,52),Vector2(1.,seam),Vector2(-1.,seam),Vector2(-1.,52)]:
			vertices.append(Vector2(center+q.x*width,q.y))
			uvs.append((back.position+back.size*Vector2(.49+q.x*.112,q.y*.01))/atlas)
			bones.append(BODY)
			grip.append(0.)
			blend.append(1.)
		indices.append_array(PackedInt32Array([0,1,2,0,2,5,5,2,3,5,3,4]))
	var hull:=PackedVector2Array()
	for point in outline: hull.append(point*100./src.size)
	# Split across the collar, shoulder, elbow and belt. Slicing before the
	# cutouts also keeps a grip in front of a tunic from leaving a hole polygon.
	var cuts:=[-1.,17.,26.,34.,43.,52.,62.,73.,101.]
	var pieces:=[[],[],[]]
	for i in cuts.size()-1:
		var strip:=PackedVector2Array([Vector2(-1,cuts[i]),Vector2(101,cuts[i]),Vector2(101,cuts[i+1]),Vector2(-1,cuts[i+1])])
		var torso:Array=Geometry2D.intersect_polygons(hull,strip)
		for j in [NEAR_ARM,FAR_ARM]:
			if masks[j].is_empty(): continue
			var rest:=[]
			for polygon in torso:
				pieces[j].append_array(Geometry2D.intersect_polygons(polygon,masks[j]))
				rest.append_array(Geometry2D.clip_polygons(polygon,masks[j]))
			torso=rest
		if style[NEAR_ARM] in [POLE,BRACED]:
			# Continuous binding across grips and sleeves. Keep the pole straight
			# even when the hand is painted directly over the tunic.
			var cols:=[-1,20,32,42,50,60,70,80,101]
			for poly in torso:
				for x in cols.size()-1:
					var quad:=PackedVector2Array([Vector2(cols[x],-2),Vector2(cols[x+1],-2),Vector2(cols[x+1],102),Vector2(cols[x],102)])
					pieces[BODY].append_array(Geometry2D.intersect_polygons(poly,quad))
		else: pieces[BODY].append_array(torso)
	# Reuse vertices along every shared edge within the same bone.
	for j in [BODY,FAR_ARM,NEAR_ARM]:
		var shared:={}
		for polygon in pieces[j]:
			var tris:=Geometry2D.triangulate_polygon(polygon)
			for index in tris:
				var point:Vector2=polygon[index]
				if not shared.has(point):
					shared[point]=vertices.size()
					vertices.append(point)
					uvs.append((src.position+point*.01*src.size)/atlas)
					bones.append(j)
					grip.append(grip_weight(point))
					blend.append(smoothstep(17.,34.,point.y) if j==BODY else smoothstep(43.,56.,point.y))
				indices.append(shared[point])

# Rotate around a local joint while retaining its location in the parent frame.
static func hinge(joint:Vector2,angle:float,offset:=Vector2.ZERO)->Transform2D:
	return Transform2D(angle,joint+offset-joint.rotated(angle))

func arm(j:int,beat:float,side:float,depth:float,weight:float)->Array:
	var joint:Vector2=pivots[j]
	if joint==Vector2.ZERO: return [Transform2D.IDENTITY,Transform2D.IDENTITY]
	var sign_:=-1. if j==FAR_ARM else 1.
	var reach:=cos(beat-.26)*sign_*weight
	var follow:=cos(beat-.64)*sign_*weight
	var bounce:=sin(beat*2.-.7)
	var lift:=depth*reach
	var upper:Transform2D
	match style[j]:
		POLE:
			upper=hinge(joint,-.058*side*follow+.032*lift,Vector2(2.7*side*reach,-2.1*lift-1.1*bounce))
		BRACED:
			upper=hinge(joint,.081*side*follow-.045*lift,Vector2(2.7*side*reach,-1.6*lift-1.4*bounce))
		SHIELD:
			upper=hinge(joint,-.13*side*reach+.042*lift,Vector2(side*reach,-2.8*lift-.7*bounce))
		_:
			upper=hinge(joint,-.24*side*reach+.074*lift,Vector2(1.6*side*reach,-2.7*lift))
			# The elbow flexes on the forward swing. The fist and weapon
			# remain a rigid pair beyond the elbow, including on the backswing.
			var elbow:=joint+Vector2(-2.,13.)
			var fore:=hinge(elbow,-.102*side*follow-.042*side+.055*lift)
			return [upper,upper*fore]
	return [upper,upper]

func pose(beat:float,dir:Vector2,mirror:float,loaded:bool,impact:float,hit:=Vector4.ZERO)->PackedVector2Array:
	var side:=absf(dir.x)
	var depth:=dir.y
	var weight:=.47 if loaded else (.76 if skin in ["axe","rage"] else 1.)
	# In profile the nearest arm changes when the art is mirrored.
	if mirror<0.: beat+=PI
	var sway:=cos(beat-.18)
	var turn:=sin(beat-.43)
	var bounce:=sin(2.*beat-.25)
	var lean:=(.09 if loaded else .053)*side-.038*side*impact
	var roll:=weight*(depth*.084*sway+side*.043*turn)
	var shift:=Vector2(1.45*weight*side*sway,-.72*bounce)
	shift+=Vector2(mirror*hit.w,hit.y)*1.12
	var trunk:=hinge(Vector2(50,65),lean+roll+mirror*hit.x,shift)
	var neck:=trunk*hinge(Vector2(50,31),-.78*roll-.32*lean+.023*side*bounce+mirror*hit.z,Vector2(-.55*shift.x,.68*bounce))
	var near:=arm(NEAR_ARM,beat,side,depth,weight)
	var far:=arm(FAR_ARM,beat,side,depth,weight)
	var held:Transform2D=trunk*near[0]
	var starts:=[neck,held,trunk*far[0]]
	var ends:=[trunk,trunk*near[1],trunk*far[1]]
	var result:=PackedVector2Array()
	result.resize(vertices.size())
	for i in vertices.size():
		var bone:=bones[i]
		var point:=vertices[i]
		var w:=blend[i]
		var a:Transform2D=starts[bone]
		var b:Transform2D=ends[bone]
		if w<=0.: result[i]=a*point
		elif w>=1.: result[i]=b*point
		else: result[i]=(a*point).lerp(b*point,w)
		if grip[i]>0.: result[i]=result[i].lerp(held*point,grip[i])
		elif bone!=BODY and point.y<48.:
			result[i]=(trunk*point).lerp(result[i],smoothstep(35.,48.,point.y))
	return result

func draw(v,tex:Texture2D,src:Rect2,hip:Vector2,foot:Vector2,scale:float,k:float,beat:float,dir:Vector2,mirror:float,loaded:bool,hit:Vector4,tint:Color)->Array:
	var span:=Vector2(mirror,1.)*scale
	var origin:=hip+Vector2(0,24.5*k)-foot*span
	var local:=Transform2D(0.,src.size*span*.01,0.,origin)
	# Same facing, gait phase and load share a local pose within this draw.
	# An impact is personal and always gets its own pose. No time rounding.
	var frame:=Engine.get_process_frames()
	if last_frame!=frame:
		frame_poses.clear()
		last_frame=frame
	var key:=Vector4(beat,dir.x,dir.y,float(loaded))
	var points:PackedVector2Array
	if hit!=Vector4.ZERO: points=pose(beat,dir,mirror,loaded,0.,hit)
	elif frame_poses.has(key): points=frame_poses[key]
	else:
		points=pose(beat,dir,mirror,loaded,0.)
		frame_poses[key]=points
	points=local*points
	RenderingServer.canvas_item_add_triangle_array(v.surface.get_canvas_item(),indices,points,PackedColorArray([tint]),uvs,PackedInt32Array(),PackedFloat32Array(),tex.get_rid())
	return [tex,indices,uvs,points]
