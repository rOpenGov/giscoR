# Coastal lines dataset

Download global coastal lines.

## Usage

``` r
gisco_get_coastal_lines(
  year = 2016,
  epsg = 4326,
  cache = TRUE,
  update_cache = FALSE,
  cache_dir = NULL,
  verbose = FALSE,
  resolution = 20,
  ext = "gpkg"
)
```

## Source

GISCO coastal lines distribution API:
<https://gisco-services.ec.europa.eu/distribution/v2/coas/>.

## Arguments

- year:

  A character string or numeric value with the release year of the file.
  One of `"2016"`, `"2013"`, `"2010"`, `"2006"` .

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

- resolution:

  A character string or numeric value with the geospatial data
  resolution. One of:

  - `"60"`: 1:60 million.

  - `"20"`: 1:20 million.

  - `"10"`: 1:10 million.

  - `"03"`: 1:3 million.

  - `"01"`: 1:1 million.

- ext:

  A character string with the extension of the file (default `"gpkg"`).
  One of `"shp"`, `"gpkg"`, `"geojson"` .

## Value

An [`sf`](https://r-spatial.github.io/sf/reference/sf.html) object or
`NULL` if the download fails.

## Copyright

See the GISCO statistical unit copyright provisions:
<https://ec.europa.eu/eurostat/web/gisco/geodata/statistical-units>.

## Note

Check the download and usage provisions in
[`gisco_attributions()`](https://ropengov.github.io/giscoR/dev/reference/gisco_attributions.md).

## See also

[gisco_coastal_lines](https://ropengov.github.io/giscoR/dev/reference/gisco_coastal_lines.md).

See
[`gisco_bulk_download()`](https://ropengov.github.io/giscoR/dev/reference/gisco_bulk_download.md)
to perform a bulk download of datasets.

Statistical unit datasets:
[`gisco_get_census()`](https://ropengov.github.io/giscoR/dev/reference/gisco_get_census.md),
[`gisco_get_lau()`](https://ropengov.github.io/giscoR/dev/reference/gisco_get_lau.md),
[`gisco_get_nuts()`](https://ropengov.github.io/giscoR/dev/reference/gisco_get_nuts.md),
[`gisco_get_urban_audit()`](https://ropengov.github.io/giscoR/dev/reference/gisco_get_urban_audit.md)

## Examples

``` r
coast <- gisco_get_coastal_lines()

if (requireNamespace("ggplot2", quietly = TRUE)) {
  library(ggplot2)

  ggplot(coast) +
    geom_sf(color = "#1278AB", fill = "#FDFBEA") +
    # Zoom on the Mediterranean Sea.
    coord_sf(
      xlim = c(-4, 35),
      ylim = c(31, 45)
    ) +
    theme_minimal() +
    theme(
      panel.background = element_rect(fill = "#C7E7FB", color = NA),
      panel.border = element_rect(colour = "black", fill = NA)
    )
}
```
