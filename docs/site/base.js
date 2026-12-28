// What the moving parts of the website share: one clock, canvases, a beating heart, and stairs.

const Page = (() => {
  "use strict";

  const find = id => document.getElementById(id);
  const clamp = (value, low, high) => Math.min(Math.max(value, low), high);
  const mix = (a, b, share) => a + (b - a) * share;
  const smooth = share => share * share * (3 - 2 * share);
  /** The share of a way that is covered in this time, by something that gets slower and slower. */
  const approach = (pass, time) => 1 - Math.exp(-pass / time);
  const still = matchMedia("(prefers-reduced-motion: reduce)");

  // MARK: One clock

  const scenes = [];
  let isTicking = false, lastTick = 0;

  /**
   * Calls `draw` with the seconds since its last picture, as long as the element can be seen. With
   * reduced motion it draws once after every wake-up, and goes on only while `draw` returns true.
   * Returns the wake-up.
   */
  function animate(element, draw) {
    const scene = { draw, isVisible: false, isNeeded: true }, wake = () => {
      scene.isNeeded = true;
      if (isTicking) return;
      isTicking = true;
      lastTick = performance.now();
      requestAnimationFrame(tick);
    };
    scenes.push(scene);
    new IntersectionObserver(entries => {
      scene.isVisible = entries[entries.length - 1].isIntersecting;
      wake();
    }, { rootMargin: "60px" }).observe(element);
    return wake;
  }

  function tick(time) {
    const pass = clamp((time - lastTick) / 1000, 0, 0.1);
    lastTick = time;
    isTicking = false;
    for (const scene of scenes) {
      if (!scene.isVisible || !scene.isNeeded) continue;
      scene.isNeeded = scene.draw(pass) || !still.matches;
      isTicking ||= scene.isNeeded;
    }
    if (isTicking) requestAnimationFrame(tick);
  }

  /** Clears a canvas and gives it the pixels that its place on the page needs. */
  function begin(canvas) {
    const scale = Math.min(devicePixelRatio, 2), width = canvas.clientWidth, height = canvas.clientHeight;
    if (canvas.width !== Math.round(width * scale) || canvas.height !== Math.round(height * scale)) {
      [canvas.width, canvas.height] = [Math.round(width * scale), Math.round(height * scale)];
    }
    const pen = canvas.getContext("2d");
    pen.setTransform(scale, 0, 0, scale, 0, 0);
    pen.clearRect(0, 0, width, height);
    pen.lineJoin = pen.lineCap = "round";
    return { pen, width, height };
  }

  /** The colors of an element, in light and dark mode. */
  const palette = element => { const style = getComputedStyle(element); return name => style.getPropertyValue(`--${name}`); };

  // MARK: A heart that beats and hops

  /** The blood in a fingertip during one beat: a main wave and a smaller second one. */
  const blood = phase => [-1, 0, 1].reduce((total, beat) => total
    + Math.exp(-(((phase - beat - 0.2) / 0.11) ** 2)) + 0.36 * Math.exp(-(((phase - beat - 0.55) / 0.14) ** 2)), 0);

  /** The size of the heart after a beat: the two quick thrusts of BeatingHeart.swift. */
  const thrusts = [[0, 1], [0.09, 1.17], [0.17, 1.04], [0.25, 1.12], [0.42, 0.985], [0.55, 1]];
  const thrust = age => {
    const next = thrusts.findIndex(([time]) => age < time);
    if (next < 1) return 1;
    const [start, from] = thrusts[next - 1], [end, to] = thrusts[next];
    return mix(from, to, smooth((age - start) / (end - start)));
  };

  /**
   * A heart with a rate. `size`, `blood` and `glow` change with every beat. The glow lights large areas,
   * so it has one calm wave a beat, and fades out before 180 BPM: nothing may flash more than three
   * times a second (WCAG 2.3.1). With reduced motion the heart rests.
   */
  const makeBeat = bpm => ({
    bpm, phase: 0, age: 9, size: 1, blood: 0.4, glow: 0.4,
    go(pass) {
      if (still.matches) return Object.assign(this, { size: 1, blood: 0.4, glow: 0.4 });
      const before = this.phase;
      this.phase += this.bpm / 60 * pass;
      this.age = Math.floor(this.phase - 0.12) > Math.floor(before - 0.12) ? 0 : this.age + pass;
      this.size = thrust(this.age);
      this.blood = blood(this.phase % 1);
      const away = ((this.phase + 0.3) % 1) - 0.5;
      this.glow = mix(0.5, Math.exp(-((away / 0.2) ** 2)), clamp((180 - this.bpm) / 30, 0, 1));
    },
  });

  /** A hop to the next step, from 0 to 1: the heart crouches, flies, and leans on the way. */
  const hop = (time, isUp) => {
    const fly = clamp((time - 0.2) / 0.8, 0, 1);
    return {
      fly, along: fly * (1.35 - 0.35 * fly), height: 4 * fly * (1 - fly), lean: (isUp ? -0.2 : 0.2) * Math.sin(2 * Math.PI * fly),
      press: time < 0.2 ? -0.16 * Math.sin(5 * Math.PI * time) : 0.1 * Math.sin(Math.PI * fly),
    };
  };
  const bounce = since => -0.14 * Math.exp(-since / 0.1) * Math.cos(21 * since);

  /** Places dots with a radius next to each other, at their heights and as close to the middle as there is room. */
  function swarm(heights, radius) {
    const placed = [];
    for (const y of heights) {
      const near = placed.filter(dot => Math.abs(dot[1] - y) < 2 * radius);
      const sides = near.flatMap(([x, other]) => { const reach = Math.sqrt(4 * radius * radius - (other - y) ** 2); return [x - reach, x + reach]; });
      const free = [0, ...sides].filter(x => near.every(dot => Math.hypot(dot[0] - x, dot[1] - y) > 2 * radius - 0.01));
      placed.push([free.reduce((best, x) => Math.abs(x) < Math.abs(best) ? x : best), y]);
    }
    return placed;
  }

  // MARK: Stairs

  /** A blend from top to bottom. */
  function shades(pen, y, height, ...stops) {
    const fade = pen.createLinearGradient(0, y, 0, y + height);
    stops.forEach((stop, i) => fade.addColorStop(i / (stops.length - 1), stop));
    return fade;
  }

  const shape = (pen, ...points) => { pen.beginPath(); for (const point of points) pen.lineTo(...point); pen.fill(); };

  /** One step of a wall, seen a little from above and from the left. `rise` is its height over the step on its left. */
  function drawStep(pen, { left, right, top, bottom, rise, depth: [dx, dy] }, colors) {
    pen.fillStyle = colors.front;
    pen.fillRect(left, top, right - left, bottom - top);
    if (rise > 0) {
      pen.fillStyle = shades(pen, top - dy, rise + dy, ...colors.riser);
      shape(pen, [left + 0.5, top], [left - dx, top - dy], [left - dx, top - dy + rise], [left + 0.5, top + rise]);
    }
    pen.fillStyle = shades(pen, top - dy, dy, ...colors.tread);
    shape(pen, [left, top + 0.5], [left - dx, top - dy], [right - dx + 1.5, top - dy], [right + 1.5, top + 0.5]);
  }

  /** The light and the shadow of a heart, flat on the step under it. `lift` is its height in hearts. */
  function drawShine(pen, { left, right, top, depth: [dx, dy] }, { x, size, lift = 0, glow }) {
    for (const [reach, strength, inner, outer] of [
      [size * (1.5 + lift), (0.34 + 0.5 * glow) / (1 + lift), "#ff6a2e", "#ff6a2e00"],
      [size * (0.36 + lift / 2), 0.62 / (1 + 3 * lift), "#001a36", "#001a3600"],
    ]) {
      pen.save();
      pen.beginPath();
      for (const point of [[left, top], [left - dx, top - dy], [right - dx, top - dy], [right, top]]) pen.lineTo(...point);
      pen.clip();
      pen.transform(1, 0, dx / dy, 1, x - dx / 2, top - dy / 2);
      pen.scale(1, 0.4);
      const fade = pen.createRadialGradient(0, 0, 0, 0, 0, reach);
      fade.addColorStop(0, inner);
      fade.addColorStop(1, outer);
      pen.globalAlpha = strength;
      pen.fillStyle = fade;
      pen.fillRect(-reach, -reach, 2 * reach, 2 * reach);
      pen.restore();
    }
  }

  /**
   * The same on steps made of HTML. A tread is a skewed box, so a round light in it lies flat by itself.
   * Returns a function that takes the place and the size of the heart, and where the steps are.
   */
  function makeLamp(steps) {
    const faces = steps.flatMap((step, n) => [...step.querySelectorAll(".tread, .riser")].map(face => {
      const add = name => face.appendChild(Object.assign(document.createElement("i"), { className: `cast ${name}` }));
      const isTread = face.className === "tread";
      return { n, isTread, shine: add("glow"), shade: isTread && add("shade") };
    }));
    const set = (cast, width, height, left, top, strength) => {
      cast.style.cssText = `width:${width}px;height:${height}px;transform:translate(${left - width / 2}px,${top - height / 2}px);opacity:${strength}`;
    };
    return ({ x, foot, size, glow, lefts, tops, depth: [dx, dy] }) => {
      for (const { n, isTread, shine, shade } of faces) {
        const away = lefts[n] - x;
        if (isTread) {
          const height = Math.max(tops[n] - dy / 2 - foot, 0) / size, isAbove = foot < tops[n] + dy * 0.1;
          const reach = size * (3 + 2 * height), blur = size * (0.72 + height);
          set(shine, reach, reach * 0.4, -away, dy / 2, isAbove ? (0.34 + 0.5 * glow) / (1 + 1.6 * height * height) : 0);
          set(shade, blur, blur * 0.4, -away, dy / 2, isAbove ? 0.85 / (1 + 3.2 * height) : 0);
        } else {
          const distance = away / size, reach = size * (1 + 0.5 * Math.abs(distance));
          set(shine, reach * 0.95, 2 * reach, dx / 2, foot - size / 2 + dy / 2 - tops[n], away > 0 ? (0.3 + 0.5 * glow) / (1 + 1.3 * distance * distance) : 0);
        }
      }
    };
  }

  /** Gives the canvas of a 3D heart its pixels. The heart fills 0.687 of the height. */
  function sizeHeart(canvas, size) {
    const side = Math.round(size / 0.687), pixels = Math.round(side * Math.min(devicePixelRatio, 2.5));
    if (canvas.width !== pixels) {
      canvas.width = canvas.height = pixels;
      canvas.style.width = canvas.style.height = `${side}px`;
    }
    return side;
  }

  /** Colors the part of a slider that is behind its thumb. */
  const fill = input => input.style.setProperty("--filled", `${(input.value - input.min) / (input.max - input.min) * 100}%`);

  return {
    find, clamp, mix, smooth, approach, still, animate, begin, palette, blood, makeBeat, hop, bounce, swarm,
    shades, drawStep, drawShine, makeLamp, sizeHeart, fill,
  };
})();
