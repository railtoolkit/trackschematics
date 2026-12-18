#import "/src/utils/init.typ": cetz
#import "/src/utils/track.typ": point-is-on-line, track-name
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

/// The legs that a track (given by its points and its id) contributes to a turnout at
/// `center`, each as `(angle, id)`. Looks at every segment, so a track that ends, bends
/// or passes straight through the turnout is counted correctly: it gives one leg or
/// two. A leg is a pair and not a dictionary, because dictionaries in the context make
/// a plan with 240 turnouts compile 7.5 % slower.
#let track-legs(center, pts, id) = {
  let legs = ()

  for index in range(0, pts.len() - 1) {
    let (p1, p2) = (pts.at(index), pts.at(index + 1))

    if point-is-on-line(center, p1, p2) {
      if center != p1 {
        legs.push((cetz.vector.angle2(center, p1), id))
      }

      if center != p2 {
        legs.push((cetz.vector.angle2(center, p2), id))
      }
    }
  }

  legs
}

/// Adds the legs of a new track with the id `id` to the turnouts that have been placed
/// before it.
#let link-track-to-turnouts(ctx, pts, id) = {
  for (index, t) in ctx.trackschematics.turnouts.enumerate() {
    let legs = track-legs(t.center, pts, id)

    if legs.len() > 0 {
      ctx.trackschematics.turnouts.at(index).legs += legs
    }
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

// The turnouts that are drawn: the four sequences of gaps of the implementation manual.
// `gaps` are the angles between each leg and the next one, going around. A turnout
// matches in any rotation, and mirrored.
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
// the legs at `leg-angles` can still become every turnout that has all of them,
// however many legs are missing. Gives the angles of all the legs of each such turnout,
// that is of a pattern, turned and maybe mirrored. Two legs at the same angle never fit
// a turnout. `patterns` can be given to ask about other patterns.
#let completions(leg-angles, patterns: turnout-patterns) = {
  let leg-angles = leg-angles.map(normalize-angle)

  if leg-angles.dedup().len() < leg-angles.len() {
    return ()
  }

  let turnouts = ()

  for pattern in patterns {
    // The angles of the legs of the pattern, from a first leg at 0°
    let pattern-legs = pattern.gaps.fold((0deg,), (all, gap) => all + (all.last() + gap,)).slice(0, -1)

    // The pattern and its mirror image, turned so that each of its legs in turn lies
    // on the first leg
    for shape in (pattern-legs, pattern-legs.map(a => -a)) {
      for a in shape {
        let turned = shape.map(b => normalize-angle(b - a + leg-angles.first()))

        if leg-angles.all(leg => leg in turned) {
          turnouts.push(turned)
        }
      }
    }
  }

  turnouts
}

// Whether the legs at `leg-angles` can still fit a pattern, see `completions`
#let could-still-match(leg-angles, patterns: turnout-patterns) = {
  completions(leg-angles, patterns: patterns).len() > 0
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

// Whether `preferred`, as given to turnout, is auto, the name of a track or a non-empty
// list of names
#let is-preferred-tracks(preferred) = (
  preferred == auto
    or type(preferred) == str
    or (type(preferred) == array and preferred.len() > 0 and preferred.all(name => type(name) == str))
)

// The angles of the legs of the short gap `gap` (a pair of angles, see
// short-gaps-for-legs) that belong to the preferred tracks, given by name. `legs` are
// dictionaries with `angle` and `track`.
#let preferred-legs(legs, gap, preferred) = {
  if preferred == auto {
    return ()
  }

  gap.filter(angle => legs.find(leg => leg.angle == angle).track in preferred)
}

// The roles of the two legs of every short gap (pairs of angles, see
// short-gaps-for-legs): `(preferred:, alternative:)` as angles. The first rule that
// decides gives the preferred leg:
//
// 1. the leg of the tracks named in `preferred`, if the short gap has exactly one,
// 2. the through leg, if the other leg is not one,
// 3. the leg that was drawn first, of two legs of one track the one towards its start.
//
// `legs` are dictionaries with `angle`, `track` and `through`, in the order in which
// they were drawn.
#let roles-of-short-gaps(legs, short-gaps, preferred: auto) = short-gaps.map(gap => {
  let (a1, a2) = gap
  let (first, second) = gap.map(a => legs.position(leg => leg.angle == a))
  let (through1, through2) = (legs.at(first).through, legs.at(second).through)
  let named = preferred-legs(legs, gap, preferred)

  let alternative = if named.len() == 1 {
    if named.first() == a1 { a2 } else { a1 }
  } else if through1 != through2 {
    if through1 { a2 } else { a1 }
  } else if first > second {
    a1
  } else {
    a2
  }

  (preferred: if alternative == a1 { a2 } else { a1 }, alternative: alternative)
})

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

    let angles = t.legs.map(leg => leg.first())
    let short-gaps = short-gaps-for-legs(angles)

    // A track that is drawn later can still add the missing leg
    if short-gaps == none and t.strict and not could-still-match(angles) {
      assert(false, message: element-to-string("turnout", t.center-raw, t.name) + no-pattern-message(angles))
    }

    // What the draw function gets, with the center as the origin: the legs ordered by
    // their angle as (angle:, track:, through:, role:), and every short gap as (legs:,
    // preferred:, alternative:), with its two legs, the one that comes first
    // counterclockwise first. track is the name of the track or none, through says
    // whether a leg lies opposite, and role is "alternative" for the alternative leg of
    // a short gap, "preferred" for any other leg of a short gap, and none for a leg in
    // no short gap.
    if short-gaps != none {
      let legs = t.legs.map(((angle, id)) => (angle: normalize-angle(angle), track: track-name(id)))
      let directions = legs.map(leg => leg.angle)
      legs = legs.map(leg => (..leg, through: normalize-angle(leg.angle + 180deg) in directions))

      // The roles need the legs in the order in which they were drawn
      let roles = roles-of-short-gaps(legs, short-gaps, preferred: t.at("preferred", default: auto))
      let role(angle) = if roles.any(gap => gap.alternative == angle) {
        "alternative"
      } else if roles.any(gap => gap.preferred == angle) {
        "preferred"
      }

      legs = legs.map(leg => (..leg, role: role(leg.angle))).sorted(key: leg => leg.angle)
      let leg-at(angle) = legs.find(leg => leg.angle == angle)

      cetz.draw.scope({
        cetz.draw.set-origin(t.center)
        (t.draw)(
          (
            legs: legs,
            short-gaps: short-gaps.zip(roles).map(((pair, gap)) => (
              legs: pair.map(leg-at),
              preferred: leg-at(gap.preferred),
              alternative: leg-at(gap.alternative),
            )),
          ),
          ..t.styles,
        )
      })
    }

    cetz.draw.set-ctx(ctx => {
      ctx.trackschematics.turnouts.at(index).legs-checked = t.legs.len()
      ctx
    })
  }
}
