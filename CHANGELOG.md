# Changelog

## 0.1.0

Initial release.

### Added

- Ten built-in dork profiles (`wordpress`, `drupal`, `gitlab`, `jenkins`, `cameras`, `documents`, `backups`, `envfiles`, `sqlfiles`, `adminpanels`), each with six or seven templates using `site:`, `inurl:`, `intitle:`, `filetype:`, `intext:` and `cache:` operators.
- `profiles` command with text, quiet and JSON output.
- `build` command: profile expansion with exact `{DOMAIN}` substitution and raw template expansion with repeatable `--vars K=V`.
- `run` command: pluggable engine endpoint, POST to the DuckDuckGo HTML endpoint by default or GET against any `--engine "http://host/?q={QUERY}"` template; href based link extraction with DuckDuckGo `uddg=` redirect unwrapping, dedupe, `-n` capping and per-query failure reporting.
- `listlinks` command for offline HTML fixture parsing.
- Flags `-p`, `-d`, `--raw`, `--vars`, `--engine`, `-n`, `--json`, `-q`, `-o`, `-f`, `-version`, `-h`.
- Exit code contract: 0 success, 1 runtime failure, 2 usage error.
- Offline minitest suite (70 tests) covering profiles, builder, parser, engine planning, runner against a loopback TCP engine and CLI end-to-end behaviour including exit codes.
