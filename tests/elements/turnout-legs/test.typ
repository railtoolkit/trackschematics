#import "/src/utils/turnouts.typ": could-still-match, drawing-angles-for-legs, no-pattern-message

// Which legs fit a turnout, and which can never fit. A turnout with strict: true
// only raises an error for legs that can never fit, because a track that is drawn
// later can still add a missing leg.

#let fits(angles) = drawing-angles-for-legs(angles) != none

// A turnout and a crossing, also turned and with floating point noise
#assert(fits((0deg, 45deg, 180deg)))
#assert(fits((0deg, 45deg, 180deg, 225deg)))
#assert(fits((90deg, 135deg, 270deg)))
#assert(fits((0.000000001deg, 45deg, 180deg)))

// Three legs that fit nothing yet, but the fourth leg at 225° completes them
#assert(not fits((0deg, 45deg, 90deg)))
#assert(could-still-match((0deg, 45deg, 90deg)))
#assert(fits((0deg, 45deg, 90deg, 225deg)))

// Legs that can never fit: a right-angled T, two tracks on top of each other,
// four legs that fit no pattern, and five legs
#assert(not could-still-match((0deg, 90deg, 180deg)))
#assert(not could-still-match((0deg, 0deg, 180deg)))
#assert(not could-still-match((0deg, 45deg, 90deg, 135deg)))
#assert(not could-still-match((0deg, 45deg, 90deg, 180deg, 225deg)))

// The message names the legs from 0° up, and the angles that would fit
#let message = no-pattern-message((180deg, 0deg, 90deg))
#assert(message.contains("legs at 0°, 90°, 180°."))
#assert(message.contains("45°, 135°, 180°"))
#assert(message.contains("90°, 135°, 135°"))

// The legs come in the order in which their tracks are drawn. They are sorted by their
// direction, so that every leg is followed by its neighbour around the turnout, and the
// gaps between them keep that order. The slip and the three-way turnout have the same
// gaps, two of 45° and two of 135°: in the slip they take turns, in the three-way
// turnout the two of 45° are next to each other. Every order of the legs gives the same
// short gaps.
#let permutations(items) = if items.len() < 2 { (items,) } else {
  items.enumerate().map(((i, item)) => permutations(items.slice(0, i) + items.slice(i + 1)).map(rest => (item,) + rest)).join()
}

// The legs of every kind of turnout, also turned, mirrored and with its short gaps on both
// sides of 0°, and the short gaps that they give
#let turnouts = (
  // A simple turnout
  ((0deg, 45deg, 180deg), ((0deg, 45deg),)),
  ((90deg, 135deg, 270deg), ((90deg, 135deg),)),
  ((0deg, 180deg, 315deg), ((315deg, 0deg),)),
  // A symmetric turnout
  ((0deg, 90deg, 225deg), ((0deg, 90deg),)),
  ((45deg, 180deg, 315deg), ((315deg, 45deg),)),
  // A three-way turnout
  ((0deg, 45deg, 90deg, 225deg), ((0deg, 45deg), (45deg, 90deg))),
  ((0deg, 135deg, 180deg, 225deg), ((135deg, 180deg), (180deg, 225deg))),
  ((0deg, 45deg, 180deg, 315deg), ((0deg, 45deg), (315deg, 0deg))),
  // A slip
  ((0deg, 45deg, 180deg, 225deg), ((0deg, 45deg), (180deg, 225deg))),
  ((90deg, 135deg, 270deg, 315deg), ((90deg, 135deg), (270deg, 315deg))),
  ((0deg, 135deg, 180deg, 315deg), ((135deg, 180deg), (315deg, 0deg))),
)

// Every order of the legs gives the same short gaps
#for (legs, short-gaps) in turnouts {
  for order in permutations(legs) {
    assert.eq(drawing-angles-for-legs(order), short-gaps, message: repr(order))
  }
}

// The same, with the angles a little off, and those from 180° up given below 0°
#for (legs, short-gaps) in turnouts {
  let off-grid = legs.map(leg => (if leg >= 180deg { leg - 360deg } else { leg }) + 0.00001deg)

  for order in permutations(off-grid) {
    assert.eq(drawing-angles-for-legs(order), short-gaps, message: repr(order))
  }
}

// Legs that fit no turnout in any order: a right-angled T, two tracks on top of each other,
// and four legs next to each other
#for legs in ((0deg, 90deg, 180deg), (0deg, 0deg, 180deg), (0deg, 45deg, 90deg), (0deg, 45deg, 90deg, 135deg)) {
  for order in permutations(legs) {
    assert(not fits(order), message: repr(order))
  }
}
