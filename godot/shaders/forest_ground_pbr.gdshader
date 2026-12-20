shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform float tiling = 0.42;
uniform float roughness_value = 0.94;
varying vec3 world_pos;
float hash(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise2(vec2 p){
 vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
float fbm(vec2 p){
 float v=0.0,a=0.5;
 for(int i=0;i<5;i++){v+=noise2(p)*a;p*=2.03;a*=0.5;}
 return v;
}
void vertex(){ world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
 vec2 p=world_pos.xz*tiling;
 float broad=fbm(p*0.22);
 float grain=fbm(p*2.7);
 float pebbles=smoothstep(0.66,0.88,noise2(floor(p*8.0)));
 float damp=fbm(p*0.7+13.0);
 vec3 soil=mix(vec3(0.105,0.085,0.055),vec3(0.29,0.23,0.15),broad);
 vec3 moss=mix(vec3(0.12,0.17,0.085),vec3(0.32,0.37,0.18),grain);
 float moss_mask=smoothstep(0.42,0.72,fbm(p*0.48+31.0));
 vec3 color=mix(soil,moss,moss_mask*0.56);
 color=mix(color,vec3(0.37,0.34,0.25),pebbles*0.32);
 color*=mix(0.76,1.08,damp);
 ALBEDO=color; ROUGHNESS=roughness_value;
 NORMAL_MAP_DEPTH=0.22;
}