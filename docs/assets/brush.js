// Paints a red brush stroke behind every element with class "brush" (data-brush picks the
// stroke: round, the chosen one and the default, or the dry and marker alternatives). The shape is drawn in SVG from a random number generator
// seeded by the word, so every render of the same word gives the same stroke. The SVG sizes
// itself in em, so it works under the page's 3× zoom. (An SVG is a replaced element: it
// needs an explicit width and height, not left/right/top/bottom, or it falls back to 300 × 150.)
(() => {
  const RED = "#E5412D";
  const rng = seed => () => { seed |= 0; seed = seed + 0x6D2B79F5 | 0; let t = Math.imul(seed ^ seed >>> 15, 1 | seed); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
  const hash = s => { let h = 2166136261; for (const c of s) h = Math.imul(h ^ c.charCodeAt(0), 16777619); return h >>> 0; };
  // Smooth 1-D noise in [-1, 1]: random knots every `step` units, cosine-interpolated.
  const noise = (r, length, step) => {
    const knots = Array.from({ length: Math.ceil(length / step) + 2 }, () => r() * 2 - 1);
    return x => { const i = Math.floor(x / step), f = (x / step) - i, k = (1 - Math.cos(f * Math.PI)) / 2; return knots[i] * (1 - k) + knots[i + 1] * k; };
  };
  const f = n => n.toFixed(2);
  const NS = "http://www.w3.org/2000/svg";
  let count = 0;

  function paint(el) {
    const style = el.dataset.brush || "round", id = `brush${count++}`;
    const r = rng(hash(el.textContent + style + (el.dataset.seed || "")));
    Object.assign(el.style, { position: "relative", display: "inline-block", isolation: "isolate", margin: "0 0.2em", color: el.dataset.ink || "#FCFAF5" });
    const svg = document.createElementNS(NS, "svg");
    Object.assign(svg.style, { position: "absolute", left: "-0.2em", top: "0.08em", width: "calc(100% + 0.44em)", height: "calc(100% - 0.06em)", zIndex: -1, overflow: "visible" });
    svg.setAttribute("aria-hidden", "true");
    el.prepend(svg);
    const box = svg.getBoundingClientRect(), H = 100, W = H * box.width / box.height;
    svg.setAttribute("viewBox", `0 0 ${f(W)} ${H}`);
    svg.setAttribute("preserveAspectRatio", "none");

    const tilt = (r() * 2 - 1) * 5, wave = noise(r, W, 60), edgeA = noise(r, W, 9), edgeB = noise(r, W, 9);
    const centre = x => 51 + tilt * (x / W - 0.5) + wave(x) * 2.5;
    const x0 = W * 0.015, x1 = W * 0.975, N = 90;
    let half, rough = 2.2, streaks = [], fringe = true, cap = "round", grain = 0.18;

    if (style === "marker") {
      half = () => 37; rough = 1.2; fringe = false; cap = "cut"; grain = 0.3;
    } else if (style === "round") {
      half = x => { const u = (x - x0) / (x1 - x0); return 46 - 14 * u - (u > 0.85 ? 10 * ((u - 0.85) / 0.15) ** 2 : 0); };
    } else {
      half = x => { const u = (x - x0) / (x1 - x0); return 41 * (u < 0.06 ? 0.84 + 0.16 * Math.sin(u / 0.06 * Math.PI / 2) : 1) * (u > 0.68 ? 1 - 0.3 * ((u - 0.68) / 0.32) ** 1.6 : 1); };
    }

    const top = [], bottom = [];
    for (let i = 0; i <= N; i++) {
      const x = x0 + (x1 - x0) * i / N, c = centre(x), h = half(x);
      top.push([x, c - h + edgeA(x) * rough]); bottom.push([x, c + h + edgeB(x) * rough]);
    }
    let d = `M ${f(top[0][0])} ${f(top[0][1])}`;
    for (const [x, y] of top) d += ` L ${f(x)} ${f(y)}`;
    // The end: bristles leaving the stroke, or a straight cut for the marker.
    const [ex, ey0] = top[N], ey1 = bottom[N][1];
    if (fringe) {
      const n = 7 + Math.floor(r() * 4);
      for (let j = 1; j <= n; j++) {
        const y = ey0 + (ey1 - ey0) * (j - 0.5) / n, yv = ey0 + (ey1 - ey0) * j / n;
        d += ` L ${f(ex + W * (0.01 + r() * 0.035))} ${f(y)} L ${f(ex - W * r() * 0.03)} ${f(yv)}`;
      }
    } else {
      d += ` L ${f(ex + 6)} ${f((ey0 + ey1) / 2)}`;
    }
    for (let i = N; i >= 0; i--) d += ` L ${f(bottom[i][0])} ${f(bottom[i][1])}`;
    // The start: a blunt, slightly lumpy round end, or a slanted cut.
    const [sx, sy1] = bottom[0], sy0 = top[0][1];
    if (cap === "round") {
      const bulge = style === "round" ? 16 : 7;
      for (let j = 1; j < 8; j++) {
        const a = Math.PI * j / 8, y = (sy0 + sy1) / 2 + (sy1 - sy0) / 2 * Math.cos(a);
        d += ` L ${f(sx - bulge * Math.sin(a) * (0.8 + r() * 0.4))} ${f(y)}`;
      }
    } else {
      d += ` L ${f(sx - 7)} ${f((sy0 + sy1) / 2 + 12)}`;
    }
    d += " Z";

    // Dry-brush streaks: thin gaps that follow the stroke, mostly towards its end.
    const lines = style === "marker" ? 12 : 9;
    for (let j = 0; j < lines; j++) {
      const late = style !== "marker" || j % 3 !== 0;
      const from = late ? x0 + (x1 - x0) * (0.45 + r() * 0.35) : x0 + (x1 - x0) * r() * 0.3;
      const to = late ? x1 + W * 0.05 : from + W * (0.08 + r() * 0.2);
      const off = (r() * 2 - 1) * 0.8, w = style === "marker" ? 0.5 + r() * 1.2 : 0.7 + r() * 2.2;
      let s = "";
      for (let k = 0; k <= 12; k++) { const x = from + (to - from) * k / 12; s += `${k ? "L" : "M"} ${f(x)} ${f(centre(x) + off * half(Math.min(x, x1)))} `; }
      streaks.push(`<path d="${s}" stroke="#000" stroke-width="${f(w)}" stroke-opacity="${f(style === "marker" ? 0.35 + r() * 0.3 : 0.6 + r() * 0.4)}" fill="none" stroke-linecap="round"/>`);
    }
    const strands = style === "round" ? Array.from({ length: 4 }, (_, j) => {
      const y = centre(x1) + (j - 1.5) * 9 + (r() * 2 - 1) * 3, len = W * (0.03 + r() * 0.05);
      return `<path d="M ${f(x1 - W * 0.06)} ${f(y)} Q ${f(x1 + len / 2)} ${f(y + (r() * 2 - 1) * 3)} ${f(x1 + len)} ${f(y + (r() * 2 - 1) * 4)}" stroke="${RED}" stroke-width="${f(1.5 + r() * 2.5)}" stroke-linecap="round" fill="none"/>`;
    }).join("") : "";

    svg.innerHTML = `
      <defs>
        <filter id="${id}-f" x="-10%" y="-20%" width="120%" height="140%">
          <feTurbulence type="fractalNoise" baseFrequency="0.05 0.3" numOctaves="2" seed="${Math.floor(r() * 999)}" result="n"/>
          <feDisplacementMap in="SourceGraphic" in2="n" scale="${style === "marker" ? 2.5 : 4.5}" xChannelSelector="R" yChannelSelector="G" result="d"/>
          <feTurbulence type="fractalNoise" baseFrequency="0.9" numOctaves="1" seed="7" result="g"/>
          <feColorMatrix in="g" type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 -${grain} 1" result="ga"/>
          <feComposite in="d" in2="ga" operator="in"/>
        </filter>
        <mask id="${id}-m" maskUnits="userSpaceOnUse" x="${f(-W * 0.2)}" y="-40" width="${f(W * 1.4)}" height="180">
          <rect x="${f(-W * 0.2)}" y="-40" width="${f(W * 1.4)}" height="180" fill="#fff"/>${streaks.join("")}
        </mask>
      </defs>
      <g filter="url(#${id}-f)"><g mask="url(#${id}-m)"><path d="${d}" fill="${RED}"/>${strands}</g></g>`;
  }

  // Hidden frames (display: none) have no size yet; they are painted when shown.
  const run = () => document.querySelectorAll(".brush:not([data-painted])").forEach(el => { if (el.getClientRects().length) { el.dataset.painted = ""; paint(el); } });
  document.fonts ? document.fonts.ready.then(run) : addEventListener("load", run);
})();
