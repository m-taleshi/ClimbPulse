// The end of the page: a beat on its way through the code, commands to copy, and the way back up.

{
  const { animate, approach, bounce, clamp, find, hop, makeBeat, makeLamp, mix, sizeHeart, still } = Page;

  // MARK: The way through the code

  const path = find("path"), runner = find("runner"), parts = [...path.querySelectorAll("li")];
  let step = 0, goal = 0, move = null, since = 9, clock = 0, guided = -9;

  function run(pass) {
    clock += pass;
    since += pass;
    // By itself the heart takes a step every two seconds, and starts again after the last one.
    if (still.matches) step = goal;
    else if (clock - guided > 5) goal = Math.min(Math.floor(clock / 1.9) % (parts.length + 1), parts.length - 1);
    if (!move && goal !== step) move = { from: step, to: goal < step ? goal : step + 1, time: 0 };
    const place = n => { const part = parts[n], isColumn = part.offsetTop !== parts[0].offsetTop && part.offsetLeft - parts[0].offsetLeft < 30 * n; return [part.offsetLeft + (isColumn || innerWidth <= 1080 ? 13 : part.offsetWidth / 2), part.offsetTop]; };
    let [x, y] = place(step), lean = 0, press = 0;
    if (move) {
      const isBack = move.to < move.from;
      move.time += pass / (isBack ? 0.7 : 0.5);
      if (move.time >= 1) {
        [step, move, since] = [move.to, null, 0];
        [x, y] = place(step);
      } else {
        const now = hop(move.time, true), [from, to] = [place(move.from), place(move.to)];
        [lean, press] = [isBack ? 0 : now.lean, now.press];
        x = mix(from[0], to[0], clamp(now.along, 0, 1));
        y = mix(from[1], to[1], now.fly) - now.height * (isBack ? 60 : 34);
      }
    }
    if (!still.matches) press += bounce(since);
    runner.style.transform = `translate(${x}px, ${y}px) rotate(${-lean}rad) scale(${1 - 0.6 * press}, ${1 + press})`;
    parts.forEach((part, n) => part.classList.toggle("now", !move && n === step));
    return Boolean(move);
  }
  const wakePath = animate(path, run);
  parts.forEach((part, n) => { for (const name of ["pointerenter", "focusin"]) part.addEventListener(name, () => { [goal, guided] = [n, clock]; wakePath(); }); });
  new ResizeObserver(wakePath).observe(path);

  // MARK: Commands

  const copy = find("copy");
  if (navigator.clipboard) copy.addEventListener("click", async () => {
    try { await navigator.clipboard.writeText(find("commands").textContent); copy.textContent = "Copied"; }
    catch { getSelection().selectAllChildren(find("commands")); copy.textContent = "Selected"; }
    setTimeout(() => { copy.textContent = "Copy"; }, 1800);
  });
  else copy.remove();

  // MARK: The way back up

  const ground = find("ground"), lift = find("lift"), canvas = find("waiting"), stairs = [...ground.querySelectorAll(".stairs li")];
  const drawHeart = makeHeart(canvas), light = makeLamp(stairs), beat = makeBeat(62);
  let at = 0, target = 0, jump = null, landed = 9, turn = 0, time = 0;

  function wait(pass) {
    time += pass;
    landed += pass;
    const dy = stairs[0].querySelector(".tread").offsetHeight - 1, depth = [dy * 1.3, dy], lefts = stairs.map(stair => stair.offsetLeft), tops = stairs.map(stair => stair.offsetTop);
    const tread = lefts[2] - lefts[1], rise = tops[0] - tops[1], size = rise * 1.5, places = lefts.map((left, n) => n ? left + tread / 2 : lefts[1] - tread * 0.8);
    if (still.matches) [at, jump] = [target, null];
    if (!jump && target !== at) jump = { from: at, to: at + Math.sign(target - at), time: 0 };
    let x = places[at], foot = tops[at], now = { lean: 0, press: 0 };
    if (jump) {
      jump.time += pass / 0.3;
      if (jump.time >= 1) { [at, jump, landed] = [jump.to, null, 0]; [x, foot] = [places[at], tops[at]]; }
      else {
        now = hop(jump.time, jump.to > jump.from);
        x = mix(places[jump.from], places[jump.to], now.along);
        foot = mix(tops[jump.from], tops[jump.to], now.fly) - now.height * rise * 0.72;
      }
    }
    foot -= depth[1] / 2 + size * 0.05;
    beat.go(pass);
    const press = now.press + (still.matches ? 0 : bounce(landed)), height = beat.size * (1 + press), side = sizeHeart(canvas, size);
    turn += ((jump ? 0.62 * Math.sign(jump.to - jump.from) : 0.15) - turn) * approach(pass, 0.13);
    drawHeart({ yaw: turn + (still.matches ? 0 : 0.2 * Math.sin(0.9 * time)), roll: now.lean, width: beat.size * (1 - 0.6 * press), height, light: 0.12 + 0.6 * beat.glow });
    canvas.style.transform = `translate(${x - depth[0] / 2 - side / 2}px, ${foot - side * (0.5 + 0.366 * height)}px)`;
    light({ x, foot, size, glow: beat.glow, lefts, tops, depth });
    return Boolean(jump);
  }
  const wakeGround = animate(ground, wait);
  new ResizeObserver(wakeGround).observe(ground);

  // A pixel of a web page is a 96th of an inch.
  const tell = () => { find("depth").textContent = `You came down ${(document.documentElement.scrollHeight * 0.0254 / 96).toFixed(1)} meters.`; };
  new ResizeObserver(tell).observe(document.body);
  for (const [name, stair] of [["pointerenter", 1], ["pointerleave", 0], ["focus", 1], ["blur", 0]]) lift.addEventListener(name, () => { if (target < 2) target = stair; wakeGround(); });
  lift.addEventListener("click", () => { target = stairs.length - 1; wakeGround(); setTimeout(() => { target = 0; wakeGround(); }, 2600); });
}
