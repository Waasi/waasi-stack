# Quality bar

The author writes to this bar and the reviewer judges by it. Style isn't part of it: lint covers that.

## What to check

Each check has a category, used to label findings. If none fits, make up a short one in the same form.

| Category | Check |
|---|---|
| `task-gap` | It does everything the task asks, and nothing that wasn't asked for |
| `logic` | It gives the right result for every input and state that can happen |
| `regression` | Unchanged callers, and unchanged code it calls, still work. Most serious bugs are where new code meets old |
| `edge-case` | Edge cases that apply are handled: empty, missing, invalid, not found, duplicate, concurrent, signed out |
| `unchecked-error` | Every error is handled or passed on, and a failure leaves nothing half done |
| `unvalidated-input` | Outside input is checked where it enters |
| `security` | No secrets, injection, or access without permission |
| `missing-test` | Every behavior added or changed has a test that fails without the change, failure paths included |
| `convention` | It follows the rules in `CLAUDE.md` and the patterns of nearby code that lint can't check |
| `unapproved-decision` | Every decision in the list below has a matching record in `docs/decisions/`, and the code follows every record |
| `unenforced-decision` | Every new or changed record has an **Enforcement** line. It names a check that exists and works, or says `review` if no check can catch it |
| `docs` | `FEATURES.md` and other docs still match what the code does |

## Decisions the user makes

These are hard to undo or shape what comes after, so the user chooses, not the author:

- **Storage**: what stores data, where, and in what format
- **Dependencies**: adding a library, framework or service
- **Architecture**: module boundaries, main abstractions, and public interfaces such as CLI commands, APIs and file formats
- **Infrastructure**: hosting, runtime, queues, external services
- **Scaling**: how the design behaves as load or data grows
- **Failure handling**: what happens when parts fail, such as retries, timeouts, partial failure and data loss

A choice that's easy to undo stays with the author: names, small helpers, internal refactors, version updates, or following a pattern the project already has. A choice the task itself states is already approved, but still gets a record.

## Severity

- **Critical**: data loss, a security hole, a crash or wrong results in normal use
- **Major**: wrong behavior in a realistic case, such as an ignored error, or an unapproved decision
- **Minor**: a smaller problem that is still worth fixing before the push
