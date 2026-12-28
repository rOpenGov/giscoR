#' GISCO ID service API
#'
#' @description
#' Functions to interact with the [GISCO ID service
#' API](https://gisco-services.ec.europa.eu/id/api-docs/), which returns
#' attributes and, optionally, geometry for different datasets at specified
#' coordinates in the selected coordinate reference system.
#'
#' Each endpoint has a corresponding function in \CRANpkg{giscoR}. See
#' **Details** for the lookup modes supported by these functions.
#'
#' @name gisco_id_api
#' @rdname gisco_id_api
#'
#' @details
#' The service also supports identifier lookups for other datasets and
#' name searches in GeoNames. These lookup modes are not exposed by the
#' corresponding functions in \CRANpkg{giscoR}. Only the NUTS function
#' supports lookup by ID through `nuts_id`.
#'
#' The available endpoints are:
#'
#' - `gisco_id_api_geonames()`: Get place names from longitude and
#'   latitude coordinates or a bounding box.
#' - `gisco_id_api_nuts()`: Return NUTS regions from coordinates or an ID.
#' - `gisco_id_api_lau()`: Return the ID and, optionally, geometry for Local
#'   Administrative Units (LAU) at specified coordinates.
#' - `gisco_id_api_country()`: Return the ID and, optionally, geometry for
#'   countries at specified coordinates.
#' - `gisco_id_api_river_basin()`: Return the ID and, optionally, geometry
#'   for river basins at specified coordinates, based on
#'   the Water Framework Directive (WFD) reference spatial datasets.
#' - `gisco_id_api_biogeo_region()`: Return the ID and, optionally,
#'   geometry for biogeographical regions at specified coordinates. The
#'   biogeographical regions dataset contains the official
#'   delineations used in the Habitats Directive (92/43/EEC) and for the
#'   EMERALD Network.
#' - `gisco_id_api_census_grid()`: Return the ID and, optionally, geometry
#'   for census grid cells at specified coordinates.
#'
#' @section Supported dataset years:
#' The GISCO ID service reported these years when the documentation was last
#' updated. Available years may change as GISCO updates the service.
#'
#' - `gisco_id_api_nuts()`: 2024, 2021, 2016, 2013, 2010 and 2006.
#' - `gisco_id_api_lau()`: 2011 to 2024, inclusive.
#' - `gisco_id_api_country()`: 2024, 2020, 2016, 2013, 2010 and 2006.
#' - `gisco_id_api_river_basin()`: 2019 to 2024, inclusive.
#' - `gisco_id_api_biogeo_region()`: 2016.
#' - `gisco_id_api_census_grid()`: 2021.
#'
#' @inheritParams gisco_get_countries verbose
#' @param x,y A character string or numeric value with the coordinates to
#'   identify, expressed in the CRS selected by `epsg`. For GeoNames, use
#'   longitude and latitude in EPSG:4326.
#' @param xmin,ymin,xmax,ymax A character string or numeric value with bounding
#'   box coordinates in EPSG:4326 to find place names within the box. The
#'   extent must not exceed five degrees in either dimension.
#' @param nuts_id A character string with the NUTS ID code.
#' @param epsg A character string or numeric value with the EPSG code for the
#'   coordinate reference system of the input coordinates and returned
#'   geometry. One of `4326`, `4258` or `3035`. This argument is sent as the
#'   API's `proj` parameter.
#' @param geometry A logical value indicating whether to return geometry. If
#'   `TRUE`, an [`sf`][sf::st_sf] object is returned. If `FALSE`, a
#'   [tibble][tibble::tbl_df] is returned.
#' @param year A character string or numeric value with the dataset year.
#'   See **Supported dataset years** for the values accepted by each endpoint.
#' @param nuts_level A character string or numeric value with the NUTS level.
#'   One of `0`, `1`, `2` or `3`. This argument is sent as the API's `level`
#'   parameter. If `NULL`, the service uses level `3` for coordinate lookups.
#'
#' @return
#' A [tibble][tibble::tbl_df] when `geometry = FALSE`, or an
#' [`sf`][sf::st_sf] object when `geometry = TRUE`. GeoNames always returns
#' an [`sf`][sf::st_sf] object. Failed requests return `NULL`.
#'
#' @source
#' <https://gisco-services.ec.europa.eu/id/api-docs/>.
#'
#' @seealso
#' [gisco_get_nuts()], [gisco_get_lau()], [gisco_get_countries()],
#' [gisco_get_census()] and [gisco_address_api].
#'
#' @family api
#' @encoding UTF-8
#' @export
#' @examplesIf gisco_check_access()
#' \donttest{
#' gisco_id_api_geonames(x = -2.5, y = 43.06)
#'
#' lau <- gisco_id_api_lau(x = -2.5, y = 43.06)
#' nuts3 <- gisco_id_api_nuts(x = -2.5, y = 43.06, nuts_level = 3)
#'
#' if (
#'   all(!is.null(lau), !is.null(nuts3)) &&
#'     requireNamespace("ggplot2", quietly = TRUE)
#' ) {
#'   library(ggplot2)
#'
#'   ggplot(nuts3) +
#'     geom_sf(fill = "lightblue", color = "black") +
#'     geom_sf(data = lau, fill = "orange", color = "red") +
#'     labs(
#'       title = "NUTS 3 and LAU boundaries",
#'       subtitle = "Arrasate, Basque Country, Spain",
#'       caption = "Source: GISCO ID service API"
#'     )
#' }
#' }
#'
gisco_id_api_geonames <- function(
  x = NULL,
  y = NULL,
  xmin = NULL,
  ymin = NULL,
  xmax = NULL,
  ymax = NULL,
  verbose = FALSE
) {
  apiurl <- paste0(gisco_id_url(), "geonames?")
  custom_query <- list(
    x = x,
    y = y,
    xmin = xmin,
    ymin = ymin,
    xmax = xmax,
    ymax = ymax
  )

  call_id_api(custom_query, apiurl, verbose)
}

#' @rdname gisco_id_api
#' @export
gisco_id_api_nuts <- function(
  x = NULL,
  y = NULL,
  year = 2024,
  epsg = c(4326, 4258, 3035),
  verbose = FALSE,
  nuts_id = NULL,
  nuts_level = NULL,
  geometry = TRUE
) {
  prepare_id_query(
    nuts_id = nuts_id,
    x = x,
    y = y,
    epsg = epsg,
    geometry = geometry,
    year = year,
    nuts_level = nuts_level,
    verbose = verbose,
    endpoint = "nuts"
  )
}

#' @rdname gisco_id_api
#' @export
gisco_id_api_lau <- function(
  x,
  y,
  year = 2024,
  epsg = c(4326, 4258, 3035),
  verbose = FALSE,
  geometry = TRUE
) {
  prepare_id_query(
    x = x,
    y = y,
    epsg = epsg,
    geometry = geometry,
    year = year,
    verbose = verbose,
    endpoint = "lau"
  )
}

#' @rdname gisco_id_api
#' @export
gisco_id_api_country <- function(
  x,
  y,
  year = 2024,
  epsg = c(4326, 4258, 3035),
  verbose = FALSE,
  geometry = TRUE
) {
  prepare_id_query(
    x = x,
    y = y,
    epsg = epsg,
    geometry = geometry,
    year = year,
    verbose = verbose,
    endpoint = "country"
  )
}

#' @rdname gisco_id_api
#' @export
gisco_id_api_river_basin <- function(
  x,
  y,
  year = 2019,
  epsg = c(4326, 4258, 3035),
  verbose = FALSE,
  geometry = TRUE
) {
  prepare_id_query(
    x = x,
    y = y,
    epsg = epsg,
    geometry = geometry,
    year = year,
    verbose = verbose,
    endpoint = "riverbasin"
  )
}

#' @rdname gisco_id_api
#' @export
gisco_id_api_biogeo_region <- function(
  x,
  y,
  year = 2016,
  epsg = c(4326, 4258, 3035),
  verbose = FALSE,
  geometry = TRUE
) {
  prepare_id_query(
    x = x,
    y = y,
    epsg = epsg,
    geometry = geometry,
    year = year,
    verbose = verbose,
    endpoint = "biogeoregion"
  )
}

#' @rdname gisco_id_api
#' @export
gisco_id_api_census_grid <- function(
  x,
  y,
  year = 2021,
  epsg = c(4326, 4258, 3035),
  verbose = FALSE,
  geometry = TRUE
) {
  prepare_id_query(
    x = x,
    y = y,
    epsg = epsg,
    geometry = geometry,
    year = year,
    verbose = verbose,
    endpoint = "censusgrid"
  )
}

#' Prepare the ID API query
#'
#' @param nuts_id A NUTS ID code.
#' @param x An x coordinate in the CRS selected by `epsg`.
#' @param y A y coordinate in the CRS selected by `epsg`.
#' @param epsg A numeric EPSG code for the coordinate reference system.
#' @param geometry A logical value indicating whether to return geometry.
#' @param year A character string or numeric value with the dataset year.
#' @param nuts_level A character string or numeric value with the NUTS level.
#' @param verbose A logical value indicating whether to print verbose output.
#' @param endpoint The specific endpoint to query.
#'
#' @return An [`sf`][sf::st_sf] object for spatial queries or a
#'   [tibble][tibble::tbl_df] for attributes. Failed requests return `NULL`.
#' @noRd
prepare_id_query <- function(
  nuts_id = NULL,
  x = NULL,
  y = NULL,
  epsg = c(4326, 4258, 3035),
  geometry = TRUE,
  year = 2024,
  nuts_level = NULL,
  verbose = FALSE,
  endpoint
) {
  if (length(nuts_id) > 1) {
    cli::cli_warn(
      c(
        paste0(
          "{.arg nuts_id} should have length 1, ",
          "not {length(nuts_id)}."
        ),
        i = "Using {.arg nuts_id} = {.str {nuts_id[1]}}."
      ),
      class = c("giscoR_warning_truncated_input", "giscoR_warning"),
      call = NULL
    )

    nuts_id <- nuts_id[1]
  }

  # Choose the response format based on geometry.
  if (geometry) {
    format <- "geojson"
    geom <- "yes"
  } else {
    format <- "json"
    geom <- "no"
  }

  apiurl <- paste0(gisco_id_url(), endpoint, "?")
  custom_query <- list(
    id = nuts_id,
    x = x,
    y = y,
    proj = match_arg_pretty(epsg),
    year = as.character(year),
    level = nuts_level,
    format = format,
    geometry = geom
  )

  call_id_api(custom_query, apiurl, verbose)
}

#' Prepare and call the ID API
#'
#' @param custom_query A named list with the query arguments.
#' @param apiurl The API endpoint URL.
#' @param verbose A logical value indicating whether to print verbose output.
#' @param .envir The environment used to report validation errors.
#'
#' @return An [`sf`][sf::st_sf] object for GeoJSON or a
#'   [tibble][tibble::tbl_df] for JSON attributes.
#'   Returns `NULL` if the request fails.
#' @noRd
call_id_api <- function(
  custom_query,
  apiurl,
  verbose = FALSE,
  .envir = parent.frame()
) {
  cli_abort_if_not(
    "{.arg verbose} must be logical." = is_bool(verbose),
    .envir = .envir
  )

  # Identify endpoint.
  endpoint <- gsub("?", "", basename(apiurl), fixed = TRUE)

  # Prepare the query.
  clean_q <- unlist(custom_query)
  url <- httr2::url_modify(apiurl, query = as.list(clean_q))

  # Read spatial download files.
  if (any(custom_query$format == "geojson", endpoint == "geonames")) {
    return(read_id_api_geojson(url, verbose))
  }

  call_gisco_json_api(custom_query, apiurl, "attributes", verbose)
}

#' Download and read an ID API GeoJSON response
#'
#' @param url A GISCO ID service API URL.
#' @param verbose A logical value indicating whether to print verbose output.
#'
#' @return An [`sf`][sf::st_sf] object or `NULL` when the response cannot be
#' downloaded.
#' @noRd
read_id_api_geojson <- function(url, verbose = FALSE) {
  tmp <- basename(tempfile(fileext = ".geojson"))
  file_local <- download_url(
    url,
    tmp,
    cache_dir = tempdir(),
    subdir = "gisco_id_api",
    update_cache = TRUE,
    verbose = verbose
  )
  if (is.null(file_local)) {
    return(NULL)
  }

  epsg <- httr2::url_parse(url)$query$proj
  if (!is.null(epsg)) {
    # GISCO declares the CRS inside each geometry instead of the collection.
    data_sf <- sf::read_sf(file_local) |>
      sf::st_set_crs(NA) |>
      sf::st_set_crs(as.integer(epsg))
    return(sanitize_sf(data_sf))
  }

  read_geo_file_sf(file_local)
}
