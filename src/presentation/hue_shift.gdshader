// Recolours only the green parts of a picture (the story name ribbon) to another hue, so a blue, gold or red
// ribbon looks clean. The gold stripes and other colours stay as they are. With `enabled` off it changes nothing.
// Check: in the grey box, forget seen story beats and load level 1: panel 2's ribbon is blue, panel 4's red.
shader_type canvas_item;

uniform bool enabled = false;
uniform float target_hue = 0.0;    // 0..1, the new hue for the green parts
uniform float sat_scale = 1.0;     // multiplies their saturation
uniform float val_scale = 1.0;     // multiplies their brightness
uniform float hue_low = 0.22;      // hues between these count as green (0.33 is pure green)
uniform float hue_high = 0.58;

vec3 rgb_to_hsv(vec3 c) {
	vec4 k = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, k.wz), vec4(c.gb, k.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv_to_rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

void fragment() {
	vec4 col = COLOR;   // the picture's colour (already includes the node's modulate)
	if (enabled) {
		vec3 hsv = rgb_to_hsv(col.rgb);
		// how "green" this pixel is: soft edges so the border between green and gold stays smooth
		float w = smoothstep(hue_low - 0.04, hue_low, hsv.x) * (1.0 - smoothstep(hue_high, hue_high + 0.04, hsv.x));
		w *= smoothstep(0.06, 0.18, hsv.y);
		vec3 shifted = hsv_to_rgb(vec3(target_hue, clamp(hsv.y * sat_scale, 0.0, 1.0), clamp(hsv.z * val_scale, 0.0, 1.0)));
		col.rgb = mix(col.rgb, shifted, w);
	}
	COLOR = col;
}
