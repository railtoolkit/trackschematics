#import "@preview/cetz:0.5.2"

// Points are rounded to this many digits after the decimal point, so that points that
// are the same compare equal with ==: floating point arithmetic can leave a difference
// in the last bits, for example after a point is turned from one frame into another.
#let point-digits = 6

#let round-point(point) = point.map(value => calc.round(value, digits: point-digits))

/// Like `cetz.coordinate.resolve`, but the points are rounded to `point-digits`.
#let resolve-rounded(ctx, ..coordinates) = {
  let (ctx, ..points) = cetz.coordinate.resolve(ctx, ..coordinates)

  (ctx, ..points.map(round-point))
}

// The points of a drawn element, in the frame that is active now. It takes the drawables
// and the transform, not the context and not cetz: passing the module to a function
// costs about 0.6 ms for every call.
#let drawables-to-points(drawables, transform) = {
  let points = drawables.fold((), (pts, d) => pts + cetz.path-util.bounds(d.segments))

  cetz.util.revert-transform(transform, ..points)
}

// Tracks are stored with the transform that was active when they were drawn,
// because translate, scale and rotate groups change the coordinate frame.
// Returns the points of such a track in the frame that is active now, rounded to
// `point-digits`.
#let track-points-in-frame(track, transform) = {
  if track.transform == transform {
    return track.pts
  }

  cetz.util.revert-transform(transform, ..cetz.util.apply-transform(track.transform, ..track.pts)).map(round-point)
}

#let init() = {
  cetz.draw.get-ctx(ctx => {
    if "trackschematics" in ctx {
      return
    }

    // Add trackschematics dict to context
    cetz.draw.set-ctx(ctx => {
      ctx.insert("trackschematics", (
        turnouts: (),
        tracks: (:),
      ))

      ctx
    })

    // Positions on a track, like "track.2", are not resolved here but by the anchors of
    // the track, see track-anchors
    cetz.draw.register-coordinate-resolver((ctx, c) => {
      // Shortcut for drawing in cardinal directions
      if (type(c) == dictionary and c.keys().len() == 1) {
        let key = c.keys().at(0)
        let v = c.values().at(0)

        if type(v) == int or type(v) == float {
          if key == "north" { c = (rel: (0, v)) }
          if key == "east" { c = (rel: (v, 0)) }
          if key == "south" { c = (rel: (0, -v)) }
          if key == "west" { c = (rel: (-v, 0)) }
          if key == "north-east" { c = (rel: (v, v)) }
          if key == "south-east" { c = (rel: (v, -v)) }
          if key == "south-west" { c = (rel: (-v, -v)) }
          if key == "north-west" { c = (rel: (-v, v)) }
        }

        if type(v) == str {
          let resolved
          let prev = ctx.prev.pt
          let dir = {
            if key == "north" { (0, 1) }
            if key == "east" { (1, 0) }
            if key == "south" { (0, -1) }
            if key == "west" { (-1, 0) }
            if key == "north-east" { (1, 1) }
            if key == "south-east" { (1, -1) }
            if key == "south-west" { (-1, -1) }
            if key == "north-west" { (-1, 1) }
          }

          let points = drawables-to-points(ctx.nodes.at(v).drawables, ctx.transform)
          let intersection-len = float.inf
          for index in range(0, points.len() - 1) {
            let point1 = points.at(index)
            let point2 = points.at(index + 1)
            let point3 = prev
            let point4 = cetz.vector.add(prev, dir)

            let intersection = cetz.intersection.line-line(
              point1,
              point2,
              point3,
              point4,
              ray: true,
            )

            if intersection == none {
              continue
            }

            // Direction is respected
            if dir.at(0) != 0 {
              let diff = intersection.at(0) - point3.at(0)
              if diff == 0 {
                continue
              }
              if diff / calc.abs(diff) != dir.at(0) {
                continue
              }
            } else {
              let diff = intersection.at(1) - point3.at(1)
              if diff == 0 {
                continue
              }
              if diff / calc.abs(diff) != dir.at(1) {
                continue
              }
            }

            if (
              cetz.intersection.line-line(
                point1,
                point2,
                point3,
                intersection,
              )
                != none
            ) {
              let len = cetz.vector.dist(point3, intersection)
              if (len < intersection-len) {
                intersection-len = len
                resolved = intersection
              }
            }
          }

          assert(resolved != none, message: "Could not find intersection with " + v + " in direction " + key)

          c = resolved
        }
      }

      c
    })
  })
}
