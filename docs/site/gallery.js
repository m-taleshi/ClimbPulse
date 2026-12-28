// The pictures of the app stand on stairs. Scrolling sideways climbs them, and the heart comes along.

{
  const { animate, approach, bounce, clamp, find, hop, makeBeat, makeLamp, mix, sizeHeart, still } = Page;
  const flight = find("flight"), track = find("track"), stops = [...track.querySelectorAll("li")], last = stops.length - 1;
  const canvas = find("visitor"), drawHeart = makeHeart(canvas), light = makeLamp(stops), beat = makeBeat(64);
  const buttons = { down: find("down"), up: find("up") }, rests = stops.map(() => Object.assign(document.createElement("i"), { className: "rest" }));

  // `way` is how far to scroll for one step, and `at` the step that this has reached.
  let way = 1, lefts = [], places = [], ground = 0, rise = 0, depth = [0, 0], size = 0;
  let at = 0, step = 0, jump = null, since = 9, turn = 0, clock = 0;

  function measure() {
    const device = stops[1].querySelector(".device"), dy = stops[0].querySelector(".tread").offsetHeight - 1;
    way = Math.max((track.offsetWidth - flight.clientWidth) / last, 1);
    rests.forEach((rest, n) => { rest.style.left = `${n * way}px`; });
    // Not earlier: Safari stays with the place that it rests at, also when that moves.
    if (!rests[0].isConnected) track.append(...rests);
    depth = [dy * 1.3, dy];
    rise = (stops[0].getBoundingClientRect().top - stops[last].getBoundingClientRect().top) / last;
    ground = stops[0].offsetTop;
    // The heart has the free half of each step, next to the picture.
    const free = stops[1].offsetWidth - device.offsetWidth;
    lefts = stops.map(stop => stop.offsetLeft);
    places = stops.map(stop => stop.offsetLeft + stop.querySelector(".device").offsetLeft + device.offsetWidth + (free + depth[0] / 2) / 2);
    size = Math.min((free - depth[0] / 2) * 0.66, 84);
    wake();
  }

  function picture(pass) {
    clock += pass;
    since += pass;
    at = clamp(flight.scrollLeft / way, 0, last);
    track.style.setProperty("--at", at);
    const goal = Math.round(at), tops = stops.map((_, n) => ground + (at - n) * rise);
    if (still.matches) [step, jump] = [goal, null];
    if (!jump && goal !== step) jump = { from: step, to: step + Math.sign(goal - step), time: 0, pace: 0.44 / (1 + 0.7 * (Math.abs(goal - step) - 1)) };

    let x = places[step], foot = tops[step], move = { lean: 0, press: 0 };
    if (jump) {
      const { from, to } = jump, isUp = to > from;
      jump.time += pass / jump.pace;
      if (jump.time >= 1) {
        [step, jump, since] = [to, null, 0];
        [x, foot] = [places[step], tops[step]];
      } else {
        move = hop(jump.time, isUp);
        x = mix(places[from], places[to], move.along);
        foot = mix(tops[from], tops[to], move.fly) - move.height * size * (isUp ? 0.9 : 0.7);
      }
    }
    foot -= depth[1] / 2 + size * 0.05;
    beat.bpm += (64 + 11 * step - beat.bpm) * approach(pass, 0.8);
    beat.go(pass);
    const press = move.press + (still.matches ? 0 : bounce(since)), height = beat.size * (1 + press), side = sizeHeart(canvas, size);
    turn += ((jump ? 0.62 * Math.sign(jump.to - jump.from) : 0) - turn) * approach(pass, 0.13);
    drawHeart({ yaw: turn + (still.matches ? 0 : 0.2 * Math.sin(0.9 * clock)), roll: move.lean, width: beat.size * (1 - 0.6 * press), height, light: 0.12 + 0.6 * beat.glow });
    canvas.style.transform = `translate(${x - depth[0] / 2 - side / 2}px, ${foot - side * (0.5 + 0.366 * height)}px)`;
    light({ x, foot, size, glow: beat.glow, lefts, tops, depth });
    buttons.down.disabled = goal === 0;
    buttons.up.disabled = goal === last;
    return Boolean(jump);
  }

  const wake = animate(flight, picture);
  const go = step => flight.scrollTo({ left: clamp(step, 0, last) * way, behavior: still.matches ? "instant" : "smooth" });
  const near = () => Math.round(flight.scrollLeft / way);
  flight.addEventListener("scroll", wake, { passive: true });
  buttons.down.addEventListener("click", () => go(near() - 1));
  buttons.up.addEventListener("click", () => go(near() + 1));
  stops.forEach((stop, n) => stop.querySelector(".device").addEventListener("click", event => { if (!event.target.closest("button")) go(n); }));
  flight.addEventListener("keydown", event => {
    const step = { ArrowRight: near() + 1, ArrowLeft: near() - 1, Home: 0, End: last }[event.key];
    if (step === undefined || event.target !== flight) return;
    event.preventDefault();
    go(step);
  });
  new ResizeObserver(measure).observe(flight);
  document.fonts.ready.then(measure);

  // MARK: The film

  const film = find("film"), play = find("play");
  let isWanted = !still.matches, isSeen = false;
  const run = () => { if (isWanted && isSeen) film.play().catch(() => {}); else film.pause(); };
  new IntersectionObserver(entries => { isSeen = entries[entries.length - 1].isIntersecting; run(); }, { threshold: 0.5 }).observe(film);
  play.addEventListener("click", () => { isWanted = film.paused; run(); });
  for (const name of ["play", "pause"]) film.addEventListener(name, () => {
    play.classList.toggle("on", !film.paused);
    play.setAttribute("aria-label", film.paused ? "Play the film" : "Pause the film");
  });
}
