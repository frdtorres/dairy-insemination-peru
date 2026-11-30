# =============================================================================
# 00_run_all.R  Punto de entrada único: corre todo el análisis en orden
# -----------------------------------------------------------------------------
# Qué hace : corre los scripts 01 a 26 salvo 06_ (opcional), 17b_ (lo carga 17_)
#            y 22_ (necesita manuscript/); 15_, 19_, 23_ y 24_ van después de 18_,
#            17_ al final de las tablas, en un proceso R limpio cada uno, guarda
#            la salida de cada uno en results/logs/<script>.log y el
#            sessionInfo() general en results/logs/00_run_all_sessionInfo.txt.
#            Las extracciones de Earth Engine (altitud SRTM y NDVI/heladas por
#            distrito) ya están en data/external con su MANIFEST; solo se
#            vuelven a correr si EXTRAER_SRTM=1.
#            Los scripts del visor (05_ escribe webapp/, 06_ escribe gee/) solo
#            tocan esas carpetas si ESCRIBIR_VISOR=1.
# Lee      : data/raw/ (solo lectura), data/external/
# Escribe  : data/processed/, results/tables/, results/figures/, results/logs/
# Tarda    : unos 40 minutos en total (10_ bootstrap y 18_ bosques causales, 4 núcleos)
#
# Uso, desde la raíz del proyecto:
#   Rscript R/00_run_all.R
# =============================================================================

if (!file.exists("R/00_setup.R")) stop("Corre este script desde la raíz del proyecto.")
dir.create("results/logs", showWarnings = FALSE, recursive = TRUE)
# OpenBLAS con varios hilos se cuelga dentro de los procesos bifurcados del
# bootstrap (mclapply); los scripts hijos heredan esta variable.
Sys.setenv(OPENBLAS_NUM_THREADS = "1", OMP_NUM_THREADS = "1")

correr <- function(s) {
  log <- file.path("results/logs", sub("\\.R$", ".log", basename(s)))
  t0 <- Sys.time()
  cat(format(t0, "%H:%M:%S"), " ", s, " ... ", sep = "")
  st <- system2(file.path(R.home("bin"), "Rscript"), s, stdout = log, stderr = log)
  cat(if (st == 0) "ok" else "FALLÓ", sprintf("(%.1f min)\n", as.numeric(difftime(Sys.time(), t0, units = "mins"))))
  if (st != 0) stop("Falló ", s, ": revisa ", log)
}

pasos <- c("R/01_base_leche.R", "R/02_practicas.R", "R/03_descriptivos.R", "R/04_figuras.R",
           "R/05_territorio.R", "R/07_covariables.R")
for (s in pasos) correr(s)

if (Sys.getenv("EXTRAER_SRTM") == "1") {
  # Python con earthengine-api: la variable PYTHON_EE manda; si no está, se usa
  # el entorno local de los autores y, si tampoco existe, python3 del sistema.
  py <- Sys.getenv("PYTHON_EE", "../06.-TiticacaTransparency_S2Landsat/.venv/bin/python")
  if (!file.exists(py)) py <- Sys.which("python3")
  cat("Extrayendo altitud SRTM con Earth Engine ...\n")
  st <- system2(py, c("-I", "src/gee/altitud_srtm.py"), stdout = "results/logs/altitud_srtm.log", stderr = "results/logs/altitud_srtm.log")
  if (st != 0) stop("Falló la extracción SRTM: revisa results/logs/altitud_srtm.log")
  cat("Extrayendo NDVI y heladas por distrito con Earth Engine ...\n")
  st <- system2(py, c("-I", "src/gee/clima_distrito.py"), stdout = "results/logs/clima_distrito.log", stderr = "results/logs/clima_distrito.log")
  if (st != 0) stop("Falló la extracción de clima: revisa results/logs/clima_distrito.log")
}

for (s in c("R/08_base_analitica.R", "R/09_diferencial.R", "R/10_maduracion.R", "R/11_heterogeneidad.R",
            "R/12_descomposicion.R", "R/13_retorno.R", "R/14_robustez.R", "R/16_flujo_datos.R",
            "R/18_ml_causal.R",
            # Análisis nuevos de la revisión (nov. 2026): distrito, mediadores,
            # superposición, amontonamiento de años y errores estándar
            "R/25_revision.R",
            # Sensibilidad a confusión no observada (E-value y delta de Oster);
            # lee 25_geo_distrito.csv, así que va después de 25_
            "R/26_sensibilidad.R",
            # Figuras y tablas a dos columnas (elsarticle 5p): 15_ y 19_ leen también
            # las salidas del bosque (18_); 23_ reescribe los .tex de 08_ a 18_.
            "R/15_figuras_paper.R", "R/19_figuras_ml_flujo.R", "R/23_tablas_doble_columna.R", "R/24_figuras_v3.R",
            "R/17_resultados_md.R")) correr(s)

# Mapa nacional y diagrama de flujo (TikZ) del coordinador del manuscrito:
# leen data/processed y results/tables/flujo_datos.csv; no se modifican aquí.
for (s in c("R/20_mapa_peru.R", "R/21_diagrama_flujo.R")) if (file.exists(s)) correr(s)

if (Sys.getenv("ESCRIBIR_VISOR") == "1") correr("R/06_gee_export.R")

writeLines(c(format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z"), capture.output(sessionInfo())),
           "results/logs/00_run_all_sessionInfo.txt")
cat("Listo.\n")
