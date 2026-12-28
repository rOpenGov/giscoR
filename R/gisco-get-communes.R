#' Communes dataset
#'
#' @description
#' This dataset provides pan-European administrative boundaries at commune
#' level. Communes may correspond to municipalities represented in the
#' separate Local Administrative Units dataset. See [gisco_get_lau()].
#'
#' @details
#' The Nomenclature of Territorial Units for Statistics (NUTS) and the LAU
#' nomenclature are hierarchical classifications of statistical regions that
#' together subdivide the EU economic territory into statistical regions and
#' local units, moving from larger to smaller territorial units: NUTS 1, 2 and
#' 3 and LAU.
#'
#' The dataset is based on EuroBoundaryMap from
#' [EuroGeographics](https://eurogeographics.org/). Geographic coverage includes
#' the EU-28, EFTA countries and candidate countries. The dataset scale is
#' 1:100,000.
#'
#' The LAU classification is not covered by any legislative act.
#'
#' # Copyright
#'
#' See the GISCO administrative unit copyright provisions:
#' <https://ec.europa.eu/eurostat/web/gisco/geodata/administrative-units>.
#'
#' @inheritSection gisco_get_countries Note
#'
#' @inheritParams gisco_get_countries
#' @param year A character string or numeric value with the release year of the
#'   file. One of
#'   \Sexpr[stage=render,results=rd]{giscoR:::db_values("communes",
#'   "year",TRUE)}.
#' @param cache `r lifecycle::badge('deprecated')`. This function always
#'   caches the source file because of its size. See the **Caching strategies**
#'   section in [gisco_set_cache_dir()].
#'
#' @param spatialtype A character string with the type of geometry to return.
#'   Available values are:
#' - `"RG"`: Regions - `MULTIPOLYGON/POLYGON` object.
#' - `"LB"`: Labels - `POINT` object.
#' - `"BN"`: Boundaries - `LINESTRING` object.
#'
#'   Argument `country` is only applied when `spatialtype` is `"RG"` or
#'   `"LB"`.
#' @param ext A character string with the extension of the file (default
#'   `"shp"`). One of
#'   \Sexpr[stage=render,results=rd]{giscoR:::db_values("communes",
#'   "ext",TRUE)}.
#'
#' @inherit gisco_get_countries return
#'
#' @source
#' GISCO communes distribution API:
#' <https://gisco-services.ec.europa.eu/distribution/v2/communes/>.
#' @seealso
#' [gisco_get_lau()].
#'
#' See [gisco_bulk_download()] to perform a bulk download of datasets.
#'
#' @family admin
#' @encoding UTF-8
#' @export
#' @examplesIf gisco_check_access()
#' ire_comm <- gisco_get_communes(spatialtype = "LB", country = "Ireland")
#'
#' if (!is.null(ire_comm) && requireNamespace("ggplot2", quietly = TRUE)) {
#'   library(ggplot2)
#'
#'   ggplot(ire_comm) +
#'     geom_sf(shape = 21, col = "#009A44", size = 0.5) +
#'     labs(
#'       title = "Communes in Ireland",
#'       subtitle = "Year 2016",
#'       caption = gisco_attributions()
#'     ) +
#'     theme_void() +
#'     theme(text = element_text(
#'       colour = "#009A44",
#'       family = "serif", face = "bold"
#'     ))
#' }
#'
gisco_get_communes <- function(
  year = 2016,
  epsg = 4326,
  cache = deprecated(),
  update_cache = FALSE,
  cache_dir = NULL,
  verbose = FALSE,
  spatialtype = "RG",
  country = NULL,
  ext = "shp"
) {
  warn_deprecated_cache(cache, "giscoR::gisco_get_communes(cache)")

  valid_ext <- c("geojson", "gpkg", "shp")
  ext <- match_arg_pretty(ext, valid_ext)
  file <- resolve_gisco_file(
    "communes",
    year = year,
    epsg = epsg,
    ext = ext,
    spatialtype = spatialtype,
    fn = "gisco_get_communes"
  )

  country <- convert_country_code_or_null(country)
  read_gisco_dataset(
    url = file$url,
    name = file$name,
    cache = TRUE,
    cache_dir = cache_dir,
    subdir = "communes",
    update_cache = update_cache,
    verbose = verbose,
    filters = function(file_local) {
      make_sf_filter(file_local, country_code_aliases(country))
    }
  )
}
