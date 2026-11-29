#set page(width: auto, height: auto, margin: 1em)

#import "/src/lib.typ" as railtoolkit-trackschematics
#import "/tests/util.typ": cetz

// Tracks outside of a group and tracks in a group are connected. The tracks of the
// groups are purple, the others black. Every group is moved, and the second is also
// scaled and the third turned, so the positions are points of different frames.
//
// Row 1: a track of a group starts on a track outside of the group, which is drawn
// first. The turnout is in the group, where the track outside is known.
//
// Row 2: a track outside of a group starts on a track in the group, with a position
// on its diagonal part. There is no turnout, because a turnout outside of the group
// does not know the tracks in the group.
#cetz.canvas({
  import cetz.draw: *
  import railtoolkit-trackschematics.draw: *

  // Row 1, from a group to outside
  track((0, 0), (east: 6), name: "o1")
  group(name: "g1", {
    translate((1, 1))
    track("o1.2", (north-east: 1), (east: 3), name: "i1", stroke: purple)
    turnout("o1.2")
  })

  track((10, 0), (east: 6), name: "o2")
  group(name: "g2", {
    translate((10, 0))
    scale(0.5)
    track("o2.2", (north-east: 2), (east: 6), name: "i2", stroke: purple)
    turnout("o2.2")
  })

  track((20, 0), (east: 6), name: "o3")
  group(name: "g3", {
    translate((20, 0))
    rotate(90deg)
    track("o3.2", (north-east: 1), (east: 3), name: "i3", stroke: purple)
    turnout("o3.2")
  })

  // Row 2, from outside to a group
  group(name: "h1", {
    translate((0, -8))
    track((0, 0), (east: 2), (north-east: 2), (east: 2), name: "a1", stroke: purple)
  })
  track("h1.a1.3", (east: 3), name: "b1")

  group(name: "h2", {
    translate((10, -8))
    scale(0.5)
    track((0, 0), (east: 2), (north-east: 2), (east: 2), name: "a2", stroke: purple)
  })
  track("h2.a2.3", (east: 3), name: "b2")

  group(name: "h3", {
    translate((20, -8))
    rotate(90deg)
    track((0, 0), (east: 2), (north-east: 2), (east: 2), name: "a3", stroke: purple)
  })
  track("h3.a3.3", (east: 3), name: "b3")

  // The tracks are connected, and the positions are where they have to be
  get-ctx(ctx => {
    let point(coordinate) = cetz.coordinate.resolve(ctx, coordinate).at(1)

    let check(coordinate, expected) = {
      let (x, y, ..) = point(coordinate)
      assert(
        calc.abs(x - expected.at(0)) < 1e-6 and calc.abs(y - expected.at(1)) < 1e-6,
        message: repr(coordinate) + " is at " + repr((x, y)) + ", expected " + repr(expected),
      )
    }

    // Row 1: the track of the group starts where position 2 of the track outside is
    check("o1.2", (2, 0))
    check("g1.i1.start", (2, 0))
    check("o2.2", (12, 0))
    check("g2.i2.start", (12, 0))
    check("o3.2", (22, 0))
    check("g3.i3.start", (22, 0))

    // Row 2: the track outside starts where position 3 of the track in the group is,
    // one step of the grid into its diagonal part
    check("h1.a1.3", (3, -7))
    check("b1.start", (3, -7))
    check("h2.a2.3", (11.5, -7.5))
    check("b2.start", (11.5, -7.5))
    check("h3.a3.3", (19, -5))
    check("b3.start", (19, -5))
  })
})
