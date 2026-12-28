// How hard was it? The stair chart of the app, as large as the page. The app draws it in
// StairProfile.swift, and finds the words in Intensity.swift.

{
  const { animate, approach, begin, bounce, clamp, drawShine, drawStep, fill, find, hop, makeBeat, mix, palette, sizeHeart, still } = Page;
  const LOW = 40, HIGH = 200;
  const section = find("hard"), area = find("area"), canvas = find("levels"), stander = find("stander"), drawHeart = makeHeart(stander);
  const inputs = { before: find("rate-before"), after: find("rate-after"), age: find("rate-age") };
  const marks = { before: find("mark-before"), after: find("mark-after"), highest: find("mark-highest") };
  const zones = [...find("zones").children].reverse(), grips = [...section.querySelectorAll(".grip")];
  const beat = makeBeat(128);

  // Between two landings there is room for seven smaller steps. The ones that are not needed have no width.
  const flights = [0, 1].map(() => Array.from({ length: 7 }, () => ({ width: 0, bpm: null })));
  let goal = null, shown = null, limits = [], isAhead = true, ahead = 1;
  let place = null, stand = null, jump = null, since = 9, press = 0, turn = 0, clock = 0;

  function update() {
    const [before, after, age] = Object.values(inputs).map(input => Number(input.value)), change = after - before;
    const result = ClimbPulse.intensity(before, after, age);
    goal = { before, after, highest: Math.round((208 - 0.7 * age) / 5) * 5 };
    shown ??= { ...goal };
    isAhead = after < goal.highest;
    limits = ClimbPulse.limits(before, age).reverse();

    find("level").textContent = result?.words ?? `${change > 0 ? "+" : change < 0 ? "−" : ""}${Math.abs(change)} BPM`;
    find("reason").textContent = result?.explanation
      ?? (change > 0 ? "Your heart was already fast before, so ClimbPulse cannot tell how hard the activity was." : "From Before to After.");
    const names = limits.map(limit => limit.name), reached = result ? [names.indexOf(result.hardest), names.indexOf(result.easiest)] : [9, 9];
    zones.forEach((zone, i) => {
      zone.querySelector("span").textContent = ` from ${Math.round(limits[i].bpm)}`;
      zone.classList.toggle("now", (i >= reached[0] || reached[0] < 0) && i <= reached[1]);
    });
    find("zones").classList.toggle("reached", !isAhead);
    for (const name in inputs) {
      section.querySelector(`output[for=${inputs[name].id}]`).textContent = inputs[name].value;
      fill(inputs[name]);
    }
    wake();
  }

  function picture(pass) {
    clock += pass;
    since += pass;
    const { pen, width, height } = begin(canvas), color = palette(section), isSmall = innerWidth <= 760;
    // On a narrow screen the text stands above the stairs, and not on the first step.
    const isStacked = getComputedStyle(area).position === "relative";
    const margin = area.offsetLeft, inner = area.clientWidth, floor = area.offsetTop + area.clientHeight, scale = area.clientHeight / (HIGH - LOW);
    const y = bpm => floor - (bpm - LOW) * scale, quick = still.matches ? 1 : approach(pass, 0.06);
    const small = isStacked ? inner * 0.045 : 44, dx = isSmall ? 26 : 56, depth = [dx, dx / 1.3];

    for (const name in goal) shown[name] += (goal[name] - shown[name]) * quick;
    ahead += ((isAhead ? 1 : 0) - ahead) * quick;
    const top = Math.max(shown.highest, shown.after);
    flights.forEach((flight, side) => {
      const [from, to] = side ? [shown.after, top] : [shown.before, shown.after];
      const count = side && !isAhead ? 1 : Math.max(1, Math.round(Math.abs(side ? goal.highest - goal.after : goal.after - goal.before) / 20));
      flight.forEach((step, i) => {
        const isUsed = i < count - 1, target = isUsed ? from + (to - from) * (i + 1) / count : to;
        step.bpm = step.bpm === null ? target : mix(step.bpm, target, quick);
        step.width = mix(step.width, isUsed ? small : 0, quick);
      });
    });

    let x = 0;
    const steps = [], add = (wide, bpm, name) => {
      steps.push({ left: Math.round(x), right: Math.round(x + wide), top: y(bpm), bottom: height, depth, name });
      x += wide;
      return steps[steps.length - 1];
    };
    const before = add(margin + inner * (isSmall ? 0.24 : isStacked ? 0.3 : 0.4), shown.before, "near");
    for (const step of flights[0]) add(step.width, step.bpm, "near");
    const after = add(inner * (isStacked ? 0.3 : 0.19), shown.after, "near");
    for (const step of flights[1]) add(step.width, step.bpm, "far");
    const last = add(Math.max(width - x, 0), top, "far"), wall = steps.filter(step => step.right > step.left);
    wall.forEach((step, i) => { step.rise = i ? wall[i - 1].top - step.top : 0; });

    // The limits: on the paper, and again on the wall.
    const dashes = (from, to, limit, ink, strength) => {
      pen.strokeStyle = ink;
      pen.globalAlpha = strength;
      pen.lineWidth = 1.5;
      pen.setLineDash([2, 7]);
      pen.lineDashOffset = from;
      pen.beginPath();
      pen.moveTo(from, y(limit.bpm));
      pen.lineTo(to, y(limit.bpm));
      pen.stroke();
      pen.globalAlpha = 1;
      pen.setLineDash([]);
    };
    for (const limit of limits) dashes(before.right - (isSmall ? 0 : dx / 2), width, limit, color("soft"), 0.9);
    const near = { front: color("front"), riser: [color("rise"), color("rise-low")], tread: [color("top-back"), color("top")] };
    const far = { front: color("pale"), riser: [color("pale-side"), color("pale-side-low")], tread: [color("pale-top-back"), color("pale-top")] };
    for (const step of wall.toReversed()) {
      drawStep(pen, step, near);
      if (step.name === "near") continue;
      pen.globalAlpha = ahead;
      drawStep(pen, { ...step, bottom: floor }, far);
      pen.globalAlpha = 1;
      for (const limit of limits) if (y(limit.bpm) > step.top + 2) {
        dashes(step.left, step.right, limit, color("ink"), 0.55 * ahead);
        dashes(step.left, step.right, limit, color("cream"), 0.5 * (1 - ahead));
      }
    }

    const put = (element, left, down) => { element.style.transform = `translate(${left}px, ${down}px)`; };
    put(marks.before, 0, before.top - area.offsetTop);
    put(marks.after, after.left + Math.min((after.right - after.left) / 2, isSmall ? 46 : Infinity) - margin, after.top - area.offsetTop);
    put(marks.highest, 0, last.top - area.offsetTop);
    marks.highest.style.opacity = ahead;
    marks.before.firstElementChild.textContent = Math.round(shown.before);
    marks.after.firstElementChild.textContent = Math.round(shown.after);
    marks.highest.firstElementChild.textContent = Math.round(shown.highest);
    // Not with transform: the handle grows under the pointer, and that would move it too.
    [before, after].forEach((landing, side) => { grips[side].style.translate = `${landing.right - margin - 32}px ${landing.top - area.offsetTop}px`; });
    let above = last.top - area.offsetTop - 4;
    zones.forEach((zone, i) => {
      above = Math.max(y(limits[i].bpm) - area.offsetTop, above + zone.offsetHeight + 1);
      put(zone, 0, above);
    });

    // The heart stands on the highest of the two landings.
    const size = isSmall ? 62 : 118, best = goal.after >= goal.before ? "after" : "before";
    const target = best === "after" ? [(after.left + after.right) / 2 - (isSmall ? 0 : 14), after.top] : [before.right - (isStacked ? inner * 0.12 : 150), before.top];
    if (place && place !== best && !still.matches) jump = { time: 0, from: stand };
    place = best;
    let move = { height: 0, lean: 0, press: 0 }, spot = target;
    if (jump) {
      jump.time += pass / 0.5;
      if (jump.time >= 1) [jump, since] = [null, 0];
      else {
        move = hop(jump.time, best === "after");
        spot = [mix(jump.from[0], target[0], move.fly), mix(jump.from[1], target[1], move.fly)];
      }
    }
    // A step that comes up fast presses the heart together.
    const speed = stand && pass ? (spot[1] - stand[1]) / pass : 0;
    press = mix(press, jump ? 0 : clamp(speed / 5000, -0.16, 0.12), approach(pass, 0.06));
    stand = spot;
    beat.bpm = mix(beat.bpm, Math.max(shown.before, shown.after), approach(pass, 0.4));
    beat.go(pass);
    const squeeze = still.matches ? 0 : move.press + press + bounce(since), tall = beat.size * (1 + squeeze), side = sizeHeart(stander, size);
    turn = mix(turn, jump ? (best === "after" ? 0.6 : -0.6) : 0, approach(pass, 0.13));
    const under = jump ? null : best === "after" ? after : before;
    if (under) drawShine(pen, under, { x: spot[0], size, glow: beat.glow });
    drawHeart({ yaw: turn + (still.matches ? 0 : 0.2 * Math.sin(0.9 * clock)), roll: move.lean, width: beat.size * (1 - 0.6 * squeeze), height: tall, light: 0.12 + 0.6 * beat.glow });
    stander.style.transform = `translate(${spot[0] - dx / 2 - side / 2}px, ${spot[1] - depth[1] / 2 - size * (0.05 + 0.9 * move.height) - side * (0.5 + 0.366 * tall)}px)`;
    return Boolean(jump);
  }

  for (const name in inputs) inputs[name].addEventListener("input", update);

  // With a mouse, the landings can be pulled up and down.
  for (const grip of grips) {
    const input = inputs[grip.dataset.name];
    let start = null;
    grip.addEventListener("pointerdown", event => {
      event.preventDefault();
      grip.setPointerCapture(event.pointerId);
      start = [event.clientY, Number(input.value)];
    });
    grip.addEventListener("pointermove", event => {
      if (!start) return;
      input.value = Math.round(start[1] + (start[0] - event.clientY) / (area.clientHeight / (HIGH - LOW)));
      update();
    });
    for (const name of ["pointerup", "pointercancel"]) grip.addEventListener(name, () => { if (start) [start, since] = [null, 0.05]; });
  }

  // The numbers of the test above.
  document.addEventListener("tested", ({ detail }) => {
    for (const name in inputs) inputs[name].value = detail[name];
    find("whose").textContent = "The numbers are from your test above. Change them and see.";
    update();
  });

  const wake = animate(section, picture);
  new ResizeObserver(wake).observe(section);
  update();
}
