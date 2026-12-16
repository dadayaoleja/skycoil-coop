shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform vec3 root_tone:source_color;
uniform vec3 light_tone:source_color;
varying float height_ratio;
varying float phase;
void vertex(){
 vec3 loc=MODEL_MATRIX[3].xyz;
 phase=sin(loc.x*0.87+loc.z*0.33);
 height_ratio=clamp(VERTEX.y,0.0,1.0);
 float gust=sin(dot(loc.xz,vec2(.58,.37))+TIME*2.6)+.45*sin(loc.z*1.8+TIME*4.6);
 VERTEX.x+=height_ratio*height_ratio*(.16+gust*.26);
 VERTEX.z+=gust*.16*height_ratio;
}
void fragment(){
 ALBEDO=mix(root_tone,light_tone,clamp(height_ratio*.91+.1*phase,0.,1.));
 NORMAL=normalize((VIEW_MATRIX*vec4(.08,1.,.13,0.)).xyz);
}
