# Clear your [giscoR](https://CRAN.R-project.org/package=giscoR) cache directory

**Use this function with caution.** By default, it deletes the active
cache directory and all its contents. Set `cached_data = FALSE` to keep
the files. Set `config = TRUE` to delete the saved cache configuration
as well.

## Usage

``` r
gisco_clear_cache(config = FALSE, cached_data = TRUE, verbose = FALSE)
```

## Arguments

- config:

  If `TRUE`, delete the configuration folder of
  [giscoR](https://CRAN.R-project.org/package=giscoR).

- cached_data:

  If `TRUE`, delete your `cache_dir` and all its contents.

- verbose:

  A logical value indicating whether to display informational messages.

## Value

Invisible. Called for its side effects.

## Details

Every call sets `GISCO_CACHE_DIR` to an empty string for the current
session, regardless of `config` and `cached_data`.

## See also

[`tools::R_user_dir()`](https://rdrr.io/r/tools/userdir.html)

Cache management utilities:
[`gisco_set_cache_dir()`](https://ropengov.github.io/giscoR/dev/reference/gisco_set_cache_dir.md)

## Examples

``` r

# Do not run this. It modifies your current state.
# \dontrun{
my_cache <- gisco_detect_cache_dir()
#> ℹ /tmp/Rtmp8Dsbvo/giscoR

# Set an example cache.
ex <- file.path(tempdir(), "example", "cache")
gisco_set_cache_dir(ex, verbose = FALSE)

# Restore the initial cache.
gisco_clear_cache(verbose = TRUE)
#> ! Deleted giscoR data: /tmp/Rtmp8Dsbvo/example/cache (0 bytes).

gisco_set_cache_dir(my_cache)
#> ℹ giscoR cache directory is /tmp/Rtmp8Dsbvo/giscoR.
#> ℹ To install your `cache_dir` path for future sessions, run this function with `install` = TRUE.
identical(my_cache, gisco_detect_cache_dir())
#> ℹ /tmp/Rtmp8Dsbvo/giscoR
#> [1] TRUE
# }
```
