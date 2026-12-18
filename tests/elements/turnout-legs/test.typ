#import "/src/utils/turnouts.typ": completions, could-still-match, short-gaps-for-legs, no-pattern-message

// Which legs fit a turnout, and which can never fit. A turnout with strict: true
// only raises an error for legs that can never fit, because a track that is drawn
// later can still add a missing leg.

#let fits(leg-angles) = short-gaps-for-legs(leg-angles) != none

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

// However many legs are missing: legs that are some of the legs of a pattern, turned
// or mirrored, can still fit it, others never. Only two legs can miss two, because a
// turnout is looked at from three legs on, so these have two.
#assert(could-still-match((0deg, 45deg)))
#assert(could-still-match((90deg, 315deg)))
#assert(not could-still-match((0deg, 10deg)))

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
    assert.eq(short-gaps-for-legs(order), short-gaps, message: repr(order))
  }
}

// The same, with the angles a little off, and those from 180° up given below 0°
#for (legs, short-gaps) in turnouts {
  let off-grid = legs.map(leg => (if leg >= 180deg { leg - 360deg } else { leg }) + 0.00001deg)

  for order in permutations(off-grid) {
    assert.eq(short-gaps-for-legs(order), short-gaps, message: repr(order))
  }
}

// Legs that fit no turnout in any order: a right-angled T, two tracks on top of each other,
// and four legs next to each other
#for legs in ((0deg, 90deg, 180deg), (0deg, 0deg, 180deg), (0deg, 45deg, 90deg), (0deg, 45deg, 90deg, 135deg)) {
  for order in permutations(legs) {
    assert(not fits(order), message: repr(order))
  }
}

// Legs that are some of the legs of a pattern can still fit it, however many of its legs
// are missing: in every order, a little off, with the angles from 180° up given below 0°,
// and as the pattern or as its mirror image. A leg turned by 10° fits nothing with another
// leg. `patterns` are the patterns that count, those of the package unless given.
#let subsets(items) = range(1, calc.pow(2, items.len())).map(mask => (
  items.enumerate().filter(((i, _)) => calc.rem(calc.quo(mask, calc.pow(2, i)), 2) == 1).map(((_, item)) => item)
))

#let check-missing-legs(legs, ..patterns) = {
  for some in subsets(legs) {
    for order in (some, some.rev()) {
      assert(could-still-match(order, ..patterns), message: repr(order))

      let off-grid = order.map(leg => (if leg >= 180deg { leg - 360deg } else { leg }) + 0.00001deg)
      assert(could-still-match(off-grid, ..patterns), message: repr(off-grid))
    }

    if some.len() > 1 {
      let turned = (some.first() + 10deg,) + some.slice(1)
      assert(not could-still-match(turned, ..patterns), message: repr(turned))
    }
  }
}

#for (legs, _) in turnouts {
  check-missing-legs(legs)
}

// Patterns that the package has not got: a simple turnout alone, whose mirror image is not
// the pattern turned, and six legs 60° apart, which miss up to five
#let simple = (patterns: ((gaps: (45deg, 135deg, 180deg)),))
#check-missing-legs((90deg, 135deg, 270deg), ..simple)
#check-missing-legs((90deg, 45deg, 270deg), ..simple)
#assert(not could-still-match((0deg, 90deg, 180deg), ..simple))

#let six = (patterns: ((gaps: (60deg,) * 6),))
#check-missing-legs((15deg, 75deg, 135deg, 195deg, 255deg, 315deg), ..six)
#assert(not could-still-match((0deg, 45deg), ..six))
#assert(not could-still-match((0deg, 60deg, 120deg, 180deg, 240deg, 300deg, 0deg), ..six))

// The turnouts that some legs can still become, each as all its legs from 0° up. A simple
// turnout can still become a three-way turnout or a slip, a slip only itself.
#let completions-of(legs, ..patterns) = completions(legs, ..patterns).map(all => all.sorted()).dedup().sorted()

#assert.eq(completions-of((0deg, 45deg, 180deg)), ((0deg, 45deg, 180deg), (0deg, 45deg, 180deg, 225deg), (0deg, 45deg, 180deg, 315deg)))
#assert.eq(completions-of((45deg, 180deg, 315deg)), ((0deg, 45deg, 180deg, 315deg), (45deg, 180deg, 315deg)))
#assert.eq(completions-of((0deg, 45deg, 180deg, 225deg)), ((0deg, 45deg, 180deg, 225deg),))

// Turned, mirrored and given in another order
#assert.eq(completions-of((270deg, 90deg, 135deg)), ((45deg, 90deg, 135deg, 270deg), (90deg, 135deg, 270deg), (90deg, 135deg, 270deg, 315deg)))
#assert.eq(completions-of((0deg, 180deg, 315deg)), ((0deg, 45deg, 180deg, 315deg), (0deg, 135deg, 180deg, 315deg), (0deg, 180deg, 315deg)))

// No turnout has them
#assert.eq(completions((0deg, 90deg, 180deg)), ())
#assert.eq(completions((0deg, 0deg, 180deg)), ())

// Every turnout that the legs of a turnout have some of, also two of its legs, can still
// become it, and every turnout that they can become has all of them
#for (legs, _) in turnouts {
  for some in subsets(legs) {
    let all = completions-of(some)
    assert(legs in all, message: repr(some))
    assert(all.all(turnout => some.all(leg => leg in turnout) and fits(turnout)), message: repr(some))
  }
}
