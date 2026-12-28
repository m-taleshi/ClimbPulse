// Light through a fingertip, seen from the side. The flash sends light into the finger, where it
// scatters. The blood takes some of it, and the rest reaches the camera.

{
  const { animate, approach, begin, blood, clamp, find, makeBeat, mix, palette, still } = Page;
  const canvas = find("light"), button = find("squeeze"), beat = makeBeat(66), any = (low, high) => mix(low, high, Math.random());
  // Where the parts of the phone are, and its surface. The drawing is 760 wide and 600 high.
  const FLASH = 250, CAMERA = 452, SURFACE = 336, SPEED = 105;
  const heart = new Path2D(flatHeart.path);
  let press = 0, goal = 0, isHeld = false, clock = 0, sent = 0, lights = [], trace = [], beats = [], arrived = 0;

  // MARK: Light

  /** The way of a bit of light: a zigzag from the flash to the camera, or to a place where the blood takes it. */
  function send() {
    const isLost = Math.random() < clamp(0.3 + 0.5 * beat.blood * (1 - press) - 0.16 * press, 0, 1);
    const end = isLost ? [any(150, 680), any(178, 312)] : [CAMERA + any(-28, 28), SURFACE + 6], height = isLost ? any(0, 60) : any(36, 142);
    const points = [[FLASH + any(-12, 12), SURFACE]];
    for (let i = 1; i < 8; i++) {
      const share = i / 8, x = mix(points[0][0], end[0], share) + any(-26, 26), y = mix(SURFACE, end[1], share) - height * 4 * share * (1 - share) + any(-26, 26);
      points.push([Math.max(x, 134), clamp(y, 166, SURFACE - 8)]);
    }
    points.push(end);
    let length = 0;
    const lengths = points.map((point, i) => length += i ? Math.hypot(point[0] - points[i - 1][0], point[1] - points[i - 1][1]) : 0);
    lights.push({ points, lengths, length, isLost, way: 0 });
  }

  /** The last stretch of a way, up to where the light is now. */
  function tail({ points, lengths, way }, size) {
    const at = distance => {
      const i = Math.max(lengths.findIndex(length => length >= distance), 1), share = (distance - lengths[i - 1]) / (lengths[i] - lengths[i - 1]);
      return [mix(points[i - 1][0], points[i][0], share), mix(points[i - 1][1], points[i][1], share)];
    };
    const from = Math.max(way - size, 0);
    return [at(from), ...points.filter((_, i) => lengths[i] > from && lengths[i] < way), at(way)];
  }

  // MARK: The finger

  /** Its outline. A pressed finger is flatter, and touches more of the phone. */
  const outline = () => {
    const low = 13 * press, wide = 14 * press;
    return new Path2D(`M1500 258C900 296 ${690 + wide} 326 ${572 + 2 * wide} ${SURFACE}H190C${136 - wide} ${SURFACE} ${108 - wide} 300 ${108 - wide} ${256 + low / 2}C${108 - wide} ${196 + low} 146 ${156 + low} 214 ${142 + low}C330 ${118 + low} 600 ${96 + low / 2} 1500 -20Z`);
  };
  const nail = "M136 194C150 158 196 140 262 129C296 123 322 120 342 118L344 129C290 136 238 145 206 157C174 169 158 184 150 204Z";
  const bones = "M226 214C222 192 246 184 280 188C330 194 396 186 440 176C474 168 492 184 490 206C490 226 474 236 440 231C396 224 330 226 280 234C246 240 230 234 226 214ZM508 200C506 176 526 164 560 168C700 178 900 150 1500 90V190C900 226 700 228 560 230C526 232 510 222 508 200Z";

  // One artery along the finger, with branches down to the skin. The numbers are where it is on the way.
  const branches = [[1500, "M1500 210C900 262 700 254 560 262C440 268 330 278 250 268C196 260 162 240 150 218", 9]];
  for (const [i, x] of [690, 628, 566, 508, 452, 398, 344, 292, 240].entries()) {
    const lean = i % 2 ? -18 : 14;
    branches.push([x, `M${x} 262C${x - 10} 282 ${x + lean} 290 ${x + lean - 4} 312M${x + lean / 2 - 3} 288C${x + lean / 2 - 22} 296 ${x - 30} 300 ${x - 34} 318M${x + lean / 2} 290C${x + lean / 2 + 14} 298 ${x + 22} 304 ${x + 24} 320`, 4.2]);
  }
  const vessels = branches.map(([x, path, width]) => ({ x, width, path: new Path2D(path) }));

  // MARK: Pictures

  function picture(pass) {
    clock += pass;
    press = still.matches ? goal : mix(press, goal, approach(pass, goal ? 0.13 : 0.42));
    if (still.matches) [beat.phase, beat.size, beat.blood] = [0.05, 1, 0.3]; else beat.go(pass);
    const { pen, width, height } = begin(canvas), color = palette(canvas), isNarrow = width < 600;
    const scale = Math.min(height / 600, width / (isNarrow ? 610 : 760)), left = isNarrow ? -88 * scale : Math.max((width - 760 * scale) / 2, 0);
    pen.setTransform(pen.getTransform().scale(scale).translate(left / scale, 0));
    const font = size => `640 ${size / scale}px "Hanken Grotesk", sans-serif`, start = -left / scale, end = start + width / scale;

    // The phone, with the flash and the camera in it.
    const metal = pen.createLinearGradient(0, SURFACE, 0, SURFACE + 66);
    for (const [stop, tone] of [[0, "#fffaf0"], [0.12, "#efe5d1"], [1, "#b9ae99"]]) metal.addColorStop(stop, tone);
    pen.fillStyle = metal;
    pen.fillRect(start, SURFACE, end - start, 66);
    const seen = 1 - 0.55 * beat.blood * (1 - press) + 0.14 * press, glass = pen.createLinearGradient(0, SURFACE, 0, SURFACE + 46);
    glass.addColorStop(0, `rgb(${255 * clamp(seen, 0, 1)}, ${112 * seen}, ${44 * seen})`);
    glass.addColorStop(1, "#1a0508");
    pen.fillStyle = "#101a29";
    pen.beginPath();
    pen.roundRect(CAMERA - 50, SURFACE, 100, 52, [0, 0, 16, 16]);
    pen.roundRect(FLASH - 28, SURFACE, 56, 36, [0, 0, 12, 12]);
    pen.fill();
    pen.fillStyle = glass;
    pen.beginPath();
    pen.roundRect(CAMERA - 40, SURFACE, 80, 43, [0, 0, 26, 26]);
    pen.fill();
    pen.fillStyle = "#fff4d2";
    pen.beginPath();
    pen.roundRect(FLASH - 21, SURFACE, 42, 28, [0, 0, 8, 8]);
    pen.fill();
    pen.fillStyle = "#002448";
    pen.font = font(isNarrow ? 14 : 15);
    pen.textAlign = "left";
    pen.fillText("Flash", FLASH + 38, SURFACE + 38);
    pen.fillText("Camera", CAMERA + 60, SURFACE + 38);

    // The finger glows from the inside, most of all over the flash.
    const skin = outline();
    pen.save();
    pen.clip(skin);
    const glow = pen.createRadialGradient(FLASH + 30, SURFACE - 10, 0, FLASH + 60, SURFACE - 40, 520), dim = 0.16 * beat.blood * (1 - press);
    for (const [stop, tone] of [[0, "#ffd9a0"], [0.06, "#ffab62"], [0.2, "#fb6a28"], [0.4, "#d23a12"], [0.62, "#8d1c10"], [0.85, "#4b0f12"], [1, "#360c11"]]) glow.addColorStop(stop, tone);
    pen.fillStyle = glow;
    pen.fillRect(start, 60, end - start, 300);
    pen.fillStyle = `rgba(60, 0, 8, ${dim})`;
    pen.fillRect(start, 60, end - start, 300);
    pen.fillStyle = "rgba(255, 226, 190, .13)";
    pen.fill(new Path2D(bones));

    // The vessels. A beat reaches the fingertip a little later than the palm.
    pen.lineCap = "round";
    for (const vessel of vessels) {
      const swell = blood((((beat.phase - (700 - Math.min(vessel.x, 700)) / 2600) % 1) + 1) % 1) * (1 - press), open = 1 - 0.94 * press;
      pen.strokeStyle = `rgba(${mix(96, 122, swell)}, ${mix(12, 0, swell)}, ${mix(20, 14, swell)}, ${mix(0.55, 0.95, swell) * mix(1, 0.4, press)})`;
      pen.lineWidth = vessel.width * open * (1 + 1.25 * swell);
      pen.stroke(vessel.path);
    }

    // Light on its way.
    if (still.matches) { if (!lights.length) for (let i = 0; i < 70; i++) { send(); lights[i].way = any(0.2, 0.98) * lights[i].length; } }
    else for (sent += pass * 130; sent > 1; sent -= 1) send();
    pen.globalCompositeOperation = "lighter";
    pen.lineWidth = 2.2;
    for (const light of lights) {
      light.way += still.matches ? 0 : 400 * pass;
      if (light.way >= light.length) continue;
      const fade = light.isLost ? Math.min((light.length - light.way) / 120, 1) : 1, points = tail(light, 54);
      pen.strokeStyle = `rgba(255, 206, 128, ${0.62 * fade})`;
      pen.beginPath();
      for (const point of points) pen.lineTo(...point);
      pen.stroke();
      pen.fillStyle = `rgba(255, 244, 214, ${0.95 * fade})`;
      pen.beginPath();
      pen.arc(...points[points.length - 1], 2.6, 0, 7);
      pen.fill();
    }
    lights = lights.filter(light => light.way < light.length);
    pen.globalCompositeOperation = "source-over";
    const round = pen.createLinearGradient(0, 100, 0, SURFACE);
    for (const [stop, tone] of [[0, "rgba(30, 4, 8, .62)"], [0.26, "rgba(30, 4, 8, .1)"], [0.8, "rgba(30, 4, 8, 0)"], [1, "rgba(30, 4, 8, .22)"]]) round.addColorStop(stop, tone);
    pen.fillStyle = round;
    pen.fillRect(start, 60, end - start, 300);
    pen.restore();
    pen.save();
    pen.translate(0, 13 * press);
    const shell = pen.createLinearGradient(140, 0, 344, 0);
    shell.addColorStop(0, "rgba(255, 190, 150, .8)");
    shell.addColorStop(1, "rgba(255, 170, 130, .25)");
    pen.fillStyle = shell;
    pen.fill(new Path2D(nail));
    pen.restore();

    drawTrace(pass, pen, color, font, isNarrow);
  }

  /** The light that arrives, drawn under the camera. */
  function drawTrace(pass, pen, color, font, isNarrow) {
    const value = beat.blood * (1 - press), y = one => 474 + 58 * one.value - 20 * one.press;
    const before = beats.length ? beats[0].phase : -1, now = Math.floor(beat.phase - 0.2);
    if (still.matches) {
      trace = Array.from({ length: 230 }, (_, i) => ({ age: i * 2 / SPEED, value: blood((((0.75 - i * 2 / SPEED * 1.1) % 1) + 1) % 1) * (1 - press), press }));
      beats = press ? [] : [0, 1, 2, 3].map(i => ({ age: (0.55 + i) / 1.1 }));
    } else {
      for (const one of [...trace, ...beats]) one.age += pass;
      trace.unshift({ age: 0, value, press });
      if (now > before && press < 0.4) beats.unshift({ age: 0, phase: now });
      trace = trace.filter(one => one.age < 5);
      beats = beats.filter(one => one.age < 5);
    }
    const fade = pen.createLinearGradient(CAMERA, 0, CAMERA - 4 * SPEED, 0);
    fade.addColorStop(0, "#f0683a");
    fade.addColorStop(0.75, "#f0683a");
    fade.addColorStop(1, "#f0683a00");
    pen.strokeStyle = "rgba(240, 104, 58, .5)";
    pen.lineWidth = 2;
    pen.setLineDash([2, 7]);
    pen.beginPath();
    pen.moveTo(CAMERA, SURFACE + 66);
    pen.lineTo(CAMERA, y(trace[0]));
    pen.stroke();
    pen.setLineDash([]);
    pen.strokeStyle = fade;
    pen.lineWidth = 5;
    pen.beginPath();
    for (const one of trace) pen.lineTo(CAMERA - one.age * SPEED, y(one));
    pen.stroke();
    pen.fillStyle = color("cream");
    pen.beginPath();
    pen.arc(CAMERA, y(trace[0]), 8, 0, 7);
    pen.fill();
    pen.fillStyle = fade;
    for (const { age } of beats) {
      pen.save();
      pen.translate(CAMERA - age * SPEED, 566);
      pen.scale(0.62, 0.62);
      pen.fill(heart);
      pen.restore();
    }
    // On a narrow drawing every line is split in two.
    pen.font = font(isNarrow ? 15 : 16);
    const lines = [["The light", "that arrives"], press > 0.5 ? ["No blood,", "no beats"] : ["Every beat", "is a dip"]];
    lines.forEach((words, i) => {
      pen.fillStyle = color(i ? "sky-soft" : "cream");
      if (isNarrow) words.forEach((part, k) => pen.fillText(part, CAMERA + 28, 456 + 64 * i + 30 * k));
      else pen.fillText(words.join(" "), CAMERA + 28, 470 + 26 * i);
    });
  }

  const wake = animate(canvas, picture);

  function squeeze(isDown) {
    goal = isDown ? 1 : 0;
    button.setAttribute("aria-pressed", isDown);
    button.textContent = isDown ? "Let go" : "Press the finger down";
    find("squeezed").textContent = isDown ? "Too hard. The blood cannot flow in, and the beats are gone. That is why the app says: press lightly."
      : "Now it rests lightly, and every beat makes the light dip.";
    wake();
  }

  button.addEventListener("click", () => squeeze(!goal));
  // The finger itself can be held down too.
  canvas.addEventListener("pointerdown", event => { if (event.pointerType === "mouse" && !event.button) { isHeld = true; squeeze(true); } });
  addEventListener("pointerup", () => { if (isHeld) { isHeld = false; squeeze(false); } });
  new ResizeObserver(wake).observe(canvas);
}
