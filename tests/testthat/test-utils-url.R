test_that("GISCO URL helpers work", {
  expect_identical(gisco_services_url(), "https://gisco-services.ec.europa.eu")
  expect_identical(
    gisco_distribution_url(),
    "https://gisco-services.ec.europa.eu/distribution/v2/"
  )
  expect_identical(gisco_id_url(), "https://gisco-services.ec.europa.eu/id/")
  expect_identical(
    gisco_address_url(),
    "https://gisco-services.ec.europa.eu/addressapi/"
  )
  expect_identical(gisco_pub_url(), "https://gisco-services.ec.europa.eu/pub/")
  expect_identical(
    eurostat_gisco_geodata_url("PORT_2013_SH.zip"),
    paste0(
      "https://ec.europa.eu/eurostat/cache/GISCO/geodatafiles/",
      "PORT_2013_SH.zip"
    )
  )
})

test_that("URL lookup errors have a package condition class", {
  skip_on_cran()
  skip_if_gisco_offline()
  expect_error(
    get_url_db(
      id = "postal_codes",
      year = "1991",
      fn = "gisco_get_postal_codes"
    ),
    class = "giscoR_error"
  )
})

test_that("Packaged dataset helper returns matching data", {
  data <- data.frame(x = 1:2)
  expect_null(read_packaged_gisco_dataset(
    filename = "other.gpkg",
    pattern = "CNTR_RG_20M_2024_4326.gpkg",
    data = data,
    data_name = "test_data"
  ))

  out <- read_packaged_gisco_dataset(
    filename = "CNTR_RG_20M_2024_4326.gpkg",
    pattern = "CNTR_RG_20M_2024_4326.gpkg",
    data = data,
    data_name = "test_data",
    post_process = function(x) x[1, , drop = FALSE]
  )
  expect_identical(out, data[1, , drop = FALSE])
})

test_that("GISCO file resolver returns URL and file name", {
  local_mocked_bindings(get_url_db = function(...) {
    "https://example.com/path/file.gpkg"
  })

  file <- resolve_gisco_file("countries", year = 2024, fn = "test")
  expect_identical(file$url, "https://example.com/path/file.gpkg")
  expect_identical(file$name, "file.gpkg")
})

test_that("Request helper handles connection failures", {
  local_mocked_bindings(gisco_req_perform = mock_connection_failure)

  req <- gisco_request("https://example.com", cache = FALSE, retry = FALSE)
  expect_snapshot(resp <- gisco_perform_request(req, "https://example.com"))
  expect_null(resp)

  path <- withr::local_tempfile(lines = "partial download")
  expect_null(gisco_perform_request(
    req,
    "https://example.com",
    path = path,
    failure_verbose = FALSE
  ))
  expect_false(file.exists(path))
})

test_that("Request helper performs the requested resource directly", {
  local_mocked_bindings(gisco_req_perform = function(req, path = NULL) {
    expect_null(path)
    httr2::response(200, url = httr2::req_get_url(req))
  })

  req <- gisco_request("https://example.com", cache = FALSE, retry = FALSE)
  resp <- gisco_perform_request(req, "https://example.com")

  expect_equal(httr2::resp_status(resp), 200)
})

test_that("Dataset reader delegates cache and non-cache paths", {
  local_mocked_bindings(
    read_geo_file_sf = function(file_local, q = NULL, ...) {
      data.frame(source = file_local)
    },
    download_url = function(...) {
      "cached.gpkg"
    },
    read_geo_file_sf_filtered = function(file_local,
                                         filters = NULL,
                                         operator = "AND",
                                         verbose = FALSE) {
      data.frame(source = file_local, operator = operator)
    }
  )

  uncached <- read_gisco_dataset(
    "https://example.com/file.gpkg",
    cache = FALSE,
    subdir = "mock"
  )
  expect_identical(uncached$source, "https://example.com/file.gpkg")

  cached <- read_gisco_dataset(
    "https://example.com/file.gpkg",
    cache = TRUE,
    subdir = "mock",
    filters = list(CNTR_ID = "ES"),
    operator = "OR"
  )
  expect_identical(cached$source, "cached.gpkg")
  expect_identical(cached$operator, "OR")
})

test_that("JSON API helper returns requested field", {
  response <- list(results = data.frame(id = 1:2, name = c("a", "b")))
  local_mocked_bindings(get_request_body = function(url, verbose = FALSE) {
    expect_match(url, "q=test")
    structure(response, class = "mock_response")
  })
  local_mocked_bindings(gisco_resp_body_json = function(resp, ...) {
    args <- list(...)
    expect_s3_class(resp, "mock_response")
    expect_true(args$simplifyVector)
    unclass(resp)
  })

  result <- call_gisco_json_api(
    custom_query = list(q = "test"),
    apiurl = "https://example.com/search?",
    result_field = "results"
  )

  expect_s3_class(result, "tbl_df")
  expect_identical(result$id, 1:2)
})

test_that("JSON API helper returns NULL for missing responses", {
  local_mocked_bindings(get_request_body = function(...) NULL)

  expect_null(call_gisco_json_api(
    custom_query = list(q = "test"),
    apiurl = "https://example.com/search?",
    result_field = "results"
  ))
})

test_that("Downloads return NULL when connection fails", {
  local_mocked_bindings(gisco_req_perform = mock_connection_failure)

  url <- paste0(
    "https://gisco-services.ec.europa.eu/distribution/v2/",
    "nuts/geojson/NUTS_LB_2016_4326_LEVL_0.geojson"
  )
  cdir <- local_test_cache_dir("testthat-ex-")
  expect_snapshot(
    fend <- download_url(
      url,
      cache_dir = cdir,
      subdir = "fixme",
      update_cache = FALSE,
      verbose = FALSE
    )
  )
  expect_null(fend)
  expect_length(list.files(cdir, recursive = TRUE), 0)
})

test_that("Downloads continue when the HEAD request fails", {
  state <- new.env(parent = emptyenv())
  state$requests <- 0
  local_mocked_bindings(gisco_req_perform = function(req, path = NULL) {
    state$requests <- state$requests + 1
    if (state$requests == 1) {
      expect_identical(req$method, "HEAD")
      mock_connection_failure()
    }

    writeLines("mock download", path)
    httr2::response(200, url = httr2::req_get_url(req))
  })

  cdir <- local_test_cache_dir("head-failure-")
  path <- download_url(
    "https://example.com/file.txt",
    cache_dir = cdir,
    verbose = FALSE
  )

  expect_identical(state$requests, 2)
  expect_identical(readLines(path), "mock download")
})

test_that("Failed updates preserve existing cached files", {
  state <- new.env(parent = emptyenv())
  state$requests <- 0
  local_mocked_bindings(gisco_req_perform = function(req, path = NULL) {
    state$requests <- state$requests + 1
    if (state$requests == 1) {
      return(httr2::response(200, url = httr2::req_get_url(req)))
    }

    writeLines("partial download", path)
    mock_connection_failure()
  })

  cdir <- local_test_cache_dir("failed-update-")
  target_dir <- create_cache_dir(file.path(cdir, "downloads"))
  target <- file.path(target_dir, "file.txt")
  writeLines("cached file", target)

  expect_message(
    result <- download_url(
      "https://example.com/file.txt",
      cache_dir = cdir,
      update_cache = TRUE,
      verbose = FALSE
    ),
    "Request to"
  )

  expect_null(result)
  expect_identical(readLines(target), "cached file")
  expect_identical(list.files(target_dir), "file.txt")
})

test_that("Successful updates replace existing cached files", {
  state <- new.env(parent = emptyenv())
  state$requests <- 0
  state$download_path <- NULL
  local_mocked_bindings(gisco_req_perform = function(req, path = NULL) {
    state$requests <- state$requests + 1
    if (state$requests == 1) {
      return(httr2::response(200, url = httr2::req_get_url(req)))
    }

    state$download_path <- path
    writeLines("updated file", path)
    httr2::response(200, url = httr2::req_get_url(req))
  })

  cdir <- local_test_cache_dir("successful-update-")
  target_dir <- create_cache_dir(file.path(cdir, "downloads"))
  target <- file.path(target_dir, "file.txt")
  writeLines("cached file", target)

  result <- download_url(
    "https://example.com/file.txt",
    cache_dir = cdir,
    update_cache = TRUE,
    verbose = FALSE
  )

  expect_identical(basename(result), "file.txt")
  expect_identical(readLines(target), "updated file")
  expect_false(file.exists(state$download_path))
  expect_identical(list.files(target_dir), "file.txt")
})

test_that("Cached file replacement moves a completed download", {
  cache_dir <- local_test_cache_dir("replace-cache-")
  source <- file.path(cache_dir, "download")
  destination <- file.path(cache_dir, "cached")
  writeLines("downloaded file", source)

  result <- replace_cached_file(source, destination)

  expect_identical(basename(result), "cached")
  expect_identical(readLines(destination), "downloaded file")
  expect_false(file.exists(source))
  expect_identical(list.files(cache_dir), "cached")
})

test_that("Cached file replacement swaps an existing destination", {
  state <- new.env(parent = emptyenv())
  cache_dir <- local_test_cache_dir("replace-existing-cache-")
  source <- file.path(cache_dir, "download")
  destination <- file.path(cache_dir, "cached")
  writeLines("downloaded file", source)
  writeLines("cached file", destination)

  state$renames <- 0
  local_mocked_bindings(rename_cached_file = function(source, destination) {
    state$renames <- state$renames + 1
    if (state$renames == 1) {
      return(FALSE)
    }
    file.rename(source, destination)
  })

  result <- replace_cached_file(source, destination)

  expect_identical(basename(result), "cached")
  expect_identical(readLines(destination), "downloaded file")
  expect_identical(state$renames, 3)
  expect_identical(list.files(cache_dir), "cached")
})

test_that("Cached file replacement reports an unavailable destination", {
  cache_dir <- local_test_cache_dir("replace-missing-cache-")
  source <- file.path(cache_dir, "download")
  destination <- file.path(cache_dir, "cached")
  writeLines("downloaded file", source)
  local_mocked_bindings(rename_cached_file = function(...) FALSE)

  expect_error(
    replace_cached_file(source, destination),
    class = "giscoR_error"
  )

  expect_identical(readLines(source), "downloaded file")
  expect_false(file.exists(destination))
})

test_that("Cached file replacement preserves an immovable destination", {
  cache_dir <- local_test_cache_dir("replace-immovable-cache-")
  source <- file.path(cache_dir, "download")
  destination <- file.path(cache_dir, "cached")
  writeLines("downloaded file", source)
  writeLines("cached file", destination)
  local_mocked_bindings(rename_cached_file = function(...) FALSE)

  expect_error(
    replace_cached_file(source, destination),
    class = "giscoR_error"
  )

  expect_identical(readLines(source), "downloaded file")
  expect_identical(readLines(destination), "cached file")
})

test_that("Cached file replacement restores the previous file on failure", {
  state <- new.env(parent = emptyenv())
  cache_dir <- local_test_cache_dir("replace-cache-failure-")
  source <- file.path(cache_dir, "download")
  destination <- file.path(cache_dir, "cached")
  writeLines("downloaded file", source)
  writeLines("cached file", destination)

  state$renames <- 0
  local_mocked_bindings(rename_cached_file = function(source, destination) {
    state$renames <- state$renames + 1
    if (state$renames %in% c(1, 3)) {
      return(FALSE)
    }
    file.rename(source, destination)
  })

  expect_error(
    replace_cached_file(source, destination),
    class = "giscoR_error"
  )

  expect_identical(readLines(destination), "cached file")
  expect_identical(readLines(source), "downloaded file")
  expect_identical(state$renames, 4)
  expect_identical(sort(list.files(cache_dir)), c("cached", "download"))
})

test_that("Downloads return NULL for 404 responses", {
  skip_on_cran()
  skip_if_gisco_offline()

  cdir <- local_test_cache_dir("testthat-ex-")

  local_mocked_bindings(is_404 = function(...) {
    TRUE
  })

  url <- paste0(
    "https://gisco-services.ec.europa.eu/distribution/v2/countries/",
    "shp/CNTR_LB_2024_4326.shp.zip"
  )
  expect_message(
    s <- download_url(
      url,
      verbose = FALSE,
      cache_dir = cdir,
      update_cache = TRUE
    ),
    "Error "
  )
  expect_null(s)
})

test_that("Download works after remote file is available", {
  skip_on_cran()
  skip_if_gisco_offline()

  cdir <- local_test_cache_dir("testthat-ex-")

  url <- paste0(
    "https://gisco-services.ec.europa.eu/distribution/v2/countries/",
    "shp/CNTR_LB_2024_4326.shp.zip"
  )
  expect_silent(
    s <- download_url(
      url,
      verbose = FALSE,
      cache_dir = cdir,
      update_cache = TRUE
    )
  )
  expect_length(s, 1)
  expect_type(s, "character")
})

test_that("Downloads reuse and refresh cached files", {
  skip_on_cran()
  skip_if_gisco_offline()

  url <- paste0(
    "https://gisco-services.ec.europa.eu/distribution/v2/",
    "nuts/geojson/NUTS_LB_2016_4326_LEVL_0.geojson"
  )
  cdir <- local_test_cache_dir("testthat-ex-")
  expect_message(
    fend <- download_url(
      url,
      cache_dir = cdir,
      subdir = "fixme",
      update_cache = FALSE,
      verbose = TRUE
    ),
    "Cache directory is"
  )

  expect_length(list.files(cdir, recursive = TRUE), 1)

  expect_message(
    fend <- download_url(
      url,
      cache_dir = cdir,
      subdir = "fixme",
      update_cache = FALSE,
      verbose = TRUE
    ),
    "File already"
  )

  expect_message(
    fend <- download_url(
      url,
      cache_dir = cdir,
      subdir = "fixme",
      update_cache = TRUE,
      verbose = TRUE
    ),
    "Updating cached"
  )
})

test_that("Downloads report missing remote files", {
  skip_on_cran()
  skip_if_gisco_offline()

  url <- paste0(
    "https://gisco-services.ec.europa.eu/distribution/v2/",
    "fake-file.txt"
  )
  cdir <- local_test_cache_dir("testthat-ex-")
  expect_message(
    fend <- download_url(
      url,
      cache_dir = cdir,
      subdir = "fixme",
      update_cache = FALSE,
      verbose = FALSE
    ),
    "Error"
  )

  expect_null(fend)

  # Warn if size of download is huge

  url <- get_url_db("lau", ext = "gpkg", year = 2024, fn = "a_fun")

  expect_message(
    download_url(
      url,
      cache_dir = cdir,
      subdir = "fixme",
      update_cache = FALSE,
      verbose = FALSE
    ),
    "The file to download is"
  )
})

test_that("URL database lookup validates and returns matching entries", {
  skip_on_cran()
  skip_if_gisco_offline()

  expect_snapshot(
    get_url_db("postal_codes", year = "1991", fn = "gisco_get_postalcodes"),
    error = TRUE
  )

  expect_snapshot(
    get_url_db("communes", "9999", fn = "gisco_get_communes"),
    error = TRUE
  )

  expect_snapshot(
    get_url_db(
      "communes",
      "2016",
      epsg = "1111",
      ext = "csv",
      fn = "gisco_get_communes"
    ),
    error = TRUE
  )

  ss1 <- get_url_db("nuts", "2016", resolution = 20, fn = "gisco_get_communes")
  ss2 <- get_url_db(
    "nuts",
    "2016",
    resolution = "20",
    fn = "gisco_get_communes"
  )
  expect_identical(ss1, ss2)

  expect_message(
    ss <- get_url_db("communes", "2016", fn = "gisco_get_communes"),
    "results with these parameters"
  )
  expect_type(ss, "character")

  expect_silent(
    url <- get_url_db(
      "nuts",
      "2024",
      epsg = 4326,
      ext = "gpkg",
      nuts_level = "all",
      spatialtype = "RG",
      resolution = "60",
      fn = "gisco_get_communes"
    )
  )

  # Valid URL with HEAD
  req <- httr2::request(url)
  req <- httr2::req_method(req, "HEAD")
  resp <- httr2::req_perform(req)
  expect_equal(httr2::resp_status(resp), 200)

  # Try with label
  expect_silent(
    url_lb <- get_url_db(
      "nuts",
      "2024",
      epsg = 4326,
      ext = "gpkg",
      nuts_level = "all",
      spatialtype = "LB",
      resolution = "60",
      fn = "gisco_get_communes"
    )
  )

  # Valid URL with HEAD
  req <- httr2::request(url_lb)
  req <- httr2::req_method(req, "HEAD")
  resp <- httr2::req_perform(req)
  expect_equal(httr2::resp_status(resp), 200)
})

test_that("Request body returns NULL when connection fails", {
  local_mocked_bindings(gisco_req_perform = mock_connection_failure)

  url <- paste0(
    "https://gisco-services.ec.europa.eu/distribution/v2/",
    "themes.json"
  )

  expect_snapshot(fend <- get_request_body(url, verbose = FALSE))
  expect_null(fend)
})

test_that("Request body returns NULL for 404 responses", {
  skip_on_cran()
  skip_if_gisco_offline()
  local_mocked_bindings(is_404 = function(...) {
    TRUE
  })
  url <- paste0(
    "https://gisco-services.ec.europa.eu/distribution/v2/",
    "themes.json"
  )

  expect_snapshot(fend <- get_request_body(url, verbose = FALSE))
  expect_null(fend)
})

test_that("Request body returns content for successful responses", {
  skip_on_cran()
  skip_if_gisco_offline()

  url <- paste0(
    "https://gisco-services.ec.europa.eu/distribution/v2/",
    "themes.json"
  )

  expect_message(fend <- get_request_body(url, verbose = TRUE), "GET")

  expect_s3_class(fend, "httr2_response")

  url <- paste0(
    "https://gisco-services.ec.europa.eu/distribution/v2/",
    "themes_fake.json"
  )

  expect_message(fend <- get_request_body(url, verbose = TRUE), "GET")

  expect_null(fend)
})

test_that("JSON import returns NULL for missing responses", {
  local_mocked_bindings(get_request_body = function(...) NULL)

  expect_null(for_import_jsonlite())
})

test_that("JSON import parses mocked response bodies", {
  local_mocked_bindings(get_request_body = function(url, verbose = FALSE) {
    expect_identical(url, "https://ropengov.github.io/giscoR/search.json")
    expect_false(verbose)
    structure(list(), class = "mock_response")
  })
  local_mocked_bindings(gisco_resp_body_string = function(resp) {
    expect_s3_class(resp, "mock_response")
    "{\"items\":[]}"
  })

  expect_null(for_import_jsonlite())
})

test_that("Response body string wrapper delegates to httr2", {
  resp <- httr2::response(200, body = charToRaw("abc"))

  expect_identical(gisco_resp_body_string(resp), "abc")
})

test_that("HTTP error responses clean up failed downloads", {
  file_local <- withr::local_tempfile(lines = "partial download")
  resp <- httr2::response(404)

  is_error <- gisco_response_is_error(
    resp,
    "https://example.com/missing.gpkg",
    file_local = file_local,
    verbose = FALSE
  )

  expect_true(is_error)
  expect_false(file.exists(file_local))
})
