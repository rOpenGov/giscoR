# Urban Audit dataset

This dataset contains the boundaries of cities (`"CITIES"`), greater
cities (`"GREATER_CITIES"`) and functional urban areas (`"FUA"`) defined
according to the EC-OECD city definition. It is used for the Eurostat
Urban Audit data collection.

Downloads data from the aggregated GISCO Urban Audit file. To download
single-unit Urban Audit files, use
[`gisco_get_unit_urban_audit()`](https://ropengov.github.io/giscoR/dev/reference/gisco_get_unit.md).

## Usage

``` r
gisco_get_urban_audit(
  year = 2024,
  epsg = 4326,
  cache = TRUE,
  update_cache = FALSE,
  cache_dir = NULL,
  verbose = FALSE,
  spatialtype = c("RG", "LB"),
  country = NULL,
  level = c("all", "CITIES", "FUA", "GREATER_CITIES", "CITY", "KERN", "LUZ"),
  ext = "gpkg"
)
```

## Source

GISCO Urban Audit distribution API:
<https://gisco-services.ec.europa.eu/distribution/v2/urau/>.

## Arguments

- year:

  A character string or numeric value with the release year of the file.
  One of `"2024"`, `"2021"`, `"2020"`, `"2018"`, `"2014"`, `"2004"`,
  `"2001"` .

- epsg:

  A character string or numeric value with the coordinate reference
  system as a 4-digit [EPSG code](https://epsg.io/). One of:

  - `"4326"`: [WGS84](https://epsg.io/4326).

  - `"3035"`: [ETRS89 / ETRS-LAEA](https://epsg.io/3035).

  - `"3857"`: [Pseudo-Mercator](https://epsg.io/3857).

- cache:

  A logical value indicating whether to cache results. Defaults to
  `TRUE`. See the **Caching strategies** section in
  [`gisco_set_cache_dir()`](https://ropengov.github.io/giscoR/dev/reference/gisco_set_cache_dir.md).

- update_cache:

  A logical value indicating whether to refresh the cached file.
  Defaults to `FALSE`. When set to `TRUE`, it forces a new download.

- cache_dir:

  A character string with a path to a cache directory. See the **Caching
  strategies** section in
  [`gisco_set_cache_dir()`](https://ropengov.github.io/giscoR/dev/reference/gisco_set_cache_dir.md).

- verbose:

  A logical value indicating whether to display informational messages.

- spatialtype:

  A character string with the type of geometry to return. Available
  values are:

  - `"RG"`: Regions - `MULTIPOLYGON/POLYGON` object.

  - `"LB"`: Labels - `POINT` object.

- country:

  A character vector of country names, ISO 3166-1 alpha-3 codes or
  Eurostat country codes. See
  [`countrycode::countrycode()`](https://rdrr.io/pkg/countrycode/man/countrycode.html).

- level:

  A character string specifying the Urban Audit level. Use `"all"` (the
  default) for the full dataset. Other values depend on the release
  year.

  - 2001 and 2004: `"CITY"`, `"KERN"` or `"LUZ"`.

  - 2014, 2018 and 2020: `"CITIES"`, `"FUA"` or `"GREATER_CITIES"`.

  - 2021 and 2024: `"CITIES"` or `"FUA"`.

- ext:

  A character string with the extension of the file (default `"gpkg"`).
  One of `"shp"`, `"gpkg"`, `"geojson"` .

## Value

An [`sf`](https://r-spatial.github.io/sf/reference/sf.html) object or
`NULL` if the download fails.

## Details

For more information, see: [Eurostat - Statistics
Explained](https://ec.europa.eu/eurostat/statistics-explained/index.php?title=Territorial_typologies_for_European_cities_and_metropolitan_regions).

Cities are defined at several conceptual levels:

- The core city (`"CITIES"`), using an administrative definition.

- The Functional Urban Area/Large Urban Zone (`"FUA"`), approximating
  the functional urban region. Coverage includes the EU, Iceland, Norway
  and Switzerland. The dataset includes polygon features, point features
  and a related attribute table which can be joined on the URAU code
  field.

The `"URAU_CATG"` field defines the Urban Audit category:

- `"C"` = City.

- `"F"` = Functional urban area service type.

## Copyright

See the GISCO statistical unit copyright provisions:
<https://ec.europa.eu/eurostat/web/gisco/geodata/statistical-units>.

## Note

Check the download and usage provisions in
[`gisco_attributions()`](https://ropengov.github.io/giscoR/dev/reference/gisco_attributions.md).

## See also

See
[`gisco_bulk_download()`](https://ropengov.github.io/giscoR/dev/reference/gisco_bulk_download.md)
to perform a bulk download of datasets.

See
[`gisco_get_unit_urban_audit()`](https://ropengov.github.io/giscoR/dev/reference/gisco_get_unit.md)
to download single-unit files.

Statistical unit datasets:
[`gisco_get_census()`](https://ropengov.github.io/giscoR/dev/reference/gisco_get_census.md),
[`gisco_get_coastal_lines()`](https://ropengov.github.io/giscoR/dev/reference/gisco_get_coastal_lines.md),
[`gisco_get_lau()`](https://ropengov.github.io/giscoR/dev/reference/gisco_get_lau.md),
[`gisco_get_nuts()`](https://ropengov.github.io/giscoR/dev/reference/gisco_get_nuts.md)

## Examples

``` r
# \donttest{

cities <- gisco_get_urban_audit(year = 2024, level = "CITIES")

if (!is.null(cities) && requireNamespace("ggplot2", quietly = TRUE)) {
  bcn <- cities[cities$URAU_NAME == "Barcelona", ]

  library(ggplot2)
  ggplot(bcn) +
    geom_sf()
}

# }
```
