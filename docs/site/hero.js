// The first screen: a heart that climbs the stairs, and gets faster on the way.

{
  const { animate, approach, begin, blood, bounce, find, hop, makeBeat, makeLamp, mix, palette, still } = Page;
  const hero = find("top"), steps = [...find("stairs").children], canvas = find("climber"), wave = find("wave");
  const rates = steps.map(step => Number(step.querySelector("b").textContent)), stops = [...hero.querySelectorAll("h1 i")];
  const draw = makeHeart(canvas), light = makeLamp(steps), beat = makeBeat(rates[0]), last = steps.length - 1;

  let depth = [0, 0], rise = 0, size = 0, side = 0, lefts = [], tops = [], places = [];
  let at = 0, goal = 0, jump = null, since = 9, turn = 0, clock = 0, guided = -9, trace = [];

  function measure() {
    const isSmall = innerWidth <= 760, height = steps[0].querySelector(".tread").offsetHeight - 1;
    depth = [height * 1.3, height];
    lefts = steps.map(step => step.offsetLeft);
    tops = steps.map(step => step.offsetTop);
    rise = tops[0] - tops[1];
    const tread = lefts[2] - lefts[1];
    places = lefts.map((left, n) => n === 0 ? lefts[1] - tread * (isSmall ? 0.95 : 0.72)
      : n === last ? (left + hero.clientWidth + depth[0] / 2) / 2 : left + tread / 2);
    size = rise * (isSmall ? 1.5 : 1.36);
    side = Math.round(size / 0.687);
    canvas.style.width = canvas.style.height = `${side}px`;
    canvas.width = canvas.height = side * Math.min(devicePixelRatio, 2.5);
    wake();
  }

  /** By itself the heart rests, climbs, rests on top, and comes down again. */
  function follow() {
    if (still.matches || clock - guided < 5) return;
    const time = clock % 17;
    goal = time > 3.2 && time < 11 ? last : 0;
  }

  function picture(pass) {
    clock += pass;
    since += pass;
    follow();
    if (still.matches) [at, jump, beat.bpm] = [goal, null, rates[goal]];
    if (!jump && goal !== at) jump = { from: at, to: at + Math.sign(goal - at), time: 0 };

    let x = places[at], foot = tops[at] - depth[1] / 2, move = { lean: 0, press: 0 };
    if (jump) {
      const { from, to } = jump, isUp = to > from;
      jump.time += pass / (isUp ? 0.46 : 0.4);
      if (jump.time >= 1) {
        [at, jump, since] = [to, null, 0];
        [x, foot] = [places[at], tops[at] - depth[1] / 2];
      } else {
        move = hop(jump.time, isUp);
        x = mix(places[from], places[to], move.along);
        foot = mix(tops[from], tops[to], move.fly) - depth[1] / 2 - move.height * rise * (isUp ? 0.72 : 0.5);
      }
    }
    beat.bpm += (rates[at] - beat.bpm) * approach(pass, rates[at] > beat.bpm ? 0.8 : 1.6);
    beat.go(pass);

    const press = move.press + (still.matches ? 0 : bounce(since)), height = beat.size * (1 + press), width = beat.size * (1 - 0.6 * press);
    turn += ((jump ? 0.62 * Math.sign(jump.to - jump.from) : 0) - turn) * approach(pass, 0.13);
    draw({ yaw: turn + 0.2 * Math.sin(0.9 * clock), roll: move.lean, width, height, light: 0.12 + 0.6 * beat.glow });
    foot -= size * 0.05;
    canvas.style.transform = `translate(${x - depth[0] / 2 - side / 2}px, ${foot - side * (0.5 + 0.366 * height)}px)`;
    light({ x, foot, size, glow: beat.glow, lefts, tops, depth });
    pulse(pass);
    const word = at === last && !jump ? 2 : at === 0 && !jump ? 0 : 1;
    stops.forEach((stop, n) => {
      stop.classList.toggle("now", n === word);
      stop.style.transform = n === word ? `scale(${1 + 2 * (beat.size - 1)})` : "";
    });
  }

  /** The pulse of the last seconds, on the wall. */
  function pulse(pass) {
    const { pen, width, height } = begin(wave), speed = 150, head = width - 16, y = value => height * (0.84 - 0.66 * value);
    if (!trace.length || still.matches) {
      trace = Array.from({ length: Math.ceil(head / 2) }, (_, i) => ({ age: i * 2 / speed, value: blood((((beat.phase - i * 2 / speed * beat.bpm / 60) % 1) + 1) % 1) }));
    } else {
      for (const point of trace) point.age += pass;
      trace.unshift({ age: 0, value: beat.blood });
      while (trace[trace.length - 1].age * speed > head + 20) trace.pop();
    }
    pen.strokeStyle = pen.fillStyle = palette(hero)("heart");
    pen.lineWidth = 5;
    pen.beginPath();
    for (const { age, value } of trace) pen.lineTo(head - age * speed, y(value));
    pen.stroke();
    pen.beginPath();
    pen.arc(head, y(trace[0].value), 7, 0, 7);
    pen.fill();
  }

  const wake = animate(hero, picture);
  const guide = step => { [goal, guided] = [step, clock]; wake(); };
  hero.addEventListener("pointermove", event => {
    if (event.pointerType === "touch") return;
    const box = hero.getBoundingClientRect(), x = event.clientX - box.left + depth[0] / 2;
    const over = Math.max(lefts.findLastIndex(left => x >= left), 0);
    if (event.clientY - box.top > tops[over] - 2.2 * size) guide(over);
  });
  steps.forEach((step, n) => step.querySelector("button").addEventListener("click", () => guide(n)));
  new ResizeObserver(measure).observe(hero);
  document.fonts.ready.then(measure);
}
