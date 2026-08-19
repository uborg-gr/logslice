# logslice

Logs often contain more history than a single investigation needs. `logslice` keeps the lines inside a time window and leaves the source file untouched.

## Behaviour

- Reads one log file and prints matching lines to stdout.
- Compares timestamps as ISO-8601 text in the first whitespace-delimited field.
- Defaults to a half-open window: `--from` is included, `--to` is excluded.
- `--inclusive` changes the end boundary to include lines exactly at `--to`.
- `--stats` writes a matched/total count to stderr without changing stdout.
- `--config` loads defaults from a small TOML file; explicit flags win.
- Rejects unreadable files, invalid stamps, and a `--from` later than `--to`.

## Usage

```sh
./bin/logslice --file /var/log/app.log --from 2025-03-01T11:00:00Z --to 2025-03-01T12:00:00Z
```

Example output:

```text
2025-03-01T11:00:00Z GET /health 200
2025-03-01T11:30:00Z POST /jobs 202
```

Use the bundled config as a starting point:

```sh
./bin/logslice --config config/logslice.toml --file /var/log/app.log
```

## Caveats

- Every compared line needs a timestamp at the start of the line.
- Mixed timestamp formats can compare incorrectly; normalize logs first.
- The file is streamed through `awk`, so memory use stays low.
- The tool does not rotate, compress, or rewrite the input file.
- Bash 4+ and a POSIX `awk` are expected.

## Tests

```sh
./tests/run_tests.sh
```
