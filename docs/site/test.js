// The test on the page. It follows the rules of PulseRecorder.swift, five times as fast. The heart is
// computed: it follows the climbing with a delay, and slows down afterwards.

{
  const { animate, approach, begin, bounce, clamp, drawShine, drawStep, fill, find, hop, makeBeat, mix, palette, sizeHeart, smooth, still, swarm } = Page;
  const SPEED = 5, LENGTH = 30, METERS = 0.5;
  const bench = find("bench"), screen = find("screen"), lens = find("lens"), climb = find("climb"), stage = find("stage");
  const moments = [...find("moments").children], order = ["before", "activity", "after", "result"];
  const ten = find("ten"), [ahead, done] = ten.querySelectorAll("path"), tenHeart = ten.querySelector("use");
  const passing = find("passing"), endless = find("endless"), hopper = find("hopper"), drawHeart = makeHeart(hopper);
  const age = find("age"), rest = 57 + 9 * Math.random(), beat = makeBeat(rest);

  let step = "before", isOn = false, isHeld = false, pressed = 0, shake = 0, moved = [0, 0], pointer = null;
  let recording = null, pause = 0, results = {}, big = 1, mayTap = 0;
  let isByKeys = false;
  let stairs = 0, goal = 0, taps = [], jump = null, since = 9, turn = 0, clock = 0, stopped = 0, far = 0;

  // MARK: Steps

  function go(next) {
    step = next;
    bench.dataset.step = next;
    moments.forEach((moment, n) => moment.toggleAttribute("aria-current", order[n] === next));
    moments[order.indexOf(next)].setAttribute("aria-current", "step");
    lift();
    if (next === "before") [results, stairs, goal, taps, jump, clock, beat.bpm] = [{}, 0, 0, [], null, 0, rest];
    if (next === "after") stopped = clock;
    if (next === "before" || next === "after") ask("Cover the Camera and Flash", "Rest the pad of your index finger lightly on the main camera and the flash.");
    if (next === "result") showResult();
    // The last button is gone now. Somebody who uses the keys goes on with the next one.
    const focused = document.activeElement;
    if (isByKeys && (bench.contains(focused) || focused === document.body)) find({ activity: "climb", result: "again" }[next] ?? "lens").focus({ preventScroll: true });
    find("record-name").textContent = next === "after" ? "After" : "Before";
    say({ before: "Before. Put a finger on the camera.", activity: "Your activity. Climb the stairs.", after: "After. Put your finger back on the camera.", result: "" }[next]);
    wake();
  }

  const say = text => { if (text) find("news").textContent = text; };
  const ask = (title, text) => { find("ask-title").textContent = title; find("ask-text").textContent = text; };

  // MARK: The finger

  function put() {
    if (isOn || pause || (step !== "before" && step !== "after")) return;
    isOn = true;
    const start = beat.bpm, end = step === "before" ? rest : rest + 6;
    recording = {
      // Longer than the 45 seconds of searching and the measurement together.
      light: ClimbPulse.fingertip({ bpm: time => end + (start - end) * Math.exp(-time / 90), noise: 0.12, duration: 80, seed: Math.trunc(1e6 * Math.random()) }).samples,
      samples: [], level: 0, time: 0, nextReading: 0, start: null, bpm: null, delay: clock - stopped,
    };
    ask("Finding Your Pulse…", "Press lightly and hold still.");
    showFinger();
  }

  function lift() {
    const wasRecording = recording !== null && !pause;
    // At the end of a recording a finger may still be down. Lifting it is not a tap on what is there now.
    if (isHeld && !wasRecording) mayTap = Infinity;
    [isOn, isHeld, shake, moved] = [false, false, 0, [0, 0]];
    if (wasRecording) { recording = null; ask("Cover the Camera and Flash", "Nothing measured so far can be used. Put your finger back on the camera."); }
    showFinger();
  }

  function showFinger() {
    stage.classList.toggle("on", isOn);
    stage.classList.toggle("held", isHeld);
    stage.style.setProperty("--moved-x", `${moved[0]}px`);
    stage.style.setProperty("--moved-y", `${moved[1]}px`);
    lens.setAttribute("aria-pressed", isOn);
    wake();
  }

  lens.addEventListener("pointerdown", event => {
    if (event.button) return;
    event.preventDefault();
    lens.setPointerCapture(event.pointerId);
    pressed = isOn ? -Infinity : performance.now();
    pointer = [event.clientX - moved[0], event.clientY - moved[1]];
    put();
    isHeld = true;
    showFinger();
  });
  lens.addEventListener("pointermove", event => {
    if (!isHeld) return;
    const next = [event.clientX - pointer[0], event.clientY - pointer[1]].map(value => clamp(value, -70, 70));
    // A finger that moves changes the light much more than a heartbeat does.
    shake = Math.min(shake + 0.12 * Math.hypot(next[0] - moved[0], next[1] - moved[1]), 6);
    moved = next;
    showFinger();
  });
  for (const name of ["pointerup", "pointercancel"]) lens.addEventListener(name, () => {
    if (!isHeld) return;
    // After a short tap the finger stays.
    if (performance.now() - pressed > 350) lift(); else { isHeld = false; showFinger(); }
  });
  for (const name of ["pointerup", "pointercancel"]) addEventListener(name, () => { if (mayTap === Infinity) mayTap = performance.now() + 400; }, true);
  lens.addEventListener("contextmenu", event => event.preventDefault());
  lens.addEventListener("click", event => { if (!event.detail) isOn ? lift() : put(); });

  // MARK: A recording

  const readings = { before: ["before", "after"], after: ["after", "before"] };

  function record(pass) {
    const one = recording;
    one.time += pass * SPEED;
    while (one.samples.length < one.time * 30 && one.samples.length < one.light.length) {
      const { time, value } = one.light[one.samples.length];
      one.level += shake * (2 * Math.random() - 1);
      one.samples.push({ time, value: value + one.level });
    }
    if (one.time >= one.nextReading) {
      one.nextReading = one.time + 1;
      const live = ClimbPulse.read(one.samples, readings[step], 10);
      one.bpm = live.bpm;
      if (one.start === null && live.bpm) { one.start = one.time; say(`Measuring. ${Math.round(live.bpm)} beats per minute.`); }
      find("live").textContent = live.bpm ? Math.round(live.bpm) : "––";
      find("help").textContent = live.quality === "Good" ? "Hold still. The signal looks good." : "The signal is noisy. Press more lightly.";
    }
    if (one.start === null) { if (one.time > 45) finish(); return; }
    const left = Math.ceil(LENGTH - (one.time - one.start));
    find("left").textContent = `${Math.max(left, 0)} seconds left`;
    if (one.time - one.start >= LENGTH) finish();
  }

  function finish() {
    const one = recording, reading = one.start === null ? { bpm: null } : ClimbPulse.read(one.samples.filter(({ time }) => time >= one.start), readings[step]);
    if (!reading.bpm) {
      pause = 0.01;
      lift();
      recording = null;
      ask("No Pulse Found", "Press lightly and hold still. Pressing hard stops the blood flow, and cold fingers have a weak pulse.");
      say("No pulse found. Try again and hold still.");
      return;
    }
    const { values, sampleRate } = reading.signal, rates = ClimbPulse.beatRates(values, (values.length - 1) / sampleRate, Math.round(reading.bpm));
    results[step] = { bpm: Math.round(reading.bpm), quality: reading.quality, delay: one.delay, rates };
    find("live").textContent = results[step].bpm;
    find("left").textContent = "Done";
    say(`${results[step].bpm} beats per minute.`);
    pause = 1.1;
  }

  find("finish").addEventListener("click", () => { if (recording?.start !== null && !pause) finish(); });

  // MARK: The activity

  function up() {
    if (step !== "activity") return;
    goal += 1;
    taps.push(clock);
    wake();
  }

  climb.addEventListener("pointerdown", event => { if (!event.button) up(); });
  climb.addEventListener("click", event => { if (!event.detail) up(); });
  find("done").addEventListener("click", () => { if (step === "activity" && performance.now() > mayTap) go("after"); });

  /** The heart rate goes where the climbing speed of the last seconds takes it, in about 35 seconds. */
  function exert(pass) {
    const time = pass * SPEED, highest = 208 - 0.7 * age.value;
    taps = taps.filter(tap => clock - tap < 8);
    const speed = taps.length * METERS / 8, target = step === "activity" ? rest + (highest - rest) * Math.min(speed / 0.34, 1) : rest + 6;
    if (step === "before") return;
    beat.bpm += (Math.max(target, rest + 6) - beat.bpm) * approach(time, target > beat.bpm ? 35 : 90);
  }

  // MARK: Pictures

  function picture(pass) {
    const time = pass * SPEED;
    if (step === "activity" || step === "after") clock += time;
    since += pass;
    shake *= Math.exp(-pass / 0.18);
    exert(pass);
    beat.go(pass);
    if (pause) {
      pause = Math.max(pause - pass, 0);
      if (!pause && recording) { recording = null; go(order[order.indexOf(step) + 1]); }
    } else if (recording) record(pass);

    if (step === "before" || step === "after") drawRecording(pass);
    else drawStage(pass);
    return Boolean(recording || pause || step === "activity" || jump);
  }

  /** Where the stage is in its room. The stairs go through the whole room, but not on a phone. */
  let room = [0, 0];
  new ResizeObserver(() => {
    const area = find("test").getBoundingClientRect(), place = stage.getBoundingClientRect();
    room = innerWidth > 760 ? [place.left - area.left, place.top - area.top] : [0, 0];
    const set = { left: room[0], top: room[1], wide: area.width, tall: area.height };
    for (const name in set) endless.style.setProperty(`--${name}`, `${set[name]}px`);
    wake();
  }).observe(stage);

  // Ten stairs with the same size, in the points of the app: 361 wide, and as high as there is room.
  const tread = 36.1;
  let bottom = 294, riser = 26, heartSize = 54, walked = 0, hopped = bottom;
  new ResizeObserver(() => {
    const height = 361 * ten.clientHeight / Math.max(ten.clientWidth, 1);
    heartSize = height < 200 ? 44 : 54;
    [bottom, riser] = [height - 6, (height - heartSize - 13) / 9];
    ten.setAttribute("viewBox", `0 0 361 ${height}`);
    const path = Array.from({ length: 10 }, (_, n) => `${n ? "L" : "M"}${n * tread} ${bottom - n * riser}H${(n + 1) * tread}`).join("");
    for (const line of [ahead, done]) line.setAttribute("d", path);
    wake();
  }).observe(ten);

  /** Before the countdown the heart is large and shows what the camera sees. Then it walks up ten stairs. */
  function drawRecording(pass) {
    const isMeasuring = recording?.start != null, quick = still.matches ? 1 : approach(pass, 0.14);
    screen.classList.toggle("measuring", isMeasuring);
    screen.classList.toggle("may-finish", isMeasuring && !pause && recording.time - recording.start >= 10);
    const progress = isMeasuring ? clamp((recording.time - recording.start) / LENGTH, 0, 1) : 0;
    walked = isMeasuring ? progress : 0;
    const x = heartSize / 2 + walked * (361 - heartSize), number = Math.min(Math.trunc(x / tread), 9), floor = bottom - number * riser;
    hopped += (floor - hopped) * (still.matches ? 1 : approach(pass, 0.06));
    big += ((isMeasuring ? 0 : 1) - big) * quick;
    const length = 361 + 9 * riser;
    done.style.strokeDasharray = `${walked === 1 ? length : x + number * riser} ${length}`;
    ahead.style.opacity = done.style.opacity = 1 - big;
    const size = mix(heartSize, Math.min(250, bottom * 0.96), big) * (isOn && !still.matches ? mix(beat.size, 1 + (beat.size - 1) * 0.3, big) : 1);
    const center = [mix(x, 180, big), mix(hopped - heartSize / 2 - 5, bottom / 2, big)];
    tenHeart.setAttribute("transform", `translate(${center[0]} ${center[1]}) scale(${size / 54})`);
    const seen = isOn ? mix(0.72, 1, 1 - beat.glow) : 0;
    tenHeart.style.setProperty("--heart", big < 0.02 ? "" : `color-mix(in srgb, #f0683a ${100 * (1 - big)}%, ${isOn ? `rgb(${215 * seen + 20}, ${36 * seen}, ${22 * seen})` : "#31547c"})`);
    drawPulse();
  }

  /** The last five seconds, filtered, as in PulseLine.swift. */
  function drawPulse() {
    const { pen, width, height } = begin(find("pulse")), signal = recording && ClimbPulse.pulseSignal(recording.samples, 6);
    if (!signal) return;
    const { values, sampleRate } = signal, strongest = Math.max(1, ...values.map(Math.abs)), end = width - 7;
    const points = values.map((value, i) => [end * (1 - (values.length - 1 - i) / sampleRate / 5), height / 2 - value / strongest * (height / 2 - 9)]).filter(([x]) => x > -9);
    pen.strokeStyle = palette(screen)("screen-heart");
    pen.lineWidth = 3;
    pen.beginPath();
    for (const [x, y] of points) pen.lineTo(x, y);
    pen.stroke();
    pen.fillStyle = palette(screen)("cream");
    pen.beginPath();
    pen.arc(...points[points.length - 1], 5, 0, 7);
    pen.fill();
  }

  /** The stairs of the first screen again. This time they pass by under the heart. */
  function drawStage(pass) {
    if (!jump && goal > stairs) jump = { time: 0 };
    let move = { height: 0, lean: 0, press: 0 }, part = 0;
    if (jump) {
      // With many taps waiting, the heart runs.
      jump.time += pass / clamp(0.4 / (goal - stairs), 0.2, 0.34);
      if (jump.time >= 1 || still.matches) [stairs, jump, since] = [still.matches ? goal : stairs + 1, null, 0];
      else [move, part] = [hop(jump.time, true), smooth(jump.time)];
    }
    const { pen, width, height } = begin(endless), color = palette(bench), position = stairs + part;
    // From farther away the running stairs are smaller, so that nothing large flickers.
    far += ((still.matches ? 0 : clamp((goal - stairs - 1) / 3, 0, 1)) - far) * approach(pass, 0.35);
    const w = clamp(stage.clientWidth * 0.24, 74, 112) * mix(1, 0.58, far), h = w * 0.68, depth = [w * 0.44, w * 0.44 / 1.3];
    const x = room[0] + stage.clientWidth * 0.48, floor = room[1] + stage.clientHeight * 0.62;
    const colors = { front: color("paper"), riser: [color("riser"), color("riser-low")], tread: [color("tread-back"), color("tread")] };
    const size = w * 0.98, foot = floor - depth[1] / 2 - move.height * h * 0.95;
    const edge = n => Math.round(x + (n - position - 0.5) * w);
    const place = n => ({ left: edge(n), right: edge(n + 1), top: floor - (n - position) * h, bottom: height, rise: h, depth });

    for (let n = Math.ceil(position + (width - x) / w) + 1; n > position - x / w - 2; n--) {
      const one = place(n);
      drawStep(pen, one, colors);
      if (n > 0 && n % 2 === 0) {
        pen.fillStyle = color("ink");
        pen.font = `700 ${w * 0.3}px "National Park", sans-serif`;
        pen.textAlign = "center";
        pen.fillText(`${n * METERS} m`, one.left + w / 2, one.top + w * 0.42);
      }
    }
    drawShine(pen, place(stairs + Math.round(part)), { x, size, lift: move.height * h * 0.95 / size, glow: beat.glow });

    const side = sizeHeart(hopper, size), press = move.press + (still.matches ? 0 : bounce(since)), tall = beat.size * (1 + press);
    turn += ((jump ? 0.6 : 0) - turn) * approach(pass, 0.13);
    drawHeart({ yaw: turn + (still.matches ? 0 : 0.2 * Math.sin(clock * 0.18)), roll: move.lean, width: beat.size * (1 - 0.6 * press), height: tall, light: 0.12 + 0.6 * beat.glow });
    hopper.style.transform = `translate(${x - room[0] - depth[0] / 2 - side / 2}px, ${foot - room[1] - size * 0.05 - side * (0.5 + 0.366 * tall)}px)`;

    stage.classList.toggle("climbing", taps.length > 0);
    if (step !== "activity") return;
    const seconds = Math.trunc(clock), meters = Math.trunc(goal * METERS);
    find("clock").textContent = `${Math.trunc(seconds / 60)}:${String(seconds % 60).padStart(2, "0")}`;
    find("height").textContent = meters < 2 ? "Measure again as soon as you stop" : `${meters} meters up`;
    drawPassing(part, move.height);
  }

  /** The endless stairs on the screen, see ActiveView.swift. They move with the taps. */
  function drawPassing(part, height) {
    const middle = [361 * 0.4, 330 * 0.62], line = [];
    for (let n = -4; n <= 6; n++) line.push(`${n === -4 ? "M" : "L"}${middle[0] + (n - part - 0.5) * 58} ${middle[1] - (n - part) * 34}h58`);
    passing.querySelector("path").setAttribute("d", line.join(""));
    passing.querySelector("use").setAttribute("transform", `translate(${middle[0]} ${middle[1] - 34 - 22 * height}) scale(${beat.size})`);
  }

  // MARK: The result

  function showResult() {
    const { before, after } = results, top = 208 - 0.7 * age.value;
    const found = ClimbPulse.intensity(before.bpm, after.bpm, Number(age.value), after.delay), change = after.bpm - before.bpm;
    const waited = `You measured ${Math.round(after.delay)} seconds after you stopped.`;
    find("words").textContent = found?.words ?? `${change > 0 ? "+" : change < 0 ? "−" : ""}${Math.abs(change)} BPM`;
    find("because").textContent = found?.explanation ?? "From Before to After.";
    find("remark").textContent = found && (before.quality === "Noisy" || after.quality === "Noisy") ? "One of the signals was noisy, so this can be wrong."
      : found?.isAtLeast ? `${waited} The heart slows down quickly, so the activity was probably harder than this.`
      : found ? "While you moved, your heart rate was probably higher."
      : change > 0 && after.delay > 30 ? `${waited} That is too late to tell how hard the activity was.` : "";

    const expected = Math.round(top / 5) * 5, hasAhead = after.bpm < expected, values = [before.bpm, after.bpm, ...(hasAhead ? [expected] : [])];
    const { corners, landings } = ClimbPulse.stairs(values, 361, 186, 24), y = 90;
    const line = points => points.map(([a, b], i) => `${i ? "L" : "M"}${a} ${b + y}`).join("");
    const reached = landings[1].end, highest = change >= 0 ? 1 : 0;
    const text = (landing, value, name, symbol, style) => `<text class="${style}" x="${landing.x}" y="${landing.y + y - 15}">${value}</text>`
      + name.split("|").map((line, i) => `<text class="small ${style}" x="${landing.x + (symbol ? 9 : 0)}" y="${landing.y + y + 27 + 19 * i}">${line}</text>`).join("")
      + (symbol ? `<use href="#${symbol}" x="${landing.x - name.length * 4.4 - 9}" y="${landing.y + y + 15}" width="13" height="13"/>` : "");
    find("chart").innerHTML = (hasAhead ? `<path class="pale" d="${line(corners)}"/>` : "") + `<path d="${line(corners.slice(0, reached))}"/>`
      + text(landings[0], before.bpm, "Before", "before", "") + text(landings[1], after.bpm, "After", "after", "")
      + (hasAhead ? text(landings[2], expected, "Expected|max", "", "far") : "")
      + `<use href="#heart" x="${landings[highest].x - 20}" y="${landings[highest].y + y - 88}" width="40" height="37"/>`;
    showBeats();
    say(`${find("words").textContent}. ${find("because").textContent}`);
    // The large chart below goes on with these numbers.
    document.dispatchEvent(new CustomEvent("tested", { detail: { before: before.bpm, after: after.bpm, age: Number(age.value) } }));
  }

  /** One dot per beat, as in BeatViolins.swift. */
  function showBeats() {
    const sides = [results.before, results.after], all = sides.flatMap(({ rates, bpm }) => [...rates, bpm]);
    const low = Math.min(...all) - 3, high = Math.max(...all) + 3, y = bpm => 160 - 150 * (bpm - low) / (high - low);
    find("beats").innerHTML = sides.map(({ rates, bpm }, side) => {
      const middle = [84, 252][side], color = `var(--${["before", "after"][side]})`;
      const dots = swarm(rates.map(y), 3.4).map(([x, top]) => `<circle cx="${middle + x}" cy="${top}" r="3" fill="${color}" opacity=".8"/>`);
      return `${dots.join("")}<line x1="${middle - 58}" x2="${middle + 58}" y1="${y(bpm)}" y2="${y(bpm)}"/><text x="${middle + 66}" y="${y(bpm) + 6}">${bpm}</text>`;
    }).join("");
  }

  age.addEventListener("input", () => {
    find("age-value").textContent = age.value;
    fill(age);
    if (step === "result") showResult();
  });
  fill(age);
  find("again").addEventListener("click", () => go("before"));
  bench.addEventListener("keydown", () => { isByKeys = true; });
  bench.addEventListener("pointerdown", () => { isByKeys = false; });

  const wake = animate(bench, picture);
  go("before");
}
