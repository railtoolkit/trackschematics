#import "/src/utils/turnouts.typ": is-preferred-tracks, normalize-angle, roles-of-short-gaps, short-gaps-for-legs

// The parameter preferred of a turnout names the tracks whose legs are the preferred
// ones. A short gap with exactly one leg of them has that leg as the preferred one, any
// other short gap has the roles from the rule.

// What preferred can be
#assert(is-preferred-tracks(auto))
#assert(is-preferred-tracks("tr-1"))
#assert(is-preferred-tracks(("tr-1",)))
#assert(is-preferred-tracks(("tr-1", "tr-2")))
#for wrong in (none, 45deg, 1, true, (), ("tr-1", 2), (name: "tr-1"), ((),)) {
  assert(not is-preferred-tracks(wrong), message: repr(wrong))
}

// The legs of a turnout, from (angle in degrees, track) in the order of drawing
#let legs-of(specs, turn: 0) = {
  let angles = specs.map(((degrees, _)) => normalize-angle((degrees + turn) * 1deg))

  specs.zip(angles).map(((spec, angle)) => (
    angle: angle,
    track: spec.last(),
    through: normalize-angle(angle + 180deg) in angles,
  ))
}

#let roles-of(specs, preferred, turn: 0) = {
  let legs = legs-of(specs, turn: turn)
  roles-of-short-gaps(legs, short-gaps-for-legs(legs.map(leg => leg.angle)), preferred: preferred)
}

#let simple = ((180, "tr-1"), (0, "tr-1"), (45, "tr-2"))
#let symmetric = ((180, "tr-1"), (45, "tr-2"), (315, "tr-3"))
#let three-way = ((180, "tr-1"), (0, "tr-1"), (45, "tr-2"), (315, "tr-3"))
#let slip = ((180, "tr-1"), (0, "tr-1"), (225, "tr-2"), (45, "tr-2"))

// The roles of the short gaps as (preferred, alternative) in degrees
#let gap(preferred, alternative) = (
  preferred: normalize-angle(preferred * 1deg),
  alternative: normalize-angle(alternative * 1deg),
)

// Without preferred the rule decides. A simple turnout has the through leg as the preferred
// one, in a symmetric turnout and a slip it is the leg that was drawn first.
#assert.eq(roles-of(simple, auto), (gap(0, 45),))
#assert.eq(roles-of(symmetric, auto), (gap(45, 315),))
#assert.eq(roles-of(three-way, auto), (gap(0, 45), gap(0, 315)))
#assert.eq(roles-of(slip, auto), (gap(0, 45), gap(180, 225)))

// The leg of a named track is the preferred one, also against the rule
#assert.eq(roles-of(simple, ("tr-1",)), roles-of(simple, auto))
#assert.eq(roles-of(simple, ("tr-2",)), (gap(45, 0),))
#assert.eq(roles-of(symmetric, ("tr-3",)), (gap(315, 45),))
#assert.eq(roles-of(slip, ("tr-2",)), (gap(45, 0), gap(225, 180)))
#assert.eq(roles-of(three-way, ("tr-2", "tr-3")), (gap(45, 0), gap(315, 0)))

// The through leg of a three-way turnout is preferred in both short gaps, so naming its track
// changes nothing
#assert.eq(roles-of(three-way, ("tr-1",)), roles-of(three-way, auto))

// A short gap with none of the named legs follows the rule, the other short gap the name.
// With tr-3 only, the through leg at 0° is the preferred leg at 45°, and the alternative
// leg at 315°. The other way round for tr-2.
#assert.eq(roles-of(three-way, ("tr-3",)), (gap(0, 45), gap(315, 0)))
#assert.eq(roles-of(three-way, ("tr-2",)), (gap(45, 0), gap(0, 315)))

// A short gap with both legs of the named tracks follows the rule as well. A symmetric
// turnout has no through leg, so the one that was drawn first is preferred.
#assert.eq(roles-of(symmetric, ("tr-2", "tr-3")), roles-of(symmetric, auto))
#assert.eq(roles-of(three-way, ("tr-1", "tr-2")), (gap(0, 45), gap(0, 315)))

// A name that no track has changes nothing, nor do tracks outside of the short gaps
#for specs in (simple, symmetric, three-way, slip) {
  assert.eq(roles-of(specs, ("tr-9",)), roles-of(specs, auto))
}

#assert.eq(roles-of(symmetric, ("tr-1",)), roles-of(symmetric, auto))

// Turned, the short gaps come in their order around from 0°
#assert.eq(roles-of(slip, ("tr-2",), turn: 90), (gap(135, 90), gap(315, 270)))
#assert.eq(roles-of(three-way, ("tr-3",), turn: 225), (gap(180, 225), gap(225, 270)))

// The track geometry decides before the order of drawing: the through leg is preferred,
// also if the diverging leg was drawn first. Only the names come before it.
#assert.eq(roles-of(simple.rev(), auto), (gap(0, 45),))
#assert.eq(roles-of(simple.rev(), ("tr-2",)), (gap(45, 0),))

// The rule takes the leg that was drawn first, so the order of drawing counts
#assert.eq(roles-of(symmetric.rev(), auto), (gap(315, 45),))
