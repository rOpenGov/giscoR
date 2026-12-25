test_that("Country code conversion handles standard names and codes", {
  skip_on_cran()
  skip_if_gisco_offline()

  expect_null(convert_country_code_or_null(NULL))
  expect_identical(convert_country_code_or_null("ES"), "ES")

  expect_snapshot(convert_country_code(c("Espagne", "United Kingdom")))
  expect_snapshot(convert_country_code("U"), error = TRUE)
  expect_snapshot(convert_country_code(c("ESP", "POR", "RTA", "USA"), "iso3c"))
  expect_snapshot(convert_country_code(c("ESP", "Alemania")))
})

test_that("Country column filter works", {
  data <- data.frame(CNTR_CODE = c("ES", "FR", "PT"), value = 1:3)

  expect_identical(filter_by_country_col(data, NULL), data)
  expect_identical(filter_by_country_col(data, "ES")$value, 1L)
  expect_identical(filter_by_country_col(data, c("ES", "PT"))$value, c(1L, 3L))
  expect_identical(filter_by_country_col(data, "ES", "missing"), data)
})

test_that("Country column filter matches both codes for Greece and the UK", {
  # Some GISCO files use the ISO codes GR and GB instead of EL and UK.
  data <- data.frame(
    CNTR_CODE = c("GR", "EL", "GB", "UK", "ES"),
    value = 1:5
  )

  expect_null(country_code_aliases(NULL))
  expect_identical(country_code_aliases(c("EL", "ES")), c("EL", "ES", "GR"))
  expect_identical(country_code_aliases("UK"), c("UK", "GB"))
  expect_identical(filter_by_country_col(data, "EL")$value, c(1L, 2L))
  expect_identical(filter_by_country_col(data, "UK")$value, c(3L, 4L))
  expect_identical(filter_by_country_col(data, "ES")$value, 5L)
})

test_that("Country code conversion reports unresolved names", {
  skip_on_cran()
  skip_if_gisco_offline()

  expect_snapshot(convert_country_code(c("Espagne", "Antartica")))
  expect_snapshot(convert_country_code(c("spain", "antartica")))

  # Special case for Kosovo
  expect_snapshot(convert_country_code(c("Spain", "Kosovo", "Antartica")))
  expect_snapshot(convert_country_code(
    c("Spain", "Kosovo", "Antartica"),
    "iso3c"
  ))
  expect_snapshot(convert_country_code(c("ESP", "XKX", "DEU")))
  expect_snapshot(convert_country_code(c(
    "Spain",
    "Rea",
    "Kosovo",
    "Antartica",
    "Murcua"
  )))

  expect_snapshot(convert_country_code("Kosovo"))
  expect_snapshot(convert_country_code("XKX"))
  expect_snapshot(convert_country_code("XK", "iso3c"))
  expect_identical(convert_country_code("ES"), "ES")
})

test_that("Unresolved countries warn before they are dropped", {
  expect_warning(
    out <- convert_country_code(c("Spain", "Murcua")),
    regexp = "1 country identifier was not matched",
    class = "giscoR_warning_unmatched_country"
  )

  expect_identical(out, "ES")
})

test_that("Country filters accept mixed country identifiers", {
  skip_on_cran()
  skip_if_gisco_offline()

  expect_snapshot(convert_country_code(c(
    "Germany",
    "USA",
    "Greece",
    "united Kingdom"
  )))
})

test_that("Country region filters return matching country codes", {
  skip_on_cran()
  skip_if_gisco_offline()

  expect_null(get_countrycodes_region())
  expect_identical(get_countrycodes_region(c("Japan", "Spain")), c("JP", "ES"))

  expect_identical(
    get_countrycodes_region(c("Japan", "Spain"), code = "iso3c"),
    c("JPN", "ESP")
  )

  expect_identical(
    get_countrycodes_region(
      c("Japan", "Spain"),
      region = "Asia",
      code = "iso3c"
    ),
    "JPN"
  )

  expect_identical(
    get_countrycodes_region(
      c("Japan", "Spain"),
      region = c("Americas", "EU"),
      code = "iso3c"
    ),
    "ESP"
  )
  l <- get_countrycodes_region(region = "Americas")

  eu <- get_countrycodes_region(region = "EU")
  expect_length(eu, 27)
  l_and_eu <- get_countrycodes_region(region = c("Americas", "EU"))

  expect_length(l_and_eu, length(eu) + length(l))
})

test_that("Kosovo is converted to ISO 3166-1 alpha-2 codes", {
  expect_identical(convert_country_code("Kosovo", "iso2c"), "XK")
  expect_identical(
    convert_country_code(c("Spain", "XK"), "iso2c"),
    c("ES", "XK")
  )
})
