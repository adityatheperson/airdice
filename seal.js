// Repeat the gesture around six sectors, like the engraving on a playing card.
// These paths never feed the random draw.
function sealLines(samples) {
  const lines = [];
  for (let layer = 0; layer < 12; layer++) {
    let path = "";
    for (let point = 0; point < 432; point++) {
      const t = (point * Math.PI) / 216;
      const sample = ((1 - Math.cos(t * 6)) * (samples.length - 1)) / 2;
      const low = Math.floor(sample);
      const signal =
        samples[low] +
        (samples[Math.ceil(sample)] - samples[low]) *
          ((1 - Math.cos(Math.PI * (sample - low))) / 2);
      const radius =
        33 +
        layer * 1.9 +
        Math.sin(12 * t + layer * 0.27) * 3.2 +
        signal * 0.32;
      const angle = t + layer * 0.014;
      path +=
        (point ? "L" : "M") +
        (70 + radius * Math.sin(angle)).toFixed(1) +
        " " +
        (70 - radius * Math.cos(angle)).toFixed(1);
    }
    lines.push(path + "Z");
  }
  return lines;
}
function engrave(samples) {
  const lines = sealLines(samples);
  document.querySelectorAll(".engraving").forEach((el) => {
    el.innerHTML = lines.map((d) => '<path d="' + d + '"/>').join("");
  });
}

// All dynamic values interpolated into the export are numeric paths or roll numbers.
function downloadSlip() {
  const rows = [...document.querySelectorAll(".slip button")];
  if (!rows.length) return;
  const lines = document.querySelector(".ticket .engraving").innerHTML;
  const art = rows
    .map((row, i) => {
      const n = row.querySelector("b").textContent;
      const label =
        row.querySelector("span").firstChild.data +
        '<tspan x="70" dy="23" font-size="18">Shake ' +
        row.parentElement.dataset.shake +
        "</tspan>";
      const highlight = row.parentElement.classList.contains("match")
        ? '<rect x="54" width="532" height="96" fill="#dfeeda"/><path d="M54 0V96" stroke="#24634b" stroke-width="5"/>'
        : "";
      const trace = row.querySelector("path").getAttribute("d");
      return (
        '<g transform="translate(0 ' +
        (390 + i * 96) +
        ')">' +
        highlight +
        '<path stroke="#537765" stroke-dasharray="4 5" d="M65 0H575"/><text x="70" y="59" font-size="26">' +
        label +
        '</text><path transform="translate(205 26) scale(1.5)" fill="none" stroke="#174134" stroke-width="2" d="' +
        trace +
        '"/><text x="550" y="64" text-anchor="middle" font-size="54" font-style="italic" font-family="Georgia, serif">' +
        n +
        "</text></g>"
      );
    })
    .join("");
  const height = 480 + rows.length * 96;
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="640" height="${height}" viewBox="0 0 640 ${height}" font-family="Arial, sans-serif" fill="#103e30">
 <rect width="640" height="100%" fill="#0c3026"/><rect x="16" y="16" width="608" height="${height - 32}" rx="25" fill="#fff7df"/><rect x="28" y="28" width="584" height="${height - 56}" rx="18" fill="none" stroke="#103e30" stroke-width="2"/>
 <text x="320" y="113" font-family="Georgia, serif" font-weight="bold" font-size="72" text-anchor="middle">AirDice</text>
 <g transform="translate(208 116) scale(1.6)" fill="none" stroke="#14573e" stroke-width=".6">${lines}</g>
 <text x="320" y="250" font-family="Georgia, serif" text-anchor="middle" font-size="65" font-style="italic">${rows[0].parentElement.dataset.shake}</text>
 <text x="320" y="342" text-anchor="middle" font-size="17" letter-spacing="2">SELECTED SHAKE ${rows[0].parentElement.dataset.shake}</text>
 <text x="320" y="375" text-anchor="middle" font-size="16">Recent rolls · Newest first</text>${art}
 <text x="320" y="${height - 52}" text-anchor="middle" font-size="20">SIMULATED ROLLS · Green rows match the seal</text></svg>`;
  const a = document.createElement("a");
  a.href = URL.createObjectURL(new Blob([svg], { type: "image/svg+xml" }));
  a.download = "AirDice-score-slip.svg";
  a.click();
  const save = document.querySelector("#save");
  save.firstChild.textContent = "SVG ready ";
  clearTimeout(savedReset);
  savedReset = setTimeout(
    () => (save.firstChild.textContent = "Save slip "),
    1800,
  );
  setTimeout(() => URL.revokeObjectURL(a.href), 3000);
}
let savedReset;
document.querySelector("#save").onclick = downloadSlip;
