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

A turnout symbol must be compatible with the track geometry detected by the library. This chapter introduces the terminology used to describe it: the center, the legs, the gaps, and the short gaps.

The figures show only the track geometry; the turnouts and their symbols are omitted.

== Legs

A turnout is positioned at a specific point, called its _center_.
The library examines the tracks connected to this point to identify the turnout's _legs_.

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

/ Center: The point passed to turnout.

/ Track: A track that ends at, starts at, or runs through the center.

/ Leg: A part of a track extending away from the center in one direction.
- A track that starts or ends at the center contributes one leg.
- A track that runs through or bends at the center contributes two legs.
- Two overlapping tracks contribute two legs.
The direction of a leg is defined by the direction of its first segment at the center. It is expressed as an absolute angle measured counterclockwise from east, in the range [0°, 360°). For example, south-east is 315°, not −45°.

Leg directions are absolute: they do not depend on the other legs or on how the turnout is used.

The legs are ordered counterclockwise around the center by their angles, regardless of the order in which the tracks were drawn.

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

/ Gap: The angle between two consecutive legs when going around the center. A turnout has as many gaps as legs, and the sum of all gaps is always 360°. A gap of 180° represents a side of the center with no leg.

/ Short gap: The smallest gap of a turnout. A turnout has either one or two short gaps. In this example, the short gap is 45°.

When going around the center, the gaps of a turnout must follow one of these four sequences:
- 45°, 135°, 180°: Simple turnout
- 90°, 135°, 135°: Symmetric turnout
- 45°, 45°, 135°, 135°: Three-way turnout
- 45°, 135°, 45°, 135°: Slip
The order of the gaps matters. For example, a slip and a three-way turnout have the same gap angles (two gaps of 45° and two of 135°), but arranged differently: in a slip, the short gaps alternate with the larger gaps; in a three-way turnout, the two short gaps are adjacent.

The sequence can start at any gap and be read in either direction. This means that turnouts can be rotated or mirrored without changing their gap sequence. The absolute angles of the legs change, but the gaps remain the same.

Two legs pointing in the same direction create a gap of 0°, which is not valid for a turnout. Any other arrangement of leg directions that does not match one of the four sequences above is also invalid.
