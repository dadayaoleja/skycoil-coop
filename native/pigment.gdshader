shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D atlas : source_color,filter_nearest,repeat_disable;
uniform float struck=0.0;
void fragment(){
 vec3 dye=texture(atlas,UV).rgb;
 vec3 n=normalize(NORMAL);
 float up=(mat3(INV_VIEW_MATRIX)*n).y;
 float rim=smoothstep(0.60,0.88,1.0-abs(dot(n,VIEW)));
 ALBEDO=dye*vec3(0.98,1.0,1.06);
 EMISSION=dye*vec3(0.22,0.19,0.25)+vec3(0.018,0.008,0.024)
   +rim*max(0.0,up+0.3)*vec3(0.29,0.23,0.15)+vec3(0.61,0.36,0.15)*struck;
}
void light(){
 float k=dot(NORMAL,LIGHT);
 float band=0.11+0.42*smoothstep(-0.08,0.06,k)+0.42*smoothstep(0.54,0.64,k);
 DIFFUSE_LIGHT+=ALBEDO*LIGHT_COLOR*ATTENUATION*band*0.32;
}
