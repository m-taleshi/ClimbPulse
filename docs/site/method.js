// The method of the app in JavaScript, so that the website can show it at work.
//
// The app is written in Swift and does not use this file. The code here takes the same steps with the
// same constants, and WebsiteTests checks that both give the same heart rates. Change them together.
// docs/PPG_VALIDATION.md explains every step.

const ClimbPulse = (() => {
  "use strict";

  const sum = values => values.reduce((total, value) => total + value, 0);
  const clamp = (value, low, high) => Math.min(Math.max(value, low), high);

  const meanAndDeviation = values => {
    const mean = sum(values) / values.length;
    const variance = values.reduce((total, value) => total + (value - mean) * (value - mean), 0) / values.length;
    return [mean, Math.sqrt(variance)];
  };

  const localMaxima = values => {
    const found = [];
    for (let i = 1; i < values.length - 1; i++) if (values[i] >= values[i - 1] && values[i] > values[i + 1]) found.push(i);
    return found;
  };

  /** Without the straight line that fits the values best. */
  function withoutLinearTrend(values) {
    if (values.length <= 2) return values;
    const middle = (values.length - 1) / 2, mean = sum(values) / values.length;
    let rise = 0, run = 0;
    values.forEach((value, i) => { rise += (i - middle) * (value - mean); run += (i - middle) * (i - middle); });
    const slope = rise / run;
    return values.map((value, i) => value - mean - slope * (i - middle));
  }

  // MARK: Beat count, see PPGProcessor.swift

  /** Puts the samples, { time, value }, on an even time grid. Frames can be dropped or late. */
  function evenlySpaced(samples, lastSeconds = Infinity, sampleRate = undefined) {
    if (!samples.length) return null;
    const end = samples[samples.length - 1].time;
    // Go back from the newest sample until the window ends or the time base breaks.
    let first = samples.length - 1;
    while (first > 0) {
      const step = samples[first].time - samples[first - 1].time;
      if (!(step > 0 && step <= 0.5 && samples[first - 1].time >= end - lastSeconds)) break;
      first -= 1;
    }
    const window = samples.slice(first);
    if (window.length < 2) return null;
    const start = window[0].time;
    const count = sampleRate ? Math.trunc((end - start) * sampleRate + 1e-6) : window.length;
    const rate = sampleRate ?? (window.length - 1) / (end - start);
    let right = 1;
    const values = [];
    for (let i = 0; i < count; i++) {
      const time = start + i / rate;
      while (right < window.length - 1 && window[right].time < time) right += 1;
      const a = window[right - 1], b = window[right];
      values.push(a.value + (b.value - a.value) * clamp((time - a.time) / (b.time - a.time), 0, 1));
    }
    return { start, sampleRate: rate, values };
  }

  const around = (values, i, half) => values.slice(Math.max(0, i - half), Math.min(values.length - 1, i + half) + 1);
  const medianFilter = (values, half) => values.map((_, i) => {
    const window = around(values, i, half).sort((a, b) => a - b);
    return window[Math.trunc(window.length / 2)];
  });
  const movingAverage = (values, half) => values.map((_, i) => {
    const window = around(values, i, half);
    return sum(window) / window.length;
  });

  /** Removes drift and spikes, then scales to zero mean and unit variance. */
  function preprocess(values) {
    const smooth = medianFilter(withoutLinearTrend(values), 2);
    const [middle, spread] = meanAndDeviation(smooth);
    const cap = 3.5 * Math.max(spread, 1e-6);
    const clipped = smooth.map(value => middle + cap * Math.tanh((value - middle) / cap));
    const [mean, deviation] = meanAndDeviation(clipped);
    return clipped.map(value => deviation > 0.0001 ? (value - mean) / deviation : 0);
  }

  /** One-pole high-pass at 0.6 Hz and low-pass at 4 Hz, then light smoothing. */
  function bandPass(values, sampleRate) {
    if (values.length <= 4) return values;
    const step = 1 / sampleRate;
    const slow = 1 / (2 * Math.PI * 0.6), fast = 1 / (2 * Math.PI * 4);
    const keepHigh = slow / (slow + step), keepLow = step / (fast + step);
    const high = [0], both = [0];
    for (let i = 1; i < values.length; i++) high.push(keepHigh * (high[i - 1] + values[i] - values[i - 1]));
    for (let i = 1; i < values.length; i++) both.push(both[i - 1] + keepLow * (high[i] - both[i - 1]));
    return movingAverage(both, Math.trunc(Math.max(3, Math.trunc(sampleRate / 12)) / 2));
  }

  /** The filtered brightness, turned over: a heartbeat is a dip in the light, and becomes a peak. */
  function pulseSignal(samples, lastSeconds = Infinity, fewest = 100) {
    const raw = evenlySpaced(samples, lastSeconds);
    if (!raw || raw.values.length < fewest) return null;
    return { ...raw, values: bandPass(preprocess(raw.values.map(value => -value)), raw.sampleRate) };
  }

  /** Correlation between the signal and itself, `lag` samples later. */
  function similarity(values, lag) {
    let product = 0, early = 0, late = 0;
    for (let i = 0; i < values.length - lag; i++) {
      product += values[i] * values[i + lag];
      early += values[i] * values[i];
      late += values[i + lag] * values[i + lag];
    }
    const scale = Math.sqrt(early * late);
    return scale > 0 ? product / scale : 0;
  }

  /** How alike the signal is to itself after every shift from 0.2 to 1.5 seconds. */
  function similarities({ values, sampleRate }) {
    const shortest = Math.trunc(0.2 * sampleRate);
    const longest = Math.min(Math.ceil(1.5 * sampleRate), Math.trunc(values.length / 2));
    if (!(shortest > 1 && longest > shortest)) return [];
    const all = [];
    for (let lag = shortest - 1; lag <= longest + 1; lag++) all.push({ seconds: lag / sampleRate, value: similarity(values, lag) });
    return all;
  }

  /** Seconds between two beats: the first shift after which the signal repeats itself well. */
  function period(signal) {
    const all = similarities(signal);
    const matches = localMaxima(all.map(one => one.value)).map(i => all[i]);
    if (!matches.length) return null;
    const best = Math.max(...matches.map(match => match.value));
    const first = matches.find(match => match.value >= 0.55 * best);
    return first && first.value >= 0.5 ? first.seconds : null;
  }

  /** The time of every beat in seconds. Of peaks that are too close together, the highest wins. */
  function beatTimes({ values, sampleRate }, period) {
    const [mean, deviation] = meanAndDeviation(values);
    const peaks = localMaxima(values).filter(i => values[i] > mean + 0.3 * deviation);
    const beats = [];
    for (const peak of peaks.sort((a, b) => values[b] - values[a])) {
      if (beats.every(beat => Math.abs(beat - peak) >= 0.6 * period * sampleRate)) beats.push(peak);
    }
    return beats.sort((a, b) => a - b).map(beat => {
      // The top of the parabola through the peak and its two neighbors.
      const left = values[beat - 1], top = values[beat], right = values[beat + 1];
      const curvature = left - 2 * top + right;
      return (beat + (curvature === 0 ? 0 : 0.5 * (left - right) / curvature)) / sampleRate;
    });
  }

  /** Counts the beats. Null with fewer than three regular intervals, or outside 40 to 200 BPM. */
  function countBeats(signal, period) {
    const beats = beatTimes(signal, period);
    const intervals = beats.slice(1).map((beat, i) => beat - beats[i]);
    const regular = intervals.filter(interval => Math.abs(interval - period) <= 0.2 * period);
    if (regular.length < 3) return null;
    const bpm = 60 * regular.length / sum(regular);
    if (Math.round(bpm) < 40 || Math.round(bpm) > 200) return null;
    return { bpm, quality: regular.length >= 0.8 * intervals.length ? "Good" : "Noisy", beats };
  }

  // MARK: Stair-test method, see StairTestMethod.swift and ButterworthFilter.swift

  const settings = {
    before: { band: [0.9, 2.5], order: 4, seconds: 4, overlap: 0.75, similarity: 0.1, beats: 2 },
    after: { band: [1.2, 3.5], order: 2, seconds: 5, overlap: 0.5, similarity: 0.2, beats: 5 },
  };

  const complex = (real, imaginary = 0) => ({ real, imaginary });
  const plus = (a, b) => complex(a.real + b.real, a.imaginary + b.imaginary);
  const minus = (a, b) => complex(a.real - b.real, a.imaginary - b.imaginary);
  const times = (a, b) => complex(a.real * b.real - a.imaginary * b.imaginary, a.real * b.imaginary + a.imaginary * b.real);
  const squaredSize = a => a.real * a.real + a.imaginary * a.imaginary;
  const over = (a, b) => {
    const product = times(a, complex(b.real, -b.imaginary));
    return complex(product.real / squaredSize(b), product.imaginary / squaredSize(b));
  };
  const squareRoot = a => {
    const size = Math.sqrt(squaredSize(a)), half = Math.sqrt((size - a.real) / 2);
    return complex(Math.sqrt((size + a.real) / 2), a.imaginary < 0 ? -half : half);
  };

  /** Keeps one band of frequencies. It runs forwards and backwards, so it moves nothing in time. */
  function butterworth([low, high], order, sampleRate) {
    const bottom = Math.tan(Math.PI * low / sampleRate), top = Math.tan(Math.PI * high / sampleRate);
    const width = top - bottom, center = complex(bottom * top), sections = [];
    let gain = 1;
    for (let i = 0; i < order / 2; i++) {
      const angle = Math.PI * (order + 1 + 2 * i) / (2 * order);
      const pole = complex(Math.cos(angle) * width, Math.sin(angle) * width);
      const root = squareRoot(minus(times(pole, pole), times(complex(4), center)));
      for (const analog of [over(plus(pole, root), complex(2)), over(minus(pole, root), complex(2))]) {
        const digital = over(plus(complex(1), analog), minus(complex(1), analog));
        sections.push([-2 * digital.real, squaredSize(digital)]);
      }
      gain *= width * width / squaredSize(plus(minus(complex(1), pole), center));
    }
    const run = signal => {
      const values = signal.map(value => gain * value);
      for (const [a1, a2] of sections) {
        // Start as if the first value had been there for ever.
        let state1 = -values[0], state2 = state1;
        for (let i = 0; i < values.length; i++) {
          const input = values[i], output = input + state1;
          state1 = state2 - a1 * output;
          state2 = -input - a2 * output;
          values[i] = output;
        }
      }
      return values;
    };
    const margin = 3 * (2 * sections.length + 1);
    return signal => {
      if (signal.length <= margin) return signal.map(() => 0);
      // Continue the signal at both ends, turned around the end point, so that it does not ring there.
      const last = signal.length - 1, before = [], after = [];
      for (let i = margin; i >= 1; i--) before.push(2 * signal[0] - signal[i]);
      for (let i = 1; i <= margin; i++) after.push(2 * signal[last] - signal[last - i]);
      const both = run(run([...before, ...signal, ...after]).reverse()).reverse();
      return both.slice(margin, margin + last + 1);
    };
  }

  const fineFilter = butterworth([0.5, 8], 2, 200);
  const weights = new Map();

  /** Fourier interpolation from 30 to 200 values per second, the same as resample in SciPy. */
  function interpolate(values) {
    const count = values.length;
    if (!weights.has(count)) {
      weights.set(count, Array.from({ length: Math.trunc(count * 200 / 30) }, (_, point) => Float64Array.from({ length: count }, (_, i) => {
        const distance = point * 30 / 200 - i;
        return distance === 0 ? 1 : Math.sin(Math.PI * distance) / (count * Math.tan(Math.PI * distance / count));
      })));
    }
    return weights.get(count).map(row => {
      let total = 0;
      for (let i = 0; i < count; i++) total += row[i] * values[i];
      return total;
    });
  }

  /** The value below which this share of the sorted values lies. */
  const quantile = (sorted, share) => {
    const position = share * (sorted.length - 1), i = Math.trunc(position);
    return i + 1 < sorted.length ? sorted[i] + (sorted[i + 1] - sorted[i]) * (position - i) : sorted[sorted.length - 1];
  };

  /** Peaks on many scales, after Bishop and Ercole: a beat is a top on every scale, up to the one with the most tops. */
  function peaksOnManyScales(signal) {
    const count = signal.length, firstMiss = new Int32Array(count).fill(2 ** 31 - 1);
    let scale = 0, most = 0;
    for (let one = 1; one < Math.trunc((count + 1) / 2) - 1; one++) {
      let tops = 0;
      for (let i = one + 1; i < count - one; i++) {
        if (signal[i] > signal[i - one] && signal[i] > signal[i + one]) tops += 1;
        else if (firstMiss[i] > one) firstMiss[i] = one;
      }
      if (tops > most) [scale, most] = [one, tops];
    }
    const peaks = [];
    if (most > 0) for (let i = scale + 1; i < count - scale; i++) if (firstMiss[i] > scale) peaks.push(i);
    return peaks;
  }

  function windowRate(window, fewest) {
    const beats = peaksOnManyScales(withoutLinearTrend(fineFilter(interpolate(window))));
    if (beats.length < fewest) return null;
    const intervals = beats.slice(1).map((beat, i) => (beat - beats[i]) / 200).sort((a, b) => a - b);
    const quarter = quantile(intervals, 0.25), threeQuarters = quantile(intervals, 0.75), spread = threeQuarters - quarter;
    const usual = intervals.filter(one => one >= Math.max(quarter - spread, 0.3) && one <= Math.min(threeQuarters + spread, 1.5));
    return usual.length < 2 ? null : 60 / quantile(usual, 0.5);
  }

  /** The best match of a window with itself, 0.3 to 1.5 seconds later. */
  function selfSimilarity(window) {
    const power = window.reduce((total, value) => total + value * value, 0);
    if (!(power > 1e-12 * window.length)) return 0;
    let best = -Infinity;
    for (let lag = 9; lag <= 45; lag++) {
      let product = 0;
      for (let i = 0; i < window.length - lag; i++) product += window[i] * window[i + lag];
      best = Math.max(best, product);
    }
    return best / power;
  }

  /** Reads many short windows and takes the middle of their heart rates. A clearer window counts more. */
  function stairTest(brightness, { band, order, seconds, overlap, similarity, beats }) {
    const length = Math.round(seconds * 30);
    if (brightness.length < length) return null;
    const sorted = [...brightness].sort((a, b) => a - b), outliers = Math.trunc(0.01 * sorted.length);
    const limited = brightness.map(value => clamp(value, sorted[outliers], sorted[sorted.length - 1 - outliers]));
    const signal = butterworth(band, order, 30)(withoutLinearTrend(limited));

    const last = signal.length - length, starts = [];
    for (let start = 0; start <= last; start += Math.trunc(length * (1 - overlap))) starts.push(start);
    if (starts[starts.length - 1] !== last) starts.push(last);
    const windows = starts.map(start => {
      const window = signal.slice(start, start + length), alike = selfSimilarity(window);
      return { start: start / 30, seconds, similarity: alike, bpm: alike >= similarity ? windowRate(window, beats) : null };
    });

    const rates = windows.filter(window => window.bpm !== null).sort((a, b) => a.bpm - b.bpm);
    const half = sum(rates.map(rate => rate.similarity)) / 2;
    let reached = 0, bpm = null;
    for (let i = 0; i < rates.length && bpm === null; i++) {
      reached += rates[i].similarity;
      if (reached === half && i + 1 < rates.length) bpm = (rates[i].bpm + rates[i + 1].bpm) / 2;
      else if (reached >= half) bpm = rates[i].bpm;
    }
    return bpm === null ? null : { bpm, similarity: sum(windows.map(window => window.similarity)) / windows.length, signal, windows };
  }

  // MARK: Which of the two, see PulseReader.swift

  /** How strongly the brightness swings at a heart rate. */
  function strength(brightness, bpm) {
    const signal = withoutLinearTrend(brightness), count = signal.length;
    const swings = bpm / 60 * count / 30;
    const lowest = Math.ceil(swings * 0.92), highest = Math.floor(swings * 1.08), near = [];
    for (let one = lowest; one <= highest; one++) near.push(one);
    if (!near.length) near.push(Math.round(swings));
    const strengths = near.map(one => {
      let real = 0, imaginary = 0;
      signal.forEach((value, i) => {
        const faded = value * (1 - Math.cos(2 * Math.PI * i / (count - 1))), angle = 2 * Math.PI * one * i / count;
        real += faded * Math.cos(angle);
        imaginary += faded * Math.sin(angle);
      });
      return real * real + imaginary * imaginary;
    });
    return sum(strengths) / strengths.length;
  }

  /** On its own, the stair-test method finds a heart rate in any noise. This is the check. */
  function isPulse(estimate, brightness) {
    if (estimate.similarity < 1.9 / Math.sqrt(brightness.length / 30)) return false;
    const turned = { sampleRate: 30, values: estimate.signal.map(value => -value) };
    if (countBeats(turned, 60 / estimate.bpm)?.quality !== "Good") return false;
    const pulse = strength(brightness, estimate.bpm);
    return strength(brightness, estimate.bpm / 2) < pulse && strength(brightness, estimate.bpm / 3) < 3 * pulse;
  }

  /**
   * The heart rate in the brightness of a fingertip, or a reading without one.
   * @param samples Of one light, { time, value }. The app also has a second one, the green.
   * @param order Which settings of the stair-test method to try, the most likely ones first.
   * @returns { bpm, quality, method } with everything on the way there, to draw it.
   */
  function read(samples, order = ["before", "after"], lastSeconds = Infinity) {
    const signal = pulseSignal(samples, lastSeconds), nothing = { bpm: null, quality: null, method: null, signal };
    if (!signal) return nothing;
    const brightness = evenlySpaced(samples, lastSeconds, 30).values;
    const alike = similarities(signal), time = period(signal);
    let count = time && countBeats(signal, time);
    // A count of every second beat: the brightness swings much more strongly at twice the rate.
    if (count && strength(brightness, 2 * count.bpm) >= 2 * strength(brightness, count.bpm)) count = null;
    const found = { ...nothing, similarities: alike, period: time };
    if (count?.quality === "Good") return { ...found, ...count, method: "count" };
    let estimate = null;
    for (const name of order) {
      const one = stairTest(brightness, settings[name]);
      estimate ??= one;
      if (one && isPulse(one, brightness)) return { ...found, bpm: one.bpm, quality: "Noisy", method: "stairs", estimate: one };
    }
    return count ? { ...found, ...count, method: "count", estimate } : { ...found, estimate };
  }

  // MARK: Results, see BeatRates.swift, Intensity.swift and StairProfile.swift

  const median = values => {
    const sorted = [...values].sort((a, b) => a - b), middle = Math.trunc(sorted.length / 2);
    return sorted.length % 2 ? sorted[middle] : (sorted[middle - 1] + sorted[middle]) / 2;
  };

  /** The heart rate from each beat to the next, read from a filtered pulse. Unclear ones are left out. */
  function beatRates(values, duration, bpm) {
    const step = duration / Math.max(values.length - 1, 1), period = 60 / bpm / step, last = values.length - 1;
    const slopes = values.map((_, i) => (values[Math.min(i + 1, last)] - values[Math.max(i - 1, 0)]) / (Math.min(i + 1, last) - Math.max(i - 1, 0)));
    const steepest = [];
    for (let i = 1; i < last; i++) if (slopes[i] > 0 && slopes[i] >= slopes[i - 1] && slopes[i] > slopes[i + 1]) steepest.push(i);
    const beats = [];
    for (const i of steepest.sort((a, b) => slopes[b] - slopes[a])) if (beats.every(beat => Math.abs(beat - i) >= 0.6 * period)) beats.push(i);
    beats.sort((a, b) => a - b);
    const rises = beats.map(beat => slopes[beat]), reach = Math.ceil(0.28 * period);
    const times = beats.filter((_, i) => rises[i] >= 0.35 * median(around(rises, i, 4))).map(beat => {
      // Half way up from the foot to the top of a beat.
      let foot = Math.max(beat - reach, 0), top = beat;
      for (let i = foot; i <= beat; i++) if (values[i] < values[foot]) foot = i;
      for (let i = beat; i <= Math.min(beat + reach, last); i++) if (values[i] > values[top]) top = i;
      const half = (values[foot] + values[top]) / 2;
      for (let i = foot; i < Math.max(top, foot); i++) {
        if (values[i] < half && half <= values[i + 1]) return i + (half - values[i]) / (values[i + 1] - values[i]);
      }
      return beat;
    });
    const intervals = times.slice(1).map((time, i) => (time - times[i]) * step);
    const regular = intervals.filter((interval, i) => {
      const usual = median(around(intervals, i, 4));
      return Math.abs(interval - usual) <= 0.3 * usual;
    });
    return regular.map(interval => 60 / interval);
  }

  const levels = [
    { name: "very light", start: 0 }, { name: "light", start: 0.3 }, { name: "moderate", start: 0.4 },
    { name: "vigorous", start: 0.6 }, { name: "near maximal", start: 0.9 },
  ];

  /**
   * How hard an activity was for the heart, in the words of the app. Null where the app gives no estimate.
   * @param delay Seconds from the end of the activity to the beginning of the After.
   */
  function intensity(before, after, age, delay = 0) {
    if (after <= before || before > 100 || age < 18) return null;
    const highest = 208 - 0.7 * age, isAtLeast = delay > 30;
    const share = top => Math.min((after - before) / Math.max(top - before, 1), 1);
    const level = top => levels.findLast(one => share(top) >= one.start).name;
    const easiest = level(highest + 10), hardest = isAtLeast ? easiest : level(highest - 10);
    if (isAtLeast && easiest === levels[0].name) return null;
    const words = isAtLeast ? `at least ${easiest}` : easiest === hardest ? easiest : `${easiest} to ${hardest}`;
    const rise = `Your heart rate rose from ${before} to ${after} BPM.`, roundedHighest = Math.round(highest / 5) * 5;
    return {
      highest, roundedHighest, isAtLeast, easiest, hardest,
      words: words[0].toUpperCase() + words.slice(1),
      explanation: after < highest
        ? `${rise} That is about ${Math.round(share(highest) * 20) * 5}% of the way to the highest one expected at your age, around ${roundedHighest}.`
        : `${rise} The highest one expected at your age is around ${roundedHighest}.`,
    };
  }

  /** The heart rates at which the levels begin. */
  const limits = (before, age) => levels.slice(1).map(({ name, start }) => ({ name, bpm: before + start * (208 - 0.7 * age - before) }));

  /** The line of a stair chart. Every value is a landing, and one step stands for about 20 BPM. */
  function stairs(values, width, height, stepWidth, largestScale = 2.4) {
    const lowest = Math.min(...values), highest = Math.max(...values);
    const scale = Math.min(height / Math.max(highest - lowest, 1), largestScale * stepWidth / 24);
    const steps = values.slice(1).map((value, i) => Math.max(1, Math.round(Math.abs(value - values[i]) / 20)));
    const small = sum(steps.map(count => count - 1));
    const step = small ? Math.min(stepWidth, width * 0.42 / small) : 0, landing = (width - step * small) / values.length;
    const y = value => height - (value - lowest) * scale;
    const corners = [], landings = [];
    let x = 0;
    values.forEach((value, i) => {
      if (i) {
        for (let number = 1; number < steps[i - 1]; number++) {
          const level = values[i - 1] + (value - values[i - 1]) / steps[i - 1] * number;
          corners.push([x, y(level)], [x + step, y(level)]);
          x += step;
        }
      }
      corners.push([x, y(value)], [x + landing, y(value)]);
      landings.push({ x: x + landing / 2, y: y(value), width: landing, end: corners.length });
      x += landing;
    });
    return { corners, landings, scale };
  }

  // MARK: Computed fingertips, see SyntheticPPG.swift in the tests

  /** SplitMix64, from -1 to 1. The same seed always gives the same noise. */
  function noiseFrom(seed) {
    const mask = (1n << 64n) - 1n;
    let state = BigInt(seed);
    return () => {
      state = (state + 0x9E3779B97F4A7C15n) & mask;
      let z = state;
      z = ((z ^ (z >> 30n)) * 0xBF58476D1CE4E5B9n) & mask;
      z = ((z ^ (z >> 27n)) * 0x94D049BB133111EBn) & mask;
      z = z ^ (z >> 31n);
      return Number(z >> 11n) / 2 ** 53 * 2 - 1;
    };
  }

  /** The brightness of a fingertip for a list of beats: a dip per heartbeat with a smaller second one, on slow breathing. */
  function brightnessOf(beats, duration, noise, random) {
    let first = 0;
    return Array.from({ length: Math.trunc(duration * 30) }, (_, i) => {
      const time = i / 30;
      let blood = 0.3 * Math.sin(2 * Math.PI * 0.25 * time) + noise * random();
      while (beats[first] <= time - 3) first += 1;
      for (let one = first; one + 1 < beats.length && beats[one] < time + 3; one++) {
        // Pulses get narrower as beats get closer, by about the square root.
        const scale = Math.sqrt(beats[one + 1] - beats[one]);
        blood += Math.exp(-(((time - beats[one] - 0.18 * scale) / (0.15 * scale)) ** 2));
        blood += 0.4 * Math.exp(-(((time - beats[one] - 0.52 * scale) / (0.16 * scale)) ** 2));
      }
      return { time, value: 100 - 4 * blood };
    });
  }

  /**
   * A pulse on a brightness that wanders, as when the pressure of the finger changes.
   * @param bpm A number, or a function of the seconds for a heart that gets slower.
   */
  function fingertip({ bpm, wander = 0, noise = 0.1, variation = 0.04, duration = 30, seed = 1 }) {
    const at = typeof bpm === "function" ? bpm : () => bpm, random = noiseFrom(seed), beats = [-60 / at(0)];
    while (beats[beats.length - 1] < duration + 3) {
      const last = beats[beats.length - 1];
      beats.push(last + 60 / at(Math.max(last, 0)) * (1 + variation * random()));
    }
    const samples = brightnessOf(beats, duration, noise, random);
    const level = scene({ wander, noise: 0, duration, seed: seed + 1000 });
    const inside = beats.filter(beat => beat >= 0 && beat < duration);
    return {
      samples: samples.map(({ time, value }, i) => ({ time, value: value + level[i].value - 100 })),
      bpm: 60 * (inside.length - 1) / (inside[inside.length - 1] - inside[0]),
    };
  }

  /** A camera without a finger: brightness that wanders, or plain noise when `wander` is 0. */
  function scene({ wander, noise, duration, seed }) {
    const random = noiseFrom(seed);
    let level = 100;
    return Array.from({ length: Math.trunc(duration * 30) }, (_, i) => {
      level += wander * random();
      return { time: i / 30, value: level + noise * random() };
    });
  }

  /** 30 seconds of a finger that moves irregularly and has no pulse, about `rate` swings a minute. */
  function movement({ rate, seed }) {
    const damping = Math.exp(-0.6 * Math.PI / 30);
    let last = 0, beforeLast = 0;
    return scene({ wander: 0, noise: 1, duration: 40, seed }).map(({ time, value }) => {
      const swing = value - 100 + 2 * damping * Math.cos(2 * Math.PI * rate / 60 / 30) * last - damping * damping * beforeLast;
      [last, beforeLast] = [swing, last];
      return { time, value: 100 + swing };
    }).slice(-900);
  }

  return { read, pulseSignal, beatRates, intensity, limits, stairs, fingertip, scene, movement };
})();
