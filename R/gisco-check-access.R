#' Check access to the GISCO geodata distribution
#'
#' @description
#' Check if \R has access to resources at
#' <https://gisco-services.ec.europa.eu/distribution/v2/>.
#'
#' @return `TRUE` if the request succeeds or `FALSE` if it fails or is skipped.
#'   By default, noninteractive sessions skip the check. Set `NOT_CRAN` to
#'   `"true"` to enable it in these sessions.
#'
#' @keywords internal
#' @encoding UTF-8
#' @export
#' @examples
#'
#' gisco_check_access()
gisco_check_access <- function() {
  if (on_cran()) {
    return(FALSE)
  }

  req <- gisco_request(gisco_distribution_url(), cache = FALSE, retry = FALSE)
  req <- httr2::req_timeout(req, min(gisco_timeout(), 10))
  req <- httr2::req_url_path_append(req, "themes.json")
  resp <- gisco_perform_request(
    req,
    httr2::req_get_url(req),
    error_verbose = FALSE,
    failure_verbose = FALSE,
    fake_404 = FALSE
  )

  !is.null(resp)
}

#' Decide whether to skip the GISCO access check
#'
#' @return If `NOT_CRAN` is unset or empty, return `TRUE` in noninteractive
#'   sessions and `FALSE` in interactive sessions. Otherwise, return `FALSE`
#'   only when `NOT_CRAN` evaluates to `TRUE`.
#' @noRd
on_cran <- function() {
  env <- Sys.getenv("NOT_CRAN")
  if (identical(env, "")) {
    !interactive()
  } else {
    !isTRUE(as.logical(env))
  }
}
