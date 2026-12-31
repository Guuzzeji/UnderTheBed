---
name: Code quality
description: Would a careful owner of this project be happy to keep this code?
stages: [implement, rescue]
labels:
  - { value: clean, score: 1, description: "Small, clear and in the project's own style." }
  - { value: acceptable, score: 0.7, description: Fine to keep. A small thing could be simpler. }
  - { value: messy, score: 0, description: "Hides an error, repeats existing code, or is much bigger than it needs to be." }
passingScore: 0.7
samplingRate: 100
x-factory:
  cards: [merged, held]
---
You get the final change, the files around it and the project's written rules.

Look for these, in this order:

1. Errors that are hidden instead of fixed.
2. Code written again that the project already has.
3. Extra layers, options or files the change does not need.
4. Broken project rules.

Name the exact line for each problem. Do not mark code down for taste, or for problems that were there before.

End with one line of JSON: {"label": "...", "why": "<one sentence>", "evidence": "<file and line>"}
