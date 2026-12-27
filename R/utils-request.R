#' Create the httr2 request cache directory
#'
#' @return A character string with the request cache directory.
#' @noRd
gisco_request_cache_dir <- function() {
  create_cache_dir(file.path(tempdir(), "giscoR", "cache_request"))
}

#' Build a GISCO httr2 request with common options
#'
#' @param url A character string with the request URL.
#' @param verbose A logical value indicating whether to show progress.
#' @param cache A logical value indicating whether to cache the request.
#' @param retry A logical value indicating whether to retry the request.
#' @param progress A logical value indicating whether to show progress.
#'
#' @return An `httr2_request` object.
#' @noRd
gisco_request <- function(
  url,
  verbose = FALSE,
  cache = TRUE,
  retry = TRUE,
  progress = verbose
) {
  req <- httr2::request(url)
  req <- httr2::req_error(req, is_error = function(x) {
    FALSE
  })
  req <- httr2::req_timeout(req, gisco_timeout())

  if (cache) {
    req <- httr2::req_cache(
      req,
      gisco_request_cache_dir(),
      max_size = 1024^3 / 2,
      max_age = 3600
    )
  }
  if (retry) {
    req <- httr2::req_retry(req, max_tries = 3)
  }
  if (progress) {
    req <- httr2::req_progress(req)
  }

  req
}

#' Apply the test 404 redirect to a request
#'
#' @param req An `httr2_request` object.
#'
#' @return An `httr2_request` object.
#' @noRd
gisco_request_fake_404 <- function(req) {
  if (!is_404()) {
    return(req)
  }

  httr2::req_url(req, paste0(gisco_distribution_url(), "fake"))
}

#' Handle an HTTP error response
#'
#' @param resp An `httr2_response` object.
#' @param url A character string with the request URL.
#' @param file_local Optional path to remove after a failed download.
#' @param verbose A logical value indicating whether to print messages.
#'
#' @return `TRUE` when `resp` is an error, otherwise `FALSE`.
#' @noRd
gisco_response_is_error <- function(
  resp,
  url,
  file_local = NULL,
  verbose = TRUE
) {
  if (!httr2::resp_is_error(resp)) {
    return(FALSE)
  }

  if (!is.null(file_local)) {
    unlink(file_local, force = TRUE)
  }
  if (!verbose) {
    return(TRUE)
  }

  get_status_code <- httr2::resp_status(resp) # nolint
  get_status_desc <- httr2::resp_status_desc(resp) # nolint

  cli::cli_alert_danger(c(
    "{.strong Error {get_status_code}} ({get_status_desc}): ",
    "{.url {url}}."
  ))
  cli::cli_alert_warning(c(
    "If this looks like a bug, please open an issue at ",
    "{.url https://github.com/rOpenGov/giscoR/issues}."
  ))
  cli::cli_alert("Returning {.val NULL}.")
  TRUE
}

#' Perform a GISCO request
#'
#' @param req An `httr2_request` object.
#' @param url A character string with the original request URL.
#' @param path Optional file path for downloads.
#' @param error_file Optional file path to remove after a failed download.
#' @param error_verbose A logical value indicating whether to print HTTP error
#'   messages.
#' @param failure_verbose A logical value indicating whether to print connection
#'   failure messages.
#' @param fake_404 A logical value indicating whether to apply the test 404
#'   redirect.
#' @param check_error A logical value indicating whether HTTP error responses
#'   should return `NULL`.
#'
#' @return An `httr2_response` object or `NULL` if the connection fails or
#'   `check_error = TRUE` and the server returns an HTTP error.
#' @noRd
gisco_perform_request <- function(
  req,
  url,
  path = NULL,
  error_file = path,
  error_verbose = TRUE,
  failure_verbose = TRUE,
  fake_404 = TRUE,
  check_error = TRUE
) {
  if (fake_404) {
    req <- gisco_request_fake_404(req)
  }

  resp <- tryCatch(
    gisco_req_perform(req, path),
    httr2_failure = function(cnd) {
      if (!is.null(error_file)) {
        unlink(error_file, force = TRUE)
      }
      if (failure_verbose) {
        cli::cli_alert_danger("Request to {.url {url}} failed.")
        cli::cli_alert("Returning {.val NULL}.")
      }
      NULL
    }
  )
  if (is.null(resp)) {
    return(NULL)
  }

  if (
    check_error &&
      gisco_response_is_error(resp, url, error_file, verbose = error_verbose)
  ) {
    return(NULL)
  }
  resp
}

#' Perform an httr2 request
#'
#' @param req An `httr2_request` object.
#' @param path Optional file path for downloads.
#'
#' @return An `httr2_response` object.
#' @noRd
gisco_req_perform <- function(req, path = NULL) {
  if (is.null(path)) {
    return(httr2::req_perform(req))
  }
  httr2::req_perform(req, path = path)
}

#' Call a GISCO JSON API endpoint
#'
#' @param custom_query A named list with query arguments.
#' @param apiurl The API endpoint URL.
#' @param result_field A character string with the JSON field to extract.
#' @param verbose A logical value indicating whether to print verbose output.
#'
#' @return A [tibble][tibble::tbl_df] or `NULL` when the endpoint cannot be
#'   reached.
#' @noRd
call_gisco_json_api <- function(
  custom_query,
  apiurl,
  result_field,
  verbose = FALSE
) {
  clean_q <- unlist(custom_query)
  url <- httr2::url_modify(apiurl, query = as.list(clean_q))

  resp <- get_request_body(url, verbose)
  if (is.null(resp)) {
    return(NULL)
  }

  resp_json <- gisco_resp_body_json(resp, simplifyVector = TRUE)
  tibble::as_tibble(resp_json[[result_field]])
}

#' Parse a response body as JSON
#'
#' @param resp An httr2 response.
#' @param ... Arguments passed to [httr2::resp_body_json()].
#'
#' @return Parsed JSON response body.
#' @noRd
gisco_resp_body_json <- function(resp, ...) {
  httr2::resp_body_json(resp, ...)
}

#' Get an HTTP configuration value from options or environment variables
#'
#' @param option The name of the \R option to check first.
#' @param envvar The environment variable to read if the option is unset.
#' @param default The fallback value.
#'
#' @return The option value, the numeric value of the environment variable
#'   or `default` if the variable is missing or cannot be parsed as a number.
#' @noRd
gisco_http_config <- function(option, envvar, default) {
  opt <- getOption(option, NULL)
  if (!is.null(opt)) {
    return(opt)
  }

  env <- Sys.getenv(envvar, unset = NA_character_)
  if (is.na(env) || identical(env, "")) {
    return(default)
  }

  env_num <- suppressWarnings(as.numeric(env))
  if (is.na(env_num)) {
    return(default)
  }

  env_num
}

#' Get the timeout setting for GISCO HTTP requests
#'
#' @return The timeout in seconds. Defaults to 300 seconds.
#' @noRd
gisco_timeout <- function() {
  gisco_http_config("gisco_timeout", "GISCO_TIMEOUT", 300L)
}
