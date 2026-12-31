---
name: Did what you asked
description: Compares the finished change with your own words, not with the plan.
scopeMode: task
labels:
  - { value: done, score: 1, description: Everything you asked for is there and nothing else changed. }
  - { value: partly, score: 0.5, description: "Something you asked for is missing, or something extra was added." }
  - { value: wrong, score: 0, description: The change solves a different problem. }
  - { value: cannot_tell, score: 0, description: It depends on how the app looks or behaves when it runs., x-factory: { counts: false } }
passingScore: 1
samplingRate: 100
x-factory:
  cards: [merged, held]
---
You get the user's original request, the final change and the check results. You do not get the plan.

1. List each thing the request asks for, in the user's words.
2. For each one, find the line in the change that does it. No line means it is missing.
3. Look for changes the request did not ask for.

Passing tests are not proof. The tests may check the wrong thing.
If only running the app would show it, answer cannot_tell. Do not guess.

End with one line of JSON: {"label": "...", "why": "<one sentence>", "evidence": "<file and line>"}
