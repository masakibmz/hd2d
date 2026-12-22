// This is a sparse, lossless patch, not a second character sheet.
// One 16-pixel tile index per occupied region; the first 280 rows are
// the lookup table, indexed per weapon and per original source texel.
// 0 alpha keeps the original, 1/4 clears the old steel, 1 draws a new
// pixel. The front sleeve and fingers have already occluded the blade.
uniform sampler2D sockets : filter_nearest, repeat_disable;
uniform int equipment = -1;

vec4 fit_weapon(vec4 original, vec2 uv, ivec2 size, int weapon) {
	if (weapon<0) return original;
	ivec2 pixel=clamp(ivec2(uv*vec2(size)),ivec2(0),size-1);
	ivec2 lookup=pixel/16+ivec2(weapon*(size.x/16),0);
	vec4 address=texelFetch(sockets,lookup,0);
	if(address.a<.5) return original;
	ivec2 tile_at=ivec2(address.rg*255.+.5);
	vec4 patch=texelFetch(sockets,tile_at*16+pixel%16,0);
	if(patch.a<.01) return original;
	if(patch.a<.5) return vec4(0.);
	return vec4(pow(patch.rgb,vec3(2.2)),1.);
}

vec4 fitted(vec4 original, vec2 uv, ivec2 size) {
	return fit_weapon(original,uv,size,equipment);
}
