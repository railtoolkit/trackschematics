#set page(width: auto, height: auto, margin: 1em)

#import "/src/lib.typ" as railtoolkit-trackschematics
#import "/tests/util.typ": cetz

// With strict: true a turnout raises an error if its legs can never fit a turnout.
// None of these does, so all of them are drawn.
#cetz.canvas({
  import railtoolkit-trackschematics.draw: *

  // All legs are there when the turnout is placed
  track((0, 0), (east: 4), name: "main")
  track("main.2", (north-east: 1), (east: 1))
  turnout("main.2", strict: true)

  // The legs come one by one. With the legs at 0°, 45° and 90° the turnout fits
  // nothing yet, but the fourth leg at 225° completes it, so this is no error.
  turnout((8, 0), strict: true)
  track((8, 0), (10, 0))
  track((8, 0), (10, 2))
  track((8, 0), (8, 2))
  track((8, 0), (6, -2))
})
