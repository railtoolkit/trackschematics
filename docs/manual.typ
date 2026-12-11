#import "@preview/tidy:0.4.3"
#import "@preview/cetz:0.5.2"

#import "/src/lib.typ" as railtoolkit-trackschematic

#let package = toml("/typst.toml").package

#set document(
  title: [RailToolKit track schematics],
  author: package.authors,
  description: package.description,
  keywords: package.keywords,
)

// The footer has the name and version of the package and the page number, except on the title page
#set page(footer: context {
  if counter(page).get().first() > 1 {
    set text(size: 0.85em, fill: luma(100))
    grid(
      columns: (1fr, auto),
      [#package.name #package.version], counter(page).display(),
    )
  }
})

// Chapters and sections are numbered, deeper headings such as the parameters of an element are not
#set heading(numbering: (..numbers) => if numbers.pos().len() <= 2 { numbering("1.1", ..numbers) })

// Every chapter starts on a new page. The title of the table of contents is not a chapter.
#show heading.where(level: 1, outlined: true): it => {
  pagebreak(weak: true)
  it
}

// Terms of definition lists get a light box like the types of the elements. They are not
// bold, so they do not look like the headings.
#set terms(spacing: 0.75em)
#show terms.item: it => par(hanging-indent: 1.2em)[
  #box(fill: luma(235), inset: (x: 3pt), outset: (y: 3pt), radius: 2pt, it.term)
  #it.description
]

#let docs = tidy.parse-module(
  read("/src/draw.typ"),
  name: "Drawing elements",
  require-all-parameters: true,
  scope: (
    cetz: cetz,
    rts: railtoolkit-trackschematic,
  ),
)

#let wrap-code(code) = {
  let c = (">>> cetz.canvas({ import rts.draw: *; import cetz.draw: *\n", code, "\n>>> })")
  c.fold(raw(""), (acc, code) => if type(code) == str { raw(acc.text + code) } else { raw(acc.text + code.text) })
}

// An example does not break across pages
#let example(code) = block(breakable: false, tidy.show-example.show-example(
  wrap-code(code),
  scope: (
    cetz: cetz,
    rts: railtoolkit-trackschematic,
  ),
  mode: "code",
  code-block: block.with(radius: 3pt, stroke: .5pt + luma(200)),
  preview-block: block.with(radius: 3pt, fill: rgb("#e4e5ea")),
))

#let t(type) = {
  tidy.styles.default.show-type(type, style-args: (colors: tidy.styles.default.colors))
}

#let t-raw(content) = text(font: "DejaVu Sans Mono", size: 0.8em, content)

#align(center)[
  #image("railtoolkit-logo.svg", width: 75%, alt: "RailToolKit")
  #show title: set text(size: 2.2em)
  #title[track schematics]

  #text(size: 1.2em, package.description)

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

= Coordinates

This package adopts the CeTZ coordinate system. All of CeTZ's coordinate definitions also work within this package.
For further reading consult the #link("https://cetz-package.github.io/docs/basics/coordinate-systems/")[CeTZ documentation].

To simplify the process of drawing track infrastructure, several options for defining coordinates have been added.

== Relative position in cardinal direction

#grid(
  columns: (1fr, 1fr),
  align: (left, center),
  [
    Support for drawing tracks in all eight directions. \
    For example #t-raw[(e: 2)] describes to go two units east and is internally translated to: #t-raw[(rel: (2, 0))]
  ],
  [
    #cetz.canvas({
      import cetz.draw: *
      import railtoolkit-trackschematic.draw: *

      hide(track((0, 0), (1, 0)))

      for dir in ("north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west") {
        line((0, 0), ((dir): 1), mark: (end: ">", fill: black), name: dir)
        content((rel: ((dir): -.15)), [#dir], padding: 0em)
      }
    })
  ],
)

#t-raw[(#t("key"): #t("number"))]

#t("key"): one of the cardinal directions: #t-raw[north, north-east, east, south-east, south, south-west, west, north-west]. \

#example(```typc

track(
  (),
  (east: 7),
  (north-east: 1),
  (north: 1),
  (north-west: 1),
  (west: 1),
  (south-west: 3)
)
>>>
>>>set-style(mark: (end: ">"), fill: purple, stroke: (dash: "dashed", paint: purple), content: (padding: .25))
>>>
>>>line((0,-.25), (east: 7), name: "e")
>>>line((rel: (.25, .1)), (north-east: 1), name: "ne")
>>>line((rel: (0, .25)), (north: 1), name: "n")
>>>line((rel: (-.1, .1)), (north-west: 1), name: "nw")
>>>line((rel: (-.25, 0)), (west: 1), name: "w")
>>>line((rel: (-.25, -.1)), (south-west: 3), name: "sw")
>>>
>>>content("e", [(east: 7)], anchor: "north")
>>>content("ne", [(north-east: 1)], anchor: "north-west")
>>>content("n", [(north: 1)], anchor: "west")
>>>content("nw", [(north-west: 1)], anchor: "south-west")
>>>content("w", [(west: 1)], anchor: "south")
>>>content("sw", [(south-west: 1)], anchor: "south-east")
```)

== Position on track

To position elements on a referenced track.

#t-raw[#t("str").#t("int")] or #t-raw[(name: #t("str"), anchor: #t("number"))]

The syntax is identical to the anchor syntax of CeTZ.
For tracks the default functionality of CeTZ is overwritten to match with the length calculations of track schematics.
A position counts the steps of the grid along the track, also on a diagonal.
Position 1 of a track from (1, 1) to (2, 2) is its end at (2, 2), and not the point at a length of 1 along the line.

In the short form a position is a whole number, because a dot separates the parts of a name.
For a position with decimals use the long form with a number, for example #t-raw[(name: "tr-1", anchor: 1.5)].

The default anchors #t-raw[start] and #t-raw[end] are also supported.

A track in a group is reached with the name of the group in front, like every element of CeTZ:
#t-raw["group.tr-1.2"] or #t-raw[(name: "group", anchor: ("tr-1", 1.5))].


#example(```typc
>>> set-style(circle: (radius: .15, stroke: none))
track(
  (), (east: 3), (north-east:2), (east:3),
  name: "tr-1"
)
circle("tr-1.start", fill: red)
circle("tr-1.1", fill: purple)
// long syntax:
circle(
  (name: "tr-1", anchor: 4),
  fill: orange
)
circle("tr-1.end", fill: green)
>>>
>>>set-style(mark: (start: "o", end: ">"), stroke: (dash: "dashed"), content: (padding: .5em))
>>>line((rel: (0,0) , to: "tr-1.start"), (rel: (0,0) , to: "tr-1.1"), mark: (fill: purple), stroke: purple, name: "purple")
>>>line((rel: (0,-.2) , to: "tr-1.start"), (east:3), (rel: (.2,-.1) , to: "tr-1.4"), mark: (fill: orange), stroke: orange, name: "orange")
>>>line((rel: (0,.2) , to: "tr-1.start"), (east:3), (north-east: 2), (rel: (0,.2) , to: "tr-1.end"), mark: (fill: green), stroke: green, name: "green")
>>>
>>>content("tr-1.start", [start], anchor: "south")
>>>content("purple.end", [1], anchor: "north")
>>>content("orange.end", [4], anchor: "north")
>>>content("green.end", [end], anchor: "south")
```)

#example(```typc
// A position on a track in a group, which is moved up by one here
group(name: "station", {
  translate((0, 1))
  track((0, 0), (east: 2), (north-east: 2), (east: 2), name: "tr-1")
})
circle("station.tr-1.3", radius: .15, fill: purple, stroke: none)
// A position with decimals needs the long form with a number
circle((name: "station", anchor: ("tr-1", 3.5)), radius: .15, fill: orange, stroke: none)
```)

== Track intersection in cardinal direction

Draw the track until it intersects with the specified track.

#t-raw[(#t("key"): #t("str"))]

#t("key"): one of the cardinal directions: #t-raw[north, north-east, east, south-east, south, south-west, west, north-west]. \
#t("str"): track name.

#example(```typc
track((), (east: 7), name:  "tr-1")
track((0, 1), (east: 1), (south-east: "tr-1"))
>>>
>>>set-style(mark: (end: ("|", ">"), start: "|"), fill: purple, stroke: (dash: "dashed", paint: purple), content: (padding: .25))
>>>
>>>line((rel: (.1, .1), to: (1,1)), (south-east: 1))
>>>line((), (south-east: 1), stroke: gray, mark: none)
```)

// An example in the documentation of an element does not break across pages either
#let style = dictionary(tidy.styles.default)
= Drawing elements

#tidy.show-module(
  docs,
  first-heading-level: 1,
  show-module-name: false,
  show-outline: false,
  style: (
    ..style,
    show-example: (..args) => block(breakable: false, (style.show-example)(..args)),
  ),
)

= Customizing symbols

== Turnout symbol

A symbol has to work with what the library finds at a turnout.
This section defines the terms for it: the center, the legs, the gaps and the short gaps.
The figures show the tracks only, the turnout and its symbol are left out.

=== Legs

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

=== Gaps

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

It does not matter where the sequence starts or in which direction it is read, so a turnout can be rotated and mirrored: the angles of the legs change, the gaps do not.
Two legs in the same direction make a gap of 0°, which no turnout has. Any other legs make no turnout either.
