#import "/src/utils/init.typ": cetz, point-digits

// The points are rounded, see point-digits, so they are compared with ==. Only whether a
// point is on a line needs a tolerance: a point on a line that is not horizontal,
// vertical or diagonal, (1, 1/3) on the line from (0, 0) to (3, 1) for example, is
// rounded off the line, and so are the ends of the line. Rounding moves each of them by
// up to half a unit of the last digit in x and in y, so the point can be up to √2 units
// away from the line.
#let line-tolerance = 2 * calc.pow(10.0, -point-digits)

#let point-is-on-line(currPoint, point1, point2) = {
  // https://stackoverflow.com/questions/11907947/how-to-check-if-a-point-lies-on-a-line-between-2-other-points

  let (cx, cy) = (currPoint.at(0), currPoint.at(1))
  let (x1, y1, x2, y2) = (point1.at(0), point1.at(1), point2.at(0), point2.at(1))

  // In the box of the segment. Rounding keeps the order of numbers, so a point of the
  // segment is in it, also rounded. This is cheap and comes first: most turnouts are
  // far from most segments.
  if cx < calc.min(x1, x2) or cx > calc.max(x1, x2) or cy < calc.min(y1, y2) or cy > calc.max(y1, y2) {
    return false
  }

  // On the line: cross / length of the segment is the distance of the point from it
  let (dxl, dyl) = (x2 - x1, y2 - y1)
  let cross = (cx - x1) * dyl - (cy - y1) * dxl

  calc.abs(cross) <= line-tolerance * calc.sqrt(dxl * dxl + dyl * dyl)
}

// The text of an anchor that is a position on a track in the short form, "track.2":
// a whole number of steps, also a negative one
#let is-whole-position(value) = type(value) == str and value.match(regex("^-?[0-9]+$")) != none

// The text of a short form anchor with decimals, "track.1.5". It is not a position,
// because a dot separates the parts of a name, and CeTZ would take it as a distance
// along the path, in units of length and not in steps. Such an anchor is rejected.
#let is-decimal-short-form(value) = type(value) == str and value.match(regex("^-?[0-9]*\.[0-9]+$")) != none

// The id of a track is its name. A track without a name gets "unnamed." and a number,
// which no name can look like: CeTZ does not allow a dot in a name.
#let track-id(name, number) = if name == none { "unnamed." + str(number) } else { name }

// The name of the track with the id `id`, none if the track has none
#let track-name(id) = if id.starts-with("unnamed.") { none } else { id }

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
    let diff = cetz.vector.sub(end, start)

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
    c = cetz.vector.lerp(start, end, (pos - start-pos) / length)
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
