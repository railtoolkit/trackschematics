#import "/src/utils/turnouts.typ": normalize-angle

// An angle is normalized to 0° up to, but not including, 360°, and rounded to 4 decimals.
// The same angle gives the same result however many times it goes around and whatever noise
// it has, so angles of legs can be compared with ==. This is what the legs of a turnout and
// the angles that are computed from them rely on.

#let same(found, expected, what) = assert(
  found == expected,
  message: what + " is " + str(found.deg()) + "°, not " + str(expected.deg()) + "°",
)

// The directions of the legs, also negative and going around more than once. 495° is 135°
// exactly, and not 135.00000000000003°.
#for k in range(-40, 61) {
  same(normalize-angle(k * 45deg), calc.rem-euclid(k, 8) * 45deg, repr(k * 45deg))
}

#same(normalize-angle(495deg), 135deg, "495°")
#same(normalize-angle(-45deg), 315deg, "-45°")
#same(normalize-angle(-720deg), 0deg, "-720°")

// The same angle after any number of turns, also an angle that has decimals
#for i in range(-500, 500) {
  let angle = i * 0.37deg

  for turns in (-3, -2, -1, 1, 2, 3) {
    same(normalize-angle(angle + turns * 360deg), normalize-angle(angle), repr(angle) + " plus " + str(turns) + " turns")
  }
}

#same(normalize-angle(753.3333deg), 33.3333deg, "753.3333°")
#same(normalize-angle(-326.6667deg), 33.3333deg, "-326.6667°")

// The result is an angle in the range, and normalizing it again changes nothing
#for i in range(-1500, 1500) {
  let result = normalize-angle(i * 0.37deg)

  assert(result >= 0deg and result < 360deg, message: repr(i * 0.37deg) + " gives " + repr(result))
  same(normalize-angle(result), result, "normalizing " + repr(result) + " again")
}

// Both ends of the range, with noise on either side of them: an angle just below 0° is 0°,
// not 360°, and an angle just below 360° is 0° too, but 359.9999° stays.
#for noise in (0deg, 1e-12deg, -1e-12deg, 0.00004deg, -0.00004deg) {
  for turns in (-1, 0, 1, 2) {
    same(normalize-angle(noise + turns * 360deg), 0deg, repr(noise) + " plus " + str(turns) + " turns")
  }
}

#same(normalize-angle(-0.0001deg), 359.9999deg, "-0.0001°")
#same(normalize-angle(359.9999deg), 359.9999deg, "359.9999°")
#same(normalize-angle(359.99996deg), 0deg, "359.99996°")

// Rounded to 4 decimals
#same(normalize-angle(33.33334deg), 33.3333deg, "33.33334°")
#same(normalize-angle(33.33336deg), 33.3334deg, "33.33336°")
#same(normalize-angle(33.33336deg + 360deg), 33.3334deg, "33.33336° plus a turn")
#assert(normalize-angle(33.3333deg) != normalize-angle(33.3334deg))
