extends RefCounted
# Five views from the original Riverwatch atlases. Reflect the three eastern views for west.
const SHEETS=[preload("res://art/silverGuard.webp"),preload("res://art/unit_farmer.webp"),preload("res://art/unit_porters.webp")]
const CUTS=[[[[41, 22, 160, 196, 74], [273, 23, 160, 194, 70], [521, 24, 122, 196, 46], [741, 24, 128, 196, 51], [957, 22, 142, 197, 72]], [[42, 245, 162, 207, 74], [277, 251, 154, 200, 70], [510, 251, 123, 196, 55], [745, 250, 112, 200, 54], [960, 247, 136, 203, 67]], [[45, 474, 143, 203, 64], [284, 481, 138, 192, 66], [518, 484, 114, 186, 55], [753, 483, 117, 191, 51], [963, 479, 133, 196, 65]], [[50, 693, 134, 229, 66], [274, 693, 143, 230, 68], [511, 693, 110, 232, 60], [737, 694, 129, 225, 52], [954, 693, 142, 227, 74]], [[37, 947, 164, 180, 68], [246, 953, 215, 178, 65], [473, 955, 209, 177, 66], [710, 953, 199, 180, 65], [938, 957, 198, 176, 58]], [[22, 1210, 190, 115, 95], [250, 1219, 186, 116, 93], [476, 1228, 190, 107, 95], [705, 1222, 182, 121, 91], [923, 1212, 198, 124, 99]]], [[[47, 24, 153, 201, 70], [269, 27, 159, 202, 66], [502, 22, 132, 209, 52], [725, 19, 144, 212, 62], [944, 21, 167, 210, 78]], [[43, 250, 161, 213, 73], [266, 253, 158, 212, 71], [486, 251, 142, 208, 71], [726, 247, 137, 220, 58], [949, 248, 159, 219, 71]], [[45, 485, 155, 204, 70], [270, 487, 149, 201, 65], [490, 483, 132, 196, 64], [728, 483, 137, 206, 57], [955, 484, 152, 205, 72]], [[35, 694, 136, 239, 72], [266, 692, 129, 247, 60], [500, 689, 100, 250, 45], [723, 689, 117, 250, 58], [952, 698, 137, 239, 66]], [[37, 958, 159, 191, 72], [230, 961, 227, 183, 96], [458, 961, 223, 188, 87], [699, 960, 196, 189, 72], [925, 964, 201, 185, 81]], [[33, 1196, 177, 155, 88], [245, 1209, 203, 142, 120], [464, 1223, 215, 122, 118], [695, 1214, 199, 132, 88], [927, 1213, 200, 133, 92]]], [[[32, 9, 160, 227, 84], [244, 10, 165, 225, 92], [476, 11, 146, 218, 74], [699, 9, 155, 227, 82], [936, 9, 162, 227, 68]], [[31, 240, 158, 220, 85], [245, 239, 173, 220, 92], [476, 241, 153, 214, 76], [700, 240, 145, 220, 80], [938, 240, 162, 220, 63]], [[26, 468, 159, 218, 89], [245, 467, 162, 218, 86], [472, 469, 149, 213, 72], [702, 468, 154, 219, 78], [938, 470, 156, 217, 68]], [[24, 693, 164, 215, 91], [243, 694, 168, 214, 85], [471, 700, 149, 201, 70], [699, 699, 145, 207, 77], [933, 698, 165, 208, 74]], [[24, 913, 157, 255, 84], [249, 910, 147, 259, 73], [484, 908, 120, 262, 55], [712, 909, 130, 259, 66], [933, 913, 141, 257, 71]], [[29, 1185, 168, 186, 81], [239, 1184, 197, 188, 88], [465, 1184, 201, 189, 86], [695, 1185, 186, 188, 82], [928, 1184, 190, 189, 90]]]]
static func troop(v,p,pt:Vector2,tint:Color,fallen:=false):
	var f:float=v.g.tick+v.elapsed/.2
	var time:float=f if fallen else f+p.id*.8
	var h:=posmod(roundi(Vector2(p.facing).angle()*4/PI),8)
	var moving:bool=not fallen and p.at!=p.prev
	var worker:bool=p.kind==v.WORKER
	var k:=1 if worker else 0
	var row:=0
	if fallen: row=5
	elif worker and p.cargo:
		k=2
		row=(0 if p.cargo_kind==v.TREE else 2)+int(moving and int(time*1.6)%2==1)
	elif worker and p.animation>v.g.tick:
		k=2 if p.task=="build" else 1
		row=(4 if k==2 else 3)+int(p.animation-f<1.15)
	elif not worker and f-p.last_strike<2.4: row=3 if f-p.last_strike<.76 else 4
	elif moving: row=[1,0,2,0][int(time*1.6)%4]
	if moving: pt.y-=absf(sin(time*2.5))*2.3
	elif not fallen: pt.y-=sin(time*.7)*.9
	var c:Array=CUTS[k][row][[2,1,0,1,2,3,4,3][h]]
	var scale:=.216 if worker else .314
	var flip:=h in [3,4,5] or (k==0 and row==3 and h==2)
	var dim:=Vector2(c[2],c[3])*scale
	var rect:=Rect2(pt-Vector2(dim.x-c[4]*scale if flip else c[4]*scale,dim.y),dim)
	if flip: rect.size.x*=-1
	v.surface.draw_texture_rect_region(SHEETS[k],rect,Rect2(c[0],c[1],c[2],c[3]),tint)

static func life(v,pt:Vector2,time:float,red:bool,kind:int):
	var c:=Color("cc352a") if red else Color("2977e0")
	var pole:=pt+Vector2(-24,-14)
	var flutter:=sin(time*4.4+pt.x)*3
	var cloth:=PackedVector2Array([pole,pole+Vector2(22,2+flutter),pole+Vector2(16,7+flutter),pole+Vector2(22,13+flutter),pole+Vector2(0,12)])
	v.surface.draw_line(pole+Vector2(0,-3),pole+Vector2(0,25),Color("795232"),2,true)
	v.surface.draw_colored_polygon(cloth,c)
	v.surface.draw_line(pole,pole+Vector2(22,2+flutter),v.GOLD,1.4,true)
	v.surface.draw_circle(pole+Vector2(7,6),2,v.GOLD)
	if kind==v.HALL: return
	for i in 4:
		var s:=fposmod(time*.48+i*.25,1.)
		var center:=pt+Vector2(25+sin(s*3+time*.9)*s*14,14-28*s)
		v.surface.draw_circle(center,4+7*s,Color(.83,.80,.73,.29*(1.-s)))

static func wild(v,pt:Vector2,t:float,seed_id:int):
	var at:=pt+Vector2(40*sin(t+seed_id),16*cos(t*1.2+seed_id)-18)
	var flutter:=2.6+sin(t*18)*2
	for sign_x in [-1,1]:
		var end:=at+Vector2(sign_x*flutter,-2)
		v.surface.draw_line(at,end,Color("643422"),3,true)
		v.surface.draw_line(at,end,Color("ffd25d"),1.8,true)
	if seed_id%3: return
	var sky:=pt+Vector2(fposmod(t*58+seed_id,720)-360,-94+sin(t*.9)*40)
	for i in 3:
		var bird:=sky+Vector2(i*17,i%2*14)
		for sign_x in [-1,1]:
			v.surface.draw_line(bird,bird+Vector2(sign_x*6,-3+sin(t*7+i)*3),Color("202937"),2,true)
