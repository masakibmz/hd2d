shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame : hint_screen_texture,filter_linear_mipmap;
uniform float edge=.32;
uniform float afternoon=1.;
uniform float contrast=1.036;
uniform float color_rich=1.03;
uniform float lift=0.;
uniform float grain_amount=.014;
uniform vec3 tint=vec3(1.);
uniform float tilt=0.;
uniform float focus_y=.5;
uniform vec3 still_air=vec3(0.); // seal shadows, overcast, shatter flash
float hash(vec2 p){
  return fract(52.982*fract(dot(p,vec2(.06711056,.00583715))));
}
void fragment(){
    vec2 uv=SCREEN_UV;
    // Reuse the colour pyramid for an inexpensive focus band below the UI.
    float level=tilt*smoothstep(.16,.51,abs(uv.y-focus_y));
    vec3 col=textureLod(frame,uv,level).rgb;
    vec2 d=(uv-.5)*vec2(1.27,1.);
    float wear=smoothstep(.18,.86,length(d));
    col=mix(vec3(dot(col,vec3(.299,.587,.114))),col,color_rich);
    col=((col-.38)*contrast+.38+lift)*tint;
    float y=dot(col,vec3(.284,.614,.102));
    vec3 toe=mix(vec3(.017,.026,.032),vec3(.026,.032,.029),afternoon);
    col+=toe*(1.-smoothstep(.0,.331,y));
    vec3 light_leak=vec3(1.,.879,.639);
    float shaft=exp(-dot((uv-vec2(.687,-.017))*vec2(1.39,2.72),(uv-vec2(.687,-.017))*vec2(1.39,2.72)));
    col=mix(col,light_leak,afternoon*(.009+.053*shaft)*smoothstep(.07,.44,y));
    // Rounded shoulder above sunlit plaster. Preserve chroma below it.
    vec3 bright=max(vec3(0.),col-.753);
    col=min(col,vec3(.753))+bright/(1.+.961*bright);
    col*=1.-wear*wear*edge;
    // Compress low values while preserving bright blades and attack tells.
    float ink=still_air.x*(.29+.23*wear)*(1.-smoothstep(.22,.73,y));
    col*=vec3(1.)-ink*vec3(1.08,.95,.82);
    col+=vec3(.006,.009,.014)*(1.-col)*.82;
    col+=(hash(FRAGCOORD.xy)-.5)*grain_amount;
    float dim=still_air.y*(1.-smoothstep(.39,.96,y));
    col=mix(col*(1.-dim),vec3(1.),still_air.z);
    COLOR=vec4(col,1.);
}

