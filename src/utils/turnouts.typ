#import "/src/utils/init.typ": cetz
#import "/src/utils/track.typ": point-is-on-line
#import "/src/utils/error.typ": degrees, element-to-string

// The terms of this file (center, leg, gap and short gap) are defined in the
// implementation manual, in the chapter "Turnout symbol".

// Angles are compared exactly below. Round them first, so that floating point
// noise in the coordinates of the tracks does not make a turnout disappear.
#let snap(a) = calc.round(a.deg(), digits: 4) * 1deg

// An angle from 0° up to, but not including, 360°, rounded like in snap. It wraps the
// degrees, not the angle: 495° minus 360° as an angle is 135.00000000000003°.
#let normalize-angle(a) = {
  let degrees = calc.round(calc.rem-euclid(calc.round(a.deg(), digits: 4), 360), digits: 4)
  degrees * 1deg
}

/// Angles of the legs that a track (given by its points) contributes to a turnout at
/// `center`. Looks at every segment, so a track that ends, bends or passes straight
/// through the turnout is counted correctly: it gives one leg or two.
#let track-legs(center, pts) = {
  let legs = ()

  for index in range(0, pts.len() - 1) {
    let (p1, p2) = (pts.at(index), pts.at(index + 1))

    if point-is-on-line(center, p1, p2) {
      if center != p1 {
        legs.push(cetz.vector.angle2(center, p1))
      }

      if center != p2 {
        legs.push(cetz.vector.angle2(center, p2))
      }
    }
  }

  legs
}

/// Adds the legs of a new track to the turnouts that have been placed before it.
#let link-track-to-turnouts(ctx, pts) = {
  for (index, t) in ctx.trackschematics.turnouts.enumerate() {
    ctx.trackschematics.turnouts.at(index).legs += track-legs(t.center, pts)
  }

  ctx
}

#let loop-index(index, items) = calc.rem-euclid(index, items.len())

// The point on the edge of the square with the half-width `size` around the center,
// in the direction of the angle `a`, as a polar coordinate (angle, length). On a
// diagonal the length is `size` times sqrt(2). It changes smoothly with the angle, so
// noise in the angle needs no rounding.
#let point-on-leg(a, size) = (a, size / calc.max(calc.abs(calc.cos(a)), calc.abs(calc.sin(a))))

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

// The turnouts that are drawn: the four cases of the implementation manual. `gaps` are
// the angles between each leg and the next one, going around, in any rotation or
// mirrored. The short gaps of a turnout are its smallest gaps.
#let turnout-patterns = (
  // Slip
  (gaps: (45deg, 135deg, 45deg, 135deg)),
  // Three-way turnout
  (gaps: (45deg, 45deg, 135deg, 135deg)),
  // Simple turnout
  (gaps: (45deg, 135deg, 180deg)),
  // Symmetric turnout
  (gaps: (90deg, 135deg, 135deg)),
)

// The short gaps of the legs at `leg-angles`, if the gaps between the legs are
// `pattern-gaps`, the gaps of a pattern, and none if they are not. A short gap is
// given by the angles of the two legs on its sides, as a pair going counterclockwise.
#let short-gaps-in-pattern(leg-angles, pattern-gaps) = {
  // The angles of the legs in their order around the turnout, so that every leg is
  // followed by its neighbour. Only they are sorted: the gaps keep that order.
  let around = leg-angles.map(normalize-angle).sorted()
  let pattern-gaps = pattern-gaps.map(snap)
  let short = calc.min(..pattern-gaps)

  let short-gaps = ()

  // The gap from every leg to the next one around the turnout
  let gaps = for (index, leg) in around.enumerate() {
    let next = around.at(loop-index(index + 1, around))
    let gap = leg - next

    // The angle between the two legs, at most 180°
    while gap > 180deg { gap -= 360deg }
    while gap < -180deg { gap += 360deg }
    gap = snap(calc.abs(gap))

    if gap <= short {
      short-gaps.push((leg, next))
    }

    (gap,)
  }

  if same-cyclic-sequence(gaps, pattern-gaps) {
    return short-gaps
  }

  return none
}

// The short gaps of the legs at `leg-angles`, or none if the legs fit no pattern
#let short-gaps-for-legs(leg-angles) = {
  for pattern in turnout-patterns {
    if pattern.gaps.len() != leg-angles.len() {
      continue
    }

    let short-gaps = short-gaps-in-pattern(leg-angles, pattern.gaps)

    if short-gaps != none {
      return short-gaps
    }
  }

  none
}

// Tracks that are drawn later can add legs to a turnout, but never take one away. So
// the legs at `leg-angles` can still fit a pattern if they are some of the legs of the
// pattern, turned and maybe mirrored, however many of its legs are missing. Two legs
// at the same angle never can. `patterns` can be given to ask about other patterns.
#let could-still-match(leg-angles, patterns: turnout-patterns) = {
  let leg-angles = leg-angles.map(normalize-angle)

  if leg-angles.dedup().len() < leg-angles.len() {
    return false
  }

  for pattern in patterns {
    // The angles of the legs of the pattern, from a first leg at 0°
    let pattern-legs = pattern.gaps.fold((0deg,), (all, gap) => all + (all.last() + gap,)).slice(0, -1)

    // The pattern and its mirror image, turned so that each of its legs in turn lies
    // on the first leg
    for shape in (pattern-legs, pattern-legs.map(a => -a)) {
      for a in shape {
        let turned = shape.map(b => normalize-angle(b - a + leg-angles.first()))

        if leg-angles.all(leg => leg in turned) {
          return true
        }
      }
    }
  }

  false
}

// What to tell the user about a turnout whose legs fit no pattern
#let no-pattern-message(leg-angles) = {
  (
    "No turnout fits its legs at "
      + degrees(leg-angles.map(normalize-angle).sorted())
      + ".\nGoing around the turnout, the angles between neighbouring legs have to be one of these, starting at any leg and in either direction:\n"
      + turnout-patterns.map(pattern => "  " + degrees(pattern.gaps)).join("\n")
      + "\nA track that ends or starts at the turnout gives one leg, a track that runs through or bends at it gives two. Two tracks on top of each other count twice."
  )
}

#let draw-finished-turnouts(ctx) = {
  for (index, t) in ctx.trackschematics.turnouts.enumerate() {
    // Fewer legs than three is not a turnout (yet)
    if t.legs.len() < 3 {
      continue
    }

    // Look at every turnout once for the legs it has, not again after every later
    // track or turnout. It is looked at again when legs have been added since.
    if t.legs-checked == t.legs.len() {
      continue
    }

    let short-gaps = short-gaps-for-legs(t.legs)

    // A track that is drawn later can still add the missing leg
    if short-gaps == none and t.strict and not could-still-match(t.legs) {
      assert(false, message: element-to-string("turnout", t.center-raw, t.name) + no-pattern-message(t.legs))
    }

    // What the draw function gets, with the center as the origin: the legs ordered by
    // their angle, and every short gap as the pair of the legs on its two sides, the one
    // that comes first counterclockwise first.
    if short-gaps != none {
      cetz.draw.scope({
        cetz.draw.set-origin(t.center)
        (t.draw)((legs: t.legs.map(normalize-angle).sorted(), short-gaps: short-gaps), ..t.styles)
      })
    }

    cetz.draw.set-ctx(ctx => {
      ctx.trackschematics.turnouts.at(index).legs-checked = t.legs.len()
      ctx
    })
  }
}
