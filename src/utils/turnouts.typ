#import "/src/utils/init.typ": cetz
#import "/src/utils/track.typ": point-eq, point-is-on-line
#import "/src/utils/error.typ": element-to-string

/// Angles of the legs that a track (given by its points) contributes to a
/// turnout at `center`. Looks at every segment, so a track that ends, bends or
/// passes straight through the turnout is counted correctly.
#let track-ports(center, pts) = {
  let ports = ()

  for index in range(0, pts.len() - 1) {
    let (p1, p2) = (pts.at(index), pts.at(index + 1))

    if point-is-on-line(center, p1, p2) {
      if not point-eq(center, p1) {
        ports.push(cetz.vector.angle2(center, p1))
      }

      if not point-eq(center, p2) {
        ports.push(cetz.vector.angle2(center, p2))
      }
    }
  }

  ports
}

/// Adds the legs of a new track to the turnouts that have been placed before it.
#let link-track-to-turnouts(ctx, pts) = {
  for (index, t) in ctx.trackschematics.turnouts.enumerate() {
    ctx.trackschematics.turnouts.at(index).ports += track-ports(t.center, pts)
  }

  ctx
}

#let loop-index(index, items) = calc.rem-euclid(index, items.len())

// The length of the side of the triangle of a turnout that lies on a leg in the
// direction of the angle `a`. `size` is that length on a leg along the grid. On a
// diagonal the side is longer by sqrt(2), so that its end stays on the edge of the
// square around the turnout. The result changes smoothly with the angle, so noise in
// the angle needs no rounding.
#let triangle-side-length(a, size) = size / calc.max(calc.abs(calc.cos(a)), calc.abs(calc.sin(a)))

// Angles are compared exactly below. Round them first, so that floating point
// noise in the coordinates of the tracks does not make a turnout disappear.
#let snap(a) = calc.round(a.deg(), digits: 4) * 1deg

// True if `gaps` and `pattern` are the same sequence around a circle: they may
// start at another element and may run in the other direction.
#let same-cyclic-sequence(gaps, pattern) = {
  let n = pattern.len()

  if gaps.len() != n {
    return false
  }

  for items in (gaps, gaps.rev()) {
    for shift in range(n) {
      if range(n).all(i => items.at(calc.rem(i + shift, n)) == pattern.at(i)) {
        return true
      }
    }
  }

  false
}

// An angle from 0° up to, but not including, 360°, rounded like in snap
#let normalize-angle(a) = {
  a = snap(a)

  while a < 0deg {
    a += 360deg
  }

  while a >= 360deg {
    a -= 360deg
  }

  a
}

#let drawing-angles-in-allowed-combination(angles, allowed-angles, max-drawing-angle: 45deg) = {
  // The legs in their order around the turnout, so that every leg is followed by its
  // neighbour. Only the legs are sorted: the gaps between them keep that order.
  let angles = angles.map(normalize-angle).sorted()

  let drawing-angles = ()

  let angles-between = for (index, a1) in angles.enumerate() {
    let a2 = angles.at(loop-index(index + 1, angles))
    let diff = a1 - a2

    // Normalize diff angle
    while diff > 180deg { diff -= 360deg }
    while diff < -180deg { diff += 360deg }
    diff = snap(calc.abs(diff))

    if diff <= max-drawing-angle {
      drawing-angles.push((a1, a2))
    }

    (diff,)
  }

  if same-cyclic-sequence(angles-between, allowed-angles.map(snap)) {
    return drawing-angles
  }

  return none
}

// The turnouts that are drawn. `gaps` are the angles between each leg and the next
// one, going around, in any rotation or mirrored. The first pattern that fits the
// legs of a turnout is drawn, as a triangle between every two legs that are at most
// `max-drawing-angle` apart.
#let turnout-patterns = (
  // Crossings
  (gaps: (45deg, 135deg, 45deg, 135deg), max-drawing-angle: 45deg),
  (gaps: (45deg, 45deg, 135deg, 135deg), max-drawing-angle: 45deg),
  // "Normal" turnouts
  (gaps: (45deg, 135deg, 180deg), max-drawing-angle: 45deg),
  // Split turnouts
  (gaps: (90deg, 135deg, 135deg), max-drawing-angle: 90deg),
)

// The triangles to draw for the legs of a turnout, or none if they fit no pattern
#let drawing-angles-for-legs(angles) = {
  for pattern in turnout-patterns {
    if pattern.gaps.len() != angles.len() {
      continue
    }

    let drawing-angles = drawing-angles-in-allowed-combination(
      angles,
      pattern.gaps,
      max-drawing-angle: pattern.max-drawing-angle,
    )

    if drawing-angles != none {
      return drawing-angles
    }
  }

  none
}

// Tracks that are drawn later can add legs to a turnout, and one more leg can turn
// legs that fit no pattern into legs that do. Returns true if that is possible, or
// if it cannot be ruled out.
#let could-still-match(angles) = {
  for pattern in turnout-patterns {
    let missing = pattern.gaps.len() - angles.len()

    // Several legs missing: not tried, so assume that they can come
    if missing > 1 {
      return true
    }

    if missing == 1 {
      // The missing leg has the same angle to one of the legs as two legs of the
      // pattern have to each other
      let positions = pattern.gaps.fold((0deg,), (all, gap) => all + (all.last() + gap,)).slice(0, -1)
      let distances = (
        for a in positions {
          for b in positions {
            (snap(b - a),)
          }
        }
      ).dedup()

      for leg in angles {
        for distance in distances {
          let drawing-angles = drawing-angles-in-allowed-combination(
            angles + (leg + distance,),
            pattern.gaps,
            max-drawing-angle: pattern.max-drawing-angle,
          )

          if drawing-angles != none {
            return true
          }
        }
      }
    }
  }

  false
}

// What to tell the user about a turnout whose legs fit no pattern
#let no-pattern-message(angles) = {
  let degrees(list) = list.map(a => str(calc.round(a.deg(), digits: 1)) + "°").join(", ")

  (
    "No turnout fits its legs at "
      + degrees(angles.map(normalize-angle).sorted())
      + ".\nGoing around the turnout, the angles between neighbouring legs have to be one of these, starting at any leg and in either direction:\n"
      + turnout-patterns.map(pattern => "  " + degrees(pattern.gaps)).join("\n")
      + "\nThe legs are the tracks that end at, start at or run through the turnout. Two tracks on top of each other count twice."
  )
}

#let draw-finished-turnouts(ctx) = {
  for (index, t) in ctx.trackschematics.turnouts.enumerate() {
    // Fewer legs than three is not a turnout (yet)
    if t.ports.len() < 3 {
      continue
    }

    // Look at every turnout once for the legs it has, not again after every later
    // track or turnout. It is looked at again when legs have been added since.
    if t.checked == t.ports.len() {
      continue
    }

    let drawing-angles = drawing-angles-for-legs(t.ports)

    // A track that is drawn later can still add the missing leg
    if drawing-angles == none and t.strict and not could-still-match(t.ports) {
      assert(false, message: element-to-string("turnout", t.raw, t.name) + no-pattern-message(t.ports))
    }

    if drawing-angles != none {
      for angles in drawing-angles {
        cetz.draw.scope({
          cetz.draw.set-origin(t.center)
          // The side of the triangle on each of its two legs, given as (angle, length)
          (t.draw)(..angles.map(a => (a, triangle-side-length(a, t.size))), ..t.styles)
        })
      }
    }

    cetz.draw.set-ctx(ctx => {
      ctx.trackschematics.turnouts.at(index).checked = t.ports.len()
      ctx
    })
  }
}
