extends RefCounted
## Consecutive minimap discs use the same 64 triangles as draw_circle.
## Write centres in the original visibility/depth order, with fog drawn last.
const CAPACITY:=128
const SIDES:=64
const VERTICES:=SIDES+2
var faces:=PackedInt32Array()
var points:=PackedVector2Array()
var colors:=PackedColorArray()
var circles:={}
var palette:={}

func _init():
	for i in CAPACITY:
		var base:=i*VERTICES
		for j in SIDES:
			faces.append(base)
			faces.append(base+j+1)
			faces.append(base+j+2)

func dot(s:Node2D,center:Vector2,radius:float,color:Color):
	if not circles.has(radius):
		var rim:=PackedVector2Array([Vector2.ZERO])
		for j in SIDES+1: rim.append(Vector2.from_angle(j*TAU/SIDES)*radius)
		circles[radius]=rim
	if not palette.has(color):
		var fill:=PackedColorArray()
		fill.resize(VERTICES)
		fill.fill(color)
		palette[color]=fill
	points.append_array(Transform2D(0.,center)*circles[radius])
	colors.append_array(palette[color])
	if points.size()==CAPACITY*VERTICES: flush(s)

func flush(s:Node2D):
	if points.is_empty(): return
	var count:=points.size()/VERTICES
	var indices:=faces if count==CAPACITY else faces.slice(0,count*SIDES*3)
	RenderingServer.canvas_item_add_triangle_array(s.get_canvas_item(),indices,points,colors)
	points.clear()
	colors.clear()
