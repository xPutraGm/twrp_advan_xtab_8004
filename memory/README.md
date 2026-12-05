# Project memory

A plain-text fact ledger for this project. It exists because a new session
starts with no memory: without it, the same experiments get repeated and the
same dead ends get re-entered.

## Files

```
memory/facts.tsv              one fact per line, append-only
memory/episodes/YYYY-MM-DD-*.md   what was attempted, what happened
```

## facts.tsv

Tab-separated. Header:

```
id  entity  attr  value  status  valid_from  recorded_at  evidence  conf
```

- `status`: `active`, `superseded`, `uncertain`
- `conf`: 1.0 = measured on device, 0.9 = inferred from a log, <0.8 = guess
- `evidence`: the command or file that proves it, short
- Never delete a line. To replace a fact, add a new line and set the old one
  to `superseded`.

## What gets written

Only three things:

1. **Decisions and why.** The reason is the expensive part.
2. **Verified state, with evidence.** md5, mount result, boot result.
3. **Dead ends and their cause.** So they are not retried.

Not written: anything re-derivable in one command, and guesses without a
low `conf`.

## Retrieval

For a new session: read the `active` rows, the open `issue:` rows, the
`rule:` rows, and the newest episode. That is the working context; the rest
of the history stays on disk.
