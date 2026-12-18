#import "/src/utils/init.typ": round-point
#import "/src/utils/track.typ": point-is-on-line

// The package rounds every point that it gets from CeTZ and compares points with ==.
// Only whether a point is on a line keeps a tolerance: a point on a line that is not on
// the 45° grid is rounded off the line, and so are the ends of the line.

// Position 1 of a track from (0, 0) to (3, 1) is (1, 1/3), rounded (1, 0.333333)
#let (start, end) = ((0, 0, 0), (3, 1, 0))
#let point = round-point((1, 1 / 3, 0))
#assert(point == (1, 0.333333, 0))
#assert(point-is-on-line(point, start, end))

// The point of a line at a fraction of its length, rounded: 0 is the start and 1 the end
#let along(from, to, fraction) = round-point((
  from.at(0) + (to.at(0) - from.at(0)) * fraction,
  from.at(1) + (to.at(1) - from.at(1)) * fraction,
  0,
))

#let turn(point, angle) = (
  point.at(0) * calc.cos(angle) - point.at(1) * calc.sin(angle),
  point.at(0) * calc.sin(angle) + point.at(1) * calc.cos(angle),
)

// The worst case of rounding: the ends and the point move in the way that puts the point
// 1.26 units of the last digit off the line, more than one unit
#let (worst-start, worst-end) = ((-2.80000049, 2.60000049), (-0.10000098, 5.30000098))
#assert(point-is-on-line(
  along(worst-start, worst-end, 1 / 9),
  round-point((..worst-start, 0)),
  round-point((..worst-end, 0)),
))

// Lines that are not horizontal, vertical or diagonal, in every direction, reversed, along
// the axes and the diagonal, and far from the origin
#let lines = (
  ((0, 0), (3, 1)),
  ((0, 0), (7, 1)),
  ((0, 0), (3, 2)),
  ((2, 3), (13, 7)),
  ((0, 0), (-3, 1)),
  ((0, 0), (1, 3)),
  ((5, 5), (2, 4)),
  ((0, 0), (-3, -2)),
  ((0, 0), (4, 0)),
  ((0, 0), (0, 4)),
  ((0, 0), (4, 4)),
  ((100, 100), (103, 101)),
  ((-250.5, 40.25), (-247.5, 41.25)),
)

// Every line, also turned: its points are on it, and points beside it or beyond its ends are
// not, whichever end is the start
#for (from, to) in lines {
  for angle in (0deg, 30deg, 17deg, 90deg, 225deg) {
    let (a, b) = (from, to).map(p => turn(p, angle))
    let (ra, rb) = (a, b).map(p => round-point((..p, 0)))
    let length = calc.sqrt(calc.pow(b.at(0) - a.at(0), 2) + calc.pow(b.at(1) - a.at(1), 2))
    // A unit vector at right angles to the line
    let normal = (-(b.at(1) - a.at(1)) / length, (b.at(0) - a.at(0)) / length)

    for (s, e) in ((ra, rb), (rb, ra)) {
      for fraction in (0, 1 / 9, 1 / 3, 1 / 2, 2 / 3, 8 / 9, 1) {
        let p = along(a, b, fraction)
        assert(point-is-on-line(p, s, e), message: repr((p, s, e)))

        // Beside the line, by far more than the rounding
        for side in (1e-4, -1e-4, 1e-5) {
          let beside = round-point((p.at(0) + normal.at(0) * side, p.at(1) + normal.at(1) * side, 0))
          assert(not point-is-on-line(beside, s, e), message: repr((beside, s, e)))
        }
      }

      // Beyond an end, on the line, by 1e-4 and by a tenth of its length
      for fraction in (-1e-4 / length, -0.1, 1 + 1e-4 / length, 1.1) {
        let p = along(a, b, fraction)
        assert(not point-is-on-line(p, s, e), message: repr((p, s, e)))
      }
    }
  }
}
