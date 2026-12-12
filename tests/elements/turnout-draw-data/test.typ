#import "/src/lib.typ" as railtoolkit-trackschematics
#import "/src/types.typ": turnout-type
#import "/src/utils/init.typ": resolve-rounded
#import "/src/utils/turnouts.typ": turnout-patterns
#import "/tests/util.typ": cetz

// What the draw function of a turnout is given (see draw-finished-turnouts), for every
// pattern turned by every multiple of 45° and mirrored, with the turnout drawn before or
// after its tracks and the tracks in either order. It is called once with all legs. A
// turnout drawn before its tracks may be called before that with some of the legs, and a
// leg is through if a leg of that call lies opposite it. In every call a short gap has its
// two legs as preferred and alternative, and a leg has the role it has in a short gap, or
// none if it is in no short gap. Which leg gets which role is tested in turnout-roles. The
// center is not the origin of the canvas, so that the origin of the draw function shows.

#let center = (3, 2)

#let legs-of(turnout) = turnout.legs
#let pairs-of(turnout) = turnout.short-gaps.map(gap => gap.legs)

#let directions = (
  "0": "east",
  "45": "north-east",
  "90": "north",
  "135": "north-west",
  "180": "west",
  "225": "south-west",
  "270": "south",
  "315": "south-east",
)

// Rounded, because the angles that come from the tracks have noise
#let wrap(degrees) = calc.rem-euclid(calc.round(degrees, digits: 3), 360)

// The data that the draw function should get for a pattern, turned and maybe mirrored
#let place(pattern-gaps, rotation, mirrored) = {
  let gaps = pattern-gaps.map(gap => gap.deg())
  let around = gaps.fold((0,), (all, gap) => all + (all.last() + gap,)).slice(0, -1)
  let put(angle) = wrap(if mirrored { -angle } else { angle } + rotation)
  let pairs = ()

  for (index, gap) in gaps.enumerate() {
    if gap == calc.min(..gaps) {
      let (from, to) = (around.at(index), around.at(calc.rem(index + 1, around.len())))
      // Mirrored, the leg that comes next counterclockwise is the one that came before
      pairs.push(if mirrored { (put(to), put(from)) } else { (put(from), put(to)) })
    }
  }

  (legs: around.map(put).sorted(), short-gaps: pairs.sorted(key: pair => pair.first()))
}

#for pattern in turnout-patterns {
  for mirrored in (false, true) {
    for rotation in range(0, 360, step: 45) {
      let want = place(pattern.gaps, rotation, mirrored)

      for order in ("turnout first", "turnout last", "tracks reversed") {
        let context-message = repr(pattern.gaps) + ", turned by " + str(rotation) + "°, mirrored: " + repr(mirrored) + ", " + order

        cetz.canvas({
          import cetz.draw: *
          import railtoolkit-trackschematics.draw: *

          let legs = if order == "tracks reversed" { want.legs.rev() } else { want.legs }
          let track-of(angle) = "tr-" + str(legs.position(leg => leg == angle))

          let type-def = (
            name: "turnout",
            default-styles: (fill: auto, stroke: none),
            draw: (turnout, ..styles) => {
              let leg-data(leg) = (angle: wrap(leg.angle.deg()), track: leg.track, through: leg.through)
              let legs = legs-of(turnout).map(leg-data)
              let angles = legs.map(leg => leg.angle)
              let expected(angle) = (angle: angle, track: track-of(angle), through: wrap(angle + 180) in angles)

              for gap in turnout.short-gaps {
                let (preferred, alternative) = (gap.preferred.angle, gap.alternative.angle)
                assert.eq((preferred, alternative).sorted(), gap.legs.map(leg => leg.angle).sorted(), message: context-message)
                assert(preferred != alternative, message: context-message)
                assert(gap.legs.all(leg => leg in turnout.legs), message: context-message)
                assert(gap.preferred.role == "preferred" and gap.alternative.role == "alternative", message: context-message)
              }

              for leg in turnout.legs {
                let alternative = turnout.short-gaps.any(gap => gap.alternative.angle == leg.angle)
                let preferred = turnout.short-gaps.any(gap => gap.preferred.angle == leg.angle)
                let role = if alternative { "alternative" } else if preferred { "preferred" }
                assert.eq(leg.role, role, message: context-message)
              }

              if legs.len() == want.legs.len() {
                assert.eq(angles, want.legs, message: context-message)
                assert.eq(legs, want.legs.map(expected), message: context-message)
                assert.eq(
                  pairs-of(turnout).map(pair => pair.map(leg-data)),
                  want.short-gaps.map(pair => pair.map(expected)),
                  message: context-message,
                )
                // One mark at the origin for every call with all legs, named by its number
                get-ctx(ctx => {
                  let marks = ctx.nodes.keys().filter(name => name.starts-with("all-legs-")).len()
                  circle((0, 0), radius: .05, name: "all-legs-" + str(marks))
                })
              } else {
                // Some of the legs, while tracks are missing
                assert(angles == angles.sorted() and angles.all(a => a in want.legs), message: context-message)
                assert.eq(legs, angles.map(expected), message: context-message)
              }
            },
          )


          if order != "turnout last" {
            turnout-type(type-def, center)
          }

          for (index, leg) in legs.enumerate() {
            track(center, ((directions.at(str(int(leg)))): 2), name: track-of(leg))
          }

          if order == "turnout last" {
            turnout-type(type-def, center)
          }

          get-ctx(ctx => {
            // Exactly one call with all legs, at the center
            let marks = ctx.nodes.keys().filter(name => name.starts-with("all-legs-"))
            assert.eq(marks.len(), 1, message: "called " + str(marks.len()) + " times with all legs: " + context-message)
            let (_, found) = resolve-rounded(ctx, marks.first())
            assert.eq(found, (..center, 0), message: "origin is not the center: " + context-message)
          })
        })
      }
    }
  }
}
