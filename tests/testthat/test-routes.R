test_that("each function reads its own route", {
  withr::local_envvar(ODDSRELAY_KEY = "test-key")
  routes <- list(
    list(function() or_odds("each-way"), "/v2/odds/each-way", "v2-odds-type.standard_filtered.json"),
    list(function() or_raw(cursor = "abc"), "/v2/odds/raw", "v2-odds-raw.page.json"),
    list(function() or_event("or_evt 1/2"), "/v2/odds/event/or_evt%201%2F2", "v2-odds-event-id.event.json"),
    list(function() or_sports(), "/v2/sports", "v2-sports.page.json"),
    list(function() or_events("tennis"), "/v2/events", "v2-events.page.json"),
    list(function() or_events_state(region = "us"), "/v2/events/state", "v2-events-state.page.json"),
    list(function() or_events_changes("3fa9c1d2.1"), "/v2/events/changes", "v2-events-changes.page.json"),
    list(function() or_history_raw("2026-11-16T12:00:00Z", "soccer"), "/v2/historical/odds/raw",
         "v2-historical-odds-raw.page.json"),
    list(function() or_history_event("or_evt 1/2", "2026-11-16T12:00:00Z"),
         "/v2/historical/events/or_evt%201%2F2/odds", "v2-historical-events-id-odds.rows.json"),
    list(function() or_closing("2026-11-08", "soccer"), "/v2/historical/closing", "v2-historical-closing.page.json"),
    list(function() or_history_files(), "/v2/historical/files", "v2-historical-files.list.json"),
    list(function() or_bookmakers(), "/v2/bookmakers", "v2-bookmakers.catalogue.json"),
    list(function() or_regions(), "/v2/regions", "v2-regions.regions.json"),
    list(function() or_coverage(region = "uk"), "/v2/coverage", "v2-coverage.keyless.json"),
    list(function() or_status(), "/v2/status", "v2-status.status.json"),
    list(function() or_health(), "/v2/health", "v2-health.health.json"),
    list(function() or_usage(), "/v2/usage", "v2-usage.usage.json"),
    list(function() or_pricing(), "/v2/pricing", "v2-pricing.table.json"),
    list(function() or_healthz(), "/healthz", "healthz.txt")
  )
  for (route in routes) {
    fresh_cache()
    api <- mock_api(fixture_response(route[[3]]))
    result <- route[[1]]()
    expect_equal(httr2::url_parse(api$requests[[1]]$url)$path, route[[2]])
    expect_false(is.null(attr(result, "tokens")))
  }
})

test_that("or_events sends the sport it is given", {
  fresh_cache()
  api <- mock_api(fixture_response("v2-events.page.json"))
  events <- or_events("tennis", region = "uk", .key = "test-key")
  expect_equal(httr2::url_parse(api$requests[[1]]$url)$query, list(sport = "tennis", region = "uk"))
  expect_s3_class(events$data, "data.frame")
  expect_false(is.null(events$meta$next_cursor))
})

test_that("a quote is a small list", {
  fresh_cache()
  api <- mock_api(fixture_response("v2-odds-type.quote.json"))
  quote <- or_odds("standard", region = "uk", quote = TRUE, .key = "test-key")
  expect_equal(httr2::url_parse(api$requests[[1]]$url)$query$quote, "true")
  expect_equal(quote$cost, 0)
  expect_equal(quote$remaining, "unlimited")
})

test_that("or_healthz returns text and or_openapi keeps the description's structure", {
  fresh_cache()
  mock_api(
    fixture_response("healthz.txt"),
    httr2::response(200, headers = list(`Content-Type` = "application/json"),
      body = charToRaw('{"openapi":"3.1.0","info":{"version":"2026-07-08"},"tags":[{"name":"odds"}]}'))
  )
  text <- or_healthz() # assigned first: expect_match() evaluates its argument twice
  expect_match(text, "^ok")
  spec <- or_openapi()
  expect_equal(spec$info$version, "2026-07-08")
  expect_type(spec$tags, "list")
})

test_that("or_raw sends one region code or several as one value", {
  fresh_cache()
  api <- mock_api(fixture_response("v2-odds-raw.page.json"), fixture_response("v2-odds-raw.page.json"))
  or_raw(region = "us", in_play = "only", .key = "test-key")
  or_raw(region = c("us", "global"), .key = "test-key")
  expect_equal(httr2::url_parse(api$requests[[1]]$url)$query, list(region = "us", inPlay = "only"))
  expect_equal(httr2::url_parse(api$requests[[2]]$url)$query$region, "us,global")
})

test_that("event states are followed from the snapshot's since", {
  fresh_cache()
  api <- mock_api(fixture_response("v2-events-state.page.json"), fixture_response("v2-events-changes.page.json"))
  states <- or_events_state(region = "us", sports = "basketball", .key = "test-key")
  expect_equal(states$data$state, "scheduled")
  changes <- or_events_changes(states$meta$since, region = "us", sports = "basketball", .key = "test-key")
  expect_equal(httr2::url_parse(api$requests[[2]]$url)$query,
               list(since = "3fa9c1d2.1840221", region = "us", sports = "basketball"))
  expect_equal(changes$meta$next_since, "3fa9c1d2.1840305")
  expect_false(changes$meta$more)
})

test_that("the history functions send their date, sports and window", {
  fresh_cache()
  api <- mock_api(
    fixture_response("v2-historical-odds-raw.page.json"),
    fixture_response("v2-historical-events-id-odds.rows.json"),
    fixture_response("v2-historical-closing.page.json")
  )
  board <- or_history_raw(as.POSIXct("2026-11-16 12:00:00", tz = "UTC"), c("soccer", "tennis"), region = "us",
                          .key = "test-key")
  expect_true(board$meta$historical)
  expect_equal(httr2::url_parse(api$requests[[1]]$url)$query,
               list(date = "2026-11-16T12:00:00Z", sports = "soccer,tennis", region = "us"))
  or_history_event("or_evt_1", "2026-11-16T12:00:00Z", bookmakers_only = TRUE, .key = "test-key")
  expect_equal(httr2::url_parse(api$requests[[2]]$url)$query,
               list(from = "2026-11-16T12:00:00Z", bookmakersOnly = "true"))
  or_closing(as.Date("2026-11-08"), "soccer", .key = "test-key")
  expect_equal(httr2::url_parse(api$requests[[3]]$url)$query, list(date = "2026-11-08", sports = "soccer"))
})

test_that("a downloaded file is its bytes, as sent, and is not kept", {
  fresh_cache()
  sent <- as.raw(c(0x1f, 0x8b, 0x08, 0x00, 0x01, 0x02, 0x03))
  api <- mock_api(httr2::response(200, headers = list(`Content-Type` = "application/gzip", ETag = '"f1"'), body = sent))
  file <- or_download_file("closing", "soccer", "2026-10-16.csv.gz", region = "uk", .key = "test-key")
  expect_equal(httr2::url_parse(api$requests[[1]]$url)$path, "/v2/historical/files/closing/soccer/2026-10-16.csv.gz")
  expect_type(file, "raw")
  expect_equal(as.vector(file), sent)
  expect_length(the$cache, 0)
})
