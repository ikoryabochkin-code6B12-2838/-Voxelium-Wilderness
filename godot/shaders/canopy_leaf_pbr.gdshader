shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
uniform vec4 leaf_tint : source_color = vec4(0.24,0.39,0.19,1.0);
uniform float wind_strength = 0.035;
varying vec3 world_pos;
varying vec2 leaf_uv;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void vertex(){
 world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 leaf_uv=UV;
 float sway=sin(TIME*1.7+world_pos.x*0.7+world_pos.z*0.5+VERTEX.y*2.0);
 VERTEX.x+=sway*wind_strength*max(VERTEX.y,0.0);
}
void fragment(){
 float vein=exp(-abs(leaf_uv.x-0.5)*42.0);
 float side_veins=sin(leaf_uv.y*62.0+abs(leaf_uv.x-0.5)*35.0);
 float mottling=noise2(leaf_uv*vec2(48.0,75.0));
 float edge= smoothstep(0.0,0.12,min(min(leaf_uv.x,1.0-leaf_uv.x),min(leaf_uv.y,1.0-leaf_uv.y)));
 vec3 color=leaf_tint.rgb*(0.78+0.28*mottling+0.12*vein+0.035*side_veins);
 ALBEDO=color;
 ROUGHNESS=0.83;
}