#' Read a geospatial file into an [`sf`][sf::st_sf] object with an optional
#' query
#'
#' @param file_local Local file path or URL to the geospatial file.
#' @param q Optional SQL query string to filter the data during reading.
#' @param ... Additional arguments are currently ignored.
#'
#' @return An [`sf`][sf::st_sf] object containing the geospatial data.
#'
#' @noRd
read_geo_file_sf <- function(file_local, q = NULL, ...) {
  # Warn if the file is large and no query is used.

  if (all(!grepl("^http", file_local), file.exists(file_local), is.null(q))) {
    fsize <- file.size(file_local)
    fsize_unit <- fsize
    class(fsize_unit) <- class(object.size("a"))
    thr <- 20 * (1024^2)
    if (fsize > thr) {
      fsize_unit <- paste0("({.val ", format(fsize_unit, units = "auto"), "}).")
      make_msg("warning", TRUE, "Reading a large file", fsize_unit)
      make_msg("generic", TRUE, "This can take a while.")
    }
  }

  # Use GDAL's `/vsizip/` path to read the shapefile inside the archive.
  if (grepl(".zip$", file_local, ignore.case = TRUE)) {
    shp_zip <- unzip(file_local, list = TRUE)
    shp_zip <- shp_zip$Name
    shp_zip <- shp_zip[grepl("shp$", shp_zip)]
    shp_end <- shp_zip[1]

    file_local <- file.path("/vsizip/", file_local, shp_end)
    file_local <- gsub("//", "/", file_local, fixed = TRUE)
  }

  if (!is.null(q)) {
    data_sf <- sf::read_sf(file_local, query = q)
  } else {
    data_sf <- sf::read_sf(file_local)
  }

  data_sf <- sanitize_sf(data_sf)

  data_sf
}

#' Transform an [`sf`][sf::st_sf] object to longitude and latitude
#'
#' @param data_sf An [`sf`][sf::st_sf] object.
#'
#' @return An [`sf`][sf::st_sf] object in EPSG:4326.
#' @noRd
transform_to_wgs84 <- function(data_sf) {
  sf::st_transform(data_sf, 4326)
}

#' Convert an [`sf`][sf::st_sf] object to UTF-8
#'
#' Convert names and character columns to UTF-8.
#'
#' @param data_sf An [`sf`][sf::st_sf] object.
#'
#' @return An [`sf`][sf::st_sf] object with UTF-8 encoding.
#'
#' @source Extracted from the \CRANpkg{sf} package.
#'
#' @noRd
sanitize_sf <- function(data_sf) {
  # Adapted from sf/read.R:
  # https://github.com/r-spatial/sf/blob/master/R/read.R
  set_utf8 <- function(x) {
    n <- names(x)
    Encoding(n) <- "UTF-8"
    to_utf8 <- function(x) {
      if (is.character(x)) {
        Encoding(x) <- "UTF-8"
      }
      x
    }
    structure(lapply(x, to_utf8), names = n)
  }
  # End of code adapted from sf.

  # Convert to UTF-8.
  names <- names(data_sf)
  g <- sf::st_geometry(data_sf)

  nm <- "geometry"
  data_utf8 <- as.data.frame(
    set_utf8(sf::st_drop_geometry(data_sf)),
    stringsAsFactors = FALSE
  )

  data_utf8 <- tibble::as_tibble(data_utf8)

  # Regenerate with the corrected encoding.
  data_sf <- sf::st_as_sf(data_utf8, g)

  # Restore the geometry column name.
  newnames <- names(data_sf)
  newnames[newnames == "g"] <- nm
  colnames(data_sf) <- newnames
  data_sf <- sf::st_set_geometry(data_sf, nm)

  # Normalize CRS definitions that include extra properties.

  epsg_num <- sf::st_crs(data_sf)$epsg
  if (!identical(sf::st_crs(data_sf), sf::st_crs(epsg_num))) {
    sf::st_crs(data_sf) <- sf::st_crs(epsg_num)
  }

  data_sf <- sf::st_make_valid(data_sf)

  data_sf
}

#' Get column names from a geospatial file
#'
#' @param file_local Local file path or URL to the geospatial file.
#' @return A character vector with the column names.
#'
#' @noRd
get_geo_file_colnames <- function(file_local) {
  layer <- get_sf_layer_name(file_local)
  # Get column names.
  q_base <- paste0("SELECT * FROM \"", layer, "\"")
  get_cols <- read_geo_file_sf(file_local, q = paste(q_base, "LIMIT 1"))

  names(get_cols)
}

#' Get column name for filtering from a geospatial file
#'
#' @param file_local Local file path or URL to the geospatial file.
#' @param candidates A character vector of candidate column names.
#'
#' @return
#' A character vector with the matching column names or `NULL` if none are
#'   found.
#'
#' @noRd
get_col_name <- function(file_local, candidates = c("CNTR_ID", "CNTR_CODE")) {
  actual_names <- get_geo_file_colnames(file_local)
  match <- intersect(candidates, actual_names)
  if (length(match) == 0) {
    return(NULL)
  }
  match
}

#' Build a named `sf` filter when a candidate column exists
#'
#' @inheritParams get_col_name
#' @param values Values to match.
#'
#' @return A named list suitable for `build_sf_filter_query()` or an empty
#'   list when there are no values or no matching column.
#' @noRd
make_sf_filter <- function(
  file_local,
  values,
  candidates = c("CNTR_ID", "CNTR_CODE")
) {
  if (is.null(values)) {
    return(list())
  }

  filter_col <- get_col_name(file_local, candidates)
  if (is.null(filter_col)) {
    return(list())
  }

  filters <- list(values)
  names(filters) <- filter_col[1]
  filters
}

#' Build an `sf` SQL filter query
#'
#' @param file_local Local file path or URL to the geospatial file.
#' @param filters A named list where names are column names and values are the
#'   values to match.
#' @param operator A character string used to combine filters.
#'
#' @return A SQL query string or `NULL` if no filters are supplied.
#' @noRd
build_sf_filter_query <- function(file_local, filters, operator = "AND") {
  filters <- filters[lengths(filters) != 0]
  if (length(filters) == 0) {
    return(NULL)
  }

  layer <- get_sf_layer_name(file_local)
  where <- Map(
    function(column, values) {
      paste0(column, " IN (", paste0("'", values, "'", collapse = ", "), ")")
    },
    names(filters),
    filters
  )

  paste0(
    "SELECT * from \"",
    layer,
    "\" WHERE ",
    paste(unlist(where), collapse = paste0(" ", operator, " "))
  )
}

#' Read a geospatial file with an optional `sf` SQL filter
#'
#' @inheritParams read_geo_file_sf
#' @param filters A named list where names are column names and values are the
#'   values to match.
#' @param operator A character string used to combine filters.
#' @param verbose A logical value indicating whether to print messages.
#'
#' @return An [`sf`][sf::st_sf] object.
#' @noRd
read_geo_file_sf_filtered <- function(
  file_local,
  filters = NULL,
  operator = "AND",
  verbose = FALSE
) {
  q <- build_sf_filter_query(file_local, filters, operator)
  if (!is.null(q)) {
    make_msg("info", verbose, "Speeding up with an {.pkg sf} query.")
    msg <- paste0("{.code ", q, "}")
    make_msg("info", verbose, "Using query:\n   ", msg)
  }

  read_geo_file_sf(file_local, q = q)
}

#' Find the layer with the most features
#'
#' @inheritParams read_geo_file_sf
#' @return The name of the first layer with the highest feature count.
#' @noRd
get_sf_layer_name <- function(file_local) {
  layer <- sf::st_layers(file_local)
  layer <- layer[which.max(layer$features), ]$name

  layer
}
