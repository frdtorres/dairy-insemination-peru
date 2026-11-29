// Uso: node src/capturar_visor.mjs results/figures/fig12_visor_raw.png 1208 800
// (x, y en píxeles CSS del clic sobre Puno tras un nivel de zoom). Requiere google-chrome-stable y Node >= 22.
// Captura en alta resolución del visor publicado, con Puno seleccionado.
import { spawn } from "node:child_process";
import { writeFileSync, mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const URL = "https://black-display-445217-p3.projects.earthengine.app/view/leche-genetica-peru";
const W = 1600, H = 1000, DPR = 2.5, PORT = 9333;
const salida = process.argv[2];
const perfil = mkdtempSync(join(tmpdir(), "chrome-captura-"));
const chrome = spawn("/usr/bin/google-chrome-stable", [
  "--headless=new", `--remote-debugging-port=${PORT}`, `--user-data-dir=${perfil}`,
  "--no-first-run", "--hide-scrollbars", `--window-size=${W},${H}`, "about:blank"], { stdio: "ignore" });
const espera = (ms) => new Promise((r) => setTimeout(r, ms));

let ws, id = 0; const pend = new Map();
const cdp = (method, params = {}) => new Promise((res) => {
  const i = ++id; pend.set(i, res); ws.send(JSON.stringify({ id: i, method, params }));
});

try {
  let lista;
  for (let k = 0; k < 40; k++) {
    try { lista = await (await fetch(`http://127.0.0.1:${PORT}/json`)).json(); if (lista.length) break; } catch {}
    await espera(250);
  }
  const pagina = lista.find((t) => t.type === "page");
  ws = new WebSocket(pagina.webSocketDebuggerUrl);
  await new Promise((r) => (ws.onopen = r));
  ws.onmessage = (m) => { const d = JSON.parse(m.data); if (d.id && pend.has(d.id)) { pend.get(d.id)(d.result); pend.delete(d.id); } };

  await cdp("Emulation.setDeviceMetricsOverride", { width: W, height: H, deviceScaleFactor: DPR, mobile: false });
  await cdp("Page.enable");
  await cdp("Page.navigate", { url: URL });
  await espera(25000);                       // carga de la app y de las capas de Earth Engine

  const clic = async (x, y) => {
    for (const type of ["mousePressed", "mouseReleased"])
      await cdp("Input.dispatchMouseEvent", { type, x, y, button: "left", clickCount: 1 });
  };
  const [px, py] = process.argv.slice(3, 5).map(Number);
  await clic(383, 153);                      // botón + del mapa: un nivel de zoom sobre el Perú
  await espera(12000);
  await clic(px, py);                        // Puno en el mapa
  await espera(15000);                       // detalle y gráfico del territorio
  await cdp("Input.dispatchMouseEvent", { type: "mouseWheel", x: 180, y: 500, deltaX: 0, deltaY: 900 });
  await espera(4000);

  const { data } = await cdp("Page.captureScreenshot", { format: "png", captureBeyondViewport: false });
  writeFileSync(salida, Buffer.from(data, "base64"));
  console.log("ok", salida);
} finally {
  chrome.kill();
}
