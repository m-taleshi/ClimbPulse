// A signal to play with. Computed light goes through the method of the app, and every step is drawn.

{
  const { animate, begin, clamp, fill, find, mix, palette, smooth, still } = Page;
  const LENGTH = 30, WRONG = 5;
  const lab = find("lab"), rows = find("rows"), verdict = find("verdict"), knobs = { rate: find("knob-rate"), wander: find("knob-wander"), noise: find("knob-noise") };
  let seed = 2, light = [], reading = null, truth = null, isNew = true, isChanged = true, drawn = 0, cursor = null, tries = 0, fooled = 0;

  // MARK: The signal and its reading

  const what = () => lab.querySelector("input[name=what]:checked").value;

  function compute() {
    const kind = what(), { rate, wander, noise } = Object.fromEntries(Object.entries(knobs).map(([name, input]) => [name, Number(input.value)]));
    truth = null;
    if (kind === "finger") ({ samples: light, bpm: truth } = ClimbPulse.fingertip({ bpm: rate, wander, noise, seed }));
    else light = kind === "moving" ? ClimbPulse.movement({ rate, seed }) : ClimbPulse.scene({ wander, noise, duration: LENGTH, seed });
    const start = light[0].time;
    light = light.map(({ time, value }) => ({ time: time - start, value }));
    // A slow pulse is read as in a Before recording, a fast one as in an After.
    reading = ClimbPulse.read(light, rate < 110 ? ["before", "after"] : ["after", "before"]);
    const isWrong = reading.bpm !== null && (truth === null || Math.abs(reading.bpm - truth) > WRONG);
    if (isNew && tries) fooled += isWrong;
    judge(kind, isWrong);
  }

  /** The time and the rate of every interval, or of every short window. */
  function parts() {
    if (reading.method === "count") {
      return reading.beats.slice(1).map((beat, i) => {
        const start = reading.beats[i], interval = beat - start;
        return { start, end: beat, bpm: 60 / interval, isUsed: Math.abs(interval - reading.period) <= 0.2 * reading.period };
      });
    }
    return (reading.estimate?.windows ?? []).filter(window => window.bpm).map(({ start, seconds, bpm, similarity }) => ({ start, end: start + seconds, bpm, similarity, isUsed: true }));
  }

  function judge(kind, isWrong) {
    const { bpm, method } = reading, all = parts(), regular = all.filter(part => part.isUsed).length, quality = reading.quality ?? "None";
    verdict.dataset.quality = quality;
    verdict.classList.toggle("wrong", isWrong);
    find("found").textContent = bpm === null ? "––" : Math.round(bpm);
    find("quality").textContent = bpm === null ? "No heart rate" : quality;
    find("why").textContent = bpm === null ? "This does not repeat like a pulse."
      : method === "stairs" ? `Too uneven to count, so the app reads ${reading.estimate.windows.length} short windows instead.`
      : quality === "Good" ? `${regular} of ${all.length} intervals are regular.` : `Only ${regular} of ${all.length} intervals are regular.`;
    find("truth").textContent = kind === "finger"
      ? (isWrong ? `Fooled. The computed pulse has ${Math.round(truth)} BPM.` : bpm === null ? `There was a pulse, with ${Math.round(truth)} BPM.` : `The computed pulse has ${Math.round(truth)} BPM.`)
      : isWrong ? (kind === "moving" ? "Fooled by movement. That is a known limit." : "Fooled. There is no finger.")
      : kind === "moving" ? "Right. This is only movement." : "Right. There is no finger.";
    find("count-text").textContent = method === "count" || !all.length ? "The app finds how often the signal repeats, then every beat. Each dot is the heart rate from one beat to the next."
      : "The beats are too uneven to count. Each line is the heart rate of one short window. A clearer window counts more.";
    if (tries) find("score").textContent = `${tries} new signal${tries > 1 ? "s" : ""}, fooled ${fooled === 0 ? "never" : fooled === 1 ? "once" : `${fooled} times`}.`;
  }

  // MARK: Pictures

  const steps = [1, 2, 5, 10, 20, 50];

  function picture(pass) {
    if (isChanged) {
      compute();
      if (isNew) drawn = still.matches ? 1 : 0;
      [isChanged, isNew] = [false, false];
    } else if (drawn >= 1 && !cursor?.isNew) return false;
    if (cursor) cursor.isNew = false;
    drawn = Math.min(drawn + pass / 1.1, 1);

    const color = palette(lab), isSmall = innerWidth <= 760, from = isSmall ? LENGTH - 10 : 0, gutter = isSmall ? 34 : 46;
    const all = parts(), beats = reading.method === "count" ? reading.beats : [];
    const row = (name, draw) => {
      const { pen, width, height } = begin(find(`row-${name}`)), x = time => gutter + (time - from) / (LENGTH - from) * (width - gutter - 12);
      pen.font = `500 ${isSmall ? 13 : 14}px "Hanken Grotesk", sans-serif`;
      pen.save();
      pen.beginPath();
      pen.rect(0, 0, mix(gutter, width, smooth(drawn)), height);
      pen.clip();
      draw(pen, x, width, height);
      pen.restore();
      if (cursor && cursor.time >= from) {
        pen.fillStyle = color("sky-soft");
        pen.fillRect(x(cursor.time) - 0.5, 0, 1, height - (name === "count" ? 24 : 0));
      }
      return { pen, x, width, height };
    };
    const curve = (pen, points, tone, size) => {
      pen.strokeStyle = tone;
      pen.lineWidth = size;
      pen.beginPath();
      for (const [x, y] of points) if (x > gutter - 2) pen.lineTo(x, y);
      pen.stroke();
    };
    const guides = (pen, x, height) => {
      pen.fillStyle = "#ffffff1f";
      for (const beat of beats) if (beat >= from) pen.fillRect(x(beat) - 0.5, 0, 1, height);
    };
    const caption = (pen, text) => { pen.fillStyle = color("sky-soft"); pen.textAlign = "left"; pen.fillText(text, 0, 14); };

    row("capture", (pen, x, width, height) => {
      const seen = light.filter(({ time }) => time >= from), values = seen.map(({ value }) => value), low = Math.min(...values), high = Math.max(...values);
      guides(pen, x, height);
      caption(pen, "Light");
      curve(pen, seen.map(({ time, value }) => [x(time), height - 10 - (value - low) / (high - low) * (height - 20)]), color("cream"), 1.6);
    });

    row("clean", (pen, x, width, height) => {
      // The windows of the stair-test method are read from their own filter.
      const own = reading.method === "stairs" ? { start: 0, sampleRate: 30, values: reading.estimate.signal.map(value => -value) } : reading.signal;
      const points = own.values.map((value, i) => [own.start + i / own.sampleRate, value]).filter(([time]) => time >= from);
      const strongest = Math.max(...points.map(([, value]) => Math.abs(value))), y = value => height / 2 - value / strongest * (height / 2 - 12);
      guides(pen, x, height);
      caption(pen, "Pulse");
      curve(pen, points.map(([time, value]) => [x(time), y(value)]), color("heart"), 2.2);
      pen.fillStyle = color("cream");
      for (const beat of beats) if (beat >= from) {
        pen.beginPath();
        pen.arc(x(beat), y(own.values[Math.round(beat * own.sampleRate)]), 3.4, 0, 7);
        pen.fill();
      }
    });

    const middle = reading.bpm ?? (all.length ? all.map(part => part.bpm).sort((a, b) => a - b)[all.length >> 1] : 100);
    const low = Math.max(Math.min(middle - 22, ...all.map(part => part.bpm - 6)), 20), high = Math.min(Math.max(middle + 22, ...all.map(part => part.bpm + 6)), 240);
    let y = null;
    const count = row("count", (pen, x, width, height) => {
      y = bpm => 10 + (high - clamp(bpm, low, high)) / (high - low) * (height - 44);
      caption(pen, "BPM");
      const step = steps.find(one => (high - low) / one <= 4) ?? 50;
      pen.fillStyle = color("sky-soft");
      for (let bpm = Math.ceil(low / step) * step; bpm <= high; bpm += step) {
        if (y(bpm) < 26) continue;
        pen.fillText(bpm, 0, y(bpm) + 5);
        pen.globalAlpha = 0.16;
        pen.fillRect(gutter, y(bpm), width - gutter - 12, 1);
        pen.globalAlpha = 1;
      }
      pen.textAlign = "center";
      for (let time = from; time <= LENGTH; time += isSmall ? 2 : 5) pen.fillText(time === from ? `${time} s` : time, clamp(x(time), 12, width - 9), height - 3);
      if (reading.bpm !== null) {
        pen.fillStyle = color("heart");
        pen.fillRect(gutter, y(reading.bpm) - 2.5, width - gutter - 12, 5);
      }
      const isActive = part => cursor && cursor.time >= part.start && cursor.time < part.end;
      for (const part of all) {
        if (part.end < from) continue;
        pen.globalAlpha = part.similarity === undefined ? 1 : clamp(0.2 + part.similarity, 0.25, 1);
        pen.fillStyle = pen.strokeStyle = color("cream");
        pen.lineWidth = 2;
        if (part.similarity === undefined) {
          pen.beginPath();
          pen.arc(x((part.start + part.end) / 2), y(part.bpm), isActive(part) ? 7 : 4.2, 0, 7);
          part.isUsed ? pen.fill() : pen.stroke();
        } else {
          pen.lineWidth = 3;
          pen.beginPath();
          pen.moveTo(Math.max(x(part.start), gutter), y(part.bpm));
          pen.lineTo(x(part.end), y(part.bpm));
          pen.stroke();
        }
        pen.globalAlpha = 1;
      }
      if (!all.length) {
        pen.fillStyle = color("sky-soft");
        pen.textAlign = "left";
        pen.fillText("Nothing here repeats after 0.3 to 1.5 seconds.", gutter + 14, height / 2 - 6);
      }
    });

    // What is under the pointer.
    if (cursor && cursor.time >= from) {
      const { pen, x, width } = count, part = all.find(({ start, end }) => cursor.time >= start && cursor.time < end);
      const text = !part ? `${cursor.time.toFixed(1)} s` : part.similarity === undefined ? `${(part.end - part.start).toFixed(2)} s from beat to beat: ${Math.round(part.bpm)} BPM` : `${part.end - part.start} seconds: ${Math.round(part.bpm)} BPM`;
      pen.font = `640 14px "Hanken Grotesk", sans-serif`;
      const wide = pen.measureText(text).width + 22, left = clamp(x(cursor.time) - wide / 2, gutter, width - wide), top = part && y(part.bpm) < 62 ? 84 : 2;
      pen.fillStyle = color("cream");
      pen.beginPath();
      pen.roundRect(left, top, wide, 28, 14);
      pen.fill();
      pen.fillStyle = "#002448";
      pen.textAlign = "left";
      pen.fillText(text, left + 11, top + 19);
    }
    return drawn < 1;
  }

  // MARK: Controls

  const wake = animate(lab, picture);
  const change = isFresh => { [isChanged, isNew] = [true, isNew || isFresh]; wake(); };

  function show() {
    const kind = what();
    find("knob-rate-name").textContent = kind === "moving" ? "Swings a minute" : "Heart rate";
    // Movement has no other settings, and nothing has no rate.
    for (const [name, input] of Object.entries(knobs)) {
      input.disabled = kind === "moving" ? name !== "rate" : kind === "nothing" && name === "rate";
      input.closest(".knob").classList.toggle("off", input.disabled);
      lab.querySelector(`output[for=${input.id}]`).textContent = name === "rate" ? input.value : Number(input.value).toFixed(1);
      fill(input);
    }
  }

  for (const input of Object.values(knobs)) input.addEventListener("input", () => { show(); change(false); });
  for (const input of lab.querySelectorAll("input[name=what]")) input.addEventListener("change", () => { show(); change(true); });
  find("fresh").addEventListener("click", () => {
    seed = Math.trunc(1e6 * Math.random());
    tries += 1;
    change(true);
  });
  rows.addEventListener("pointermove", event => {
    const canvas = event.target.closest("canvas");
    if (!canvas) { if (cursor) { cursor = null; change(false); } return; }
    const isSmall = innerWidth <= 760, gutter = isSmall ? 34 : 46, box = canvas.getBoundingClientRect(), from = isSmall ? LENGTH - 10 : 0;
    cursor = { time: clamp(from + (event.clientX - box.left - gutter) / (box.width - gutter - 12) * (LENGTH - from), from, LENGTH - 0.01), isNew: true };
    wake();
  });
  rows.addEventListener("pointerleave", () => { cursor = null; change(false); });
  new ResizeObserver(() => change(false)).observe(rows);
  document.fonts.ready.then(() => change(false));
  show();
}
