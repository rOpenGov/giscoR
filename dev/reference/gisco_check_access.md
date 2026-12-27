# Check access to the GISCO geodata distribution

Check if R has access to resources at
<https://gisco-services.ec.europa.eu/distribution/v2/>.

## Usage

``` r
gisco_check_access()
```

## Value

`TRUE` if the request succeeds or `FALSE` if it fails or is skipped. By
default, noninteractive sessions skip the check. Set `NOT_CRAN` to
`"true"` to enable it in these sessions.

## Examples

``` r

gisco_check_access()
#> [1] TRUE
```
