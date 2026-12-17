extends Control
var clock=0.0
func _process(delta):
	clock+=delta
	queue_redraw()

func _draw():
	for i in 94:
		var x=fposmod(i*569.1+sin(clock*.31+i)*23,1440.)
		var y=fposmod(i*353.7-clock*(4+i%11),810.)
		draw_circle(Vector2(x,y),.6+i%4*.32,Color(1,.86,.53,.13+.12*sin(clock+i)))
