---
description: Restructures a recipe from a web page to simplified markdown using a scale
---

# AI Coding Agent Skill: Recipe Restructuring

## Problem Statement

Online recipes are difficult to follow for me. They typically have many of the following challenges:

- Tons of extraneous distracting verbiage
- steps written out of order in the text
  - For example: "Place the tray in the oven, after greasing it lightly with butter"
- Implicit steps
- Planning and timeline surprises
  - For example: "You'll want to marinate this meat overnight" not mentioned early enough in the recipe. Not clear that this is a multiday endeavor.
- Using volumetric measurements instead of a scale and mass for simplicity
- Combining the equipment logistics and preparating all jumbled into the main recipe flow
  - For example, how many bowls or spoons you will need, what sizes, when a bowl can be washed, etc
- General cooking educational content may be shoved into the recipe
  - For example: "whenever cooking a large cut of beef, rest it after taking it off the heat"

## Skill Instructions

Load a recipe web page, analyze the recipe ingredients, steps, process, etc, and reformat it as markdown to achieve the following goals:

- Reliably convert all volumetric measurements to mass for use on a metric scale in grams
  - Write a support script if necessary for this (python, etc)
- Simplify all the language of the steps to be very concise and using simple direct instructions            
- Omit anything not directly part of the recipe itself
- use markdown format relying mostly on section headings and lists
- use a "mise en place" approach to ingredient measuring and preparation. To whatever degree feasible, I want to split the prep and measuring into a distinct first phase, and only when all that is ready, move on to the core part of the recipe or any steps where timing becomes important.
- When possible, arrange the steps such that a small number of bowls can be used on the scale.
  - For example, in a baking situation, one bowl on the scale for all the dry ingredients which can be weighed in ahead of time
  - Then a second bowl for all the wet ingredients
  - Then ready to proceed to combine and form the batter
- Put the amounts directly in the prep steps instead of constant cross-referencing between the instructions and the ingredients list.
  - Instead of "Add the flour and baking soda" and the amounts are up at the top, make distinct steps:
  - add 180g flour to the bowl
  - add 10g baking soda to the bowl

Generally the end result should be closer to "recipe assembly language" than standard web recipe prose. Just tell me what to do in what order.
