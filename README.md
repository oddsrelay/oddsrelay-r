# oddsrelay

The R client for the OddsRelay sports betting odds API. One function for each data, lookup and historical route of the
[OddsRelay API](https://oddsrelay.io/docs), which serves bookmaker odds for the UK & Ireland and 20 more regions as JSON:
raw prices in every region, and UK and Irish bookmakers matched to exchange lay prices. Replies come back as lists and
data frames.

Use it for a model on past football, tennis or NBA prices, an odds comparison, or a study of how prices move before the
start.

## Install

```r
install.packages("oddsrelay")

# or the development version
# install.packages("pak")
pak::pak("oddsrelay/oddsrelay-r")
```

## Get a key

Sign up at [app.oddsrelay.io/signup](https://app.oddsrelay.io/signup) and copy your key from the dashboard.
Free gives you 50,000 tokens for 14 days from sign-up, with no card, then no tokens until you choose a plan, on the same key. [Plans and token prices](https://oddsrelay.io/pricing).
Paid plans are for personal use. Any business, even one using the data only in-house, and any product that serves
other people runs on Enterprise; a business can try the data on Free first.

## First call

Put your key in your `.Renviron` (open it with `file.edit("~/.Renviron")`), never in a script:

```
ODDSRELAY_KEY=your key
```

Restart R, then:

```r
library(oddsrelay)

# soccer is the API's key for football, and h2h is the match result
board <- or_odds("standard", region = "uk", sports = "soccer", markets = "h2h", bookmakers = "ladbrokes")
board$data[, c("commence_time", "home_team", "away_team")]

attr(board, "tokens") # what the call cost and what is left
```

No key yet? These answer without one:

```r
or_status()
names(or_coverage(region = "uk")$products)
```

## Regions

Raw prices, in-play prices, event states and historical odds come from every region `or_regions()` lists. `or_raw()`
takes one code, or several international codes in one call (`uk` is always asked alone). Every other function takes
one code.

```r
page <- or_raw(region = "us", sports = "basketball", markets = "h2h")
# one board, priced as the two together
both <- or_raw(region = c("us", "global"), sports = "basketball", markets = "h2h")
# prices on events in play
live <- or_raw(region = "us", sports = "basketball", markets = "h2h", in_play = "only")
```

- The matched boards and the exchanges are served for `uk` only: elsewhere `or_odds()` signals
  `oddsrelay_product_not_in_region`.
- A call with no `region` reads `uk` when that is your account's home region. With another home region it signals
  `oddsrelay_region_required`: pass `region`.

## Functions

| Function | Route | What it returns |
|---|---|---|
| `or_odds(type, ...)` | `GET /v2/odds/{type}` | Matched odds for one board: `standard`, `2up`, `dutching`, `each-way`, `extra-place` or `bog` |
| `or_raw(...)` | `GET /v2/odds/raw` | Bookmaker and exchange prices by event, unpaired, a page at a time |
| `or_event(id, ...)` | `GET /v2/odds/event/{id}` | One event's raw prices, in every market. To pay for fewer, use `or_raw()` with `event_ids` and `markets` |
| `or_sports(...)` | `GET /v2/sports` | Sport and competition keys |
| `or_events(sport, ...)` | `GET /v2/events` | Upcoming events for one sport key |
| `or_events_state(...)` | `GET /v2/events/state` | Each event's state in one region: scheduled, started, gone or merged (no tokens) |
| `or_events_changes(since, ...)` | `GET /v2/events/changes` | The state changes after `since`, in order (no tokens) |
| `or_bookmakers(...)` | `GET /v2/bookmakers` | The bookmakers and exchanges you can filter on, with their keys |
| `or_regions()` | `GET /v2/regions` | The region codes open to your key |
| `or_coverage(...)` | `GET /v2/coverage` | Which bookmakers and sports each product carries (keyless; more detail with a key) |
| `or_status(...)` | `GET /v2/status` | Whether each product is serving (keyless) |
| `or_health()` | `GET /v2/health` | When each board was last processed, and whether any is behind |
| `or_usage()` | `GET /v2/usage` | Tokens used and left, and what your key may read |
| `or_pricing()` | `GET /v2/pricing` | The token rate card |
| `or_openapi()` | `GET /v2/openapi.json` | The API description (keyless) |
| `or_healthz()` | `GET /healthz` | A plain-text liveness check (keyless) |
| `or_history_raw(date, sports, ...)` | `GET /v2/historical/odds/raw` | The raw board as it stood at one moment |
| `or_history_event(id, from, ...)` | `GET /v2/historical/events/{id}/odds` | One event's price changes over a window of up to 24 hours |
| `or_closing(date, sports, ...)` | `GET /v2/historical/closing` | Opening and closing prices of the events that started on one UTC day |
| `or_history_files(...)` | `GET /v2/historical/files` | The bulk day files, with each one's size and cost |
| `or_download_file(tier, sport, file, ...)` | `GET /v2/historical/files/{tier}/{sport}/{file}` | One bulk file, as a raw vector |

Each returns the decoded body with every field kept, including fields the API adds after this release. Arrays of
records become data frames, so `board$data` above is one. Pass `format = "bare"` where a route takes it to get the data
frame alone.

## Filters

Every query parameter in the [API reference](https://oddsrelay.io/docs/reference) is a named argument. The API's
camelCase and R's snake_case both work, so `odds_format = "decimal"` and `oddsFormat = "decimal"` send the same thing.
A vector becomes one comma-separated value, `TRUE` and `FALSE` become `true` and `false`, a date-time becomes a UTC
timestamp, and `NULL` is left out. An `event_ids` with no id in it is an error, as it matches no event. But
`c()` is `NULL` in R, so it is left out and asks for every event: check the length of a list of ids you build.

```r
now <- Sys.time()
or_odds(
  "each-way",
  region = "uk",
  sports = "horse_racing",
  commence_time_from = now,
  commence_time_to = now + 6 * 3600
)
```

The API checks every filter itself. An unknown name or value signals `oddsrelay_bad_request` or a more specific class
such as `oddsrelay_unknown_sport`, and where the API lists the accepted values, `e$error$valid` holds them.

## Historical odds

```r
board <- or_history_raw("2026-11-17T18:00:00Z", "basketball", region = "us")
moves <- or_history_event(event_id, "2026-11-17T12:00:00Z", region = "us") # 24 hours from there, or pass to =
lines <- or_closing("2026-11-17", "basketball", region = "us")

files <- or_history_files(region = "uk")
files$data[, c("name", "size", "cost")]
packed <- or_download_file("closing", "soccer", "2026-11-17.csv.gz")
writeBin(as.vector(packed), "2026-11-17.csv.gz") # a gzip CSV, saved as sent
```

Each region has its own archive with its own first day. A date before it signals `oddsrelay_date_out_of_range`, and
`e$error$earliest` and `e$error$latest` give the range that region holds. Outside `uk` the archive holds bookmakers
only. A file is charged in full when its download starts; `quote = TRUE` prices any of these calls first.

A day's closing prices, and its closing file, can list a match twice, once for each stay on the board: one event id, and a
start and prices for each. So never key rows on the id alone.

## Event states

`or_events_state()` is a snapshot of every event's state in one region, and `or_events_changes()` follows it. Neither
spends tokens.

```r
states <- or_events_state(region = "us", sports = "basketball")
since <- states$meta$since # from the first page

changes <- or_events_changes(since, region = "us", sports = "basketball") # the same filters as the snapshot
since <- changes$meta$next_since # call again at once while changes$meta$more is TRUE
```

If `since` is too old the API signals `oddsrelay_since_expired`: read the states again.

## Price a call before you make it

`quote = TRUE` asks what a call would cost instead of making it. A quote spends no tokens:

```r
quote <- or_odds("standard", region = "uk", sports = "soccer", markets = "h2h", bookmakers = "ladbrokes",
                 quote = TRUE)
quote$cost
quote$remaining
```

## Polling: spend tokens only on changes

For each URL it has fetched in this session, the package keeps the reply's `ETag` and sends it back as
`If-None-Match`. Ask for odds with `format = "bare"`, and a reply that hasn't changed is a 304, which is free:

```r
repeat {
  board <- or_odds("standard", region = "uk", sports = "soccer_english_premier_league", markets = "h2h",
                   bookmakers = "bet365", exchanges = "smarkets", format = "bare")
  if (!attr(board, "not_modified") && length(board)) {
    print(board[, c("commence_time", "home_team", "away_team")]) # with format = "bare", board is the data frame itself
  }
  cat(attr(board, "tokens")$cost, "tokens\n") # 0 when nothing has changed
  Sys.sleep(60)
}
```

- A 304 gives you the data frame you already have, and `attr(board, "not_modified")` is `TRUE`.
- When anything in the list has changed, even the money available at an exchange, you get the whole new list, at the
  call's full price.
- Without `format = "bare"` an odds reply carries the time it was made, so its `ETag` changes and you pay for every
  call.
- Name the markets you want. On `standard`, `dutching` and `raw`, a call that names none pays for every market in the
  feed, even the ones your bookmakers don't have.

## Paging

`or_raw()`, `or_sports()`, `or_events()`, `or_events_state()` and the history functions return a page at a time. Pass the next page's cursor back as `cursor`:

```r
cursor <- NULL
repeat {
  page <- or_raw(region = "uk", sports = "tennis", markets = "h2h", cursor = cursor)
  handle(page$data)
  cursor <- page$meta$next_cursor
  if (is.null(cursor)) break
}
```

A `format = "bare"` page has no `meta`, so it can't give you the next cursor.

## Errors

A refusal signals a condition of class `oddsrelay_error`. In front of that sit `oddsrelay_<code>`, from the error
code in the reply, and `oddsrelay_http_<status>`. Each condition carries `status`, `code`, `request_id`, `error` (the
whole error object), `tokens` and `rate_limit`.

| Status | Example classes |
|---|---|
| 400 | `oddsrelay_bad_request`, `oddsrelay_unknown_sport`, `oddsrelay_http_400` |
| 401 | `oddsrelay_missing_api_key`, `oddsrelay_invalid_api_key`, `oddsrelay_http_401` |
| 402 | `oddsrelay_insufficient_tokens`, with `cost`, `remaining` and `resets_at` |
| 403 | `oddsrelay_sport_not_in_plan`, `oddsrelay_http_403` |
| 404 | `oddsrelay_unknown_event`, `oddsrelay_http_404` |
| 429 | `oddsrelay_too_many_requests`, with `retry_after`, once the package's own retries are used up |
| 5xx | `oddsrelay_http_500`, `oddsrelay_http_502`, `oddsrelay_http_503` |

Branch on the class or `e$code`, never on the message, which may change. Quote `request_id` when you contact us.

```r
tryCatch(
  or_odds("standard", region = "uk", sports = "soccer", markets = "h2h", bookmakers = "ladbrokes"),
  oddsrelay_insufficient_tokens = function(e) {
    message("needs ", e$cost, " tokens, ", e$remaining, " left until ", e$resets_at)
  }
)
```

A 429 is retried for you: the package says how long it will wait, waits the `Retry-After` seconds and tries again,
three requests in all.
Network failures are left as 'httr2' signals them, so a long-running loop also handles `httr2_failure`.

## Tokens and rate limits

Every result carries the reply's headers as attributes:

- `tokens`: `cost`, `used`, `remaining`, `limit` and `reset`, from the `X-Tokens-*` headers
- `rate_limit`: `limit`, `remaining` and `reset`, from the `X-RateLimit-*` headers
- `etag`, `request_id` and `not_modified`

A header the reply did not carry reads as `NA`. Printing a result shows the body and one line of tokens, not the
attributes; `unclass()` gives the plain list.

## Your key

The key travels only in the `Authorization` header. The package never puts it in a URL, and it is redacted when a
request is printed and removed from any condition message. A filter named like a key (`key`, `api_key`, `token` or
any name starting with a dot) is refused before anything is sent, so a misspelt `.key` never reaches a URL. Spaces and newlines around the key, common when it is
read from a file, are dropped.

## Versions

The `Config/oddsrelay/contract-version` field of `DESCRIPTION` names the version of the API description these
functions follow:

```r
utils::packageDescription("oddsrelay")[["Config/oddsrelay/contract-version"]]
```

The API only adds to `/v2`, so new fields and new error codes reach you without an upgrade.

## More from OddsRelay

- [oddsrelay-python](https://github.com/oddsrelay/oddsrelay-python): the Python client, `pip install oddsrelay`
- [oddsrelay-js](https://github.com/oddsrelay/oddsrelay-js): the JavaScript and TypeScript client, `npm install oddsrelay`
- [oddsrelay-mcp](https://github.com/oddsrelay/oddsrelay-mcp): an MCP server that gives Claude, Cursor and other AI assistants read access, with a token cap
- [oddsrelay-sheets](https://github.com/oddsrelay/oddsrelay-sheets): formulas and a template spreadsheet for Google Sheets
- [examples](https://github.com/oddsrelay/examples): short programs to copy, one folder each
- [Libraries and tools](https://oddsrelay.io/docs/libraries), the [docs](https://oddsrelay.io/docs), the [API reference](https://oddsrelay.io/docs/reference) and the [OpenAPI file](https://api.oddsrelay.io/v2/openapi.json)
- Contact: hello@oddsrelay.io

## Licence

MIT. See [LICENSE.md](https://github.com/oddsrelay/oddsrelay-r/blob/main/LICENSE.md).
