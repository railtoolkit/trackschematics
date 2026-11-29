#set page(width: auto, height: auto, margin: 1em)

#import "/src/lib.typ" as railtoolkit-trackschematics
#import "/tests/util.typ": cetz

// The size of the triangle of a turnout is the length of its side on a horizontal
// track. On a diagonal the side is longer by sqrt(2). From left to right: smaller
// than the default, the default of 0.4, and larger.
#cetz.canvas({
  import railtoolkit-trackschematics.draw: *

  for (index, size) in (0.2, 0.4, 0.8).enumerate() {
    let name = "tr-" + str(index)

    track((index * 7, 0), (east: 4), name: name)
    turnout(name + ".2", size: size)
    track((), (north-east: 1), (east: 1))
  }
})
