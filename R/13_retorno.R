# =============================================================================
# 13_retorno.R  Retorno en soles del diferencial de rendimiento
# -----------------------------------------------------------------------------
# Qué hace : convierte los diferenciales en log (09_ y 10_) a litros por vaca y
#            año sobre el rendimiento medio de los no adoptantes, y a soles con
#            el precio por litro de la venta (capítulo 400B: valor de la venta
#            entre litros vendidos). Da el ingreso bruto adicional por vaca y
#            por unidad agropecuaria (con la mediana de vacas en ordeño de los
#            adoptantes).
#            Revisión (nov. 2026): el precio es el de los ADOPTANTES de cada
#            técnica que venden leche (antes, el de todos los vendedores, que
#            es mayor porque los adoptantes venden más barato; queda como
#            referencia en 13_precio.csv), y se agrega el retorno como rango
#            entre el diferencial con efectos fijos sin ponderar y el
#            ponderado (13_retorno_rango.csv/.tex). No resta costos: la ENA no pregunta el costo de la
#            inseminación ni del reproductor, y no se inventa ese dato.
#            Error estándar por método delta sobre el coeficiente (el promedio
#            base y el precio se tratan como fijos; su error es mucho menor).
# Lee      : data/processed/base_analitica.csv, results/tables/09_diferencial.csv,
#            10_tramos.csv, 10_aipw.csv
# Escribe  : results/tables/13_precio.csv, 13_retorno.csv/.tex, 13_retorno_rango.csv/.tex
# Tarda    : unos segundos
# =============================================================================

source("R/00_setup.R")
suppressMessages(library(survey))
options(survey.lonely.psu = "adjust")

b <- leer_base()
m <- b[en_muestra & anio >= 2022 & !is.na(gen_ia)]

# Precio por litro con el diseño, por ronda y en el conjunto 2022-2025
ds <- svydesign(ids = ~upm_anio, strata = ~estrato_anio, weights = ~factor, data = m[!is.na(precio_lt)], nest = TRUE)
pr_r <- svyby(~precio_lt, ~anio, ds, svymean)
pr_q <- svyquantile(~precio_lt, ds, 0.5, ci = TRUE)
pr_all <- svymean(~precio_lt, ds)
precio <- rbind(data.table(anio = as.character(pr_r$anio), media = pr_r$precio_lt, ee = pr_r$se),
                data.table(anio = "2022-2025", media = coef(pr_all)[[1]], ee = SE(pr_all)[[1]]))
precio[, mediana_2022_2025 := as.numeric(coef(pr_q))]
precio[, n_vendedores := c(m[!is.na(precio_lt), .N, by = anio][order(anio)]$N, sum(!is.na(m$precio_lt)))]
precio[, grupo := "All sellers"]
# Precio de los adoptantes que venden (el que corresponde al litro adicional)
pr_ad <- rbindlist(lapply(c(AI = "gen_ia", `Improved sires` = "gen_repr"), function(v) {
  sub <- eval(bquote(subset(ds, .(as.name(v)) == 1)))
  mm <- svymean(~precio_lt, sub); qq <- svyquantile(~precio_lt, sub, 0.5, ci = TRUE)
  data.table(anio = "2022-2025", media = coef(mm)[[1]], ee = SE(mm)[[1]], mediana_2022_2025 = as.numeric(coef(qq)),
             n_vendedores = m[!is.na(precio_lt) & get(v) == 1, .N])
}), idcol = "grupo")
pr_ad[, grupo := paste(grupo, "adopters")]
precio <- rbind(precio, pr_ad, use.names = TRUE)
fwrite(precio, file.path(TAB, "13_precio.csv"))
print(precio)
p_todos <- precio[anio == "2022-2025" & grupo == "All sellers", media]
p_ad <- c(AI = precio[grupo == "AI adopters", media], `Improved sires` = precio[grupo == "Improved sires adopters", media])

# Rendimiento base: media ponderada de los no adoptantes de la técnica
dsa <- svydesign(ids = ~upm_anio, strata = ~estrato_anio, weights = ~factor, data = m, nest = TRUE)
base_ia <- coef(svymean(~rend_r, subset(dsa, gen_ia == 0)))[[1]]
base_rp <- coef(svymean(~rend_r, subset(dsa, gen_repr == 0)))[[1]]
vacas_ia <- m[gen_ia == 1, as.numeric(median(vacas))]
vacas_rp <- m[gen_repr == 1, as.numeric(median(vacas))]

d9 <- fread(file.path(TAB, "09_diferencial.csv"))
t10 <- fread(file.path(TAB, "10_tramos.csv"))
ai <- fread(file.path(TAB, "10_aipw.csv"))

fila <- function(etq, tec, bb, ee) {
  base <- if (tec == "AI") base_ia else base_rp
  vac <- if (tec == "AI") vacas_ia else vacas_rp
  p0 <- p_ad[[tec]]
  dl <- base * (exp(bb) - 1); se_dl <- base * exp(bb) * ee
  data.table(concepto = etq, tecnica = tec, b = bb, ee = ee, rend_base = base,
             litros_vaca = dl, ee_litros = se_dl, soles_vaca = dl * p0, ee_soles = se_dl * p0,
             vacas_mediana = vac, soles_ua = dl * p0 * vac, ee_soles_ua = se_dl * p0 * vac, precio = p0,
             precio_todos = p_todos, soles_vaca_precio_todos = dl * p_todos)
}
r <- rbind(
  fila("Binary, FE weighted (Table differential col. 2)", "AI",
       d9[modelo == "(2) AI & sires, FE weighted" & termino == "gen_ia", b], d9[modelo == "(2) AI & sires, FE weighted" & termino == "gen_ia", ee]),
  fila("Binary, AIPW ATT", "AI", ai[estimador == "aipw_att", b], ai[estimador == "aipw_att", ee]),
  rbindlist(lapply(c("0-2", "3-5", "6-10", "11+"), function(k)
    fila(paste0("Years since adoption ", k, ", FE weighted"), "AI",
         t10[modelo == "AI, FE weighted" & tramo == k, b], t10[modelo == "AI, FE weighted" & tramo == k, ee]))),
  fila("Binary, FE weighted (Table differential col. 2)", "Improved sires",
       d9[modelo == "(2) AI & sires, FE weighted" & termino == "gen_repr", b], d9[modelo == "(2) AI & sires, FE weighted" & termino == "gen_repr", ee]),
  rbindlist(lapply(c("0-2", "3-5", "6-10", "11+"), function(k)
    fila(paste0("Years since adoption ", k, ", FE weighted"), "Improved sires",
         t10[modelo == "Improved sires, FE weighted" & tramo == k, b], t10[modelo == "Improved sires, FE weighted" & tramo == k, ee])))
)
fwrite(r, file.path(TAB, "13_retorno.csv"))
print(r[, .(concepto, tecnica, litros_vaca = round(litros_vaca), ee_litros = round(ee_litros), soles_vaca = round(soles_vaca), ee_soles = round(ee_soles), soles_ua = round(soles_ua))])

corto <- function(x) { x <- sub("Binary, FE weighted \\(Table differential col. 2\\)", "Adopter, FE-W", x)
  x <- sub("Binary, AIPW ATT", "Adopter, AIPW ATT", x); sub("Years since adoption (.*), FE weighted", "\\1 y, FE-W", x) }
tx <- r[, .(Tech. = fifelse(tecnica == "AI", "AI", "Sires"), Estimate = corto(concepto), `Log pts` = paste0(fmt(b, 3), "|||(", fmt(ee, 3), ")"),
            `L/cow/yr` = paste0(fmt(litros_vaca, 0), "|||(", fmt(ee_litros, 0), ")"),
            `S/ cow/yr` = paste0(fmt(soles_vaca, 0), "|||(", fmt(ee_soles, 0), ")"),
            `S/ farm/yr` = paste0(fmt(soles_ua, 0), "|||(", fmt(ee_soles_ua, 0), ")"))]
escribir_tex(tx, file.path(TAB, "13_retorno.tex"),
             caption = "Gross value of the yield differential in litres and soles, ENA 2022--2025",
             label = "tab:returns",
             notas = paste0("Litres = baseline yield of non-adopters (AI: ", fmt(base_ia, 0), " L/cow/year; sires: ", fmt(base_rp, 0),
                            ") times exp(b) - 1. Soles at the design-based mean farm-gate price received by adopters who sell milk (AI: S/ ", fmt(p_ad[["AI"]], 2),
                            "; sires: S/ ", fmt(p_ad[["Improved sires"]], 2), " per litre; all sellers: S/ ", fmt(p_todos, 2), "; value of sales over litres sold, chapter 400B), nominal. Per farm: times the median number of cows milked among adopters (AI: ",
                            fmt(vacas_ia, 0), "; sires: ", fmt(vacas_rp, 0), "). Gross revenue only: the ENA does not record the cost of insemination or of sires. Delta-method SE in parentheses. FE-W = district and year fixed effects, weighted; y = years since adoption; S/ = Peruvian soles."),
             alinear = "llrrrr", tamano = "\\footnotesize", sep_col = "4pt")
# -----------------------------------------------------------------------------
# Rango del retorno de la IA: entre el diferencial con efectos fijos sin
# ponderar (cota baja) y el ponderado (cota alta). Precio de los adoptantes de
# IA y mediana de vacas en ordeño de los adoptantes de IA.
# -----------------------------------------------------------------------------
# (el argumento no se llama t: d9 tiene una columna t con el estadístico t)
g <- function(k, term) d9[modelo == k & termino == term]
rg <- rbindlist(lapply(c(AI = "gen_ia", `Improved sires` = "gen_repr"), function(term) {
  tec <- if (term == "gen_ia") "AI" else "Improved sires"
  rbind(fila("FE, unweighted (lower bound)", tec, g("(1) AI & sires, FE", term)$b, g("(1) AI & sires, FE", term)$ee),
        fila("FE, weighted (upper bound)", tec, g("(2) AI & sires, FE weighted", term)$b, g("(2) AI & sires, FE weighted", term)$ee))
}))
rg[, `:=`(ic_inf_soles_vaca = soles_vaca - 1.96 * ee_soles, ic_sup_soles_vaca = soles_vaca + 1.96 * ee_soles,
          ic_inf_soles_ua = soles_ua - 1.96 * ee_soles_ua, ic_sup_soles_ua = soles_ua + 1.96 * ee_soles_ua)]
fwrite(rg, file.path(TAB, "13_retorno_rango.csv"))
print(rg[, .(tecnica, concepto, litros_vaca = round(litros_vaca), soles_vaca = round(soles_vaca), soles_ua = round(soles_ua), precio = round(precio, 3), vacas_mediana)])
ic0 <- function(a, b) paste0("[", fmt(a, 0), ", ", fmt(b, 0), "]")
tr <- rg[, .(Tech. = fifelse(tecnica == "AI", "AI", "Sires"), Estimate = sub(" \\(.*", "", concepto),
             Bound = sub(".*\\((.*)\\)", "\\1", concepto), `Effect (%)` = fmt(100 * (exp(b) - 1), 1),
             `L/cow/yr` = fmt(litros_vaca, 0), `S/ cow/yr` = paste0(fmt(soles_vaca, 0), "|||", ic0(ic_inf_soles_vaca, ic_sup_soles_vaca)),
             `S/ farm/yr` = paste0(fmt(soles_ua, 0), "|||", ic0(ic_inf_soles_ua, ic_sup_soles_ua)))]
escribir_tex(tr, file.path(TAB, "13_retorno_rango.tex"),
             caption = "Range of the gross value of the yield differential at adopters' milk price, ENA 2022--2025",
             label = "tab:returns-range",
             notas = paste0("Lower and upper bound: district and year fixed-effects differential unweighted and weighted by the expansion factor (Table \\ref{tab:differential}, columns 1 and 2). ",
                            "Litres = baseline yield of non-adopters (AI: ", fmt(base_ia, 0), "; sires: ", fmt(base_rp, 0), " L/cow/year) times exp(b) - 1; soles at the mean price received by adopters who sell milk (AI: S/ ",
                            fmt(p_ad[["AI"]], 2), "; sires: S/ ", fmt(p_ad[["Improved sires"]], 2), " per litre, nominal). Per farm: times the median number of cows in milk among adopters (AI: ",
                            fmt(vacas_ia, 0), "; sires: ", fmt(vacas_rp, 0), "). 95\\% CI by the delta method below (price and baseline fixed). Gross revenue only: the ENA does not record the cost of insemination or sires."),
             alinear = "lllrrrr", tamano = "\\footnotesize", sep_col = "3pt")
guardar_sesion("13_retorno")
