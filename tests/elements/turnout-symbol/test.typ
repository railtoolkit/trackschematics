#import "/src/utils/turnouts.typ": point-on-leg

// The point where a side of the triangle of a turnout ends is `size` away from the
// center on a horizontal track. On a diagonal it is farther by sqrt(2), so that it
// stays on the edge of the square around the turnout. Noise in the angle, which the
// coordinates of the tracks cause, must not change that.

#let close(a, b) = calc.abs(a - b) < 1e-9
#let size = 0.4
#let diagonal = size * calc.sqrt(2)

#for angle in (0deg, 90deg, 180deg, 270deg, -90deg, 450deg) {
  assert(close(point-on-leg(angle, size).at(1), size), message: repr(angle))
}

#for angle in (45deg, 135deg, 225deg, 315deg, -45deg, 405deg) {
  assert(close(point-on-leg(angle, size).at(1), diagonal), message: repr(angle))
}

// With floating point noise in the angle
#for angle in (90.00000000000001deg, 89.99999999999999deg, 45.00000000000001deg, 44.99999999999999deg, 270.00000000000006deg) {
  let expected = if calc.rem(calc.round(angle.deg()), 90) == 0 { size } else { diagonal }
  assert(close(point-on-leg(angle, size).at(1), expected), message: repr(angle))
}

// A polar coordinate: the angle and the length
#let (angle, length) = point-on-leg(45deg, size)
#assert(angle == 45deg and close(length, diagonal))
