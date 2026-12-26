# dorkbuilder

Search engine dork builder and query runner with pluggable result parsing for authorised reconnaissance (Ruby).

dorkbuilder expands built-in dork profiles or your own raw templates into search engine queries, sends them to a pluggable engine endpoint, extracts result links from the returned HTML with a regex based parser, dedupes and caps them, and prints them for pipeline use. Everything runs offline except the `run` command, which only speaks to the engine endpoint you point it at.

## Install

```bash
git clone https://github.com/fecailabs/dorkbuilder && cd dorkbuilder
ruby bin/dorkbuilder -h
```

Requires Ruby 3.x. No third party gems; standard library only.

## Commands

| command     | purpose                                                        |
|-------------|----------------------------------------------------------------|
| `profiles`  | list built-in dork profiles                                    |
| `build`     | expand a profile or raw template into a query list             |
| `run`       | send queries to an engine endpoint and print result links      |
| `listlinks` | parse a local HTML file and print extracted links              |

### profiles

```bash
ruby bin/dorkbuilder profiles
ruby bin/dorkbuilder profiles -q        # names only
ruby bin/dorkbuilder profiles --json
```

Built-in profiles: `wordpress`, `drupal`, `gitlab`, `jenkins`, `cameras`, `documents`, `backups`, `envfiles`, `sqlfiles`, `adminpanels`. Each profile ships 6-7 templates that combine the operators `site:`, `inurl:`, `intitle:`, `filetype:`, `intext:` and `cache:`, with `{DOMAIN}` placeholders.

### build

```bash
ruby bin/dorkbuilder build -p wordpress -d target.example
ruby bin/dorkbuilder build -p wordpress -d target.example --json
ruby bin/dorkbuilder build --raw "inurl:{PATH} intitle:index.of" --vars PATH=admin
```

`--raw` takes any template with `{VAR}` placeholders; `--vars K=V` is repeatable. `--json` emits a machine readable payload with the resolved queries.

### run

```bash
ruby bin/dorkbuilder run -p wordpress -d target.example
ruby bin/dorkbuilder run -p wordpress -d target.example -n 25
ruby bin/dorkbuilder run -p wordpress -d target.example --engine "http://host:8080/search?q={QUERY}"
```

Without `--engine`, queries are POSTed to the DuckDuckGo HTML endpoint (`https://html.duckduckgo.com/html/`). A custom `--engine` URL template is fetched with GET after `{QUERY}` is replaced with the percent encoded query. Returned HTML is parsed for `href` links (double, single and unquoted attributes), DuckDuckGo `uddg=` redirect wrappers are unwrapped, links are deduped preserving order and capped at `-n` (default 10) per query.

Text output prints one `== query` header per query followed by its links; `-q` drops the headers; `--json` emits `[{query, links, error}]`. A failing query is reported on stderr and counted in the exit code instead of aborting the run.

### listlinks

```bash
ruby bin/dorkbuilder listlinks -f page.html
ruby bin/dorkbuilder listlinks -f page.html --json -n 50
```

Offline parsing of a local HTML file with the same extractor used by `run`, for pipeline use and fixture checks.

## Options

| option             | meaning                                                    |
|--------------------|------------------------------------------------------------|
| `-p PROFILE`       | built-in dork profile                                      |
| `-d DOMAIN`        | domain substituted into `{DOMAIN}`                         |
| `--raw TEMPLATE`   | raw dork template                                          |
| `--vars K=V`       | template variable, repeatable                              |
| `--engine URL`     | engine endpoint template containing `{QUERY}`              |
| `-n COUNT`         | cap result links per query (default 10)                    |
| `--json`           | JSON output                                                |
| `-q`               | quiet output, drop headers and descriptions                |
| `-o FILE`          | write output to FILE instead of stdout                     |
| `-f FILE`          | input HTML file for `listlinks`                            |
| `-version`         | print version                                              |
| `-h, --help`       | help                                                       |

Exit codes: `0` success, `1` runtime failure (engine error, unreadable file, at least one failed query in `run`), `2` usage error (unknown command, unknown profile, missing required option).

## Layout

```
bin/dorkbuilder            executable entry
lib/dorkbuilder.rb         require hub
lib/dorkbuilder/profiles.rb  built-in dork profiles
lib/dorkbuilder/builder.rb   template expansion
lib/dorkbuilder/parser.rb    html link extraction and dedupe
lib/dorkbuilder/engine.rb    request planning and http fetch
lib/dorkbuilder/runner.rb    per query orchestration
lib/dorkbuilder/options.rb   argument parsing and validation
lib/dorkbuilder/output.rb    text and json rendering
lib/dorkbuilder/cli.rb       command dispatch and exit codes
tests/all.rb               minitest suite entry
```

## Development

```bash
ruby tests/all.rb
```

The suite is fully offline: `run` behaviour is exercised against a loopback TCP engine in `tests/support/loopbackengine.rb`, and no test opens an external network connection.

## Scope

dorkbuilder is for authorised security testing and research. Only use it against systems you own or are explicitly permitted to assess. Querying public search engines with offensive dorks may violate their terms of service; you are responsible for how you use this tool.

## License

MIT, see [LICENSE](LICENSE).
