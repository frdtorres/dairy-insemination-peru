# =============================================================================
# 00_setup.R  Rutas, lectura de archivos del INEI y utilidades comunes
# -----------------------------------------------------------------------------
# Qué hace : define las rutas del proyecto, busca cada capítulo de la ENA por
#            patrón (el INEI cambia caja y prefijo de los nombres cada año),
#            lee .dta/.sav/.csv con nombres en mayúscula y resuelve los nombres
#            de variable que cambian entre rondas. Tambien trae el diseño
#            muestral por ronda y un escritor de tablas LaTeX con booktabs.
# Lee      : nada por sí mismo; los demás scripts leen de data/raw/ENA/<año>/
# Escribe  : nada
# Tarda    : instantáneo
#
# Todos los scripts lo cargan primero con source("R/00_setup.R") y deben
# correrse con el directorio de trabajo en la raíz del proyecto (00_run_all.R
# se encarga de eso).
# =============================================================================

# Los microdatos se leen de la COPIA del proyecto (data/raw), no del caché
# central, para que el resultado no dependa de rutas fuera del proyecto.
# data/raw/MANIFEST.tsv guarda el sha256 y la ruta de origen de cada archivo.
RAW   <- "data/raw"
ENA   <- file.path(RAW, "ENA")
EXT   <- "data/external"
OUT   <- "data/processed"
TAB   <- "results/tables"
FIG   <- "results/figures"
LOG   <- "results/logs"

if (!dir.exists(ENA)) {
  stop("No encuentro ", ENA, ". Corre los scripts desde la raíz del repositorio ",
       "(la carpeta que contiene README.md y R/) y revisa data/README.md.")
}
for (d in c(OUT, TAB, FIG, LOG)) dir.create(d, showWarnings = FALSE, recursive = TRUE)

RONDAS <- c(2014:2019, 2021:2025)   # no hubo ENA 2020

# Semilla fija para todo lo que tenga azar (bootstrap); cada script la vuelve
# a fijar antes de su propio bootstrap para que se pueda correr suelto.
SEMILLA <- 20261128
set.seed(SEMILLA)

# Cuidado térmico de la máquina: como máximo 4 núcleos en paralelo
NUCLEOS <- min(4L, max(1L, parallel::detectCores() - 1L))

suppressMessages({
  library(haven)
  library(data.table)
})
setDTthreads(NUCLEOS)

# El INEI cambia la caja y el prefijo del nombre del archivo cada año, asi que
# el capitulo se busca por patron y no por una ruta fija. Se toma el primero en
# orden alfabético, igual que en la primera versión del trabajo, para que las
# cifras ya publicadas no cambien.
buscar_cap <- function(anio, patron) {
  f <- list.files(file.path(ENA, anio), pattern = patron, recursive = TRUE,
                  full.names = TRUE, ignore.case = TRUE)
  f <- f[!grepl("\\.pdf$", f, ignore.case = TRUE)]
  if (!length(f)) return(NA_character_)
  f[1]
}

leer <- function(f) {
  ext <- tolower(tools::file_ext(f))
  d <- switch(ext,
    dta = read_dta(f),
    sav = read_sav(f),
    csv = fread(f, encoding = "Latin-1"),
    stop("formato no previsto: ", ext))
  d <- as.data.table(as.data.frame(d))
  setnames(d, toupper(names(d)))
  d
}

num <- function(x) as.numeric(haven::zap_labels(x))

# Devuelve la primera columna que exista, para los nombres que cambiaron de año.
# Si no existe ninguna devuelve un vector de NA del largo de la tabla: asi una
# ronda a la que el INEI no le publico la variable no colapsa la construccion.
col <- function(d, ..., tipo = c("num", "chr")) {
  tipo <- match.arg(tipo)
  cands <- c(...)
  hit <- cands[cands %in% names(d)]
  if (!length(hit)) {
    return(if (tipo == "num") rep(NA_real_, nrow(d)) else rep(NA_character_, nrow(d)))
  }
  x <- d[[hit[1]]]
  if (tipo == "num") num(x) else as.character(haven::zap_labels(x))
}

# Igual que col() pero devolviendo la etiqueta de valor cuando existe
col_lab <- function(d, ...) {
  cands <- c(...)
  hit <- cands[cands %in% names(d)]
  if (!length(hit)) return(rep(NA_character_, nrow(d)))
  as.character(haven::as_factor(d[[hit[1]]]))
}

# Nombre de la variable usada, para dejar constancia de los quiebres por ronda
cual <- function(d, ...) {
  cands <- c(...)
  hit <- cands[cands %in% names(d)]
  if (!length(hit)) NA_character_ else hit[1]
}

# Clave de unidad agropecuaria que funciona en las 11 rondas: ubigeo, UPM,
# productor y UA (ver docs/REPORTE_PARA_FAPERU.md, sección 2).
clave_ua <- function(d) {
  ub <- paste0(formatC(col(d, "CCDD"), width = 2, flag = "0", format = "d"),
               formatC(col(d, "CCPP"), width = 2, flag = "0", format = "d"),
               formatC(col(d, "CCDI"), width = 2, flag = "0", format = "d"))
  paste(ub, col(d, "NSEGM", "CONGLOMERADO", tipo = "chr"),
        col(d, "ID_PROD", "NSELUA", tipo = "chr"), col(d, "UA", tipo = "chr"), sep = "-")
}

# 1 si la respuesta es 1 (sí), 0 si es otra cosa, NA si falta
si <- function(x) fifelse(num(x) == 1, 1, fifelse(is.na(num(x)), NA_real_, 0))

# -----------------------------------------------------------------------------
# Tablas LaTeX con booktabs, sin dependencias externas. Las tablas del
# manuscrito van en inglés; los CSV gemelos guardan los mismos números.
# -----------------------------------------------------------------------------
tex_escapar <- function(x) {
  x <- gsub("\\\\", "\\\\textbackslash{}", x)
  x <- gsub("([%&#_$])", "\\\\\\1", x)
  # < y > en modo texto salen como signos de interrogación invertidos en OT1
  x <- gsub("<", "$<$", x, fixed = TRUE)
  x <- gsub(">", "$>$", x, fixed = TRUE)
  x
}

escribir_tex <- function(dt, archivo, caption, label, notas = NULL,
                         alinear = NULL, escapar = TRUE, tamano = "\\small", sep_col = NULL) {
  # Reglas de docs/GUIA_FIGURAS_TABLAS.md: booktabs, threeparttable para las
  # notas, y el error estándar en una fila propia debajo del coeficiente.
  # Las celdas que traen "coef|||(ee)" (ver celda()) se parten en dos filas.
  dt <- as.data.frame(dt)
  if (is.null(alinear)) alinear <- paste0("l", strrep("r", ncol(dt) - 1))
  cab <- tex_escapar(names(dt))
  filas <- unlist(lapply(seq_len(nrow(dt)), function(k) {
    r <- unlist(dt[k, ], use.names = FALSE)
    r <- ifelse(is.na(r) | r == "NA", "", as.character(r))
    partes <- strsplit(r, "|||", fixed = TRUE)
    a <- sapply(partes, function(p) if (length(p)) p[1] else "")
    b <- sapply(partes, function(p) if (length(p) > 1) p[2] else "")
    if (escapar) { a <- tex_escapar(a); b <- tex_escapar(b) }
    out <- paste(paste(a, collapse = " & "), "\\\\")
    if (any(b != "")) out <- c(out, paste(paste(b, collapse = " & "), "\\\\[2pt]"))
    out
  }))
  # tamano y sep_col angostan las tablas anchas para que quepan en \\linewidth
  txt <- c("\\begin{table}[htbp]", "\\centering", tamano,
           if (!is.null(sep_col)) paste0("\\setlength{\\tabcolsep}{", sep_col, "}"), "\\begin{threeparttable}",
           paste0("\\caption{", caption, "}"), paste0("\\label{", label, "}"),
           paste0("\\begin{tabular}{", alinear, "}"), "\\toprule",
           paste(paste(cab, collapse = " & "), "\\\\"), "\\midrule",
           filas, "\\bottomrule", "\\end{tabular}")
  if (!is.null(notas)) {
    txt <- c(txt, "\\begin{tablenotes}[flushleft]\\footnotesize",
             paste0("\\item ", notas, " Source: INEI, Encuesta Nacional Agropecuaria; authors' estimates."),
             "\\end{tablenotes}")
  }
  txt <- c(txt, "\\end{threeparttable}", "\\end{table}")
  writeLines(txt, archivo, useBytes = TRUE)
  invisible(archivo)
}

# Formatos para las tablas: coeficiente con estrellas y error estándar entre
# paréntesis, como piden las revistas de economía agraria.
estrellas <- function(p) fifelse(p < 0.01, "***", fifelse(p < 0.05, "**", fifelse(p < 0.1, "*", "")))
fmt <- function(x, d = 3) formatC(x, format = "f", digits = d, big.mark = ",")

# Guarda sessionInfo() y la hora, para el registro de cada corrida
guardar_sesion <- function(nombre) {
  f <- file.path(LOG, paste0(nombre, "_sessionInfo.txt"))
  writeLines(c(format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z"),
               capture.output(sessionInfo())), f)
}

# -----------------------------------------------------------------------------
# Utilidades de estimación (08_ en adelante)
# -----------------------------------------------------------------------------

# Base analítica con los tipos correctos (los códigos con ceros van como texto)
leer_base <- function() {
  b <- fread(file.path(OUT, "base_analitica.csv"), na.strings = c("NA", ""),
             colClasses = list(character = c("ubigeo", "estrato", "upm", "id_prod", "ua", "id_ua",
                                             "id_num", "ccdd", "depto_cod", "upm_anio", "estrato_anio")))
  b[, ia_tramo := factor(ia_tramo, levels = c("none", "0-2", "3-5", "6-10", "11+"))]
  b[, repr_tramo := factor(repr_tramo, levels = c("none", "0-2", "3-5", "6-10", "11+"))]
  b[, alt_banda := factor(alt_banda, levels = c("<2300 m", "2300-3500 m", ">3500 m"))]
  b
}

# Controles del modelo principal 2022-2025 y del modelo 2015-2019 (este último
# solo con lo que el cuestionario preguntó en esas rondas)
CTRL_22 <- c("l_hato", "forraje", "balanceado", "sales", "ordeno", "registros", "rotacion",
             "vacunas", "asist_tec", "asociado", "credito")
CTRL_15 <- c("l_hato", "forraje", "sales", "rotacion", "vacunas", "asist_tec", "asociado", "credito")

# Coeficientes de un modelo fixest (o svyglm) en tabla larga, con el efecto en
# porcentaje exp(b) - 1 porque el resultado está en logaritmos.
tidy_mod <- function(m, modelo, terminos = NULL) {
  ct <- if (inherits(m, "fixest")) fixest::coeftable(m) else summary(m)$coefficients
  ct <- as.data.table(ct, keep.rownames = "termino")
  setnames(ct, 2:5, c("b", "ee", "t", "p"))
  if (!is.null(terminos)) ct <- ct[termino %in% terminos | grepl(paste(terminos, collapse = "|"), termino)]
  n <- if (inherits(m, "fixest")) stats::nobs(m) else nrow(m$model)
  ct[, `:=`(modelo = modelo, n = n, efecto_pct = 100 * (exp(b) - 1),
            ic_inf_pct = 100 * (exp(b - 1.96 * ee) - 1), ic_sup_pct = 100 * (exp(b + 1.96 * ee) - 1))]
  ct[]
}

# Celda coeficiente / (ee) para las tablas del manuscrito
# Sin estrellas (la guía las pide solo si la revista las exige); el valor p
# queda en los CSV. El separador ||| lo parte escribir_tex() en dos filas.
celda <- function(b, ee, p, d = 3) paste0(fmt(b, d), "|||(", fmt(ee, d), ")")

# Bootstrap por conglomerados (UPM dentro de ronda), en paralelo con NUCLEOS.
# Remuestrear UPM respeta la correlación dentro del conglomerado; los estratos
# se respetan remuestreando dentro de cada ronda.
boot_upm <- function(dt, fun, B = 200, semilla = SEMILLA) {
  RNGkind("L'Ecuyer-CMRG"); set.seed(semilla)
  grupos <- split(seq_len(nrow(dt)), dt$upm_anio)
  ronda_de <- sapply(grupos, function(i) dt$anio[i[1]])
  por_ronda <- split(names(grupos), ronda_de)
  # data.table y fixest usan OpenMP; un fork con hilos OpenMP vivos se cuelga
  # (pasó en la primera corrida). Se baja a un hilo antes de bifurcar.
  hilos <- getDTthreads(); setDTthreads(1); on.exit(setDTthreads(hilos), add = TRUE)
  if (requireNamespace("fixest", quietly = TRUE)) fixest::setFixest_nthreads(1)
  # Lo mismo con OpenBLAS: con hilos activos en el padre, los hijos se cuelgan
  if (requireNamespace("RhpcBLASctl", quietly = TRUE)) {
    RhpcBLASctl::blas_set_num_threads(1); RhpcBLASctl::omp_set_num_threads(1)
  }
  res <- parallel::mclapply(seq_len(B), function(b) {
    sel <- unlist(lapply(por_ronda, function(u) sample(u, length(u), replace = TRUE)), use.names = FALSE)
    idx <- unlist(grupos[sel], use.names = FALSE)
    out <- tryCatch(fun(dt[idx]), error = function(e) NULL)
    out
  }, mc.cores = NUCLEOS, mc.set.seed = TRUE)
  res <- Filter(Negate(is.null), res)
  do.call(rbind, res)
}
