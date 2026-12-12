shader_type canvas_item;

instance uniform float rotation;

void fragment() {
	float rad = (rotation + 20.) * PI / 180.;
	vec2 centre = vec2(.5, .5);
	vec2 normalised = UV - centre;
	vec2 rotated = vec2(
		normalised.x * cos(rad) - normalised.y * sin(rad),
		normalised.y * cos(rad) + normalised.x * sin(rad));
	rotated += centre;
	
	if (rotated.y > .9) {
		COLOR.a = 0.;
	}
}