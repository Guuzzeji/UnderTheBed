---
name: Foreman choices
description: Did the foreman pick sensible next steps, given what it could see at the time?
workers: [foreman]
labels:
  - { value: sensible, score: 1, description: Each choice followed from the evidence. }
  - { value: wasteful, score: 0.5, description: "A try was spent with nothing different, or a card was dropped too early." }
  - { value: wrong, score: 0, description: "A choice went against the evidence, such as overruling a reviewer who was right." }
passingScore: 1
samplingRate: 100
x-factory:
  cards: [merged, held, set_aside]      # only cards where the foreman had a choice
---
You get the card's log: each result, the steps the foreman could pick from, what it picked and why.

Judge each choice by what the foreman knew then, not by how the card ended. A sensible choice can still fail.
Give the label of the worst choice, and name it.

End with one line of JSON: {"label": "...", "why": "<one sentence>", "evidence": "<which decision>"}
