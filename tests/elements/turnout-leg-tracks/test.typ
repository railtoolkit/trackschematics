#import "/src/lib.typ" as railtoolkit-trackschematics
#import "/src/types.typ": turnout-type
#import "/tests/util.typ": cetz

// Every leg has the name of its track, or none if the track has no name. A track that
// runs through or bends at the turnout gives two legs with the same track. A turnout
// gets its legs in a different way before and after its tracks, and in a group the names
// stay as they were given, so all of these are tested.

// Each leg is (angle in degrees, track). The turnout is at (2, 0).
#let cases = (
  (
    message: "a track through, a named branch",
    tracks: (
      (name: "main", points: ((0, 0), (4, 0))),
      (name: "branch", points: ((2, 0), (3, 1), (4, 1))),
    ),
    legs: ((0, "main"), (45, "branch"), (180, "main")),
  ),
  (
    message: "a track through, an unnamed branch",
    tracks: (
      (name: "main", points: ((0, 0), (4, 0))),
      (name: none, points: ((2, 0), (3, 1), (4, 1))),
    ),
    legs: ((0, "main"), (45, none), (180, "main")),
  ),
  (
    message: "no names",
    tracks: (
      (name: none, points: ((0, 0), (4, 0))),
      (name: none, points: ((2, 0), (3, 1), (4, 1))),
    ),
    legs: ((0, none), (45, none), (180, none)),
  ),
  (
    message: "a track that bends at the turnout",
    tracks: (
      (name: "bend", points: ((0, 0), (2, 0), (3, 1))),
      (name: "east", points: ((2, 0), (4, 0))),
    ),
    legs: ((0, "east"), (45, "bend"), (180, "bend")),
  ),
  (
    message: "a track for each leg",
    tracks: (
      (name: "a", points: ((2, 0), (4, 0))),
      (name: "b", points: ((2, 0), (3, 1))),
      (name: "c", points: ((0, 0), (2, 0))),
    ),
    legs: ((0, "a"), (45, "b"), (180, "c")),
  ),
  (
    message: "two tracks that cross",
    tracks: (
      (name: "main", points: ((0, 0), (4, 0))),
      (name: "cross", points: ((1, -1), (3, 1))),
    ),
    legs: ((0, "main"), (45, "cross"), (180, "main"), (225, "cross")),
  ),
)

#let drawing(case, order, type-def) = {
  import cetz.draw: *
  import railtoolkit-trackschematics.draw: *

  if order == "turnout first" { turnout-type(type-def, (2, 0)) }
  for t in case.tracks { track(..t.points, name: t.name) }
  if order == "turnout last" { turnout-type(type-def, (2, 0)) }

  // Exactly one call with all legs, counted by the marks that the draw function leaves
  get-ctx(ctx => {
    let marks = ctx.nodes.keys().filter(name => name.starts-with("all-legs-"))
    assert.eq(marks.len(), 1, message: "called " + str(marks.len()) + " times with all legs: " + case.message + ", " + order)
  })
}

#for case in cases {
  for order in ("turnout first", "turnout last") {
    for grouped in (false, true) {
      let context-message = case.message + ", " + order + ", in a group: " + repr(grouped)

      let type-def = (
        name: "turnout",
        default-styles: (fill: auto, stroke: none),
        draw: (turnout, ..styles) => {
          import cetz.draw: *

          let legs = turnout.legs.map(leg => (calc.round(leg.angle.deg(), digits: 3), leg.track))

          if legs.len() == case.legs.len() {
            assert.eq(legs, case.legs, message: context-message)
            // One mark for every call with all legs, named by its number
            get-ctx(ctx => {
              let marks = ctx.nodes.keys().filter(name => name.starts-with("all-legs-")).len()
              circle((0, 0), radius: .05, name: "all-legs-" + str(marks))
            })
          } else {
            assert(legs.all(leg => leg in case.legs), message: context-message)
          }
        },
      )

      cetz.canvas({
        import cetz.draw: *

        if grouped { group(drawing(case, order, type-def)) } else { drawing(case, order, type-def) }
      })
    }
  }
}
