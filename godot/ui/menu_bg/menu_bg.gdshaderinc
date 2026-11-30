// Where a screen pixel lands on the menu backdrop picture. The backdrop and every
// frosted-glass panel use this same mapping, so the glass shows a blurred copy of
// exactly what is behind it (no screen grab, so it stays cheap on phones).
const float MENU_BG_ASPECT = 1800.0 / 825.0;

vec2 menu_bg_uv(vec2 suv, vec2 px, float t) {
	float sa = px.y / px.x;   // screen width / height
	vec2 uv = suv - 0.5;
	if (sa > MENU_BG_ASPECT) uv.y *= MENU_BG_ASPECT / sa; else uv.x *= sa / MENU_BG_ASPECT;
	// a slow, tiny drift so the room feels alive
	uv = uv / 1.045 + vec2(sin(t * 0.07), cos(t * 0.053)) * 0.011;
	return uv + 0.5;
}
