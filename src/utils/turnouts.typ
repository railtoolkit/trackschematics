#import "/src/utils/init.typ": cetz
#import "/src/utils/track.typ": point-eq, point-is-on-line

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

#let drawing-angles-in-allowed-combination(angles, allowed-angles, max-drawing-angle: 45deg) = {
  let angles = angles.map(a => {
    a = snap(a)
    while a < 0deg {
      a += 360deg
    }
    while a >= 360deg {
      a -= 360deg
    }
    a
  })

  angles = angles.sorted()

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
// legs of a turnout is drawn, as a wedge between every two legs that are at most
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

// The numbers of legs that a turnout can have
#let turnout-leg-counts = turnout-patterns.map(pattern => pattern.gaps.len())

// The wedges to draw for the legs of a turnout, or none if they fit no pattern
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

#let draw-finished-turnouts(ctx) = {
  for (index, t) in ctx.trackschematics.turnouts.enumerate() {
    if t.ports.len() not in turnout-leg-counts {
      continue
    }

    // Draw every turnout once, not again after every later track or turnout.
    // It is drawn again only if legs have been added since (e.g. a fourth leg).
    if t.drawn == t.ports.len() {
      continue
    }

    let drawing-angles = drawing-angles-for-legs(t.ports)

    if drawing-angles == none {
      continue
    }

    for angles in drawing-angles {
      cetz.draw.scope({
        cetz.draw.set-origin(t.center)
        (t.draw)(..angles, ..t.styles)
      })
    }

    cetz.draw.set-ctx(ctx => {
      ctx.trackschematics.turnouts.at(index).drawn = t.ports.len()
      ctx
    })
  }
}
