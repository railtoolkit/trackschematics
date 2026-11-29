#import "/src/utils/init.typ": cetz, init, track-points-in-frame
#import "/src/utils/track.typ": point-eq
#import "/src/utils/turnouts.typ": draw-finished-turnouts, link-track-to-turnouts, track-ports
#import "/src/utils/error.typ": element-to-string
// Change style to named element
// Important so user can change default styles
#let set-style-to(style, name) = {
  if type(style) == arguments {
    style = style.named()
  }

  cetz.styles.resolve(style, merge: style.at(name))
}

#let base-type(type-def) = {
  init()

  assert("name" in type-def.keys())
  assert("default-styles" in type-def.keys())

  let (default-styles, name) = type-def

  // Add default styles for type if not added yet
  cetz.draw.set-ctx(ctx => {
    if name not in ctx.style {
      let style = default-styles

      // Respect previously set styles by the user
      if name in ctx.style {
        style = cetz.styles.resolve(style, merge: ctx.style.at(name))
      }

      // Add styles to ctx
      ctx.style = cetz.styles.merge(ctx.style, ((name): style))
    }

    ctx
  })
}

#let resolve-styles(ctx, styles, root) = {
  styles = cetz.styles.resolve(ctx.style, merge: styles, root: root)

  // If fill is not specified (none) default to stroke paint
  // This implicates that fill=none on global level is always ignored for trackschematics
  if "fill" in ctx.style.at(root) and ctx.style.at(root).fill == auto {
    if styles.fill == none and "paint" in ctx.style.stroke {
      styles.fill = ctx.style.stroke.paint
    }
  }

  styles
}

#let track-type(type-def, points, name: none, ..args) = {
  base-type(type-def)

  assert("name" in type-def.keys())
  assert("draw" in type-def.keys())

  assert(points.len() > 1, message: "track expects at least two points, got " + str(points.len()))

  cetz.draw.get-ctx(ctx => {
    let (ctx, ..pts) = cetz.coordinate.resolve(ctx, ..points)
    let styles = resolve-styles(ctx, args.named(), type-def.name)

    cetz.draw.set-ctx(ctx => {
      // If coordinate is an anchor referencencing a turnout add the track to the ports of the turnout
      ctx = link-track-to-turnouts(ctx, pts)

      // All tracks are kept by id, with the frame they were drawn in. Unnamed tracks
      // get an id with a dot, which CeTZ does not allow in a name.
      let id = if name == none { "unnamed." + str(ctx.trackschematics.tracks.len()) } else { name }
      ctx.trackschematics.tracks.insert(id, (transform: ctx.transform, pts: pts))

      ctx
    })

    cetz.draw.get-ctx(ctx => draw-finished-turnouts(ctx))

    (type-def.draw)(pts, ..styles)
  })
}

#let turnout-type(type-def, point, name: none, strict: false, ..args) = {
  base-type(type-def)

  assert("draw" in type-def.keys())

  cetz.draw.get-ctx(ctx => {
    let center-raw = point
    let (ctx, center) = cetz.coordinate.resolve(ctx, center-raw)
    let styles = resolve-styles(ctx, args.named(), type-def.name)

    assert(
      ctx.trackschematics.turnouts.find(t => point-eq(t.center, center)) == none,
      message: element-to-string("turnout", center-raw, name)
        + "A turnout was already placed at this position. Only one turnout per position is allowed.",
    )

    // Add anchor for turnout center
    if name != none {
      cetz.draw.anchor(name, center)
    } // Update previous position when having no anchor
    else {
      cetz.draw.set-ctx(ctx => {
        ctx.prev.insert("pt", center)
        ctx
      })
    }

    let ports = ()

    // Loop over all tracks to check if turnout is on existing track
    for track in ctx.trackschematics.tracks.values() {
      ports += track-ports(center, track-points-in-frame(track, ctx.transform))
    }

    // Save turnout so that it can be drawn when ports are filled
    cetz.draw.set-ctx(ctx => {
      ctx.trackschematics.turnouts.push(
        (
          center: center,
          styles: styles,
          ports: ports,
          checked: 0,
          strict: strict,
          raw: center-raw,
          name: name,
          draw: type-def.draw,
        ),
      )

      ctx
    })
  })
  cetz.draw.get-ctx(ctx => draw-finished-turnouts(ctx))
}

#let end-of-track-type(type-def, point, ..args) = {
  base-type(type-def)

  assert("draw" in type-def.keys())

  cetz.draw.get-ctx(ctx => {
    let (ctx, point) = cetz.coordinate.resolve(ctx, point)
    let styles = resolve-styles(ctx, args.named(), type-def.name)

    let dir
    for track in ctx.trackschematics.tracks.values() {
      let pts = track-points-in-frame(track, ctx.transform)

      if point-eq(pts.at(0), point) {
        dir = cetz.vector.angle2(pts.at(1), point)
        break
      }

      if point-eq(pts.at(-1), point) {
        dir = cetz.vector.angle2(pts.at(-2), point)
        break
      }
    }

    assert(dir != none, message: "Could not find track end or start.")

    cetz.draw.scope({
      cetz.draw.set-origin(point)
      cetz.draw.rotate(dir)
      (type-def.draw)(..styles)
    })
  })
}
