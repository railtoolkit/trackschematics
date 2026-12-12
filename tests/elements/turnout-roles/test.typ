#import "/src/lib.typ" as railtoolkit-trackschematics
#import "/src/types.typ": turnout-type
#import "/tests/util.typ": cetz

// The roles of the legs in the short gaps, from the tracks in the order in which they are
// drawn. The preferred leg of a short gap is, in this order: the leg of the tracks named
// in `preferred`, if it has exactly one; the through leg, if the other leg is not one; the
// leg that was drawn first, of two legs of one track the one towards its start. The other
// leg is the alternative leg. A leg that is the alternative leg of a short gap has the
// role alternative, any other leg in a short gap preferred, and a leg in no short gap none.

// Each case has its tracks as points in the order of drawing, named "tr-1", "tr-2" and so
// on or as `names`, every leg as (angle in degrees, role) and every short gap as ((its two
// legs), preferred, alternative). The turnout is at (2, 0). A case can have a `preferred`.
#let cases = (
  (
    message: "simple turnout, the track of the through leg first",
    tracks: (((0, 0), (4, 0)), ((2, 0), (3, 1), (4, 1))),
    legs: ((0, "preferred"), (45, "alternative"), (180, none)),
    gaps: (((0, 45), 0, 45),),
  ),
  (
    message: "simple turnout, the track of the diverging leg first",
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
    message: "slip, both tracks bend at the center, so the legs at 0° and 180° have different tracks",
    tracks: (((0, 0), (2, 0), (3, 1), (4, 1)), ((0, -1), (1, -1), (2, 0), (4, 0))),
    legs: ((0, "alternative"), (45, "preferred"), (180, "preferred"), (225, "alternative")),
    gaps: (((0, 45), 45, 0), ((180, 225), 180, 225)),
  ),
  (
    message: "slip from four tracks, in the order 45°, 225°, 0°, 180°",
    tracks: (((2, 0), (3, 1)), ((2, 0), (1, -1)), ((2, 0), (4, 0)), ((2, 0), (0, 0))),
    legs: ((0, "alternative"), (45, "preferred"), (180, "alternative"), (225, "preferred")),
    gaps: (((0, 45), 45, 0), ((180, 225), 225, 180)),
  ),
  (
    message: "simple turnout, the track of the through leg is named, as it is without a name",
    tracks: (((0, 0), (4, 0)), ((2, 0), (3, 1), (4, 1))),
    preferred: "tr-1",
    legs: ((0, "preferred"), (45, "alternative"), (180, none)),
    gaps: (((0, 45), 0, 45),),
  ),
  (
    message: "simple turnout, the track of the diverging leg is the preferred one",
    tracks: (((0, 0), (4, 0)), ((2, 0), (3, 1), (4, 1))),
    preferred: "tr-2",
    legs: ((0, "alternative"), (45, "preferred"), (180, none)),
    gaps: (((0, 45), 45, 0),),
  ),
  (
    message: "simple turnout, the name of the preferred track starts with the name of the other",
    tracks: (((0, 0), (4, 0)), ((2, 0), (3, 1), (4, 1))),
    names: ("tr-1", "tr-10"),
    preferred: "tr-10",
    legs: ((0, "alternative"), (45, "preferred"), (180, none)),
    gaps: (((0, 45), 45, 0),),
  ),
  (
    message: "symmetric turnout, the track drawn last is the preferred one",
    tracks: (((0, 0), (2, 0)), ((2, 0), (3, 1)), ((2, 0), (3, -1))),
    preferred: "tr-3",
    legs: ((45, "alternative"), (180, none), (315, "preferred")),
    gaps: (((315, 45), 315, 45),),
  ),
  (
    message: "symmetric turnout, one track bends and has both legs, so the roles stay",
    tracks: (((0, 0), (2, 0)), ((3, -1), (2, 0), (3, 1))),
    preferred: "tr-2",
    legs: ((45, "alternative"), (180, none), (315, "preferred")),
    gaps: (((315, 45), 315, 45),),
  ),
  (
    message: "three-way turnout, the track of the through leg is named, which is preferred in both short gaps",
    tracks: (((0, 0), (4, 0)), ((2, 0), (3, 1)), ((2, 0), (3, -1))),
    preferred: "tr-1",
    legs: ((0, "preferred"), (45, "alternative"), (180, none), (315, "alternative")),
    gaps: (((0, 45), 0, 45), ((315, 0), 0, 315)),
  ),
  (
    message: "three-way turnout, the tracks of both diverging legs are the preferred ones",
    tracks: (((0, 0), (4, 0)), ((2, 0), (3, 1)), ((2, 0), (3, -1))),
    preferred: ("tr-2", "tr-3"),
    legs: ((0, "alternative"), (45, "preferred"), (180, none), (315, "preferred")),
    gaps: (((0, 45), 45, 0), ((315, 0), 315, 0)),
  ),
  (
    message: "three-way turnout, only the track of the leg at 315° is named: the through leg stays preferred in the other short gap",
    tracks: (((0, 0), (4, 0)), ((2, 0), (3, 1)), ((2, 0), (3, -1))),
    preferred: "tr-3",
    legs: ((0, "alternative"), (45, "alternative"), (180, none), (315, "preferred")),
    gaps: (((0, 45), 0, 45), ((315, 0), 315, 0)),
  ),
  (
    message: "three-way turnout, only the track of the leg at 45° is named, drawn first",
    tracks: (((2, 0), (3, 1)), ((0, 0), (4, 0)), ((2, 0), (3, -1))),
    preferred: "tr-1",
    legs: ((0, "alternative"), (45, "preferred"), (180, none), (315, "alternative")),
    gaps: (((0, 45), 45, 0), ((315, 0), 0, 315)),
  ),
  (
    message: "three-way turnout, only the track of the leg at 45° is named",
    tracks: (((0, 0), (4, 0)), ((2, 0), (3, 1)), ((2, 0), (3, -1))),
    preferred: "tr-2",
    legs: ((0, "alternative"), (45, "preferred"), (180, none), (315, "alternative")),
    gaps: (((0, 45), 45, 0), ((315, 0), 0, 315)),
  ),
  (
    message: "simple turnout, a name that no track has changes nothing",
    tracks: (((0, 0), (4, 0)), ((2, 0), (3, 1), (4, 1))),
    preferred: "tr-9",
    legs: ((0, "preferred"), (45, "alternative"), (180, none)),
    gaps: (((0, 45), 0, 45),),
  ),
  (
    message: "three-way turnout, the track at 0° is drawn last and is named, a symmetric turnout comes first",
    tracks: (((0, 0), (2, 0)), ((2, 0), (3, 1)), ((2, 0), (3, -1)), ((2, 0), (4, 0))),
    preferred: "tr-4",
    legs: ((0, "preferred"), (45, "alternative"), (180, none), (315, "alternative")),
    gaps: (((0, 45), 0, 45), ((315, 0), 0, 315)),
  ),
  (
    message: "slip, the track drawn first is the preferred one, as it is without a name",
    tracks: (((0, 0), (4, 0)), ((1, -1), (3, 1))),
    preferred: "tr-1",
    legs: ((0, "preferred"), (45, "alternative"), (180, "preferred"), (225, "alternative")),
    gaps: (((0, 45), 0, 45), ((180, 225), 180, 225)),
  ),
  (
    message: "slip, the track drawn last is the preferred one",
    tracks: (((0, 0), (4, 0)), ((1, -1), (3, 1))),
    preferred: "tr-2",
    legs: ((0, "alternative"), (45, "preferred"), (180, "alternative"), (225, "preferred")),
    gaps: (((0, 45), 45, 0), ((180, 225), 225, 180)),
  ),
  (
    message: "slip, the track drawn last is the preferred one, in the other order",
    tracks: (((1, -1), (3, 1)), ((0, 0), (4, 0))),
    preferred: "tr-2",
    legs: ((0, "preferred"), (45, "alternative"), (180, "preferred"), (225, "alternative")),
    gaps: (((0, 45), 0, 45), ((180, 225), 180, 225)),
  ),
)

#let degrees(angle) = calc.round(angle.deg(), digits: 3)

#let drawing(case, order, type-def) = {
  import cetz.draw: *
  import railtoolkit-trackschematics.draw: *

  let preferred = case.at("preferred", default: auto)

  if order == "turnout first" { turnout-type(type-def, (2, 0), preferred: preferred) }
  let names = case.at("names", default: range(1, case.tracks.len() + 1).map(number => "tr-" + str(number)))
  for (points, name) in case.tracks.zip(names) { track(..points, name: name) }
  if order == "turnout last" { turnout-type(type-def, (2, 0), preferred: preferred) }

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
