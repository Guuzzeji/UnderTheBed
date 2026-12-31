---
description: Says whether a request or plan is clear. Can only skip the critic.
workerRole: triage
harness:
  type: systemone
  model: jev-1.16
x-factory:
  fallback: [jev-1.14]
  questions:                # Jev answers yes or no. "safe" is the answer that needs no action
    add:
      - { ask: "Does the request say what should be different afterwards?", safe: "yes" }
      - { ask: "Does the request ask for exactly one change?", safe: "yes" }
      - { ask: "Could the request reasonably mean two different things?", safe: "no" }
    plan:
      - { ask: "Does the plan do only what the request asked for?", safe: "yes" }
      - { ask: "Does the plan make an assumption that would change the result?", safe: "no" }
---
Jev is a decision model. It gets the text and the questions above, and returns probabilities.
If no model answers, the result is unclear and the critic runs.
