#set page(width: auto, height: auto, margin: 1em)

#import "/src/lib.typ" as railtoolkit-trackschematics
#import "/tests/util.typ": cetz

// The same tracks in three frames: translated, scaled and rotated.
//
// Tracks are drawn in the frame of the group they are in. The plain track in
// the root frame covers the position of the turnouts in the local frame of every
// group, (2, 0). It must not add legs to them, so every turnout is drawn.
//
// This is done twice, with named and with unnamed tracks.

// Named tracks
#cetz.canvas({
  import railtoolkit-trackschematics.draw: *

  // Plain track in the root frame, deliberately without a turnout. It is drawn
  // before the groups, because a group sees the tracks of the frame around it.
  // In the root frame it lies on (2, 0), where the turnout of each group sits in
  // its own frame.
  track((0, 0), (east: 6), name: "root")

  cetz.draw.group({
    cetz.draw.translate((0, -3))

    track((0, 0), (east: 6), name: "a-a")
    track("a-a.2", (north-east: 1), (east: 3), name: "a-b")
    turnout("a-a.2")
  })

  cetz.draw.group({
    cetz.draw.translate((8, -3))
    cetz.draw.scale(0.5)

    track((0, 0), (east: 6), name: "b-a")
    track("b-a.2", (north-east: 1), (east: 3), name: "b-b")
    turnout("b-a.2")
  })

  cetz.draw.group({
    cetz.draw.translate((14, -6))
    cetz.draw.rotate(90deg)

    track((0, 0), (east: 6), name: "c-a")
    track("c-a.2", (north-east: 1), (east: 3), name: "c-b")
    turnout("c-a.2")
  })
})

// Unnamed tracks are kept with the frame they were drawn in as well
#cetz.canvas({
  import railtoolkit-trackschematics.draw: *

  // Plain track in the root frame, like "root" above
  track((0, 0), (east: 6))

  cetz.draw.group({
    cetz.draw.translate((0, -3))

    track((0, 0), (east: 6))
    track((2, 0), (north-east: 1), (east: 3))
    turnout((2, 0))
  })

  cetz.draw.group({
    cetz.draw.translate((8, -3))
    cetz.draw.scale(0.5)

    track((0, 0), (east: 6))
    track((2, 0), (north-east: 1), (east: 3))
    turnout((2, 0))
  })

  cetz.draw.group({
    cetz.draw.translate((14, -6))
    cetz.draw.rotate(90deg)

    track((0, 0), (east: 6))
    track((2, 0), (north-east: 1), (east: 3))
    turnout((2, 0))
  })
})
