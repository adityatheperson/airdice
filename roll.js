const pods = document.querySelector("#pods"),
  die = document.querySelector(".die"),
  caption = document.querySelector("#caption");
const reduced = matchMedia("(prefers-reduced-motion:reduce)");
const rolls = [];
function face(n, element = die) {
  element.replaceChildren();
  for (const pos of ["", "4", "08", "048", "0268", "02468", "023568"][n]) {
    const pip = document.createElement("i");
    pip.style.left = 24 + (pos % 3) * 26 + "%";
    pip.style.top = 24 + Math.floor(pos / 3) * 26 + "%";
    element.append(pip);
  }
}
face(5);
const hint = document.querySelector(".hint span");
const record = document.querySelector(".record");

const scene = document.querySelector(".scene");
let lastStroke = null,
  count = 0;
const replay = document.querySelector("#repeat");
const slip = document.querySelector(".slip");
let lastId = "",
  nextId = 0,
  presetId;
const primary = document.querySelector("#roll");
function actionLabel(label) {
  primary.querySelector("span").textContent =
    label ||
    (count === 1
      ? "Replay to compare"
      : count
        ? "Replay Shake " + lastId
        : "Try a sample shake");
  for (const control of [primary, replay, ...slip.querySelectorAll("button")]) {
    if (label) control.setAttribute("aria-disabled", "true");
    else control.removeAttribute("aria-disabled");
  }
  replay.firstChild.textContent = label || "Replay Shake " + lastId + " ";
}
function letter(index) {
  return (
    (index > 26 ? letter(Math.floor((index - 1) / 26)) : "") +
    String.fromCharCode(65 + ((index - 1) % 26))
  );
}
replay.onclick = () => roll(lastStroke, lastId);
function remember(n, source) {
  engrave(lastStroke);
  lastId = source || letter(++nextId);
  const id = lastId;
  document.querySelector(".imprint b").textContent = id;
  document.querySelector(".ticketHead small").textContent = "Shake " + id;
  document.querySelector("#again").textContent = "Back to Shake " + id;
  const departing = slip.children[4]?.contains(document.activeElement);
  const entry = document.createElement("div");
  entry.setAttribute("role", "listitem");
  entry.innerHTML =
    '<button><span></span><svg viewBox="0 0 160 32" aria-hidden="true"><path/></svg><b></b><i aria-hidden="true">↻</i></button>';
  entry.querySelector("span").textContent =
    "Roll " + String(++count).padStart(2, "0");
  entry.querySelector("path").setAttribute("d", signature.getAttribute("d"));
  entry.querySelector("b").textContent = n;
  const button = entry.querySelector("button");
  const saved = lastStroke.slice();
  entry.dataset.shake = id;
  button.setAttribute(
    "aria-label",
    "Replay shake " + id + " (simulated result " + n + ")",
  );
  button.onclick = () => roll(saved, id);
  const identify = (active) => {
    if (active && busy) return;
    if (active && !reduced.matches) {
      const path = entry.querySelector("path");
      const length = path.getTotalLength();
      path.animate(
        [
          { strokeDasharray: length + " " + length, strokeDashoffset: length },
          { strokeDasharray: length + " " + length, strokeDashoffset: 0 },
        ],
        { duration: 470 },
      );
    }
    for (const line of slip.children)
      line.classList.toggle("preview", active && line.dataset.shake === id);
  };
  button.onmouseenter = button.onfocus = () => identify(true);
  button.onmouseleave = button.onblur = () => identify(false);
  entry.querySelector("span").innerHTML += "<small>Shake " + id + "</small>";
  for (const line of slip.children) line.classList.remove("preview");
  slip.prepend(entry);
  if (departing) button.focus({ preventScroll: true });
  if (slip.children.length > 5) slip.lastChild.remove();
  const matching = Array.from(slip.children).filter(
    (item) => item.dataset.shake === id,
  );
  for (const item of slip.children)
    item.classList.toggle("match", item.dataset.shake === id);
  const results = matching.map((item) => item.querySelector("b").textContent);
  const comparison = document.querySelector("#comparison");
  comparison.replaceChildren();
  const title = document.createElement("span");
  title.textContent =
    "Shake " +
    id +
    " · " +
    matching.length +
    (matching.length === 1
      ? " roll with this motion"
      : " rolls with this motion");
  comparison.append(title);
  for (const [i, result] of results.entries()) {
    const badge = document.createElement("b");
    badge.textContent = result;
    const number = matching[i].querySelector("span").firstChild.data;
    const tag = document.createElement("small");
    tag.textContent = number;
    badge.append(tag);
    comparison.append(badge);
  }
  document.querySelector("#proof").hidden = false;
  if (!reduced.matches)
    entry.animate(
      { transform: ["translateY(-16px)", "none"], opacity: [0, 1] },
      { duration: 300 },
    );

  record.hidden = false;
  record.querySelector("strong").textContent = "Simulation · Roll " + count;
  const headline = document.querySelector("#top h1");
  const words = ["", "one", "two", "three", "four", "five", "six"];
  headline.innerHTML = "You rolled<br><em>a " + words[n] + ".</em>";
  if (!reduced.matches)
    headline.querySelector("em").animate(
      [
        { opacity: 1, transform: "translateY(5%) rotate(-3deg)" },
        { opacity: 1, transform: "none" },
      ],
      { duration: 240, easing: "ease-out" },
    );
  const previous = results[1];
  const story = document.querySelector("#top .copy p");
  story.textContent = previous
    ? Number(previous) === n
      ? "Shake " +
        id +
        " rolled " +
        n +
        " again. A fresh roll can land on the same face."
      : "Shake " +
        id +
        " rolled " +
        previous +
        " last time and " +
        n +
        " this time. Same motion, different result."
    : "Replay Shake " +
      id +
      " to compare results, or drag the AirPods to draw a new shake.";

  document.querySelector(".rail").classList.add("landed");
  if (!reduced.matches)
    document
      .querySelector(".rail")
      .animate([{ opacity: 0.35 }, { opacity: 1 }, { opacity: 0.65 }], {
        duration: 800,
      });
  if (!reduced.matches)
    record
      .querySelector("strong")
      .animate(
        { transform: ["scale(1.1) rotate(2deg)", "scale(.92)", "scale(1)"] },
        { duration: 340 },
      );
}
let drag,
  busy = false;
const flight = document.querySelector(".flight");
const route = flight.querySelector("path");
const dot = flight.querySelector("circle");
function plot(points) {
  const rect = scene.getBoundingClientRect();
  const compact = matchMedia("(max-width:760px)").matches;
  const w = rect.width,
    h = rect.height;
  const bend = compact ? 0.48 * w : 0.51 * w;
  const y = compact
    ? h * 0.32
    : document.querySelector(".crest").getBoundingClientRect().top -
      rect.top +
      12;
  const span = compact ? w * 0.18 : w * 0.2;
  const d = span / (points.length - 1);
  let path = compact
    ? "M" + 0.28 * w + " " + 0.49 * h + " Q" + 0.37 * w + " " + 0.32 * h + " "
    : "M" + 0.185 * w + " " + h * 0.41 + " Q" + 0.31 * w + " " + y + " ";
  path += bend - span / 2 + " " + y;
  points.slice(1).forEach((v, i) => {
    const mid = bend - span / 2 + (i + 0.5) * d;
    path +=
      " C" +
      mid +
      " " +
      (y + points[i]) +
      " " +
      mid +
      " " +
      (y + v) +
      " " +
      (mid + d / 2) +
      " " +
      (y + v);
  });
  path += compact
    ? " Q" + 0.61 * w + " " + 0.3 * h + " " + 0.66 * w + " " + 0.45 * h
    : " Q" + 0.73 * w + " " + y + " " + 0.835 * w + " " + 0.4 * h;
  route.setAttribute("d", path);
  dot.style.offsetPath = 'path("' + path + '")';
}
const signature = document.querySelector(".signature path");
// The drawn line follows the pointer. It has no role in choosing a face.
const tapPattern = [0, 12, -12, 10, -8, 6, -4, 0];
engrave(tapPattern);
function drawStroke(samples) {
  const points = samples.length > 1 ? samples : tapPattern;
  const curve = (x, y, scale) => {
    const dx = 118 / (points.length - 1);
    return points
      .slice(1)
      .map((v, i) => {
        const mid = x + dx * (i + 0.5);
        return (
          " C" +
          mid +
          " " +
          (y + points[i] * scale) +
          " " +
          mid +
          " " +
          (y + v * scale) +
          " " +
          (x + (i + 1) * dx) +
          " " +
          (y + v * scale)
        );
      })
      .join("");
  };
  signature.setAttribute(
    "d",
    "M0 16 H12" + curve(12, 16, 1) + " Q145 16 160 16",
  );
  plot(points);
}
function roll(samples, source = 0) {
  if (busy || drag) return;
  busy = true;
  lastStroke =
    Array.isArray(samples) && samples.length > 1 ? samples : tapPattern;
  if (lastStroke === tapPattern) source = presetId ||= letter(++nextId);
  drawStroke(lastStroke);
  actionLabel("Rolling…");
  if (!reduced.matches) {
    dot.animate(
      { offsetDistance: ["0%", "100%"] },
      { duration: 685, easing: "ease-in-out", fill: "forwards" },
    );
    document.querySelector(".left").animate(
      {
        transform: [
          "rotate(7deg)",
          "translateY(-5%) rotate(-4deg)",
          "rotate(7deg)",
        ],
      },
      { duration: 510 },
    );
  }
  hint.textContent = "Rolling…";
  scene.dataset.action = "roll";
  const duration = reduced.matches ? 0 : 760;
  if (duration) {
    pods.animate(
      {
        transform: [...lastStroke, 0].map(
          (x) => "translateX(" + x + "%) rotate(" + x + "deg)",
        ),
      },
      { duration: 570 },
    );
    die.animate(
      {
        transform: [
          "none",
          "rotate(18deg) scale(.86)",
          "rotate(-14deg)",
          "none",
        ],
      },
      { duration: 380, iterations: 2 },
    );
  }
  caption.textContent = "Rolling…";
  const timer = setInterval(() => face(1 + Math.floor(Math.random() * 6)), 104);
  setTimeout(() => {
    clearInterval(timer);
    const n = 1 + Math.floor(Math.random() * 6);
    face(n);
    rolls.unshift(n);
    if (rolls.length > 5) rolls.pop();
    document.querySelector("#history").textContent = rolls
      .concat(Array(5 - rolls.length).fill("–"))
      .join("　");
    caption.textContent = "Rolled " + n;
    remember(n, source);
    document.querySelector(".sr").textContent =
      "Shake " +
      lastId +
      ". Simulated roll " +
      n +
      ". Recent rolls " +
      rolls.join(", ");
    scene.classList.add("played");
    hint.textContent = "Drag again";
    scene.dataset.action = "";

    busy = false;
    actionLabel();
  }, duration);
}
let dragSignature = "";
pods.onpointerdown = (e) => {
  if (busy || !e.isPrimary || e.button !== 0) return;
  dragSignature = signature.getAttribute("d");
  pods.setPointerCapture(e.pointerId);
  actionLabel("Let go to roll");
  drag = {
    id: e.pointerId,
    x: e.clientX,
    y: e.clientY,

    samples: [0],
  };
  plot(tapPattern);
  hint.textContent = "Let go to roll";
  scene.dataset.action = "shake";
};
pods.onpointermove = (e) => {
  if (drag?.id !== e.pointerId) return;
  const x = Math.min(60, Math.max(-60, e.clientX - drag.x)),
    y = Math.min(45, Math.max(-45, e.clientY - drag.y));
  pods.style.transform =
    "translate(" + x + "px," + y + "px) rotate(" + x / 3 + "deg)";
  drag.samples.push(Math.max(-14, Math.min(14, (x + y) / 3)));
  if (drag.samples.length > 64) drag.samples.shift();
  drawStroke(drag.samples);
  caption.textContent = "Shaking…";
};
pods.onpointerup = pods.onpointercancel = (e) => {
  if (drag?.id !== e.pointerId) return;
  const samples = drag.samples;
  drag = null;
  pods.style.transform = "";
  if (e.type === "pointerup") roll(samples, "");
  else {
    actionLabel();
    signature.setAttribute("d", dragSignature);
    hint.textContent = record.hidden ? "Drag to shake" : "Drag again";
    caption.textContent = rolls.length ? "Rolled " + rolls[0] : "Example face";
    scene.dataset.action = "";
  }
};
pods.onclick = (e) => {
  if (!e.detail) roll();
};
document.querySelector("#roll").onclick = () => roll(lastStroke, lastId);
