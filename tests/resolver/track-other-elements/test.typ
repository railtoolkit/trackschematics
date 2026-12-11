#import "/src/lib.typ" as railtoolkit-trackschematics
#import "/src/utils/track.typ": point-eq
#import "/tests/util.typ": cetz

#set page(width: auto, height: auto, margin: 1em)

// The points that CeTZ computes can differ from the expected ones in the last bits.
#let resolve(ctx, ..coordinates) = cetz.coordinate.resolve(ctx, ..coordinates)
#let same(found, expected) = point-eq(found, expected)

// Positions on a track are anchors of the track, so every element can be placed on one,
// a signal for example: elements of CeTZ, elements of the package, and symbols that
// resolve a coordinate themselves. This holds for every form of a coordinate, for tracks
// in every direction and for tracks in groups.

// Resolves the coordinates of the pairs `(coordinate, point)`, as a symbol does that
// resolves a coordinate itself, and checks that each is at its point.
#let check(ctx, pairs) = {
  let (_, ..found) = resolve(ctx, ..pairs.map(pair => pair.at(0)))

  for (pair, point) in pairs.zip(found) {
    let (coordinate, expected) = pair
    assert(same(point, expected), message: repr(coordinate) + " is at " + repr(point) + ", not at " + repr(expected))
  }
}

// A track that runs east, bends north-east and runs east again, 7 steps long
#cetz.canvas({
  import cetz.draw: *
  import railtoolkit-trackschematics.draw: *

  track((0, 0), (east: 3), (north-east: 2), (east: 2), name: "tr-1")

  // Elements of CeTZ. In the short form, a whole number of steps: at the start, on the
  // straight, at the bend and on the diagonal
  circle("tr-1.0", radius: .1, fill: black, stroke: none)
  circle("tr-1.1", radius: .1, fill: red, stroke: none)
  circle("tr-1.3", radius: .1, fill: orange, stroke: none)
  content("tr-1.4", [S1], anchor: "south-east", padding: .1)

  // In the long form, with decimals: across the bend and after it
  circle((name: "tr-1", anchor: 3.5), radius: .1, fill: purple, stroke: none)
  circle((name: "tr-1", anchor: 5.5), radius: .1, fill: purple, stroke: none)

  // An element of the package, at the last position, which is the end of the track
  buffer-stop("tr-1.7")

  // The same name in two groups, from outside the groups and from another group
  group(name: "g", {
    translate((0, -3))
    track((0, 0), (east: 4), name: "tr-2")
  })
  group(name: "h", {
    translate((0, -4.5))
    track((0, 0), (east: 4), name: "tr-2")
  })
  circle("g.tr-2.2", radius: .1, fill: blue, stroke: none)
  circle("h.tr-2.2", radius: .1, fill: teal, stroke: none)
  group({
    translate((5, -3))
    circle("g.tr-2.3", radius: .1, fill: green, stroke: none)
  })

  get-ctx(ctx => check(ctx, (
    // Step by step along the whole track: start, straight, bend, diagonal, straight, end
    ("tr-1.0", (0, 0)),
    ("tr-1.1", (1, 0)),
    ("tr-1.2", (2, 0)),
    ("tr-1.3", (3, 0)),
    ("tr-1.4", (4, 1)),
    ("tr-1.5", (5, 2)),
    ("tr-1.6", (6, 2)),
    ("tr-1.7", (7, 2)),
    // The long form agrees, also with decimals, before and after the bend
    ((name: "tr-1", anchor: 0), (0, 0)),
    ((name: "tr-1", anchor: 3), (3, 0)),
    ((name: "tr-1", anchor: 3.5), (3.5, .5)),
    ((name: "tr-1", anchor: 4.25), (4.25, 1.25)),
    ((name: "tr-1", anchor: 5.5), (5.5, 2)),
    ((name: "tr-1", anchor: 7), (7, 2)),
    // The other anchors of the track are still there
    ("tr-1.start", (0, 0)),
    ("tr-1.end", (7, 2)),
    // Other forms of a coordinate, made from positions
    ((rel: (0, 1), to: "tr-1.2"), (2, 1)),
    (("tr-1.1", 50%, "tr-1.3"), (2, 0)),
    (("tr-1.1", "|-", "tr-1.4"), (1, 1)),
    // Tracks in groups, also in the long form
    ("g.tr-2.2", (2, -3)),
    ("h.tr-2.2", (2, -4.5)),
    ((name: "g", anchor: ("tr-2", 1.5)), (1.5, -3)),
  )))
})

#pagebreak()

// Tracks in all eight directions from one point. A position is a number of steps along
// the track, whichever way it runs, also on the diagonals.
#cetz.canvas({
  import cetz.draw: *
  import railtoolkit-trackschematics.draw: *

  let directions = (
    east: (1, 0),
    north-east: (1, 1),
    north: (0, 1),
    north-west: (-1, 1),
    west: (-1, 0),
    south-west: (-1, -1),
    south: (0, -1),
    south-east: (1, -1),
  )

  for direction in directions.keys() {
    track((0, 0), ((direction): 3), name: "to-" + direction)
    circle("to-" + direction + ".1", radius: .06, fill: red, stroke: none)
    circle("to-" + direction + ".2", radius: .06, fill: blue, stroke: none)
  }

  get-ctx(ctx => {
    let pairs = ()

    for (direction, (dx, dy)) in directions {
      let name = "to-" + direction

      // Whole steps in the short form and in the long form, a half step in the long form
      for steps in (0, 1, 2, 3) {
        pairs.push((name + "." + str(steps), (steps * dx, steps * dy)))
      }

      for steps in (0, 1, 2, 2.5, 3) {
        pairs.push(((name: name, anchor: steps), (steps * dx, steps * dy)))
      }
    }

    check(ctx, pairs)
  })
})

#pagebreak()

// Tracks in groups that are moved, scaled and turned, and in groups in groups. A position
// is a number of steps along the track in the frame of its group, and its coordinate is a
// point of the canvas.
#cetz.canvas({
  import cetz.draw: *
  import railtoolkit-trackschematics.draw: *

  group(name: "moved", {
    translate((0, -1.5))
    track((0, 0), (east: 4), name: "tr")
  })
  group(name: "outer", {
    translate((6, 0))
    group(name: "inner", {
      translate((1, 1))
      track((0, 0), (east: 2), (north: 2), name: "tr")
    })
  })
  group(name: "scaled", {
    translate((0, -4))
    scale(2)
    track((0, 0), (east: 3), name: "tr")
  })
  group(name: "turned", {
    translate((12, 0))
    rotate(90deg)
    track((0, 0), (east: 3), (north-east: 1), name: "tr")
  })
  group(name: "all", {
    translate((9, -4))
    rotate(90deg)
    scale(2)
    track((0, 0), (east: 2), name: "tr")
  })

  let marks = (
    ("moved.tr.2", red),
    ("outer.inner.tr.1", blue),
    ("outer.inner.tr.3", blue),
    ("scaled.tr.2", green),
    ("turned.tr.2", purple),
    ("turned.tr.4", purple),
    ("all.tr.1", orange),
  )

  for (coordinate, color) in marks {
    circle(coordinate, radius: .1, fill: color, stroke: none)
  }

  get-ctx(ctx => check(ctx, (
    // Moved
    ("moved.tr.0", (0, -1.5)),
    ("moved.tr.2", (2, -1.5)),
    ("moved.tr.4", (4, -1.5)),
    // In a group in a group, with and without the bend
    ("outer.inner.tr.1", (8, 1)),
    ("outer.inner.tr.3", (9, 2)),
    ((name: "outer", anchor: ("inner", "tr", 2)), (9, 1)),
    // Scaled: a step of the track is two units of the canvas
    ("scaled.tr.2", (4, -4)),
    ((name: "scaled", anchor: ("tr", 1.5)), (3, -4)),
    // Turned: the track runs north, and bends north-west
    ("turned.tr.2", (12, 2)),
    ("turned.tr.4", (11, 4)),
    // Moved, turned and scaled
    ("all.tr.1", (9, -2)),
  )))
})
