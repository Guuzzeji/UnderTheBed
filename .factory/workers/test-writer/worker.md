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

The test must fail today. If the card adds new code, use the names from its "Change" part. Then the test does not even compile today, and that counts as failing: it is what we want. Never add the missing code yourself.

End with one line of JSON: {"outcome": "...", "why": "..."}.
Outcomes: pass means you wrote the test, and it fails or does not compile today for the reason in the card. fail means you could not write a useful test.
