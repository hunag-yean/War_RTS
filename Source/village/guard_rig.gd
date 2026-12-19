extends Skeleton2D
## Share sampled rigid bone poses between the squad while retaining the world's
## per-sprite painter order. AnimationPlayer tracks live in guard_rig.tscn.
const ART=preload("res://art/folk.png")
const RATE:=40.0
var clips:Dictionary={}
var fronts:Array=[]
var backs:Array=[]

func _ready() -> void:
	var player:AnimationPlayer=$Motion
	for clip in ["watch","stride","swing"]:
		player.play(clip)
		var poses:=[]
		for i in ceili(player.current_animation_length*RATE):
			player.seek(i/RATE,true)
			var pose:={}
			for j in get_bone_count():
				var bone:=get_bone(j)
				pose[bone.name]=global_transform.affine_inverse()*bone.global_transform*bone.get_skeleton_rest().affine_inverse()
			poses.append(pose)
		clips[clip]=poses
	player.stop()
	# Atlas-space outlines overlap at the shoulder, elbow and greaves.
	part(fronts,"LeftBoot",[423,203,477,210,467,258,460,290,409,290,407,259])
	part(fronts,"RightBoot",[483,215,539,204,557,283,495,291])
	part(fronts,"Arm",[398,134,420,103,446,106,444,143,428,170,392,155])
	part(fronts,"Blade",[337,206,398,146,431,158,426,199,358,296,335,296])
	part(fronts,"Spine",[406,114,439,74,480,57,518,81,551,121,522,178,535,220,491,230,432,217,428,191,445,152,414,141])
	part(fronts,"Crest",[449,73,434,20,574,20,614,50,609,113,550,101,489,74])
	part(fronts,"Shield",[480,150,511,131,565,111,579,166,553,236,501,218])
	part(backs,"RightBoot",[402,523,452,511,449,604,389,605])
	part(backs,"LeftBoot",[467,518,511,517,523,595,466,596])
	part(backs,"Arm",[492,414,522,424,543,467,511,479,493,457])
	part(backs,"Blade",[504,462,533,452,577,505,582,570,557,564,506,501])
	part(backs,"Spine",[390,410,433,373,472,362,531,420,511,452,491,455,523,512,504,539,459,549,401,539,418,466,393,444])
	part(backs,"Crest",[429,376,430,327,536,326,581,387,572,447,505,430,478,393])
	part(backs,"Shield",[369,407,420,399,459,439,419,476,379,537,368,519])

func part(parts:Array,joint:StringName,outline:Array) -> void:
	var uv:=PackedVector2Array()
	var mesh:=PackedVector2Array()
	var back:=is_same(parts,backs)
	for i in range(0,outline.size(),2):
		var point:=Vector2(outline[i],outline[i+1])
		uv.append(point/ART.get_size())
		var local:=point-(Vector2(465,597) if back else Vector2(482,285))
		mesh.append(local*Vector2(-.29 if back else .29,.29))
	parts.append([joint,mesh,uv])

func render(canvas:Node2D,p,base:Vector2,tint:Color,clock:float) -> void:
	var back:bool=p.facing.y<0
	var moving:bool=p.prev!=p.at
	var clip:="stride" if moving else "watch"
	var t:float=clock+p.id*.173
	var since:float=clock-p.last_strike*.2
	var until:float=p.wait*.2-clock
	if not moving and since>=0.0 and since<.50:
		clip="swing"
		t=since+.28
	elif not moving and since>=.5 and since<1.0 and until>0 and until<.28:
		clip="swing"
		t=.28-until
	var frames:Array=clips[clip]
	var pose:Dictionary=frames[floori(t*RATE)%frames.size()]
	var facing:=Transform2D(0.0,Vector2(-1 if p.facing.x>0 else 1,1),0,base)
	var colors:=PackedColorArray([tint])
	for piece in (backs if back else fronts):
		var xf:Transform2D=facing*pose[piece[0]]
		canvas.draw_polygon(xf*piece[1],colors,piece[2],ART)
