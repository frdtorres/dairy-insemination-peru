var PROYECTO = 'projects/black-display-445217-p3/assets/';
var ASSET_DEP = PROYECTO + 'leche_departamentos';
var ASSET_PROV = PROYECTO + 'leche_provincias';

var FC = {
  'Departamento': ee.FeatureCollection(ASSET_DEP),
  'Provincia': ee.FeatureCollection(ASSET_PROV)
};

var COLOR = {
  primario: '#0d6670',
  oscuro: '#083f45',
  acento: '#c8a13a',
  texto: '#263238',
  suave: '#607d8b',
  fondo: '#f4f8f8',
  alerta: '#c62828'
};

var RAMPA = ['#e6f4f1', '#a8dbd3', '#5fb8b0', '#24868a', '#0b4f57'];
var MIN_MUESTRA = 30;
var CENTRO = {lon: -75.0, lat: -9.6, zoom: 5};

var ANIOS = {
  'Todas las rondas (2021-2025)': '0',
  '2021': '1', '2022': '2', '2023': '3', '2024': '4', '2025': '5'
};
var SERIE = [['2021', '1'], ['2022', '2'], ['2023', '3'], ['2024', '4'], ['2025', '5']];

var INDICADORES = {
  'Rendimiento lechero': {
    cod: 'r', unidad: 'litros por vaca y año', tipo: 'cantidad',
    texto: 'Litros de leche de vaca al año divididos entre las vacas que dieron esa producción. ' +
           'Es la medida de productividad del hato. La mitad de las unidades agropecuarias del ' +
           'país no llega a 800 litros por vaca al año.'
  },
  'Inseminación artificial': {
    cod: 'i', unidad: '% de productores de leche', tipo: 'proporcion',
    texto: 'Productores que aplican inseminación artificial, la técnica que promueven los ' +
           'programas públicos. El diferencial de rendimiento no aparece hasta el tercer año ' +
           'de adoptada.'
  },
  'Reproductores mejorados': {
    cod: 'p', unidad: '% de productores de leche', tipo: 'proporcion',
    texto: 'Productores que introducen reproductores de genética mejorada. Es la vía más ' +
           'extendida de mejoramiento, unas tres veces más común que la inseminación artificial.'
  },
  'Alguna técnica genética': {
    cod: 'g', unidad: '% de productores de leche', tipo: 'proporcion',
    texto: 'Productores que aplican al menos una técnica: inseminación artificial, ' +
           'reproductores mejorados o transferencia de embriones.'
  },
  'Buenas prácticas de ordeño': {
    cod: 'o', unidad: '% de productores de leche', tipo: 'proporcion',
    texto: 'Higiene y rutina de ordeño. Afecta el volumen y la calidad de la leche, y es lo que ' +
           'exigen las plantas acopiadoras para pagar mejor precio.'
  },
  'Almacenamiento de forraje': {
    cod: 'f', unidad: '% de productores de leche', tipo: 'proporcion',
    texto: 'Productores que guardan heno o ensilaje para la estación seca. Sin forraje ' +
           'guardado, la genética mejorada no se expresa.'
  },
  'Alimento balanceado': {
    cod: 'b', unidad: '% de productores de leche', tipo: 'proporcion',
    texto: 'Uso de alimento balanceado comercial. Marca la frontera entre la ganadería de ' +
           'pastoreo y la que compra insumos.'
  },
  'Registros de producción': {
    cod: 's', unidad: '% de productores de leche', tipo: 'proporcion',
    texto: 'Productores que llevan registros de producción y reproducción. Es la práctica ' +
           'menos extendida, por debajo del 3 %, y sin ella no se puede seleccionar ganado.'
  },
  'Rotación de pastoreo': {
    cod: 't', unidad: '% de productores de leche', tipo: 'proporcion',
    texto: 'Rotación de canchas o praderas, que permite que el pasto se recupere.'
  },
  'Vacas en producción': {
    cod: 'k', unidad: 'vacas por productor', tipo: 'cantidad',
    texto: 'Número de vacas que dieron leche. La mediana nacional está en dos vacas: ' +
           'ganadería familiar.'
  },
  'Precio de venta': {
    cod: 'c', unidad: 'soles por litro', tipo: 'cantidad',
    texto: 'Precio unitario declarado en la venta de leche. Depende de si hay planta ' +
           'acopiadora cerca.'
  },
  'Destino: venta': {
    cod: 'v', unidad: '% de la producción', tipo: 'proporcion',
    texto: 'Parte de la leche que se vende. Distingue la cuenca lechera comercial de la ' +
           'ganadería de autoconsumo.'
  },
  'Destino: derivados': {
    cod: 'd', unidad: '% de la producción', tipo: 'proporcion',
    texto: 'Parte de la leche que se transforma en queso, yogur y otros derivados dentro de ' +
           'la unidad agropecuaria. Es la estrategia de quien no tiene acopiador cerca.'
  }
};

var DEPARTAMENTOS = {
  'TODOS': null,
  'AMAZONAS': '01', 'ANCASH': '02', 'APURIMAC': '03', 'AREQUIPA': '04',
  'AYACUCHO': '05', 'CAJAMARCA': '06', 'CALLAO': '07', 'CUSCO': '08',
  'HUANCAVELICA': '09', 'HUANUCO': '10', 'ICA': '11', 'JUNIN': '12',
  'LA LIBERTAD': '13', 'LAMBAYEQUE': '14', 'LIMA': '15', 'LORETO': '16',
  'MADRE DE DIOS': '17', 'MOQUEGUA': '18', 'PASCO': '19', 'PIURA': '20',
  'PUNO': '21', 'SAN MARTIN': '22', 'TACNA': '23', 'TUMBES': '24',
  'UCAYALI': '25'
};

function formatear(valor, ind) {
  if (valor === null || valor === undefined) return 'sin dato';
  if (ind.tipo === 'proporcion') return (valor * 100).toFixed(1) + ' %';
  if (ind.cod === 'c') return 'S/ ' + valor.toFixed(2);
  if (ind.cod === 'k') return valor.toFixed(1);
  return Math.round(valor).toLocaleString('es-PE');
}

function escala(valor, ind) {
  if (valor === null || valor === undefined) return null;
  return ind.tipo === 'proporcion' ? valor * 100 : valor;
}

function miles(x) {
  if (x === null || x === undefined) return 'sin dato';
  return Math.round(x).toLocaleString('es-PE');
}

function rellenar(t, n) {
  while (t.length < n) t += ' ';
  return t;
}

var panel = ui.Panel({style: {width: '360px', padding: '0px', backgroundColor: 'white'}});
ui.root.insert(0, panel);

panel.add(ui.Panel({
  widgets: [
    ui.Label('LECHE Y GENÉTICA EN EL PERÚ', {fontSize: '20px', fontWeight: 'bold',
      color: COLOR.primario, margin: '0px 0px 2px 0px'}),
    ui.Label('Visor territorial de la Encuesta Nacional Agropecuaria 2021-2025',
      {fontSize: '12px', color: COLOR.suave, margin: '0px'}),
    ui.Label('Autor: VILCA SOLORZANO, Richar Andre · Código 221181', {fontSize: '12px',
      fontWeight: 'bold', color: COLOR.oscuro, margin: '6px 0px 0px 0px'}),
    ui.Label('Docente: Ing. Fred Torres Cruz', {fontSize: '12px', color: COLOR.oscuro,
      margin: '2px 0px 0px 0px'})
  ],
  style: {backgroundColor: 'white', padding: '14px 12px 10px 12px'}
}));
panel.add(ui.Label('', {stretch: 'horizontal', height: '4px', padding: '0px',
  margin: '0px', backgroundColor: COLOR.acento}));

function seccion(numero, texto) {
  panel.add(ui.Panel({
    widgets: [
      ui.Label(numero, {fontSize: '12px', fontWeight: 'bold', color: 'white',
        backgroundColor: COLOR.primario, padding: '2px 7px', margin: '0px 8px 0px 0px'}),
      ui.Label(texto, {fontSize: '13px', fontWeight: 'bold', color: COLOR.oscuro,
        margin: '2px 0px 0px 0px'})
    ],
    layout: ui.Panel.Layout.flow('horizontal'),
    style: {margin: '16px 12px 6px 12px', border: '0px solid white'}
  }));
}

function etiqueta(texto) {
  return ui.Label(texto, {fontSize: '11px', color: COLOR.suave, fontWeight: 'bold',
    margin: '6px 12px 0px 12px'});
}

function selector(items, valor) {
  return ui.Select({items: items, value: valor,
    style: {stretch: 'horizontal', margin: '2px 12px 4px 12px'}});
}

seccion('1', 'Filtros');
panel.add(etiqueta('INDICADOR'));
var selInd = selector(Object.keys(INDICADORES), 'Rendimiento lechero');
panel.add(selInd);
panel.add(etiqueta('RONDA DE LA ENCUESTA'));
var selAnio = selector(Object.keys(ANIOS), 'Todas las rondas (2021-2025)');
panel.add(selAnio);
panel.add(etiqueta('NIVEL TERRITORIAL'));
var selNivel = selector(['Departamento', 'Provincia'], 'Departamento');
panel.add(selNivel);
panel.add(etiqueta('DEPARTAMENTO'));
var selDep = selector(Object.keys(DEPARTAMENTOS), 'TODOS');
panel.add(selDep);

var lblTexto = ui.Label('', {fontSize: '12px', color: COLOR.texto,
  backgroundColor: COLOR.fondo, padding: '8px 10px', margin: '10px 12px 0px 12px',
  border: '1px solid #d5e3e3'});
panel.add(lblTexto);

seccion('2', 'Resumen');
var lblStats = ui.Label('Cargando…', {fontSize: '11px', whiteSpace: 'pre',
  fontFamily: 'monospace', color: COLOR.texto, margin: '2px 12px 4px 12px'});
panel.add(lblStats);

seccion('3', 'Leyenda por quintiles');
var panelLeyenda = ui.Panel({style: {margin: '0px 12px 4px 12px'}});
panel.add(panelLeyenda);

seccion('4', 'Territorio seleccionado');
var lblDetalle = ui.Label('Haz clic en el mapa sobre un territorio.',
  {fontSize: '11px', whiteSpace: 'pre', fontFamily: 'monospace', color: COLOR.texto,
   margin: '2px 12px 4px 12px'});
panel.add(lblDetalle);
var panelGrafico = ui.Panel({style: {margin: '0px 6px'}});
panel.add(panelGrafico);

panel.add(ui.Label('', {stretch: 'horizontal', height: '1px', backgroundColor: '#d5e3e3',
  margin: '14px 12px 6px 12px'}));
panel.add(ui.Label(
  'Fuente: INEI, Encuesta Nacional Agropecuaria 2021-2025. Estimaciones con el diseño ' +
  'muestral de cada ronda (estrato, conglomerado y factor de expansión), calculadas en R. ' +
  'Los territorios con menos de ' + MIN_MUESTRA + ' productores encuestados llevan borde ' +
  'rojo: el dato existe pero no es firme.',
  {fontSize: '10px', color: COLOR.suave, margin: '0px 12px 16px 12px'}));
Map.setOptions('HYBRID');
Map.setCenter(CENTRO.lon, CENTRO.lat, CENTRO.zoom);
Map.style().set('cursor', 'crosshair');
Map.setControlVisibility({drawingToolsControl: false});

var tituloMapa = ui.Label('', {fontSize: '14px', fontWeight: 'bold', color: COLOR.oscuro,
  padding: '6px 10px', margin: '0px'});
Map.add(ui.Panel([tituloMapa], null, {position: 'bottom-center', padding: '0px'}));

function pintarLeyenda(cortes, ind) {
  panelLeyenda.clear();
  var limites = [null].concat(cortes).concat([null]);
  for (var i = 0; i < RAMPA.length; i++) {
    var a = limites[i], b = limites[i + 1];
    var txt = i === 0 ? 'hasta ' + formatear(b, ind)
            : i === RAMPA.length - 1 ? 'más de ' + formatear(a, ind)
            : formatear(a, ind) + ' a ' + formatear(b, ind);
    panelLeyenda.add(ui.Panel({
      widgets: [
        ui.Label('', {backgroundColor: RAMPA[i], padding: '8px 14px',
          margin: '0px 8px 0px 0px', border: '1px solid #9bb'}),
        ui.Label(txt, {fontSize: '11px', margin: '2px 0px', color: COLOR.texto})
      ],
      layout: ui.Panel.Layout.flow('horizontal'),
      style: {margin: '2px 0px'}
    }));
  }
  panelLeyenda.add(ui.Panel({
    widgets: [
      ui.Label('', {padding: '7px 13px', margin: '0px 8px 0px 0px',
        border: '2px solid ' + COLOR.alerta}),
      ui.Label('menos de ' + MIN_MUESTRA + ' encuestados', {fontSize: '11px',
        margin: '2px 0px', color: COLOR.texto})
    ],
    layout: ui.Panel.Layout.flow('horizontal'),
    style: {margin: '2px 0px'}
  }));
  panelLeyenda.add(ui.Label(ind.unidad, {fontSize: '11px', color: COLOR.suave,
    margin: '4px 0px'}));
}

var estado = {fc: null, campo: null, ind: null, capaSeleccion: null};

function visualizar() {
  Map.layers().reset();
  estado.capaSeleccion = null;
  panelGrafico.clear();
  lblDetalle.setValue('Haz clic en el mapa sobre un territorio.');
  lblStats.setValue('Calculando…');

  var nivel = selNivel.getValue();
  var anio = selAnio.getValue();
  var sufijo = ANIOS[anio];
  var nombreInd = selInd.getValue();
  var ind = INDICADORES[nombreInd];
  var campo = ind.cod + sufijo;
  var campoN = 'n' + sufijo;

  lblTexto.setValue(ind.texto);
  tituloMapa.setValue(nombreInd + ' · ' + nivel + ' · ' +
    (sufijo === '0' ? '2021-2025' : anio));

  var fc = FC[nivel].filter(ee.Filter.notNull([campo]));
  var codDep = DEPARTAMENTOS[selDep.getValue()];
  if (codDep) fc = fc.filter(ee.Filter.eq('dep', codDep));
  estado.fc = fc;
  estado.campo = campo;
  estado.ind = ind;

  fc.reduceColumns({reducer: ee.Reducer.percentile([20, 40, 60, 80]), selectors: [campo]})
    .evaluate(function(c, err) {
      if (err) { lblStats.setValue('Error: ' + err); return; }
      var cortes = [c.p20, c.p40, c.p60, c.p80];
      pintarLeyenda(cortes, ind);
      var limites = [-1e12].concat(cortes).concat([1e12]);
      for (var i = 0; i < RAMPA.length; i++) {
        var clase = fc.filter(ee.Filter.and(
          ee.Filter.gte(campo, limites[i]), ee.Filter.lt(campo, limites[i + 1])));
        var nombre = i === 0 ? 'hasta ' + formatear(cortes[0], ind)
                   : i === RAMPA.length - 1 ? 'más de ' + formatear(cortes[3], ind)
                   : formatear(limites[i], ind) + ' a ' + formatear(limites[i + 1], ind);
        Map.addLayer(clase.style({color: 'ffffff99', fillColor: RAMPA[i].slice(1) + 'dd',
          width: 1}), {}, nombre);
      }
      Map.addLayer(fc.filter(ee.Filter.lt(campoN, MIN_MUESTRA))
        .style({color: 'c62828', fillColor: '00000000', width: 2}),
        {}, 'Menos de ' + MIN_MUESTRA + ' encuestados');
      if (codDep) Map.centerObject(fc, 7);
      else Map.setCenter(CENTRO.lon, CENTRO.lat, CENTRO.zoom);
    });

  ee.Dictionary({
    unidades: fc.size(),
    encuestados: fc.aggregate_sum(campoN),
    productores: fc.aggregate_sum('pr' + sufijo),
    litros: fc.aggregate_sum('lt' + sufijo),
    media: fc.aggregate_mean(campo),
    max: fc.aggregate_max(campo),
    min: fc.aggregate_min(campo),
    flojos: fc.filter(ee.Filter.lt(campoN, MIN_MUESTRA)).size(),
    mejor: fc.sort(campo, false).first().get('nombre'),
    peor: fc.sort(campo, true).first().get('nombre')
  }).evaluate(function(s, err) {
    if (err) { lblStats.setValue('Error: ' + err); return; }
    lblStats.setValue(
      'Territorios         ' + s.unidades + '\n' +
      'Encuestados         ' + miles(s.encuestados) + '\n' +
      'Productores (est.)  ' + miles(s.productores) + '\n' +
      'Litros al año (est.)' + ' ' + miles(s.litros) + '\n\n' +
      'Promedio simple     ' + formatear(s.media, ind) + '\n' +
      'Más alto            ' + formatear(s.max, ind) + '  ' + s.mejor + '\n' +
      'Más bajo            ' + formatear(s.min, ind) + '  ' + s.peor + '\n' +
      'Muestra chica       ' + s.flojos + ' de ' + s.unidades);
  });
}

function graficarSerie(p, nombreInd, ind) {
  var filas = [];
  SERIE.forEach(function(par) {
    var v = escala(p[ind.cod + par[1]], ind);
    var e = escala(p['e' + ind.cod + par[1]], ind);
    if (v === null) return;
    var m = e === null ? 0 : 1.96 * e;
    filas.push({c: [{v: par[0]}, {v: v}, {v: Math.max(0, v - m)}, {v: v + m}]});
  });
  panelGrafico.clear();
  if (filas.length < 2) return;
  var tabla = {
    cols: [
      {id: 'a', label: 'Ronda', type: 'string'},
      {id: 'v', label: nombreInd, type: 'number'},
      {id: 'i0', type: 'number', role: 'interval'},
      {id: 'i1', type: 'number', role: 'interval'}
    ],
    rows: filas
  };
  panelGrafico.add(ui.Chart(tabla, 'LineChart', {
    title: nombreInd + ', 2021-2025 (IC 95 %)',
    titleTextStyle: {fontSize: 12, color: COLOR.oscuro},
    legend: {position: 'none'},
    colors: [COLOR.primario],
    pointSize: 5,
    lineWidth: 2,
    intervals: {style: 'area', color: COLOR.primario, fillOpacity: 0.15},
    vAxis: {title: ind.unidad, titleTextStyle: {fontSize: 10, italic: false},
            textStyle: {fontSize: 10}, minValue: 0},
    hAxis: {textStyle: {fontSize: 10}},
    chartArea: {left: 56, right: 12, top: 30, bottom: 30},
    height: 210
  }));
}

Map.onClick(function(coords) {
  if (!estado.fc) return;
  lblDetalle.setValue('Buscando…');
  var sufijo = ANIOS[selAnio.getValue()];
  var nombreInd = selInd.getValue();
  var ind = INDICADORES[nombreInd];
  var f = estado.fc.filterBounds(ee.Geometry.Point([coords.lon, coords.lat])).first();

  f.evaluate(function(res, err) {
    if (err || !res) {
      lblDetalle.setValue('Fuera de los territorios mostrados.');
      panelGrafico.clear();
      return;
    }
    var p = res.properties;
    if (estado.capaSeleccion) Map.layers().remove(estado.capaSeleccion);
    estado.capaSeleccion = ui.Map.Layer(
      ee.FeatureCollection([ee.Feature(f)]).style({color: 'c8a13a', fillColor: '00000000',
        width: 3}), {}, 'Seleccionado: ' + p.nombre);
    Map.layers().add(estado.capaSeleccion);

    var txt = p.nombre + '\n' + 'Encuestados: ' + p['n' + sufijo] + '\n' +
              '────────────────────────────────────\n';
    Object.keys(INDICADORES).forEach(function(nombre) {
      var i = INDICADORES[nombre];
      var v = p[i.cod + sufijo];
      if (v === null || v === undefined) return;
      var e = p['e' + i.cod + sufijo];
      var linea = rellenar(nombre, 28) + formatear(v, i);
      if (e !== null && e !== undefined) {
        linea = rellenar(linea, 40) + '±' + formatear(1.96 * e, i).replace(/[^0-9.,]/g, '');
      }
      txt += linea + '\n';
    });
    if (p['n' + sufijo] < MIN_MUESTRA) {
      txt += '\nMenos de ' + MIN_MUESTRA + ' encuestados: tómalo como indicio.';
    }
    lblDetalle.setValue(txt);
    graficarSerie(p, nombreInd, ind);
  });
});

selInd.onChange(visualizar);
selAnio.onChange(visualizar);
selNivel.onChange(visualizar);
selDep.onChange(visualizar);
visualizar();
