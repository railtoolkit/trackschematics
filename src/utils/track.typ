// Coordinates are compared with a tolerance. Positions on tracks are computed
// with floating point arithmetic, so points that should be equal can differ in
// the last bits.
#let eps = 1e-6

// Written out instead of zip, all and a closure: this is called for every turnout
// and every segment of every track, so it is the hottest function of the package.
#let point-eq(a, b) = (
  calc.abs(a.at(0) - b.at(0)) <= eps
    and calc.abs(a.at(1) - b.at(1)) <= eps
    and calc.abs(a.at(2, default: 0) - b.at(2, default: 0)) <= eps
)

// A point that is farther than this outside the bounding box of a segment is not
// on it. The margin is larger than the tolerance of the exact test below (a point
// can be off a diagonal segment by up to 2.5 * eps), so the box never rejects a
// point that the exact test would accept.
#let box-margin = 3 * eps

#let point-is-on-line(currPoint, point1, point2) = {
  // https://stackoverflow.com/questions/11907947/how-to-check-if-a-point-lies-on-a-line-between-2-other-points

  // Cheap rejection first: most turnouts are far from most segments
  let (cx, cy) = (currPoint.at(0), currPoint.at(1))
  let (x1, y1, x2, y2) = (point1.at(0), point1.at(1), point2.at(0), point2.at(1))

  if (
    cx < calc.min(x1, x2) - box-margin
      or cx > calc.max(x1, x2) + box-margin
      or cy < calc.min(y1, y2) - box-margin
      or cy > calc.max(y1, y2) + box-margin
  ) {
    return false
  }

  if point-eq(currPoint, point1) or point-eq(currPoint, point2) {
    return true
  }

  let dxc = currPoint.at(0) - point1.at(0)
  let dyc = currPoint.at(1) - point1.at(1)

  let dxl = point2.at(0) - point1.at(0)
  let dyl = point2.at(1) - point1.at(1)

  // cross / length of the segment is the distance of the point from the line
  let cross = dxc * dyl - dyc * dxl
  if calc.abs(cross) > eps * calc.sqrt(dxl * dxl + dyl * dyl) {
    return false
  }

  if (calc.abs(dxl) >= calc.abs(dyl)) {
    if dxl > 0 {
      return point1.at(0) - eps <= currPoint.at(0) and currPoint.at(0) <= point2.at(0) + eps
    } else {
      return point2.at(0) - eps <= currPoint.at(0) and currPoint.at(0) <= point1.at(0) + eps
    }
  } else {
    if dyl > 0 {
      return point1.at(1) - eps <= currPoint.at(1) and currPoint.at(1) <= point2.at(1) + eps
    } else {
      return point2.at(1) - eps <= currPoint.at(1) and currPoint.at(1) <= point1.at(1) + eps
    }
  }
}

// The text of an anchor that is a position on a track in the short form, "track.2":
// a whole number of steps, also a negative one
#let is-whole-position(value) = type(value) == str and value.match(regex("^-?\d+$")) != none

// The text of a short form anchor with decimals, "track.1.5". It is not a position,
// because a dot separates the parts of a name, and CeTZ would take it as a distance
// along the path, in units of length and not in steps. Such an anchor is rejected.
#let is-decimal-short-form(value) = type(value) == str and value.match(regex("^-?\d*\.\d+$")) != none

/// Position `pos` on the track `name`, which is given by its points.
/// Takes the points instead of the context, so the caller decides where they come from.
#let pos-on-track(points, name, pos) = {
  let c

  assert(
    pos >= 0,
    message: "There is no position \"" + str(pos) + "\" on track \"" + name + "\". \n" + "Select a positive position.",
  )

  let length-sum = 0
  for (index, start) in points.slice(0, -1).enumerate() {
    let end = points.at(index + 1)
    let diff = end.zip(start).map(((e, s)) => e - s)

    let length = {
      if diff.at(0) != 0 {
        calc.abs(diff.at(0))
      } else {
        calc.abs(diff.at(1))
      }
    }

    length-sum += length

    if pos > length-sum {
      continue
    }
    
    let start-pos = length-sum - length
    let factor = (pos - start-pos) / length

    c = start.zip(diff).map(((s, d)) => s + d * factor)
    break
  }

  assert(
    c != none,
    message: "There is no position \""
      + str(pos)
      + "\" on track \""
      + name
      + "\" with a length of "
      + str(length-sum)
      + ". \n"
      + "Select a position between 0 and "
      + str(length-sum)
      + ".",
  )
  c
}
