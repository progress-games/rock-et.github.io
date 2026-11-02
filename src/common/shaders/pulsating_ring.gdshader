shader_type canvas_item;

uniform float progress: hint_range(-1.0, 1.0, 0.01);

void fragment() {
	vec2 centre = vec2(.5, .5);
	float b = (1. - (progress - 0.3) * 5.) * 0.1;
	
	if (distance(UV, centre) > progress + b || distance(UV, centre) < progress) {
		COLOR.a = 0.;
	}
}