#include <flutter/runtime_effect.glsl>
precision highp float;

uniform vec2 uSize;
uniform vec2 uOrigin;
uniform vec2 uSky;
uniform vec2 uTouch;
uniform float uPress;
uniform float uPull;
uniform sampler2D uPhoto;
out vec4 fragColor;

// Today uses centered, square landscape photos with BoxFit.cover.
vec3 landscape(vec2 p) {
  vec2 uv = (p + uOrigin - uSky * .5) / max(uSky.x, uSky.y) + .5;
  return texture(uPhoto, clamp(uv, vec2(.002), vec2(.998))).rgb;
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  vec2 uv = p / uSize;
  vec2 c = p - .5 * uSize;
  vec2 q = abs(c) - .5 * uSize + 30.;
  vec2 corner = max(q, vec2(0.));
  float d = max(0., 30. - length(corner) - min(max(q.x,q.y),0.));
  vec2 n = sign(c) * corner / max(length(corner), .001);

  // Rays turn most sharply near the rounded rim, where the sky is
  // drawn into a compressed band. Diffuse the middle to protect type.
  float bevel = 1. - smoothstep(0., 19., d);
  float bend = bevel * bevel;
  vec2 ray = p - .055*c + n * (44. + 5.*uPull) * bend;
  float r = mix(5., .7, bevel);
  vec3 view = .2 * landscape(ray);
  view += .1 * (landscape(ray + vec2(r,0.)) + landscape(ray - vec2(r,0.)));
  view += .1 * (landscape(ray + vec2(0.,r)) + landscape(ray - vec2(0.,r)));
  view += .1 * (landscape(ray + vec2(r,r)) + landscape(ray - vec2(r,r)));
  view += .1 * (landscape(ray + vec2(-r,r)) + landscape(ray - vec2(-r,r)));

  vec3 tint = mix(vec3(.105,.125,.17), vec3(.06,.096,.125), uv.y);
  vec3 body = tint + view * (.34 + .19*bevel);
  body *= 1. - .43*smoothstep(.34,.85,dot(body,vec3(.25,.65,.1)));
  vec3 dawn = landscape(vec2(uSize.x*.65,-64.));
  body += dawn * .115 * (1.-uv.y) * (1.-uv.x);
  body += vec3(.025,.032,.04) * smoothstep(.5,1.,uv.x);

  // A narrow specular rim and a broader, dimmer line of gathered light.
  float a = .15 + .085*uPull + uPress*(uTouch.x/uSize.x-.5)*.24;
  float v = .085 + .06*uPull;
  float hot = exp(-pow(abs((uv.x-a)*5.),2.)) * (1.-uv.y)
            + exp(-pow(abs((uv.x-1.+a)*5.),2.)) * uv.y;
  hot += .75 * (exp(-pow(abs((uv.y-v)*4.),2.)) * (1.-uv.x)
            + exp(-pow(abs((uv.y-1.+v)*4.),2.)) * uv.x);
  float edge = 1.-smoothstep(.35,1.55,d);
  float glint = pow(abs(dot(n,normalize(vec2(.68 + .18*uPull,.80)))),6.);
  vec3 light = mix(vec3(1.,.91,.80), vec3(.78,.89,1.),uv.y);
  float touch = uPress * exp(-length(p-uTouch)/83.);
  body += light * (.12*hot*bevel + .10*glint*bevel + .13*touch);
  body += light * (.16 + .38*hot + .27*glint + .55*touch) * edge;
  body += light * (.035+.085*hot) * exp(-abs(d-3.8)*.69);
  // Keep small captions readable under direct highlights.
  float luma = dot(body, vec3(.2126,.7152,.0722));
  float limit = mix(.292, 1., max(bevel, smoothstep(.58,.87,uv.x)));
  body *= min(1., limit / max(.001, luma));
  float alpha = .84 + .16*bevel;
  fragColor = vec4(clamp(body,0.,1.)*alpha,alpha);
}
