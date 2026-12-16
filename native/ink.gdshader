shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;
void vertex(){
 vec2 n = vec2((mod(UV2.x,0.5)-0.25)/0.24,(UV2.y-0.5)/0.49);
 vec3 radial = vec3(n,sqrt(max(0.0,1.0-dot(n,n)))*(UV2.x>=0.5?-1.0:1.0));
 vec4 v=MODELVIEW_MATRIX*vec4(VERTEX,1.0);
 float width=clamp(-v.z*0.0021,0.007,0.032);
 v.xyz+=normalize(mat3(MODELVIEW_MATRIX)*radial)*width;
 v.z-=width*0.33;
 POSITION=PROJECTION_MATRIX*v;
}
void fragment(){ALBEDO=vec3(0.052,0.035,0.101);}
