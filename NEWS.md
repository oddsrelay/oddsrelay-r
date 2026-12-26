# oddsrelay 0.2.2

* Documentation only. The polling loop asks with `format = "bare"`, so a
  repeated call is free when nothing has changed. Before, every repeat was paid
  for.
* Every `standard` and raw example names its markets, which costs less: a call
  that names none pays for every market in the feed.

# oddsrelay 0.2.1

* An empty `event_ids` is refused with an error. It was sent as an empty
  value, which the API then read as every event: on the raw board, at the
  whole board's price. `NULL`, which `c()` is too, is still left out and asks for
  every event, so check the length of a list of ids you build.
* The description and the README say in plain words what the API serves.

# oddsrelay 0.2.0

* `or_events_state()` and `or_events_changes()`: each event's state in one
  region, and the changes after a position.
* Historical odds: `or_history_raw()`, `or_history_event()`, `or_closing()`,
  `or_history_files()` and `or_download_file()`, which returns the file's
  bytes as a raw vector.
* Regions: `or_raw()` takes one region code or several international codes in
  one call (`region = c("us", "global")`). The documentation covers the
  regions, the `region_required`, `product_not_in_region` and
  `date_out_of_range` error codes, and in-play prices.

# oddsrelay 0.1.0

* First release. One function for each GET route of the OddsRelay API, from
  `or_odds()` and `or_raw()` to `or_usage()` and `or_healthz()`.
* The key comes from `ODDSRELAY_KEY` or a `.key` argument and travels only in
  the `Authorization` header. A filter named like a key is refused before
  anything is sent, so the key never lands in a URL.
* Replies are asked for gzip-compressed. Each URL's `ETag` is kept for the
  session, so an unchanged reply comes back as a 304 that spends no tokens,
  returned as the body you already had with `attr(x, "not_modified")` set to
  `TRUE`.
* A 429 is retried after its `Retry-After` seconds, three requests in all.
* Every refusal signals a condition classed by its error code and status,
  carrying `request_id`; a 402 also carries `cost`, `remaining` and
  `resets_at`.
* The token and rate limit headers ride on every result as attributes.
  Printing a result shows the body and one line of tokens.
