#' Matched boards and raw odds
#'
#' `or_odds()` reads one matched board, where each selection pairs bookmaker
#' back prices with exchange lay prices. `or_raw()` reads bookmaker and
#' exchange prices by event, unpaired, a page at a time. `or_event()` reads one
#' event's raw prices. These calls spend tokens: pass `quote = TRUE` to learn
#' what a call costs without making it. On `"standard"`, `"dutching"` and raw,
#' a call that names no `markets` pays for every market in the feed.
#'
#' `region` is one of the codes `or_regions()` lists. `or_raw()` also takes
#' several international codes as one board (`region = c("us", "global")`);
#' `"uk"` is asked alone. The matched boards are served for `"uk"` only:
#' elsewhere `or_odds()` signals `oddsrelay_product_not_in_region`. A call
#' with no `region` reads `"uk"` when that is your account's home region, and
#' signals `oddsrelay_region_required` otherwise.
#'
#' @param type The board: `"standard"`, `"2up"`, `"dutching"`, `"each-way"`,
#'   `"extra-place"` or `"bog"`.
#' @param id An event id: `event_id` on a board, or `id` on a raw page or an
#'   `or_events()` row.
#' @param ... Filters, named as in the API reference, such as `region`,
#'   `sports`, `bookmakers` or `markets`. `snake_case` names work too
#'   (`odds_format` is sent as `oddsFormat`). A vector is sent as one
#'   comma-separated value, `TRUE` as `true`, and a date-time as a UTC
#'   timestamp. The API refuses names and values it does not know.
#' @param .key Your API key. Left out, it is read from the `ODDSRELAY_KEY`
#'   environment variable.
#' @return The decoded JSON body as a list, with arrays of records as data
#'   frames; a `format = "bare"` call returns the data frame alone. The reply's
#'   token and rate limit headers ride along as attributes: see
#'   [oddsrelay-package].
#' @examplesIf interactive() && nzchar(Sys.getenv("ODDSRELAY_KEY"))
#' # What would it cost?
#' or_odds("standard", region = "uk", sports = "soccer", markets = "h2h",
#'         bookmakers = "ladbrokes", quote = TRUE)
#'
#' board <- or_odds("standard", region = "uk", sports = "soccer", markets = "h2h",
#'                  bookmakers = "ladbrokes")
#' board$data[, c("commence_time", "home_team", "away_team")]
#' attr(board, "tokens")
#'
#' page <- or_raw(region = "uk", sports = "tennis", markets = "h2h", limit = 50)
#' page$meta$next_cursor
#' @export
or_odds <- function(type, ..., .key = NULL) {
  or_get(paste0("/v2/odds/", path_segment(type)), list(...), resolve_key(.key))
}

#' @rdname or_odds
#' @export
or_raw <- function(..., .key = NULL) {
  or_get("/v2/odds/raw", list(...), resolve_key(.key))
}

#' @rdname or_odds
#' @export
or_event <- function(id, ..., .key = NULL) {
  or_get(paste0("/v2/odds/event/", path_segment(id)), list(...), resolve_key(.key))
}

#' Sports, events, bookmakers and regions
#'
#' The keys the odds calls filter on. `or_sports()` lists sport and
#' competition keys and `or_events()` the upcoming events for one sport key,
#' both a page at a time (pass `meta$next_cursor` back as `cursor`).
#' `or_bookmakers()` lists the bookmakers and exchanges with their keys, and
#' `or_regions()` the region codes open to your key. These calls spend no
#' tokens.
#'
#' @param sport A sport key from `or_sports()`.
#' @inheritParams or_odds
#' @inherit or_odds return
#' @examplesIf interactive() && nzchar(Sys.getenv("ODDSRELAY_KEY"))
#' sports <- or_sports(region = "uk")
#' head(sports$data[, c("key", "title")])
#'
#' or_events("tennis", region = "uk")
#' or_bookmakers(format = "bare")
#' or_regions()
#' @export
or_sports <- function(..., .key = NULL) {
  or_get("/v2/sports", list(...), resolve_key(.key))
}

#' @rdname or_sports
#' @export
or_events <- function(sport, ..., .key = NULL) {
  or_get("/v2/events", c(list(sport = sport), list(...)), resolve_key(.key))
}

#' @rdname or_sports
#' @export
or_bookmakers <- function(..., .key = NULL) {
  or_get("/v2/bookmakers", list(...), resolve_key(.key))
}

#' @rdname or_sports
#' @export
or_regions <- function(.key = NULL) {
  or_get("/v2/regions", key = resolve_key(.key))
}

#' Event states
#'
#' `or_events_state()` reads each event's state in one region: `scheduled`,
#' `started`, `gone` or `merged`, a page at a time. `or_events_changes()`
#' reads the state changes after `since`, in order. Keep the first page's
#' `meta$since`, pass it as `since` with the same filters, then pass each
#' reply's `meta$next_since`, at once while `meta$more` is `TRUE`. A `since`
#' the API can no longer serve signals `oddsrelay_since_expired`: read the
#' states again. These calls spend no tokens.
#'
#' @param since A position in the log: `meta$since` from `or_events_state()`,
#'   or `meta$next_since` from the last `or_events_changes()` call.
#' @inheritParams or_odds
#' @inherit or_odds return
#' @examplesIf interactive() && nzchar(Sys.getenv("ODDSRELAY_KEY"))
#' states <- or_events_state(region = "us", sports = "basketball")
#' changes <- or_events_changes(states$meta$since, region = "us", sports = "basketball")
#' changes$meta$next_since
#' @export
or_events_state <- function(..., .key = NULL) {
  or_get("/v2/events/state", list(...), resolve_key(.key))
}

#' @rdname or_events_state
#' @export
or_events_changes <- function(since, ..., .key = NULL) {
  or_get("/v2/events/changes", c(list(since = since), list(...)), resolve_key(.key))
}

#' Historical odds
#'
#' `or_history_raw()` reads the raw board as it stood at one moment.
#' `or_history_event()` reads one event's price changes over a window of up
#' to 24 hours. `or_closing()` reads the opening and closing prices of the
#' events that started on one UTC day. `or_history_files()` lists the bulk day
#' files with each one's size and cost, and `or_download_file()` fetches one.
#' All but `or_history_files()` spend tokens: pass `quote = TRUE` to learn
#' what a call costs without making it. A file is charged in full when its
#' download starts.
#'
#' Each region has its own archive with its own first day. A date before it
#' signals `oddsrelay_date_out_of_range`, whose `error$earliest` and
#' `error$latest` give the range that region holds. Outside `"uk"` the archive
#' holds bookmakers only.
#'
#' @param date For `or_history_raw()`, the moment to read the board at, as a
#'   date-time or an ISO 8601 string. For `or_closing()`, a UTC day, as a
#'   `Date` or a `"YYYY-MM-DD"` string.
#' @param sports One or more sport keys, or the start of one, such as
#'   `"soccer"`.
#' @param from The start of the window, as a date-time or an ISO 8601 string.
#'   Pass `to` among the filters to end it before 24 hours.
#' @param tier,sport,file The three parts of a file's `name` in
#'   `or_history_files()`, such as `"closing"`, `"soccer"` and
#'   `"2026-11-17.csv.gz"`.
#' @inheritParams or_odds
#' @return As for [or_odds()]. `or_download_file()` returns the file's bytes
#'   as a raw vector, a gzip CSV as sent: write it with [writeBin()].
#' @examplesIf interactive() && nzchar(Sys.getenv("ODDSRELAY_KEY"))
#' or_closing("2026-11-17", "basketball", region = "us", quote = TRUE)
#'
#' files <- or_history_files(region = "uk")
#' head(files$data[, c("name", "size", "cost")])
#' @export
or_history_raw <- function(date, sports, ..., .key = NULL) {
  or_get("/v2/historical/odds/raw", c(list(date = date, sports = sports), list(...)), resolve_key(.key))
}

#' @rdname or_history_raw
#' @export
or_history_event <- function(id, from, ..., .key = NULL) {
  path <- paste0("/v2/historical/events/", path_segment(id), "/odds")
  or_get(path, c(list(from = from), list(...)), resolve_key(.key))
}

#' @rdname or_history_raw
#' @export
or_closing <- function(date, sports, ..., .key = NULL) {
  or_get("/v2/historical/closing", c(list(date = date, sports = sports), list(...)), resolve_key(.key))
}

#' @rdname or_history_raw
#' @export
or_history_files <- function(..., .key = NULL) {
  or_get("/v2/historical/files", list(...), resolve_key(.key))
}

#' @rdname or_history_raw
#' @export
or_download_file <- function(tier, sport, file, ..., .key = NULL) {
  path <- paste("/v2/historical/files", path_segment(tier), path_segment(sport), path_segment(file), sep = "/")
  or_get(path, list(...), resolve_key(.key))
}

#' Service state
#'
#' `or_status()` says whether each product is serving and needs no key.
#' `or_coverage()` lists which bookmakers, exchanges and sports each product
#' carries; it needs no key, and gives more detail with one. `or_health()`
#' says when each board was last processed and whether any is behind.
#' `or_healthz()` is a plain-text liveness check and `or_openapi()` returns the
#' API description; neither needs a key.
#'
#' @inheritParams or_odds
#' @return As for [or_odds()]. `or_healthz()` returns a single string and
#'   `or_openapi()` a list that keeps the description's own structure.
#' @examplesIf interactive()
#' or_status(region = "uk")
#' names(or_coverage(region = "uk")$products)
#' cat(or_healthz())
#' or_openapi()$info$version
#' @export
or_status <- function(..., .key = NULL) { # the route is keyless: `.key` is accepted and never sent
  or_get("/v2/status", list(...))
}

#' @rdname or_status
#' @export
or_coverage <- function(..., .key = NULL) {
  or_get("/v2/coverage", list(...), resolve_key(.key))
}

#' @rdname or_status
#' @export
or_health <- function(.key = NULL) {
  or_get("/v2/health", key = resolve_key(.key))
}

#' @rdname or_status
#' @export
or_healthz <- function() {
  or_get("/healthz")
}

#' @rdname or_status
#' @export
or_openapi <- function() {
  or_get("/v2/openapi.json", simplify = FALSE)
}

#' Your account
#'
#' `or_usage()` returns the tokens your account has used and has left, and
#' what your key may read. `or_pricing()` returns the token rate card. Neither
#' spends tokens.
#'
#' @inheritParams or_odds
#' @inherit or_odds return
#' @examplesIf interactive() && nzchar(Sys.getenv("ODDSRELAY_KEY"))
#' or_usage()$tokens
#' or_pricing()
#' @export
or_usage <- function(.key = NULL) {
  or_get("/v2/usage", key = resolve_key(.key))
}

#' @rdname or_usage
#' @export
or_pricing <- function(.key = NULL) {
  or_get("/v2/pricing", key = resolve_key(.key))
}
