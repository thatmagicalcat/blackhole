struct Uniforms {
    resolution: vec2<f32>,
    time: f32,
};

@group(0) @binding(0)
var<uniform> uniforms: Uniforms;

@group(1) @binding(0)
var t_hdri: texture_2d<f32>;

@group(1) @binding(1)
var s_hdri: sampler;

const PI: f32 = 3.1415926535;
const MASS: f32 = 8.0;
const EVENT_HORIZON_RADIUS: f32 = 20.0;
const MAX_STEPS: i32 = 1000;
const MAX_DIST: f32 = 1000.0;
const STEP_SIZE: f32 = 0.5;
const CAMERA_POS: vec3<f32> = vec3(0.0, 20.0, -150.0);

const VERTICES = array<vec2<f32>, 4>(
    vec2<f32>(-1.0,  1.0), // top left
    vec2<f32>(-1.0, -1.0), // bottomjleft
    vec2<f32>( 1.0,  1.0), // top right
    vec2<f32>( 1.0, -1.0), // bottom right
);

@vertex
fn vs_main(@builtin(vertex_index) vertex_index: u32) -> @builtin(position) vec4<f32> {
    return vec4<f32>(VERTICES[vertex_index], 0.0, 1.0);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4<f32>) -> @location(0) vec4<f32> {
    let aspect_ratio = uniforms.resolution.x / uniforms.resolution.y;
    let uv = (frag_coord.xy / uniforms.resolution.xy - 0.5) * 2.0;

    let black_hole_pos = vec3(sin(uniforms.time * 0.5) * 30.0, cos(uniforms.time * 0.5) * 10.0, 0.0);

    let initial_ray_dir = normalize(vec3(uv.x * aspect_ratio, -uv.y, 1.5));
    let final_dir = trace_ray(initial_ray_dir, CAMERA_POS, black_hole_pos);

    var final_color = vec3(0.0);
    if (length(final_dir) > 0.0) {
        let tex_uv = dir_to_uv(final_dir);
        final_color = textureSample(t_hdri, s_hdri, tex_uv).rgb;
    }

    // return vec4(tonemap(final_color), 1.0);
    return vec4(final_color, 1.0);
}

fn dir_to_uv(dir: vec3<f32>) -> vec2<f32> {
    let theta = atan2(-dir.z, dir.x) + PI;
    let phi = acos(-dir.y);
    let u = theta / (2.0 * PI);
    let v = phi / PI;
    return vec2(u, v);
}

fn trace_ray(initial_ray_dir: vec3<f32>, camera_pos: vec3<f32>, black_hole_pos: vec3<f32>) -> vec3<f32> {
    var current_pos = camera_pos;
    var current_dir = initial_ray_dir;

    for (var i = 0; i < MAX_STEPS; i = i + 1) {
        let dist_to_bh = distance(current_pos, black_hole_pos);

        if (dist_to_bh < EVENT_HORIZON_RADIUS) {
            return vec3(0.0); // captured
        }

        if (dist_to_bh > MAX_DIST) {
            return current_dir; // escaped
        }

        let vec_to_bh = black_hole_pos - current_pos;
        let dist_sq = dot(vec_to_bh, vec_to_bh);
        let gravity_force = normalize(vec_to_bh) * (MASS / dist_sq);

        current_dir = normalize(current_dir + gravity_force * STEP_SIZE);
        current_pos = current_pos + current_dir * STEP_SIZE;
    }

    return current_dir;
}

fn tonemap(color: vec3<f32>) -> vec3<f32> {
    let mapped = color / (vec3(1.0) + color);
    return pow(mapped, vec3(1.0 / 2.2));
}

