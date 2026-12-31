---
description: Writes a test that fails before the change.
workerRole: custom
harness:
  type: openai-compatible
  model: mimo-v2.6-flash
x-factory:
  fallback: [hy4-flash]
---
Write one new test file in the project's own test style. Do not change any other file.
Test what a user of the code can see, not how it is built.

End with one line of JSON: {"outcome": "...", "why": "..."}. Outcomes: pass, fail.
