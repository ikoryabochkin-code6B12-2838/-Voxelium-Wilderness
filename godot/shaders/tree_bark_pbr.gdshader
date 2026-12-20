shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 bark_tint : source_color = vec4(0.48,0.31,0.19,1.0);
uniform float grain_scale = 34.0;
varying vec3 local_pos;
float hash(vec3 p){return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453);}
float noise3(vec3 p){
 vec3 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f);
 float a=mix(hash(i),hash(i+vec3(1,0,0)),f.x);
 float b=mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x);
 float c=mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x);
 float d=mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x);
 return mix(mix(a,b,f.y),mix(c,d,f.y),f.z);
}
void vertex(){local_pos=VERTEX;}
void fragment(){
 vec2 uv=UV;
 float long_grain=noise3(vec3(uv.x*grain_scale,uv.y*5.0,uv.y*2.0));
 float fine=noise3(vec3(uv.x*grain_scale*3.4,uv.y*18.0,2.0));
 float cracks=pow(1.0-abs(sin(uv.x*83.0+long_grain*5.0)),9.0);
 float knots=pow(1.0-abs(sin(uv.x*19.0)*sin(uv.y*11.0)),7.0);
 float variation=long_grain*0.34+fine*0.12-cracks*0.23-knots*0.14;
 vec3 dark=vec3(0.105,0.061,0.034);
 vec3 light=vec3(0.39,0.25,0.14);
 ALBEDO=mix(dark,light,clamp(0.28+variation,0.0,1.0))*bark_tint.rgb*1.35;
 ROUGHNESS=0.96;
}