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
