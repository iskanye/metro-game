shader_type canvas_item;
void fragment(){
 vec2 d=UV-0.5;
 float grain=fract(sin(dot(floor(FRAGCOORD.xy)+floor(TIME*12.0),vec2(12.9898,78.233)))*43758.5453);
 COLOR=vec4(0.027,0.018,0.052,0.52*dot(d,d)+grain*0.047);
}
