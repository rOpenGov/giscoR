test_that("Countries return NULL for 404 responses", {
  skip_on_cran()
  skip_if_gisco_offline()
  local_test_cached_db("countries-db-")

  local_mocked_bindings(is_404 = function(...) {
    TRUE
  })
  expect_snapshot(
    n <- gisco_get_countries(update_cache = TRUE, resolution = 60)
  )
  expect_null(n)
})

test_that("Countries use resolved GISCO files", {
  local_mocked_bindings(
    resolve_gisco_file = function(...) {
      list(
        url = "https://example.com/CNTR_RG_60M_2024_4326.gpkg",
        name = "CNTR_RG_60M_2024_4326.gpkg"
      )
    },
    read_gisco_dataset = function(url,
                                  name,
                                  cache = TRUE,
                                  cache_dir = NULL,
                                  subdir,
                                  update_cache = FALSE,
                                  verbose = FALSE,
                                  filters = NULL,
                                  post_process = NULL,
                                  ...) {
      expect_match(url, "CNTR_RG_60M_2024_4326[.]gpkg$")
      expect_identical(name, "CNTR_RG_60M_2024_4326.gpkg")
      expect_false(cache)
      expect_identical(cache_dir, "cache")
      expect_identical(subdir, "countries")
      expect_true(update_cache)
      expect_true(verbose)
      expect_true(is.function(filters))
      expect_true(is.function(post_process))
      data <- data.frame(CNTR_ID = c("ES", "FR"), name = c("a", "b"))
      post_process(data)
    }
  )

  skip_if_gisco_offline()
  countries <- gisco_get_countries(
    resolution = 60,
    country = "ES",
    cache = FALSE,
    cache_dir = "cache",
    update_cache = TRUE,
    verbose = TRUE
  )
  expect_identical(countries$CNTR_ID, "ES")
})

test_that("Countries can refresh an existing cached dataset", {
  skip_on_cran()
  skip_if_gisco_offline()

  cdir <- local_test_cache_dir("testcountry-")

  expect_identical(list.files(cdir, recursive = TRUE), character(0))
  expect_snapshot(db_cached <- gisco_get_countries(verbose = TRUE))

  # Force download

  invisible(gisco_get_countries(update_cache = TRUE, cache_dir = cdir))

  expect_s3_class(db_cached, "sf")
  expect_s3_class(db_cached, "tbl_df")

  expect_identical(
    list.files(cdir, recursive = TRUE),
    "countries/CNTR_RG_20M_2024_4326.gpkg"
  )
})

test_that("Countries return matching data with and without cache", {
  skip_on_cran()
  skip_if_gisco_offline()

  cdir <- local_test_cache_dir("testcountry-")

  expect_identical(list.files(cdir, recursive = TRUE), character(0))
  expect_message(
    db_online <- gisco_get_countries(
      resolution = "60",
      cache = FALSE,
      verbose = TRUE,
      cache_dir = cdir
    ),
    "Reading from"
  )

  expect_identical(list.files(cdir, recursive = TRUE), character(0))

  # vs cache TRUE
  expect_silent(
    db_cached <- gisco_get_countries(
      resolution = "60",
      cache = TRUE,
      cache_dir = cdir
    )
  )

  expect_identical(db_online, db_cached)
  expect_s3_class(db_online, "sf")
  expect_s3_class(db_online, "tbl_df")
  expect_identical(
    list.files(cdir, recursive = TRUE),
    "countries/CNTR_RG_60M_2024_4326.gpkg"
  )

  # Shapefiles are always cached.
  expect_length(list.files(cdir, recursive = TRUE, pattern = "shp"), 0)

  gisco_get_countries(
    resolution = 60,
    cache_dir = cdir,
    ext = "shp",
    cache = FALSE
  )
  expect_length(list.files(cdir, recursive = TRUE, pattern = "shp"), 1)
})
test_that("Countries can be filtered by region or country", {
  skip_on_cran()
  skip_if_gisco_offline()

  db_cached <- gisco_get_countries(region = "Africa")

  expect_lt(nrow(db_cached), 70)
  expect_s3_class(db_cached, "sf")
  expect_s3_class(db_cached, "tbl_df")

  # See EU
  db_cached_eu <- gisco_get_countries(update_cache = TRUE, region = "EU")
  expect_identical(nrow(db_cached_eu), 27L)

  # Combine
  db_cached_full <- gisco_get_countries(
    resolution = "60",
    region = c("EU", "Africa")
  )
  expect_identical(nrow(db_cached) + nrow(db_cached_eu), nrow(db_cached_full))

  # Combine with cnt
  db_cached_full <- gisco_get_countries(
    resolution = "60",
    country = c("Spain", "Angola", "Japan"),
    region = c("EU", "Africa")
  )
  expect_identical(nrow(db_cached_full), 2L)
  expect_identical(
    db_cached_full$ISO3_CODE,
    convert_country_code(c("Angola", "Spain"), "iso3c")
  )

  db_cnts <- gisco_get_countries(
    resolution = "60",
    verbose = TRUE,
    country = c("Spain", "Angola", "Japan")
  )
  expect_identical(nrow(db_cnts), 3L)
  expect_identical(
    sort(db_cnts$CNTR_ID),
    sort(convert_country_code(c("Angola", "Spain", "Japan")))
  )
})

test_that("Countries filters also work without cache", {
  skip_on_cran()
  skip_if_gisco_offline()

  db_cached <- gisco_get_countries(region = "Africa")

  expect_lt(nrow(db_cached), 70)
  expect_s3_class(db_cached, "sf")
  expect_s3_class(db_cached, "tbl_df")

  # See EU
  db_cached_eu <- gisco_get_countries(region = "EU", cache = FALSE)
  expect_identical(nrow(db_cached_eu), 27L)

  # Combine
  db_cached_full <- gisco_get_countries(
    resolution = "60",
    cache = FALSE,
    region = c("EU", "Africa")
  )
  expect_identical(nrow(db_cached) + nrow(db_cached_eu), nrow(db_cached_full))

  # Combine with cnt
  db_cached_full <- gisco_get_countries(
    resolution = "60",
    country = c("Spain", "Angola", "Japan"),
    region = c("EU", "Africa"),
    cache = FALSE
  )
  expect_identical(nrow(db_cached_full), 2L)
  expect_identical(
    db_cached_full$ISO3_CODE,
    convert_country_code(c("Angola", "Spain"), "iso3c")
  )

  db_cnts <- gisco_get_countries(
    resolution = "60",
    cache = FALSE,
    country = c("Spain", "Angola", "Japan")
  )
  expect_identical(nrow(db_cnts), 3L)
  expect_identical(
    sort(db_cnts$CNTR_ID),
    sort(convert_country_code(c("Angola", "Spain", "Japan")))
  )

  # No filters
  bn <- gisco_get_countries(spatialtype = "COASTL", resolution = "60")
  expect_warning(
    bn_nocach <- gisco_get_countries(
      spatialtype = "COASTL",
      cache = FALSE,
      country = "AN ERROR",
      resolution = "60"
    ),
    class = "giscoR_warning_unmatched_country"
  )

  expect_identical(nrow(bn), nrow(bn_nocach))
})

test_that("Countries support boundary, label and coastline spatial types", {
  skip_on_cran()
  skip_if_gisco_offline()

  # LB
  lb <- gisco_get_countries(spatialtype = "LB")
  expect_identical(unique(as.character(sf::st_geometry_type(lb))), "POINT")
  expect_equal(setdiff("CNTR_ID", names(lb)), character(0))
  lb_filter <- gisco_get_countries(spatialtype = "LB", country = "ESP")
  expect_identical(lb_filter$CNTR_ID, "ES")

  # BN
  bn <- gisco_get_countries(spatialtype = "BN", resolution = "60")
  expect_identical(
    unique(as.character(sf::st_geometry_type(bn))),
    "MULTILINESTRING"
  )
  # No filter
  expect_equal(intersect("CNTR_ID", names(bn)), character(0))
  expect_identical(
    bn,
    gisco_get_countries(spatialtype = "BN", resolution = "60", country = "ES")
  )

  # COASTL
  bn <- gisco_get_countries(spatialtype = "COASTL", resolution = "60")
  expect_identical(
    unique(as.character(sf::st_geometry_type(bn))),
    "MULTILINESTRING"
  )
  # No filter
  expect_equal(intersect("CNTR_ID", names(bn)), character(0))
  expect_identical(
    bn,
    gisco_get_countries(
      spatialtype = "COASTL",
      resolution = "60",
      country = "ES"
    )
  )
  # INLAND
  bn <- gisco_get_countries(spatialtype = "INLAND", resolution = "60")
  expect_identical(
    unique(as.character(sf::st_geometry_type(bn))),
    "MULTILINESTRING"
  )
  # No filter
  expect_equal(intersect("CNTR_ID", names(bn)), character(0))
  expect_identical(
    bn,
    gisco_get_countries(
      spatialtype = "INLAND",
      resolution = "60",
      country = "ES"
    )
  )
})

test_that("Countries support GeoJSON and zipped shapefile downloads", {
  skip_on_cran()
  skip_if_gisco_offline()

  # Error
  expect_snapshot(gisco_get_countries(ext = "docx"), error = TRUE)

  cdir <- local_test_cache_dir("testcountry-")

  expect_identical(list.files(cdir, recursive = TRUE), character(0))

  db_geojson <- gisco_get_countries(
    resolution = "60",
    cache_dir = cdir,
    ext = "geojson"
  )
  expect_s3_class(db_geojson, "sf")
  expect_s3_class(db_geojson, "tbl_df")

  expect_length(list.files(cdir, recursive = TRUE, pattern = "geojson"), 1)

  db_zip <- gisco_get_countries(
    resolution = "60",
    cache_dir = cdir,
    verbose = TRUE,
    ext = "shp"
  )

  expect_s3_class(db_zip, "sf")
  expect_s3_class(db_zip, "tbl_df")

  expect_length(list.files(cdir, recursive = TRUE, pattern = "shp.zip"), 1)
})

test_that("Country filters handle the 2001 and 2006 country files", {
  # The 2001 file stores codes in CNTR_CODE, and both the 2001 and 2006 files
  # code Greece as GR instead of EL.
  data_2001 <- data.frame(CNTR_CODE = c("DE", "GR", "UK"), value = 1:3)
  expect_identical(filter_country_region(data_2001, "Germany")$value, 1L)
  expect_identical(filter_country_region(data_2001, "Greece")$value, 2L)
  expect_identical(filter_country_region(data_2001, region = "EU")$value, 1:2)

  data_2006 <- data.frame(CNTR_ID = c("DE", "GR", "UK"), value = 1:3)
  expect_identical(filter_country_region(data_2006, "Greece")$value, 2L)
  expect_identical(filter_country_region(data_2006, "EL")$value, 2L)
  expect_identical(filter_country_region(data_2006, "GRC")$value, 2L)
  expect_identical(filter_country_region(data_2006, region = "EU")$value, 1:2)
})

test_that("Greece is returned from country files that code it as GR", {
  skip_on_cran()
  skip_if_gisco_offline()

  greece <- gisco_get_countries(year = 2006, country = "Greece")
  expect_identical(greece$ISO3_CODE, "GRC")

  eu <- gisco_get_countries(year = 2006, region = "EU")
  expect_true("GRC" %in% eu$ISO3_CODE)

  germany <- gisco_get_countries(
    year = 2001,
    country = "Germany",
    cache = FALSE
  )
  expect_identical(germany$ISO3_CODE, "DEU")
})
