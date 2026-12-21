extends RefCounted
## Atlas cutouts for the work rig. Coordinates follow the original painted
## poses. Each patch is triangulated once, including the outline around each grip.
const R=preload("res://regiment.gd")
const A=preload("res://action_art.gd")
const PORTERS=preload("res://art/unit_porters.webp")
const TRADE=preload("res://art/tradeMoves.png")
const SCALE=.246
# Five views from south to north, mirrored for the west-facing worker.
# Hip centre, camera-side shoulder, opposite shoulder, coat and head outline.
const FRAMES=[
	[
	[135,148,96,80,180,80, [59,5,215,5,215,57,179,61,172,110,190,157,175,178,140,184,105,178,91,153,105,112,100,62,59,61]],
	[387,148,351,88,424,74, [319,3,464,3,464,50,421,49,420,103,436,149,413,177,374,182,347,173,359,119,350,73,319,58]],
	[617,149,605,88,627,83, [577,5,675,5,675,78,645,92,594,67]],
	[859,151,890,96,833,88, [810,6,926,6,926,66,881,73,865,63,819,59]],
	[1120,151,1155,90,1085,90, [1040,4,1188,4,1190,64,1151,76,1151,118,1165,167,1144,182,1077,175,1088,122,1089,74,1040,60]]],
	[
	[146,148,95,92,191,92, [74,2,222,2,222,71,190,66,179,112,196,151,160,181,144,168,139,189,94,177,103,120,96,71,73,68]],
	[369,148,340,94,417,87, [302,4,465,4,465,63,415,57,406,104,424,150,387,174,354,176,348,155,337,145,353,114,333,88,302,87]],
	[605,150,598,98,632,94, [550,3,705,3,701,114,654,106,610,85,569,73]],
	[858,149,882,100,837,91, [793,1,952,1,952,100,900,96,877,81,818,81,796,74]],
	[1114,151,1158,92,1076,94, [1044,2,1190,2,1191,74,1155,70,1144,122,1164,172,1121,193,1065,175,1083,123,1072,65,1044,71]]]
]
# Save the layers by reference, and flatten only if the worker actually
# falls. No hit-test, save data or extra draw calls depend on this capture.
class Silhouette:
	var layers:=[]
	func remember(part,points:PackedVector2Array):
		layers.append([part.indices,part.uv,points])

	func mesh(sheet:Texture2D,legs:Array)->Array:
		var points:=PackedVector2Array()
		var index:=PackedInt32Array()
		var uv:=PackedVector2Array()
		for layer in layers:
			for id in layer[0]: index.append(id+points.size())
			uv.append_array(layer[1])
			points.append_array(layer[2])
		return [sheet,index,uv,points,null,legs]

class Patch:
	var tex:Texture2D
	var points:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var indices:PackedInt32Array

	func _init(sheet:Texture2D,outline:Array,origin:Vector2,axis:Vector2,span:float):
		tex=sheet
		var ex:=axis.normalized()
		var ey:=Vector2(-ex.y,ex.x)
		for i in range(0,outline.size(),2):
			var p:=Vector2(outline[i],outline[i+1])
			var d:=p-origin
			points.append(Vector2(d.dot(ex),d.dot(ey))*span/axis.length())
			uv.append(p/sheet.get_size())
		indices=Geometry2D.triangulate_polygon(points)
		assert(indices.size()>0)

	func show(s,root:Transform2D,start:Vector2,angle:float,tint:Color,stretch:=Vector2.ONE,skin:Silhouette=null):
		var transform:=root*Transform2D(angle,stretch,0.,start)
		var posed:=transform*points
		if skin: skin.remember(self,posed)
		RenderingServer.canvas_item_add_triangle_array(s.get_canvas_item(),indices,posed,PackedColorArray([tint]),uv,PackedInt32Array(),PackedFloat32Array(),tex.get_rid())

	func segment(s,skin:Silhouette,root:Transform2D,a:Vector2,b:Vector2,tint:Color):
		var axis:=b-a
		show(s,root,a,axis.angle(),tint,Vector2(axis.length()/10.,1.),skin)

# The profile views have a baked-in arm across the whole tunic. Under
# those heads use an intact front/back coat from the same painted worker.
static func coat(shell:Patch,f:int,col:int):
	var rear:=col==3
	var center:float=([1120.,1114.] if rear else [137.,146.])[f]
	var seam:float=149.
	var outline:Array
	if rear:
		outline=[-31,-86,31,-86,31,-42,27,-23,41,18,8,29,-40,22,-29,-23,-31,-48]
	else:
		outline=[-30,-82,23,-83,35,-58,29,-32,45,10,26,24,0,34,-44,24,-30,-31]
	var panel:=PackedVector2Array()
	var uv:=PackedVector2Array()
	for i in range(0,outline.size(),2):
		var point:=Vector2(outline[i],outline[i+1])
		panel.append((point*Vector2(.93 if rear else .80,1.)+Vector2(0,-3))*SCALE)
		uv.append((point+Vector2(center,seam))/shell.tex.get_size())
	var idx:=Geometry2D.triangulate_polygon(panel)
	for i in shell.indices: idx.append(i+panel.size())
	shell.indices=idx
	panel.append_array(shell.points)
	uv.append_array(shell.uv)
	shell.points=panel
	shell.uv=uv

var upper:Patch
var lower:Patch
var fist:Patch
var tools:Array
var cargo:Array
var torso:=[]
var joints:=[]
var army:int

func _init(f:int):
	army=f
	var sheet:=R.sheet(f)
	for col in 5:
		var cell:Array=FRAMES[f][col]
		var waist:=Vector2(cell[0],cell[1])
		joints.append([(Vector2(cell[2],cell[3])-waist)*SCALE,(Vector2(cell[4],cell[5])-waist)*SCALE])
		torso.append(Patch.new(sheet,cell[6],waist,Vector2.RIGHT,SCALE))
		if col in [2,3]: coat(torso.back(),f,col)
	# The same clothing and gloves are used on both arms. The far hand is
	# shaded separately, with the fingers layered over the wooden shaft.
	if f==0:
		upper=Patch.new(sheet,[591,90,602,80,618,80,632,90,637,106,624,122,626,133,613,129,593,125,584,130,583,116,589,110],Vector2(613,95),Vector2(-10,28),8.5)
		lower=Patch.new(sheet,[590,127,598,124,611,127,618,132,613,154,615,164,598,169,592,156],Vector2(604,131),Vector2(0,30),9.45)
		fist=Patch.new(sheet,[599,151,609,151,616,155,616,166,611,177,603,179,593,174,592,164],Vector2(604,165),Vector2(1,.35),.287)
	else:
		upper=Patch.new(sheet,[578,95,588,85,606,79,627,92,635,106,622,127,614,140,588,138,581,126],Vector2(606,100),Vector2(-7,35),9.2)
		lower=Patch.new(sheet,[585,129,602,126,612,133,617,155,610,176,581,170,582,155,579,140],Vector2(599,136),Vector2(0,33),9.5)
		fist=Patch.new(sheet,[585,162,602,159,616,166,618,174,612,187,602,190,586,186,581,178],Vector2(599,175),Vector2(1,.25),.258)
	var axe:=Patch.new(A.LABOUR,[1199,553,1223,567,1199,614,1160,585,1183,580,1191,573],Vector2(1204,569),Vector2(1,.57),.222)
	if f:
		axe=Patch.new(sheet,[646,169,668,173,659,232,608,210,631,201,643,188],Vector2(652,182),Vector2(1,.25),.255)
	var pick:=Patch.new(A.LABOUR,[1185,823,1204,839,1215,864,1219,892,1210,907,1194,921,1173,918,1195,895,1192,883,1199,874,1195,845],Vector2(1203,888),Vector2(1,.58),.25)
	var hammer:=Patch.new(A.LABOUR,[1165,1145,1181,1142,1206,1153,1191,1209,1175,1207,1152,1196],Vector2(1176,1176),Vector2(1,.34),.227)
	tools=[pick,axe,hammer]
	# Use the separate porter and log-carrying poses as material for both
	# factions. The original hats and hands are outside these silhouettes.
	var logs:=Patch.new(TRADE,[1090,1075,1093,1054,1100,1038,1135,1040,1150,1036,1194,1048,1206,1066,1201,1096,1193,1113,1147,1109,1124,1101,1106,1096],Vector2(1150,1074),Vector2.RIGHT,.272)
	# Curve the far rim around the hat which originally covered the bag.
	var bag:=Patch.new(PORTERS,[704,535,701,510,718,492,723,482,751,466,778,469,790,480,775,490,767,504,764,517,750,540,739,550,711,556],Vector2(744,510),Vector2.RIGHT,.286)
	bag.points[7]=Vector2(13.,-5.)
	bag.points[8]=Vector2(11.,1.)
	bag.points[9]=Vector2(9.,6.)
	bag.points[10]=Vector2(4.,11.)
	bag.indices=Geometry2D.triangulate_polygon(bag.points)
	cargo=[bag,logs]
