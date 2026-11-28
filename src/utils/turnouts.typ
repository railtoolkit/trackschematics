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

  let angles-sorted = angles-between.dedup().sorted()
  let min-item = angles-sorted.first()

  // Reverse when needed
  if angles-sorted.len() > 1 {
    let last-min-index = angles-between.position(x => x == min-item)

    while angles-between.at(last-min-index) == min-item {
      last-min-index = loop-index(last-min-index + 1, angles-between)
    }

    if angles-between.at(last-min-index) != angles-sorted.at(1) {
      angles-between = angles-between.rev()
    }
  }

  // Get index of first min-item
  let first-min-index = angles-between.position(x => x == min-item)
  if angles-sorted.len() > 1 {
    while angles-between.at(loop-index(first-min-index - 1, angles-between)) == min-item {
      first-min-index = loop-index(first-min-index - 1, angles-between)
    }
  }

  // Move first min-item to the front
  if first-min-index != 0 {
    angles-between = for i in range(angles-between.len()) {
      (angles-between.at(loop-index(i + first-min-index, angles-between)),)
    }
  }

  // Should be in correct order right now!
  // If new angles are added this has to be checked

  if angles-between.map(snap) == allowed-angles.map(snap) {
    return drawing-angles
  }

  return none
}

#let draw-finished-turnouts(ctx) = {
  for (index, t) in ctx.trackschematics.turnouts.enumerate() {
    if t.ports.len() not in (3, 4) {
      continue
    }

    // Draw every turnout once, not again after every later track or turnout.
    // It is drawn again only if legs have been added since (e.g. a fourth leg).
    if t.drawn == t.ports.len() {
      continue
    }

    let drawing-angles

    // Try crossings
    if t.ports.len() == 4 {
      drawing-angles = drawing-angles-in-allowed-combination(t.ports, (45deg, 135deg, 45deg, 135deg))

      if drawing-angles == none {
        drawing-angles = drawing-angles-in-allowed-combination(t.ports, (45deg, 45deg, 135deg, 135deg))
      }
    }

    if t.ports.len() == 3 {
      // "Normal" turnouts
      drawing-angles = drawing-angles-in-allowed-combination(t.ports, (45deg, 135deg, 180deg))

      // Try split turnouts
      if drawing-angles == none {
        drawing-angles = drawing-angles-in-allowed-combination(
          t.ports,
          (90deg, 135deg, 135deg),
          max-drawing-angle: 90deg,
        )
      }
    }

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
