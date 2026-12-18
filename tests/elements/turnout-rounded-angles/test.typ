#set page(width: auto, height: auto, margin: 1em)

#import "/src/lib.typ" as railtoolkit-trackschematics
#import "/tests/util.typ": cetz

// The angles of the legs are computed from the coordinates with floating point
// arithmetic, so a leg on the 45° grid can be a little off it: on a diagonal track from
// (0.3, 0.6), (0.3 + 3) - (0.3 + 1) is 1.9999999999999998 and not 2, so the leg to the
// north-east is at 45.00000000000001°. Other starts and other directions give legs a
// little above or a little below the grid.
//
// The angles are rounded before they are compared with the angles that fit a turnout,
// so every turnout here is drawn. Without the rounding, no turnout fits the legs: a
// turnout with strict: true raises an error, and one with strict: false is left out.

// The first page has a turnout on a diagonal track, with a track that branches off to
// the east or to the west, on each of the four diagonals and from four starts. Some
// starts make a leg a little off the grid, and some do not. The turnouts of the
// checkerboard are strict, the others are not.
#cetz.canvas({
  import cetz.draw: *
  import railtoolkit-trackschematics.draw: *

  let rows = (
    (direction: "north-east", branch: "east", starts: ((0.3, 0.6), (7.2, 0.3), (14.1, 0.1), (21.5, 0.5))),
    (direction: "north-west", branch: "west", starts: ((0.1, 6.2), (7.1, 6.7), (14.1, 6.2), (21.1, 6.7))),
    (direction: "south-west", branch: "west", starts: ((0.6, 13.9), (7.9, 14.0), (14.5, 13.8), (21.7, 14.0))),
    (direction: "south-east", branch: "east", starts: ((0.3, 18.2), (7.3, 18.1), (14.4, 18.2), (21.9, 18.7))),
  )

  for (r, row) in rows.enumerate() {
    for (c, start) in row.starts.enumerate() {
      let name = str(r) + "-" + str(c)

      track(start, ((row.direction): 3), name: "tr-" + name)
      turnout("tr-" + name + ".1", name: "to-" + name, strict: calc.even(r + c))
      track("to-" + name, ((row.branch): 2))
    }
  }
})

#pagebreak()

// A symmetric turnout, whose two legs on the diagonals both start at the center
#cetz.canvas({
  import cetz.draw: *
  import railtoolkit-trackschematics.draw: *

  for (c, start) in ((0.3, 0.6), (7.7, 0.3), (14.1, 0.1)).enumerate() {
    let name = str(c)

    track(start, (east: 3), name: "tr-" + name)
    turnout("tr-" + name + ".end", name: "to-" + name)
    track("to-" + name, (north-east: 3))
    track("to-" + name, (south-east: 3))
  }
})
