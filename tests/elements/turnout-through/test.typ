#import "/src/lib.typ" as railtoolkit-trackschematics
#import "/src/types.typ": turnout-type
#import "/tests/util.typ": cetz

// A leg is through if another leg lies opposite it, 180° away: the two make a straight
// line through the center, whether they belong to one track or to two. Noise in the
// angles must not matter.

// Each case has the tracks as points and every leg as (angle in degrees, through).
#let cases = (
  (
    message: "simple turnout",
    center: (2, 0),
    tracks: (((0, 0), (4, 0)), ((2, 0), (3, 1), (4, 1))),
    legs: ((0, true), (45, false), (180, true)),
  ),
  (
    message: "simple turnout, the straight legs from two tracks",
    center: (2, 0),
    tracks: (((0, 0), (2, 0)), ((2, 0), (4, 0)), ((2, 0), (3, 1))),
    legs: ((0, true), (45, false), (180, true)),
  ),
  (
    message: "simple turnout, turned",
    center: (2, 0),
    tracks: (((2, -2), (2, 2)), ((2, 0), (1, 1))),
    legs: ((90, true), (135, false), (270, true)),
  ),
  (
    message: "simple turnout, mirrored",
    center: (2, 0),
    tracks: (((0, 0), (4, 0)), ((2, 0), (3, -1))),
    legs: ((0, true), (180, true), (315, false)),
  ),
  (
    message: "symmetric turnout",
    center: (2, 0),
    tracks: (((2, 0), (4, 0)), ((2, 0), (2, 2)), ((2, 0), (1, -1))),
    legs: ((0, false), (90, false), (225, false)),
  ),
  (
    message: "three-way turnout",
    center: (2, 0),
    tracks: (((2, 0), (4, 0)), ((2, 0), (3, 1)), ((2, 0), (2, 2)), ((2, 0), (1, -1))),
    legs: ((0, false), (45, true), (90, false), (225, true)),
  ),
  (
    message: "slip",
    center: (2, 0),
    tracks: (((0, 0), (4, 0)), ((1, -1), (3, 1))),
    legs: ((0, true), (45, true), (180, true), (225, true)),
  ),
  (
    message: "slip with noise in the angles",
    center: (1.5, 1.8),
    tracks: (((0.3, 0.6), (3.3, 3.6)), ((0.3, 1.8), (3.3, 1.8))),
    legs: ((0, true), (45, true), (180, true), (225, true)),
  ),
)

#let drawing(case, order, type-def) = {
  import cetz.draw: *
  import railtoolkit-trackschematics.draw: *

  if order == "turnout first" { turnout-type(type-def, case.center) }
  for points in case.tracks { track(..points) }
  if order == "turnout last" { turnout-type(type-def, case.center) }

  // Exactly one call with all legs, counted by the marks that the draw function leaves
  get-ctx(ctx => {
    let marks = ctx.nodes.keys().filter(name => name.starts-with("all-legs-"))
    assert.eq(marks.len(), 1, message: "called " + str(marks.len()) + " times with all legs: " + case.message + ", " + order)
  })
}

#for case in cases {
  for order in ("turnout first", "turnout last") {
    let type-def = (
      name: "turnout",
      default-styles: (fill: auto, stroke: none),
      draw: (turnout, ..styles) => {
        import cetz.draw: *

        let legs = turnout.legs.map(leg => (calc.round(leg.angle.deg(), digits: 3), leg.through))

        // Only the call with all legs: earlier calls have fewer legs, so other answers
        if legs.len() == case.legs.len() {
          assert.eq(legs, case.legs, message: case.message + ", " + order)
          // One mark for every call with all legs, named by its number
          get-ctx(ctx => {
            let marks = ctx.nodes.keys().filter(name => name.starts-with("all-legs-")).len()
            circle((0, 0), radius: .05, name: "all-legs-" + str(marks))
          })
        }
      },
    )

    cetz.canvas(drawing(case, order, type-def))
  }
}
