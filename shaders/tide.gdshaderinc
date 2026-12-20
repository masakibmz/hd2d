// One water datum for buoyancy, ripple centres and falling water.
// wave_phase is packed in code/mooring.gd. The three wavenumbers and
// amplitudes also drive its heave and slope samples in metres.
uniform vec4 wave_phase = vec4(0.0, 1.73, -0.42, 1.);
const vec3 AX = vec3(.832, -2.684, 1.573);
const vec3 AZ = vec3(1.41, .657, -3.136);
const vec3 AMPLITUDE = vec3(.018, .009, .005);
float water_height(vec2 xz) {
    return dot(sin(AX*xz.x + AZ*xz.y + wave_phase.xyz),AMPLITUDE)*wave_phase.w;
}
float grain_seed(vec2 p) {
    vec3 x=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
    x+=dot(x,x.yzx+33.33);
    return fract((x.x+x.y)*x.z);
}
// The rising bead and the bright ring use the same cycle index and cell.
// A new offset each cycle keeps the rain from drumming on a fixed grid.
const float CELLS_PER_METRE=2.247;
vec3 rain_clock(vec2 cell, float t) {
    float rate=.799+.866*grain_seed(cell+2.61);
    float turns=t*rate+grain_seed(cell)*29.781;
    return vec3(fract(turns),mod(floor(turns),127.),rate);
}
vec3 rain_at(vec2 cell, float turn) {
    vec2 q=cell+mod(turn,127.)*vec2(.9913,.73171);
    vec2 p=.32+.36*vec2(grain_seed(q+1.2),grain_seed(q-4.61));
    return vec3(p,grain_seed(q-1.78));
}
