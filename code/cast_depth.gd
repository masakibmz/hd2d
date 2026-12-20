extends CompositorEffect
# A compact reverse-Z tile is enough for the whole silhouette, even in photo mode.
# Keep the resolved depth on the GPU. The subsequent 2D edge pass runs after lens blur.
const SIDE=192
const KERNEL="""
#version 450
layout(local_size_x=8,local_size_y=8,local_size_z=1) in;
layout(set=0,binding=0) uniform sampler2D depth_source;
layout(rgba8,set=0,binding=1) uniform writeonly image2D occlusion;
layout(push_constant,std430) uniform Mapping {
	vec2 center;
	vec2 right;
	vec2 down;
	vec2 slope;
	vec4 planes;
} m;
void main() {
	ivec2 p=ivec2(gl_GlobalInvocationID.xy);
	vec2 st=(vec2(p)+.5)/vec2(imageSize(occlusion));
	vec2 offset=st-.5;
	float w=1.+dot(m.slope,offset);
	vec2 uv=m.center+(m.right*offset.x+m.down*offset.y)/w;
	float scene=textureLod(depth_source,uv,0.).r;
	float limit=m.planes.x/max(.01,m.planes.z*w-m.planes.w)-m.planes.y;
	float hidden=step(limit,scene);
	imageStore(occlusion,p,vec4(hidden,0.,0.,1.));
}
"""
var rd:RenderingDevice
var program:RID
var pipeline:RID
var sampler:RID
var mask:RID
var guard=Mutex.new()
var data=PackedByteArray()
var ready=false
var attempted=false

func _init():
	effect_callback_type=EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	access_resolved_depth=true
	rd=RenderingServer.get_rendering_device()
func _notification(event):
	if event!=NOTIFICATION_PREDELETE or rd==null:return
	for id in [program,sampler,mask]:
		if id.is_valid():rd.free_rid(id)

func coordinates(p,u,v,tilt,planes):
	var floats=PackedFloat32Array([p.x,p.y,u.x,u.y,v.x,v.y,tilt.x,tilt.y,planes.x,planes.y,planes.z,planes.w])
	guard.lock()
	data=floats.to_byte_array()
	var output=mask if ready else RID()
	guard.unlock()
	return output
func _prepare():
	attempted=true
	var code=RDShaderSource.new()
	code.source_compute=KERNEL
	var bytecode=rd.shader_compile_spirv_from_source(code)
	if bytecode.compile_error_compute!="":return
	program=rd.shader_create_from_spirv(bytecode)
	if not program.is_valid():return
	pipeline=rd.compute_pipeline_create(program)
	var options=RDSamplerState.new()
	options.min_filter=RenderingDevice.SAMPLER_FILTER_NEAREST
	options.mag_filter=RenderingDevice.SAMPLER_FILTER_NEAREST
	sampler=rd.sampler_create(options)
	var fmt=RDTextureFormat.new()
	fmt.width=SIDE
	fmt.height=SIDE
	fmt.format=RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM
	fmt.usage_bits=RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT|RenderingDevice.TEXTURE_USAGE_STORAGE_BIT
	mask=rd.texture_create(fmt,RDTextureView.new())
func _render_callback(phase,render_data):
	if rd==null or phase!=EFFECT_CALLBACK_TYPE_POST_TRANSPARENT:return
	if not attempted:_prepare()
	if not (pipeline.is_valid() and sampler.is_valid() and mask.is_valid()):return
	guard.lock()
	var params=data
	guard.unlock()
	if params.size()!=48:return
	var buffers=render_data.get_render_scene_buffers()
	if not buffers or buffers.get_internal_size().x<1:return
	var source=buffers.get_depth_layer(0)
	if not source.is_valid():return
	var sample=RDUniform.new()
	sample.uniform_type=RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
	sample.binding=0
	sample.add_id(sampler)
	sample.add_id(source)
	var out=RDUniform.new()
	out.uniform_type=RenderingDevice.UNIFORM_TYPE_IMAGE
	out.binding=1
	out.add_id(mask)
	var uniforms=UniformSetCacheRD.get_cache(program,0,[sample,out])
	var cmd=rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(cmd,pipeline)
	rd.compute_list_bind_uniform_set(cmd,uniforms,0)
	rd.compute_list_set_push_constant(cmd,params,params.size())
	rd.compute_list_dispatch(cmd,SIDE/8,SIDE/8,1)
	rd.compute_list_end()
	if not ready:
		guard.lock()
		ready=true
		guard.unlock()

