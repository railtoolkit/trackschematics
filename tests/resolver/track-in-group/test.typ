#set page(width: auto, height: auto, margin: 1em)

#import "/src/lib.typ" as railtoolkit-trackschematics
#import "/tests/util.typ": cetz

// Positions on a track are anchors of the track, so they work for tracks in groups,
// also if the group is moved, scaled or turned. A position counts the steps of the
// grid along the track, also on the diagonal.
//
// Short form with whole numbers: "a.1" and "group.track.1"
// Long form, also with decimals: (name: "a", anchor: 3.5)
#cetz.canvas({
  import cetz.draw: *
  import railtoolkit-trackschematics.draw: *

  // Without a group
  track((0, 0), (east: 3), (north-east: 2), (east: 2), name: "a")
  circle("a.1", radius: 0.1, fill: red, stroke: none)
  circle("a.4", radius: 0.1, fill: red, stroke: none)
  circle((name: "a", anchor: 3.5), radius: 0.1, fill: purple, stroke: none)

  // In a group that is moved
  group(name: "moved", {
    translate((0, -3))
    track((0, 0), (east: 3), (north-east: 2), (east: 2), name: "b")
  })
  circle("moved.b.1", radius: 0.1, fill: red, stroke: none)
  circle("moved.b.4", radius: 0.1, fill: red, stroke: none)
  circle((name: "moved", anchor: ("b", 3.5)), radius: 0.1, fill: purple, stroke: none)

  // In a group that is moved and scaled
  group(name: "scaled", {
    translate((8, 0))
    scale(0.5)
    track((0, 0), (east: 3), (north-east: 2), (east: 2), name: "c")
  })
  circle("scaled.c.1", radius: 0.1, fill: red, stroke: none)
  circle("scaled.c.4", radius: 0.1, fill: red, stroke: none)
  circle((name: "scaled", anchor: ("c", 3.5)), radius: 0.1, fill: purple, stroke: none)

  // In a group that is moved and turned
  group(name: "turned", {
    translate((14, -5))
    rotate(90deg)
    track((0, 0), (east: 3), (north-east: 2), (east: 2), name: "d")
  })
  circle("turned.d.1", radius: 0.1, fill: red, stroke: none)
  circle("turned.d.4", radius: 0.1, fill: red, stroke: none)
  circle((name: "turned", anchor: ("d", 3.5)), radius: 0.1, fill: purple, stroke: none)

  // A track without a bend: on a diagonal a position is a step of the grid, so
  // position 1 of a track from (1, -6) to (2, -5) is its end. Position 1 of the line
  // of CeTZ would be a length of 1 along the line and end before it.
  track((1, -6), (2, -5), name: "line")
  circle("line.1", radius: 0.1, fill: red, stroke: none)

  // The positions are where they have to be, whatever the group does to the track
  get-ctx(ctx => {
    let check(coordinate, expected) = {
      let (_, point) = cetz.coordinate.resolve(ctx, coordinate)
      assert(
        calc.abs(point.at(0) - expected.at(0)) < 1e-6 and calc.abs(point.at(1) - expected.at(1)) < 1e-6,
        message: repr(coordinate) + " is at " + repr(point.slice(0, 2)) + ", expected " + repr(expected),
      )
    }

    check("line.0", (1, -6))
    check("line.1", (2, -5))

    check("a.1", (1, 0))
    check("a.4", (4, 1))
    check((name: "a", anchor: 3.5), (3.5, 0.5))

    check("moved.b.1", (1, -3))
    check("moved.b.4", (4, -2))
    check((name: "moved", anchor: ("b", 3.5)), (3.5, -2.5))

    check("scaled.c.1", (8.5, 0))
    check("scaled.c.4", (10, 0.5))
    check((name: "scaled", anchor: ("c", 3.5)), (9.75, 0.25))

    check("turned.d.1", (14, -4))
    check("turned.d.4", (13, -1))
    check((name: "turned", anchor: ("d", 3.5)), (13.5, -1.5))
  })
})
