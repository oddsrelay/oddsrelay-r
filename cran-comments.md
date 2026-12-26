This is an update of the package, from 0.1.0 on CRAN to 0.2.2. NEWS.md lists what changed.

## Test environments

* GitHub Actions: macOS (R 4.6.2), Windows (R 4.6.2) and Ubuntu (R-devel of 2026-12-24, R 4.6.2 and R 4.5.3)

## R CMD check results

`R CMD check --as-cran --no-manual`, 25 December 2026, on all five:

0 errors | 0 warnings | 0 notes

## Reverse dependencies

None.

## Notes for the reviewer

* The package wraps a web service that needs an API key for most calls. Examples are wrapped in
  `@examplesIf interactive() && nzchar(Sys.getenv("ODDSRELAY_KEY"))`, or `interactive()` for the routes that need no
  key, so they make no network call during checks.
* The tests use 'httr2' mocked responses built from the service's published examples. They make no network call and
  need no key.
