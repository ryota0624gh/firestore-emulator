# AGENTS.md

Operating rules for agents working in this repository.

- Read README.md (concept and usage), docs/decisions.md, and the issue you
  are working on before starting.
- Production implementation language is MoonBit only. The emulator is a single
  binary with router and worker modes; parallelism comes from the worker process
  pool, not threads. Blood migration feasibility spikes under
  `spikes/blood-gates/` are a deliberate exception and are not production code.
- Do not use issue numbers in file names or identifiers. Choose names
  that describe the content or behavior instead.
- Verifying compatibility with any specific client language is not the
  tool's responsibility. Do not add client-language verification work.
- If work on an issue reveals new facts, gaps, or follow-up work, create a
  new GitHub issue for it (with purpose, scope, completion criteria, and
  dependencies) and link it from the current issue or PR. Do not silently
  expand the current issue's scope.
- If a specification decision is needed, proceed with the recommended
  decision and record it in the PR instead of stopping to ask.
- Create a PR linked to the issue. If local verification (such as
  `moon check` and `moon test`) is green and the completion criteria are met,
  merge it yourself without waiting for confirmation. If post-merge CI on
  `main` is red, immediately create a fix issue and prioritize that fix.
- In the PR body, record the verification you ran and its results; mark
  anything unverified explicitly.
