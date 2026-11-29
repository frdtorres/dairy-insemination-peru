// Visor de indicadores lecheros. Sin dependencias mas que Leaflet, que va local.
// Los datos salen de R/05_territorio.R; aqui no se calcula nada, solo se pinta.

const INDICADORES = {
  rend: {
    titulo: "Rendimiento lechero",
    unidad: "litros por vaca y año",
    definicion: "Litros de leche de vaca al año divididos entre las vacas que dieron esa producción. Recortado al 1 y 99 para quitar errores de captura.",
    formato: v => Math.round(v).toLocaleString("es-PE") + " l",
    ee: "ee_rend"
  },
  ia: {
    titulo: "Inseminación artificial",
    unidad: "% de productores de leche",
    definicion: "Proporción de productores de leche de vaca que declara aplicar la técnica de mejoramiento genético de inseminación artificial.",
    formato: v => (v * 100).toFixed(1) + " %",
    ee: "ee_ia"
  },
  venta: {
    titulo: "Orientación a la venta",
    unidad: "% de la producción",
    definicion: "Parte de la leche producida que se destina a la venta, frente a la que se queda en consumo del hogar o se vuelve queso y otros derivados.",
    formato: v => (v * 100).toFixed(1) + " %",
    ee: "ee_venta"
  }
};

const RAMPA = ["#d7eef0", "#9ad7dc", "#5cbcc4", "#2b96a1", "#0d6670"];
const SIN_DATO = "#2a363c";

const estado = { nivel: "departamentos", indicador: "rend", capa: null, cortes: [], fijado: null };
const cache = {};

const mapa = L.map("mapa", { zoomControl: false, attributionControl: false })
  .setView([-9.9, -75.3], 5);
L.control.zoom({ position: "bottomright" }).addTo(mapa);

let fondo = null;
document.getElementById("basemap").addEventListener("change", e => {
  if (e.target.checked) {
    fondo = L.tileLayer("https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png",
      { maxZoom: 12, opacity: 0.55 }).addTo(mapa);
    fondo.bringToBack();
  } else if (fondo) {
    mapa.removeLayer(fondo); fondo = null;
  }
});

// Cortes por quintiles sobre los valores observados
function cortes(valores) {
  const v = valores.filter(x => x !== null && !isNaN(x)).sort((a, b) => a - b);
  if (!v.length) return [];
  return [0.2, 0.4, 0.6, 0.8].map(p => v[Math.floor(p * (v.length - 1))]);
}

function color(valor) {
  if (valor === null || valor === undefined || isNaN(valor)) return SIN_DATO;
  let i = 0;
  while (i < estado.cortes.length && valor > estado.cortes[i]) i++;
  return RAMPA[i];
}

function estilo(feature) {
  const p = feature.properties;
  const firme = p.confiable !== false;
  return {
    fillColor: color(p[estado.indicador]),
    fillOpacity: firme ? 0.88 : 0.42,
    color: "#0b1114",
    weight: 0.7,
    dashArray: firme ? null : "2 3"
  };
}

function pintarLeyenda() {
  const ind = INDICADORES[estado.indicador];
  const caja = document.getElementById("leyenda");
  if (!estado.cortes.length) { caja.innerHTML = "<p class='nota'>Sin datos.</p>"; return; }
  const limites = [-Infinity, ...estado.cortes, Infinity];
  let html = "";
  for (let i = 0; i < RAMPA.length; i++) {
    const a = limites[i], b = limites[i + 1];
    const texto = i === 0 ? "hasta " + ind.formato(b)
      : i === RAMPA.length - 1 ? "más de " + ind.formato(a)
      : ind.formato(a) + " a " + ind.formato(b);
    html += `<div class="fila"><span class="caja" style="background:${RAMPA[i]}"></span>${texto}</div>`;
  }
  html += `<div class="fila"><span class="caja" style="background:${SIN_DATO}"></span>sin dato</div>`;
  html += `<p class="nota">${ind.unidad}</p>`;
  caja.innerHTML = html;
}

function pintarDetalle(p) {
  const caja = document.getElementById("detalle");
  if (!p) {
    caja.innerHTML = "<label>Detalle</label><p class='nota'>Pasa el cursor o haz clic en el mapa.</p>";
    return;
  }
  const fila = (etiqueta, clave) => {
    const ind = INDICADORES[clave];
    const v = p[clave];
    if (v === null || v === undefined) return `<tr><td>${etiqueta}</td><td class="v">sin dato</td></tr>`;
    const ee = p[ind.ee];
    const mas = ee !== null && ee !== undefined
      ? ` <span style="color:#6d8088">± ${ind.formato(1.96 * ee).replace(/[^0-9.,]/g, "")}</span>` : "";
    return `<tr><td>${etiqueta}</td><td class="v">${ind.formato(v)}${mas}</td></tr>`;
  };
  caja.innerHTML = `<label>Detalle</label>
    <p class="nombre">${p.nombre || p.cod}</p>
    <table>
      ${fila("Rendimiento", "rend")}
      ${fila("Inseminación artificial", "ia")}
      ${fila("Orientación a la venta", "venta")}
      <tr><td>Productores encuestados</td><td class="v">${p.n ?? "-"}</td></tr>
      <tr><td>Distritos con leche</td><td class="v">${p.distritos ?? "-"}</td></tr>
    </table>
    ${p.confiable === false ? "<p class='aviso'>Menos de 30 productores encuestados: tómalo como indicio, no como cifra.</p>" : ""}`;
}

async function cargar(nivel) {
  if (!cache[nivel]) {
    const r = await fetch(`data/${nivel}.geojson`);
    cache[nivel] = await r.json();
  }
  return cache[nivel];
}

async function dibujar() {
  const datos = await cargar(estado.nivel);
  estado.cortes = cortes(datos.features.map(f => f.properties[estado.indicador]));

  if (estado.capa) mapa.removeLayer(estado.capa);
  estado.capa = L.geoJSON(datos, {
    style: estilo,
    onEachFeature: (feature, capa) => {
      capa.on({
        mouseover: e => {
          e.target.setStyle({ weight: 2, color: "#17a4ae" });
          e.target.bringToFront();
          if (!estado.fijado) pintarDetalle(feature.properties);
        },
        mouseout: e => {
          estado.capa.resetStyle(e.target);
          if (!estado.fijado) pintarDetalle(null);
        },
        click: e => {
          L.DomEvent.stopPropagation(e);
          // Volver a hacer clic en el mismo sitio suelta la seleccion
          if (estado.fijado === feature.properties.cod) {
            estado.fijado = null;
            estado.capa.resetStyle(e.target);
            pintarDetalle(null);
            mapa.fitBounds(estado.capa.getBounds(), { padding: [20, 20] });
            return;
          }
          estado.fijado = feature.properties.cod;
          pintarDetalle(feature.properties);
          mapa.fitBounds(e.target.getBounds(), { padding: [40, 40] });
        }
      });
    }
  }).addTo(mapa);

  mapa.fitBounds(estado.capa.getBounds(), { padding: [20, 20] });
  pintarLeyenda();
  document.getElementById("definicion").textContent = INDICADORES[estado.indicador].definicion;
}

mapa.on("click", () => {
  if (!estado.fijado) return;
  estado.fijado = null;
  if (estado.capa) estado.capa.setStyle(estilo);
  pintarDetalle(null);
});

// controles
const sel = document.getElementById("indicador");
for (const [clave, ind] of Object.entries(INDICADORES)) {
  const o = document.createElement("option");
  o.value = clave; o.textContent = ind.titulo;
  sel.appendChild(o);
}
sel.addEventListener("change", e => { estado.indicador = e.target.value; dibujar(); });

document.querySelectorAll("#nivel button").forEach(b => {
  b.addEventListener("click", () => {
    document.querySelectorAll("#nivel button").forEach(x => x.classList.remove("activo"));
    b.classList.add("activo");
    estado.nivel = b.dataset.valor;
    estado.fijado = null;
    pintarDetalle(null);
    dibujar();
  });
});

dibujar();
