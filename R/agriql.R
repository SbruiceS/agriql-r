#' Open an AgriQL database
#'
#' Creates a connection description for an AgriQL database file (`.aqdb`) or an
#' in-memory database. Each [aqdb_query()] call opens the database, runs the
#' statement, and closes it again, so a connection holds no open handle.
#'
#' @param path Path to an `.aqdb` file, or `":memory:"` for a temporary database.
#' @return An object of class `agriql`.
#' @examples
#' db <- aqdb_connect()
#' db
#' @export
aqdb_connect <- function(path = ":memory:") {
  if (!is.character(path) || length(path) != 1L || is.na(path) || !nzchar(path)) {
    stop("path must be a single, non-empty string")
  }
  if (!identical(path, ":memory:")) {
    path <- normalizePath(path, mustWork = FALSE)
  }
  structure(list(path = path), class = "agriql")
}

#' @export
print.agriql <- function(x, ...) {
  cat("<agriql connection> ", x$path, "\n", sep = "")
  invisible(x)
}

#' Run an AgriQL statement
#'
#' Runs one or more AgriQL statements through the engine's C interface and
#' returns the engine's text result. Use [aqdb_frame()] to turn a tabular
#' result into a data frame.
#'
#' @param db A connection from [aqdb_connect()].
#' @param sql AgriQL statement(s), as a single string.
#' @return The result text, as a single string.
#' @examples
#' if (aqdb_engine_available()) {
#'   db <- aqdb_connect()
#'   cat(aqdb_query(db, "SHOW VERSION;"))
#' }
#' @export
aqdb_query <- function(db, sql) {
  if (!inherits(db, "agriql")) {
    stop("db is not an agriql connection; create one with aqdb_connect()")
  }
  if (!is.character(sql) || length(sql) != 1L || is.na(sql)) {
    stop("sql must be a single string")
  }
  .Call(agriql_r_query, db$path, sql)
}

#' Convert a tab-separated result to a data frame
#'
#' AgriQL returns tables as tab-separated text with a header line. This turns
#' such text into a data frame of character columns. Text that is not a table is
#' returned as a one-column data frame named `text`.
#'
#' @param text Result text, for example from [aqdb_query()].
#' @return A data frame.
#' @examples
#' aqdb_frame("field\tmoisture\nA1\t0.31\nB2\t0.27")
#' @export
aqdb_frame <- function(text) {
  if (!is.character(text) || length(text) != 1L || is.na(text)) {
    stop("text must be a single string")
  }
  lines <- strsplit(text, "\n", fixed = TRUE)[[1]]
  lines <- sub("\r$", "", lines)
  lines <- lines[nzchar(lines)]
  if (length(lines) < 2L || !grepl("\t", lines[[1]], fixed = TRUE)) {
    return(data.frame(text = lines, stringsAsFactors = FALSE))
  }
  header <- strsplit(lines[[1]], "\t", fixed = TRUE)[[1]]
  rows <- lapply(strsplit(lines[-1], "\t", fixed = TRUE), function(r) {
    length(r) <- length(header)
    r
  })
  frame <- as.data.frame(do.call(rbind, rows), stringsAsFactors = FALSE)
  names(frame) <- header
  frame
}

#' Is the AgriQL engine available?
#'
#' The package installs without the engine library; then [aqdb_frame()] works
#' and [aqdb_query()] explains how to obtain the engine.
#'
#' @return `TRUE` if the package was built with the AgriQL engine.
#' @examples
#' aqdb_engine_available()
#' aqdb_engine_version()
#' @export
aqdb_engine_available <- function() {
  .Call(agriql_r_available)
}

#' @rdname aqdb_engine_available
#' @return `aqdb_engine_version()`: the engine version string, or `NA` without the engine.
#' @export
aqdb_engine_version <- function() {
  .Call(agriql_r_version)
}
