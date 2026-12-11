#import "common.typ": package, setup, example

#show: setup.with(title: [RailToolKit track schematics, implementation manual])

#align(center)[
  #image("railtoolkit-logo.svg", width: 75%, alt: "RailToolKit")
  #show title: set text(size: 2.2em)
  #title[track schematics]

  #text(size: 1.2em)[Implementation manual]

  For contributors \
  The manual for drawing plans is `manual.pdf`

  #v(1em)

  #grid(
    columns: 2,
    column-gutter: 1em,
    row-gutter: 0.65em,
    align: (right, left),
    text(fill: luma(100))[Version], package.version,
    text(fill: luma(100))[Authors], package.authors.join(", "),
    text(fill: luma(100))[License], package.license,
    text(fill: luma(100))[Repository], link(package.repository),
  )
]

#v(1fr)

#outline(depth: 2)

= Turnout symbol

A symbol has to work with what the library finds at a turnout.
This chapter defines the terms for it: the center, the legs, the gaps and the short gaps.
The figures show the tracks only, the turnout and its symbol are left out.

== Legs

A turnout is placed at a point, its _center_.
The library looks at the tracks at the center and finds the _legs_ of the turnout.

#example(```typc
track((), (east: 4), name: "tr-1")
track("tr-1.2", (north-east: 1), (east: 1), name: "tr-2")
// The turnout would be placed at "tr-1.2", the center
>>>
>>>set-style(mark: (start: "|", end: ">", fill: purple), stroke: (dash: "dashed", paint: purple), content: (padding: .1))
>>>
>>>circle("tr-1.2", radius: .15, fill: orange, stroke: none)
>>>content((1.75, .05), [center], anchor: "south-east")
>>>
>>>line((1.8, -.25), (.05, -.25), name: "leg-1")
>>>line((2.2, -.25), (3.95, -.25), name: "leg-2")
>>>line((2, .35), (2.9, 1.25), (3.95, 1.25), name: "leg-3")
>>>content("leg-1", [leg 180°], anchor: "north")
>>>content("leg-2", [leg 0°], anchor: "north")
>>>content((2.3, .85), [leg 45°], anchor: "south-east")
>>>
>>>content((0, 0), [tr-1], anchor: "east")
>>>content((4, 1), [tr-2], anchor: "west")
```)

/ Center: The point that is given to `turnout`.
/ Track: A `track` that ends at, starts at or runs through the center.
/ Leg: The part of a track that leads away from the center in one direction. A track that ends or starts at the center gives one leg, a track that runs through or bends at the center gives two. Two tracks on top of each other give two legs.

The direction of a leg is the direction of its first segment at the center. It is an angle counterclockwise from east, from 0° up to, but not including, 360°: south-east is 315°, not −45°.
The angle is absolute. It does not depend on the other legs or on how the turnout is used.
Counterclockwise around the center, the legs come in the order of their angles, whichever track was drawn first.

== Gaps

#example(```typc
track((), (east: 4), name: "tr-1")
track("tr-1.2", (north-east: 1), (east: 1), name: "tr-2")
>>>
>>>set-style(mark: (start: "|", end: ">", fill: purple), stroke: (dash: "dashed", paint: purple), content: (padding: .1))
>>>
>>>for (start, stop, label) in ((0deg, 45deg, [45°]), (45deg, 180deg, [135°]), (180deg, 360deg, [180°])) {
>>>  arc((2, 0), start: start + 4deg, stop: stop - 4deg, radius: .9, anchor: "origin")
>>>  content((rel: ((start + stop) / 2, 1.2), to: (2, 0)), label)
>>>}
```)

/ Gap: The angle between two neighbouring legs, going around the center. There are as many gaps as legs, and together they make 360°. A gap of 180° is a side of the center without a leg.
/ Short gap: A smallest gap of the turnout. A turnout has one or two of them. Here it is the gap of 45°.

Going around the center, the gaps of a turnout have to be one of these four sequences:

- 45°, 135°, 180°: a simple turnout
- 90°, 135°, 135°: a symmetric turnout
- 45°, 45°, 135°, 135°: a three-way turnout
- 45°, 135°, 45°, 135°: a slip

The order of the gaps matters: the slip and the three-way turnout have the same gaps, two of 45° and two of 135°, which alternate in the slip and are next to each other in the three-way turnout.
It does not matter where the sequence starts or in which direction it is read, so a turnout can be rotated and mirrored: the angles of the legs change, the gaps do not.
Two legs in the same direction make a gap of 0°, which no turnout has. Any other legs make no turnout either.
