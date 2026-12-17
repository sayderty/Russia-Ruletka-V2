extends Control
# A sliding iron ram, with brass lips above the twenty punch pins.
func _draw():
	for x in [203,514]:
		for i in 44:
			var v=.25+.64*exp(-pow((i-12.)/10.,2))
			draw_line(Vector2(x+i,-450),Vector2(x+i,22),Color("c4aa7f")*Color(v,v,v,1),1)
		for j in 17:
			draw_rect(Rect2(x-2,-j*19,48,7),Color("232624"))
			draw_rect(Rect2(x-2,-j*19,48,2),Color("907240"))
	draw_rect(Rect2(7,25,726,125),Color("070e10"))
	for i in 120:
		var v=.2+.63*exp(-pow((i-19.)/21.,2))
		draw_rect(Rect2(9,24+i,722,1),Color("465452")*Color(v,v,v,1))
	for y in [20,134]:
		for j in 14:
			var v=.33+.73*exp(-pow((j-4.)/3.,2))
			draw_rect(Rect2(0,y+j,740,1),Color("cb994e")*Color(v,v,v,1))
	for x in [38,702]:
		for y in [55,111]:
			draw_circle(Vector2(x,y),11,Color("080e0f"))
			draw_circle(Vector2(x,y-2),9,Color("b78a54"))
			draw_line(Vector2(x-6,y-8),Vector2(x+6,y+4),Color("352413"),3)
	draw_rect(Rect2(66,46,608,74),Color("796540"))
	draw_rect(Rect2(69,49,602,68),Color("152223"))
	for i in 20:
		var x=44+i*32
		draw_rect(Rect2(x,148,10,19),Color("ab874e"))
		draw_rect(Rect2(x+2,148,3,19),Color("f9d690"))
