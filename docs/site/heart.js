// The heart of the app in 3D, drawn with WebGL. It needs no library: the outline is the one that
// BeatingHeart.swift draws, and the front gets rounder ring by ring towards the middle.

/**
 * Prepares a heart on a canvas. Returns a function that draws it in one pose, with angles in
 * radians, a size for every axis, and `light` from inside, 0 to 1. A browser without WebGL gets
 * the flat heart of the app.
 */
function makeHeart(canvas) {
  "use strict";
  const gl = canvas.getContext("webgl", { antialias: true, premultipliedAlpha: true });
  if (!gl) return flatHeart(canvas);

  // One half of the outline, from the tip to the notch: three curves, each with its number of points.
  const curves = [[0, 13, 4, 9, 14, 3, 14, -5, 44], [14, -5, 14, -10, 10, -13, 6.5, -13, 22], [6.5, -13, 3.5, -13, 1, -11, 0, -8.5, 14]];
  const half = curves.flatMap(([x0, y0, x1, y1, x2, y2, x3, y3, count]) => Array.from({ length: count }, (_, i) => {
    const t = i / count, u = 1 - t, along = (a, b, c, d) => u * u * u * a + 3 * u * u * t * b + 3 * u * t * t * c + t * t * t * d;
    return [along(x0, x1, x2, x3) / 14, -along(y0, y1, y2, y3) / 14 - 0.06];
  }));
  let ring = [...half, [0, 8.5 / 14 - 0.06], ...half.slice(1).reverse().map(([x, y]) => [-x, y])];

  // Every ring towards the middle is smaller, higher and smoother, so the notch and the tip fade out.
  const points = ring.length, last = 30, rings = [];
  for (let level = last; level >= 0; level--) {
    const angle = level / last * Math.PI / 2, size = Math.sin(angle) ** 0.96, height = 0.64 * Math.cos(angle) ** 0.9;
    rings[level] = ring.map(([x, y]) => [x * size, y * size, height]);
    for (let pass = 0; pass < 2 + (last - level) * 0.7; pass++) {
      ring = ring.map(([x, y], i) => {
        const next = ring[(i + 1) % points], previous = ring[(i + points - 1) % points];
        return [(next[0] + 2 * x + previous[0]) / 4, (next[1] + 2 * y + previous[1]) / 4];
      });
    }
  }

  const positions = [], normals = [], triangles = [];
  for (const side of [1, -1]) {
    const first = positions.length / 3;
    for (let level = 0; level <= last; level++) for (let i = 0; i < points; i++) {
      const [x, y, z] = rings[level][i], here = rings[level];
      const along = here[(i + 1) % points].map((value, k) => value - here[(i + points - 1) % points][k]);
      const out = level === last ? [0, 0, -1] : rings[level + 1][i].map((value, k) => value - rings[Math.max(level - 1, 0)][i][k]);
      const normal = level ? [
        out[1] * along[2] - out[2] * along[1], out[2] * along[0] - out[0] * along[2], out[0] * along[1] - out[1] * along[0],
      ] : [0, 0, 1];
      const length = Math.hypot(...normal) || 1;
      positions.push(x, y, z * side);
      normals.push(normal[0] / length, normal[1] / length, normal[2] / length * side);
      if (level < last) {
        const a = first + level * points + i, b = first + level * points + (i + 1) % points;
        triangles.push(a, a + points, b, b, a + points, b + points);
      }
    }
  }

  const program = gl.createProgram();
  for (const [type, text] of [[gl.VERTEX_SHADER, `
    attribute vec3 position, normal;
    uniform mat3 turn;
    uniform vec3 size;
    varying vec3 at, facing;
    void main() {
      at = turn * (position * size);
      facing = turn * (normal / size);
      gl_Position = vec4(at.xy * .74, -at.z * .3, 1. - at.z * .1);
    }`], [gl.FRAGMENT_SHADER, `
    precision highp float;
    varying vec3 at, facing;
    uniform float light;
    // A window in the room. Its reflection makes the heart look polished.
    float window(vec3 ray, vec3 place, vec2 size, float blur) {
      vec3 side = normalize(cross(vec3(0., 1., 0.), place)), up = cross(place, side);
      vec2 off = abs(vec2(dot(ray, side), dot(ray, up))) - size;
      return (1. - smoothstep(-blur, blur, off.x)) * (1. - smoothstep(-blur, blur, off.y)) * step(0., dot(ray, place));
    }
    void main() {
      vec3 normal = normalize(facing), eye = normalize(vec3(-at.xy * .1, 1.)), mirrored = reflect(-eye, normal);
      vec3 floor = vec3(.9, .82, .68), base = vec3(.95, .15, .034), dark = vec3(.44, .022, .012);
      float front = max(dot(normal, eye), 0.);
      float lit = clamp((dot(normal, normalize(vec3(-.5, .85, .62))) + .42) / 1.42, 0., 1.);
      vec3 color = mix(dark, base, smoothstep(0., .8, lit)) * (.52 + .78 * lit);
      color += base * floor * max(-normal.y, 0.) * .55;
      color += vec3(1., .3, .09) * light * (.1 + .55 * pow(front, 2.2));
      vec3 room = mix(floor * .55, vec3(.07, .15, .3), smoothstep(-.25, .3, mirrored.y));
      room += vec3(1., .96, .9) * 13. * window(mirrored, normalize(vec3(-.58, .64, .55)), vec2(.27, .2), .05);
      room += vec3(.8, .9, 1.) * 2.2 * window(mirrored, normalize(vec3(.92, .12, .06)), vec2(.09, .55), .09);
      color += room * (.035 + .965 * pow(1. - front, 5.)) * 1.15;
      color *= (1. + color * .12) / (1. + color * .32);
      gl_FragColor = vec4(pow(color, vec3(1. / 2.2)), 1.);
    }`]]) {
    const shader = gl.createShader(type);
    gl.shaderSource(shader, text);
    gl.compileShader(shader);
    gl.attachShader(program, shader);
  }
  gl.linkProgram(program);
  if (!gl.getProgramParameter(program, gl.LINK_STATUS)) return () => {};
  gl.useProgram(program);

  for (const [name, values] of [["position", positions], ["normal", normals]]) {
    gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
    gl.bufferData(gl.ARRAY_BUFFER, new Float32Array(values), gl.STATIC_DRAW);
    const place = gl.getAttribLocation(program, name);
    gl.enableVertexAttribArray(place);
    gl.vertexAttribPointer(place, 3, gl.FLOAT, false, 0, 0);
  }
  gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, gl.createBuffer());
  gl.bufferData(gl.ELEMENT_ARRAY_BUFFER, new Uint16Array(triangles), gl.STATIC_DRAW);
  gl.enable(gl.DEPTH_TEST);
  const [turn, size, glow] = ["turn", "size", "light"].map(name => gl.getUniformLocation(program, name));

  return ({ yaw = 0, pitch = 0.1, roll = 0, width = 1, height = 1, light = 0 }) => {
    const [cy, sy, cp, sp, cr, sr] = [yaw, pitch, roll].flatMap(angle => [Math.cos(angle), Math.sin(angle)]);
    gl.viewport(0, 0, canvas.width, canvas.height);
    gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT);
    // First roll, then yaw, then pitch. The columns of the matrix are where the three axes end up.
    gl.uniformMatrix3fv(turn, false, [
      cr * cy, sr * cp + cr * sy * sp, sr * sp - cr * sy * cp,
      -sr * cy, cr * cp - sr * sy * sp, cr * sp + sr * sy * cp,
      sy, -cy * sp, cy * cp,
    ]);
    gl.uniform3f(size, width, height, width);
    gl.uniform1f(glow, light);
    gl.drawElements(gl.TRIANGLES, triangles.length, gl.UNSIGNED_SHORT, 0);
  };
}

/** The same heart without WebGL. */
function flatHeart(canvas) {
  const pen = canvas.getContext("2d"), shape = new Path2D(flatHeart.path);
  return ({ roll = 0, width = 1, height = 1 }) => {
    const scale = canvas.width * 0.37 / 14;
    pen.setTransform(1, 0, 0, 1, 0, 0);
    pen.clearRect(0, 0, canvas.width, canvas.height);
    pen.translate(canvas.width / 2, canvas.height / 2);
    pen.rotate(-roll);
    pen.scale(scale * width, scale * height);
    pen.fillStyle = "#e2552a";
    pen.fill(shape);
  };
}
flatHeart.path = "M0 13C-4 9-14 3-14-5C-14-10-10-13-6.5-13C-3.5-13-1-11 0-8.5C1-11 3.5-13 6.5-13C10-13 14-10 14-5C14 3 4 9 0 13Z";
