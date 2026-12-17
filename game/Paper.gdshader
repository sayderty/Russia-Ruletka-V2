shader_type canvas_item;
float hash(vec2 p){
 return fract(52.982*fract(dot(p,vec2(.06711056,.00583715))));
}
void fragment(){
 vec2 p=UV*vec2(810.,270.);
 float grain=hash(floor(p));
 float blot=hash(floor(p/3.))*0.035+hash(floor(p*vec2(.03,1.)))*.019;
 vec2 v=min(UV,1.-UV)*vec2(810.,270.);
 float d=min(v.x,v.y);
 vec3 c=mix(vec3(.94,.865,.706),vec3(.67,.46,.24),.32*length(UV-.5)+.6*exp(-d*.13));
 c-=grain*.063+blot;
 COLOR=vec4(c,step(grain*1.6,d));
}
