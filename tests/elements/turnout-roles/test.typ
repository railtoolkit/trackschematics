#import "/src/lib.typ" as railtoolkit-trackschematics
#import "/src/types.typ": turnout-type
#import "/tests/util.typ": cetz

// The roles of the legs in the short gaps, from the tracks in the order in which they are
// drawn. The alternative leg of a short gap is the one that does not run straight through
// the center. If both legs do or neither does, it is the leg that was drawn later: of
// two tracks the one that was drawn later, of the two legs of one track the one towards
// its end. A short gap has two legs, a preferred and an alternative one, and a leg in no
// short gap has no role.

// Each case has its tracks as points in the order of drawing, every leg as (angle in
// degrees, role) and every short gap as ((its two legs), preferred, alternative). The
// turnout is at (2, 0).
#let cases = (
  (
    message: "simple turnout, the straight track first",
    tracks: (((0, 0), (4, 0)), ((2, 0), (3, 1), (4, 1))),
    legs: ((0, "preferred"), (45, "alternative"), (180, none)),
    gaps: (((0, 45), 0, 45),),
  ),
  (
    message: "simple turnout, the branch first",
    tracks: (((2, 0), (3, 1), (4, 1)), ((0, 0), (4, 0))),
    legs: ((0, "preferred"), (45, "alternative"), (180, none)),
    gaps: (((0, 45), 0, 45),),
  ),
  (
    message: "simple turnout, turned",
    tracks: (((2, -2), (2, 2)), ((2, 0), (1, 1))),
    legs: ((90, "preferred"), (135, "alternative"), (270, none)),
    gaps: (((90, 135), 90, 135),),
  ),
  (
    message: "simple turnout, mirrored",
    tracks: (((0, 0), (4, 0)), ((2, 0), (3, -1))),
    legs: ((0, "preferred"), (180, none), (315, "alternative")),
    gaps: (((315, 0), 0, 315),),
  ),
  (
    message: "symmetric turnout, the leg at 315° drawn last",
    tracks: (((0, 0), (2, 0)), ((2, 0), (3, 1)), ((2, 0), (3, -1))),
    legs: ((45, "preferred"), (180, none), (315, "alternative")),
    gaps: (((315, 45), 45, 315),),
  ),
  (
    message: "symmetric turnout, the leg at 45° drawn last",
    tracks: (((0, 0), (2, 0)), ((2, 0), (3, -1)), ((2, 0), (3, 1))),
    legs: ((45, "alternative"), (180, none), (315, "preferred")),
    gaps: (((315, 45), 315, 45),),
  ),
  (
    message: "symmetric turnout, one track bends from 315° to 45°",
    tracks: (((0, 0), (2, 0)), ((3, -1), (2, 0), (3, 1))),
    legs: ((45, "alternative"), (180, none), (315, "preferred")),
    gaps: (((315, 45), 315, 45),),
  ),
  (
    message: "symmetric turnout, one track bends from 45° to 315°",
    tracks: (((0, 0), (2, 0)), ((3, 1), (2, 0), (3, -1))),
    legs: ((45, "preferred"), (180, none), (315, "alternative")),
    gaps: (((315, 45), 45, 315),),
  ),
  (
    message: "three-way turnout, two short gaps with the same preferred leg",
    tracks: (((0, 0), (4, 0)), ((2, 0), (3, 1)), ((2, 0), (3, -1))),
    legs: ((0, "preferred"), (45, "alternative"), (180, none), (315, "alternative")),
    gaps: (((0, 45), 0, 45), ((315, 0), 0, 315)),
  ),
  (
    message: "slip, the track at 0° and 180° first",
    tracks: (((0, 0), (4, 0)), ((1, -1), (3, 1))),
    legs: ((0, "preferred"), (45, "alternative"), (180, "preferred"), (225, "alternative")),
    gaps: (((0, 45), 0, 45), ((180, 225), 180, 225)),
  ),
  (
    message: "slip, the track at 45° and 225° first",
    tracks: (((1, -1), (3, 1)), ((0, 0), (4, 0))),
    legs: ((0, "alternative"), (45, "preferred"), (180, "alternative"), (225, "preferred")),
    gaps: (((0, 45), 45, 0), ((180, 225), 225, 180)),
  ),
  (
    message: "slip from four tracks, in the order 45°, 225°, 0°, 180°",
    tracks: (((2, 0), (3, 1)), ((2, 0), (1, -1)), ((2, 0), (4, 0)), ((2, 0), (0, 0))),
    legs: ((0, "alternative"), (45, "preferred"), (180, "alternative"), (225, "preferred")),
    gaps: (((0, 45), 45, 0), ((180, 225), 225, 180)),
  ),
)

#let degrees(angle) = calc.round(angle.deg(), digits: 3)

#let drawing(case, order, type-def) = {
  import cetz.draw: *
  import railtoolkit-trackschematics.draw: *

  if order == "turnout first" { turnout-type(type-def, (2, 0)) }
  for points in case.tracks { track(..points) }
  if order == "turnout last" { turnout-type(type-def, (2, 0)) }

  // Exactly one call with all legs, counted by the marks that the draw function leaves
  get-ctx(ctx => {
    let marks = ctx.nodes.keys().filter(name => name.starts-with("all-legs-"))
    assert.eq(marks.len(), 1, message: "called " + str(marks.len()) + " times with all legs: " + case.message + ", " + order)
  })
}

#for case in cases {
  for order in ("turnout first", "turnout last") {
    let context-message = case.message + ", " + order

    let type-def = (
      name: "turnout",
      default-styles: (fill: auto, stroke: none),
      draw: (turnout, ..styles) => {
        import cetz.draw: *

        // Only the call with all legs: earlier calls have fewer legs, so other roles
        if turnout.legs.len() == case.legs.len() {
          assert.eq(turnout.legs.map(leg => (degrees(leg.angle), leg.role)), case.legs, message: context-message)

          let gaps = turnout.short-gaps.map(gap => (
            gap.legs.map(leg => degrees(leg.angle)),
            degrees(gap.preferred.angle),
            degrees(gap.alternative.angle),
          ))
          assert.eq(gaps, case.gaps, message: context-message)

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
