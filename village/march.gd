extends RefCounted
## A stride takes one walking simulation tick. The loaded foot stays over the
## same world point from heel strike to toe off, regardless of render fps.
## Hem profiles run left to right in the local pixel coordinates of each pose.
## Keep blades, staffs and tabards in front of the articulated legs.
const Rig=preload("res://walk_rig.gd")
const HEMS={
	"guard":[[0,309,66,309,110,216,158,235,175,250,208,224,254,250,324,250],
	[0,314,80,314,121,218,165,228,191,248,210,226,320,247],
	[0,242,121,242,135,235,145,218,211,308,221,306,158,210,183,216,206,237,222,213,280,213],
	[0,249,81,249,119,245,169,231,189,214,259,302,271,297,208,204,324,217],
	[0,220,122,215,147,244,178,222,209,216,263,287,322,287]],
	"axe":[[0,238,31,238,70,178,113,166,140,216,155,215,168,170,230,170],
	[0,244,49,244,100,184,121,164,156,206,177,158,244,156],
	[0,173,84,178,109,194,149,190,141,209,121,219,179,243,205,224,237,191],
	[0,173,56,173,116,194,148,183,156,229,240,229],
	[0,174,102,174,129,205,150,174,180,174,217,236,243,230]],
	"worker":[[0,213,65,213,88,177,145,187,196,172,243,178],
	[0,216,85,216,103,187,172,175,241,175],
	[0,174,93,178,111,185,133,194,119,202,151,220,235,222],
	[0,170,69,164,101,188,156,170,177,206,240,214],[0,175,123,176,241,174]],
	"peon":[[0,215,66,215,85,180,127,187,203,164,241,167],
	[0,220,73,220,99,169,146,175,188,156,240,156],
	[0,184,88,192,108,184,135,194,110,212,160,235,235,200],
	[0,158,100,174,140,179,148,226,240,226],[0,168,60,168,128,179,172,167,185,216,235,216]],
	"bow":[[0,182,61,183,113,172,171,187,217,147],
	[0,200,56,200,88,171,142,179,248,143],
	[0,192,55,222,86,166,118,183,129,159,135,180,148,161,215,147],
	[0,169,90,224,114,192,176,173,243,179],[0,190,92,193,136,214,175,170,245,181]],
	"hunt":[[0,170,90,171,125,208,141,202,158,173,192,205,240,216],
	[0,175,95,170,129,189,155,168,230,177],
	[0,191,57,192,79,171,108,183,121,200,148,184,173,163,240,166],
	[0,199,80,203,124,180,238,190],[0,175,95,171,128,194,161,180,235,180]],
	"pike":[[0,247,91,247,96,175,135,198,163,183,238,187],
	[0,243,108,243,111,173,153,191,177,168,238,170],
	[0,184,78,192,92,166,122,169,122,237,140,237,147,162,235,164],
	[0,176,67,198,104,183,133,175,132,241,150,243,154,168,239,176],[0,178,105,184,147,190,187,178,189,235,241,237]],
	"fang":[[0,244,83,244,86,177,132,214,155,172,236,163],
	[0,241,81,243,76,174,141,193,158,164,240,164],
	[0,180,94,178,119,165,126,241,149,241,158,164,240,168],
	[0,170,107,190,129,173,134,243,161,243,171,170,238,179],[0,180,125,196,154,177,153,237,231,236]],
	"cleric":[[0,241,98,241,98,209,168,231,210,206,235,195],
	[0,239,88,239,90,210,160,228,225,212],
	[0,228,92,228,107,244,116,220,140,222,170,208,231,207],
	[0,228,116,228,141,215,145,242,237,242],[0,202,116,236,155,220,200,213,218,237,243,237]],
	"caster":[[0,240,97,240,97,211,157,224,236,198],
	[0,242,107,242,107,216,134,225,157,207,222,201],
	[0,222,97,222,113,238,120,219,226,208],[0,219,91,225,131,211,138,244,235,240],[0,209,112,228,237,203]],
	"shaman":[[0,232,95,232,94,188,148,204,197,176,240,172],
	[0,185,86,198,118,225,128,197,160,206,191,178,241,174],
	[0,189,89,187,129,230,196,225,238,165],
	[0,210,74,213,140,168,153,229,242,226],[0,201,70,186,110,216,152,191,192,213,239,202]],
	"warlock":[[0,246,89,246,89,211,150,232,184,190,235,180],
	[0,236,50,236,94,208,146,228,226,191],
	[0,233,75,233,98,247,112,229,224,209],
	[0,231,70,225,128,215,134,246,237,246],[0,228,119,244,182,216,214,239,240,235]],
	"bolt":[[0,185,87,190,124,210,164,186,240,176],[0,182,80,188,123,199,245,175],[0,185,90,191,146,199,239,174],[0,191,106,199,220,177],[0,179,120,204,240,187]],
	"rage":[[0,208,46,208,80,148,130,199,175,147,202,207,238,208],[0,213,36,213,97,144,130,184,164,148,234,199],[0,185,79,186,94,205,111,158,240,183],[0,197,61,178,120,149,153,188,232,204],[0,212,59,212,83,158,128,207,170,150,196,201,231,201]]
}
const SKIN=[["guard","bow","pike","","","cleric","caster","","bolt","rage","","worker"],
	["axe","hunt","fang","","","shaman","warlock","","bolt","rage","","peon"]]

# Shin, front boot, side boot and back boot. Sample only existing painted armor.
const KIT=[
	[Rect2(116,230,29,43),Rect2(104,274,38,30),Rect2(767,277,54,33),Rect2(1363,270,46,32)],
	[Rect2(91,180,23,31),Rect2(75,211,34,31),Rect2(581,215,53,29),Rect2(1051,205,35,31)],
	[Rect2(84,438,31,35),Rect2(68,468,50,29),Rect2(557,961,56,33),Rect2(1136,454,44,35)]
]

static func ground(start:Vector2,delta:Vector2,phase:float,support:bool)->Vector2:
	return start+delta*(.5 if support else 2.*smoothstep(0.,1.,phase)-.5)

static func foot_lift(phase:float)->float:
	return pow(sin(PI*clampf(phase,0.,1.)),2)*7.5

static func limb(s,tex:Texture2D,kit:int,hip:Vector2,sole:Vector2,d:Vector2,k:float,load:bool,f:float,tint:Color):
	var lift:=0. if load else foot_lift(f)*k
	var ankle:=sole-Vector2(0,5.*k+lift)
	var leg:=ankle-hip
	var axis:=leg.normalized()
	var bend:=Vector2(axis.y,-axis.x)
	var reach:=13.6*k
	var flex:=sqrt(maxf(0.,reach*reach-leg.length_squared()*.25))
	var knee:Vector2=hip.lerp(ankle,.47)+bend*d.x*minf(flex,9.*k)
	var size:=k*(1.18 if kit==2 else 1.)
	s.draw_line(hip,knee,Color("201817")*tint,11.2*size,true)
	var tibia:=(ankle-knee).normalized()
	var edge:=Vector2(tibia.y,-tibia.x)*4.7*size
	var top:=knee-tibia*3.5*size
	var base:=ankle+tibia*1.9*size
	var band:Rect2=KIT[kit][0]
	var uv:=PackedVector2Array([band.position,Vector2(band.end.x,band.position.y),band.end,Vector2(band.position.x,band.end.y)])
	for i in 4: uv[i]/=tex.get_size()
	# With the weapon clear of the leg, the upper greave is now visible.
	var thigh:=(knee-hip).normalized().orthogonal()*size*5.1
	s.draw_polygon([hip-thigh,hip+thigh,knee+thigh*.86,knee-thigh*.86],[Color(.78,.75,.72)*tint],uv,tex)
	s.draw_polygon([top-edge,top+edge,base+edge*.83,base-edge*.83],[tint],uv,tex)
	var forward:=absf(d.x)>.2
	var shoe:Rect2=KIT[kit][2 if forward else (1 if d.y>=0 else 3)]
	var length:=(14.7 if forward else 10.8)*size
	var toe:=(1. if d.x>=0 else -1.)
	var pitch:=(0. if load or not forward else .45*sin(f*TAU)*sin(f*PI)*toe)
	var shift:=Vector2(toe*length*.15 if forward else 0.,1.4*size)
	var r:=Rect2(ankle+shift-Vector2(length*.5,4.15*size),Vector2(length,8.3*size))
	var src:=PackedVector2Array([shoe.position,Vector2(shoe.end.x,shoe.position.y),shoe.end,Vector2(shoe.position.x,shoe.end.y)])
	var dst:=PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])
	for i in 4:
		src[i]/=tex.get_size()
		dst[i]=ankle+(dst[i]-ankle).rotated(pitch)
	if toe<0.: src=PackedVector2Array([src[1],src[0],src[3],src[2]])
	s.draw_polygon(dst,[tint],src,tex)

static func outline(skin:String,col:int,size:Vector2)->PackedVector2Array:
	var mask:Array=HEMS[skin][col]
	var verts:=PackedVector2Array([Vector2.ZERO,Vector2(size.x,0)])
	if mask[-2]<size.x: verts.append(Vector2(size.x,minf(size.y,mask.back())))
	for i in range(mask.size()-2,-1,-2):
		verts.append(Vector2(mask[i],mask[i+1]).clamp(Vector2.ZERO,size))
	return verts

static func walk(v,p,at:Vector2,tint:Color)->bool:
	var role:int=11 if p.kind==v.WORKER else p.variant
	var army:=int(p.red!=v.g.rules.clan)
	var skin:String=SKIN[army][role]
	if not skin: return false
	var heading:Vector2i=v.gait.stride(v,p)
	var delta:Vector2=Vector2(heading)*v.CELL
	var start:Vector2=v.loc(p.at-heading)
	var d:=delta.normalized()
	var f:float=v.gait.phase(v,p)
	var beat:int=v.g.tick/2 if v.gait.halves.has(p.id) else v.g.tick
	var step:=posmod(beat+p.id,2)
	var left:=d.x<0
	var col:int=v.Actions.Motion.direction_column(heading)
	var src:Rect2=v.Ranks.region(army,role,col)
	var tex:Texture2D=v.Ranks.sheet(v.Ranks.SETS[army][role])
	var height:float=v.Ranks.HEIGHT[role]
	var scale:=height/src.size.y
	var foot:=Vector2(src.size.x*.5,src.size.y*.96)
	if skin=="guard":
		tex=v.Royal.TROOP
		src=Rect2(v.Royal.X[col],0,v.Royal.X[col+1]-v.Royal.X[col],324)
		scale=.258
		foot=v.Royal.FEET[0][col]-src.position
	var k:=height/77.
	var kit:=2 if army else (0 if role in [0,2,8] else 1)
	var leather:Texture2D=[v.Royal.TROOP,v.Ranks.RANKS,v.Ranks.FANG][kit]
	var flank:=Vector2(-d.y*7.4,d.x*3.3)*k
	# Knee compression follows contact, opposite shoulder follows the loaded hip.
	var load:bool=role==11 and p.cargo>0
	var bob:=pow(sin(f*PI),2.)*(1.85 if load else 2.65)*k
	var roll:=cos(PI*(f+step))
	var swaying:=Vector2(-1.35*d.y*roll,1.7*k-bob+(.85 if load else 0.))
	var hip:=at+Vector2(0,-24.5*k)+swaying
	var dir:=-1. if left else 1.
	var offset:=Vector2(foot.x if not left else src.size.x-foot.x,foot.y)*scale
	var rect:=Rect2(at-offset+swaying,src.size*scale*Vector2(dir,1.))
	v.gait.cast(v,tex,rect,src,at,k)
	for i in 2:
		var planted:=i==step
		var side:=flank*(2*i-1)
		var sole:=ground(start,delta,f,planted)+side
		var lift:=0. if planted else foot_lift(f)
		v.gait.contact(v.surface,sole,1.-.11*lift,k)
	# Keep the hip joint tucked behind the belt when the stride opens.
	v.surface.draw_circle(hip-Vector2(0,k*2),8.8*k,Color("33251e")*tint,true,-1.,true)
	var legs:=[]
	for j in 2:
		var i:=j if d.x>=0 else 1-j
		var planted:=i==step
		var side:=flank*(2*i-1)
		var sole:=ground(start,delta,f,planted)+side
		legs.append([hip+side*.78,sole,planted])
		limb(v.surface,leather,kit,hip+side*.78,sole,d,k,planted,f,tint*(Color(.72,.7,.68) if not j else Color.WHITE))
	var rigs:Dictionary=v.gait.walk_rigs
	var key:=col+5*(role+army*12)
	if not rigs.has(key): rigs[key]=Rig.new(skin,col,outline(skin,col,src.size),src,tex.get_size())
	var rig:Rig=rigs[key]
	var mesh:=rig.draw(v,tex,src,hip,foot,scale,k,PI*(f+step),d,dir,load,v.gait.reactions.response(v,p),tint)
	mesh.append_array([null,[legs,d,kit,k,f,leather]])
	v.gait.reactions.remember(p.id,v.g.tick,at,mesh)
	if load:
		var lag:=Vector2(-1.35*d.x*sin(TAU*f),1.45*sin(TAU*f-.75))
		v.Ranks.goods(v,p,at+swaying+lag,d)
	return true
