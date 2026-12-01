// #import "data.typ": *
// #import "params.typ": *

#set text(font: "Helvetica", size: 8pt)
#set par(justify: true)
#set heading(numbering: none)
#show table: it => align(center, it)
#set table(stroke: 0.5pt + gray, inset: 5pt)
#show table.cell.where(y: 0): strong

#let result(content) = box(stroke: blue, fill: blue.transparentize(75%), inset: 0.5em, radius: 0.25em)[#content]

#let r(d, digits: 3) = calc.round(d, digits: digits)

#align(right)[
  Manyara Kevin Omenyi \
  Fabian Hernandez \
  Vladimir Borel \
]

#align(center)[#text(size: 18pt, weight: "semibold")[Report]]

- Calopeia (headquarters, factory, warehouse)
- Sorange
- Entworp
- Tyran
- Fardo (island)

Choices:
- Open / close warehouses in 



1. _How did you forecast demand? For what decisions in the game did you find it most useful to have a demand forecast available? A posteriori, were you happy with your demand forecasting technique and would you use the same one if the game was to start over again?_

2. _What models did you use to decide whether to open new factories and new warehouses? What considerations did you take into account? A posteriori, were you happy with those models and the resulting decisions? If you were not happy, be specific in describing the aspects that you did not estimate well, and what changes you would implement if you play the game again._

3. _How did you decide on the parameters of your (R,Q) inventory replenishment policy? How did you update these parameters over time? A posteriori, were you happy with your inventory model and would you use the same one if the game was to start over again? If not, define precisely how you would set inventory replenishment parameters decisions for another potential run of the simulation._

4. _How did you decide initially and later in the game what type of transportation to use? A posteriori, were you happy with your method/model? If not, define precisely how you would change your decisions if you play the game again._

5. _Describe your supply chain performance during the game, both in absolute and relative terms, and provide an interpretation. Is there anything not already mentioned in any of your previous answers which you would do in order to improve your performance if you were to play the game a second time?_

6. _What are the most important lessons you learned or insights you gained from playing this supply chain game?_