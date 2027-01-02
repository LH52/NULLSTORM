// The far color of each sector in direction d. The sky paints it and far scenery fades into it, so both melt together.
#if SECTOR == 0
vec3 haze(vec3 d){
	float side = .5 + .5 * sin(atan(d.x, -d.z) + .5); float y = d.y;
	vec3 hor = mix(vec3(.02, .34, .56), vec3(.52, .03, .40), smoothstep(.25, .95, side)); vec3 c = mix(vec3(.010, .006, .035), vec3(.03, .008, .07), side);
	c += hor * (exp(-abs(y - .03) * 7.) * .55 + exp(-abs(y) * 2.2) * .10);
	c += vec3(.02, .16, .26) * smoothstep(-.1, -1., y) * .55 + vec3(.06, .02, .22) * smoothstep(.25, 1., y) * .25;
	return c * (1. + w_wake * .12) * (1. - w_dark * .85);
}
#elif SECTOR == 1
vec3 haze(vec3 d){
	float g = pow(max(dot(d, normalize(vec3(-.75, .12, -.65))), 0.), 3.);
	return (vec3(.014, .008, .035) + vec3(.55, .28, .07) * g * .38 + vec3(.10, .03, .20) * exp(-abs(d.y + .1) * 2.5) * .5) * (1. + w_wake * .12) * (1. - w_dark * .85);
}
#elif SECTOR == 2
vec3 haze(vec3 d){
	float z = smoothstep(-.2, 1., d.y);
	return (mix(vec3(.010, .015, .020), vec3(.10, .125, .13), z * z) + vec3(.10, .26, .04) * exp(-abs(d.y + .05) * 9.) * .10 + vec3(.05, .16, .02) * smoothstep(-.55, -1., d.y) * .6) * (1. + w_wake * .12) * (1. - w_dark * .85);
}
#elif SECTOR == 3
vec3 haze(vec3 d){
	float g = max(dot(d, normalize(vec3(.25, .22, -1.))), 0.);
	return (vec3(.020, .004, .004) + vec3(.80, .17, .02) * pow(g, 3.) * .40 + vec3(.40, .05, .02) * exp(-abs(d.y) * 4.) * .28) * (1. + w_wake * .12) * (1. - w_dark * .8);
}
#else
vec3 haze(vec3 d){
	return (vec3(.008, .006, .020) + vec3(.16, .10, .38) * exp(-abs(d.y + .05) * 4.) * .28 + vec3(.10, .03, .22) * pow(max(-d.z, 0.), 3.) * .3) * (1. + w_wake * .12) * (1. - w_dark * .85);
}
#endif
// Everything you can NOT stand on goes through this last: darker and paler than the platforms, and no highlight as bright as their rims.
vec3 back(vec3 c){ c = mix(vec3(dot(c, vec3(.3, .55, .15))), c, .86) * .66; float m = max(c.r, max(c.g, c.b)); return c * (m > .24 ? (.24 + (m - .24) * .38) / m : 1.); }
