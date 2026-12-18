#import "/src/utils/init.typ": cetz, init, resolve-rounded, track-points-in-frame
#import "/src/utils/track.typ": is-decimal-short-form, is-whole-position, pos-on-track, track-id
#import "/src/utils/turnouts.typ": draw-finished-turnouts, is-preferred-tracks, link-track-to-turnouts, track-legs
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

  // Add the default styles of the type, keeping the styles that the user has set before
  cetz.draw.set-ctx(ctx => {
    let user-style = ctx.style.at(name, default: (:))
    let style = cetz.styles.resolve(default-styles, merge: user-style)

    if style != user-style {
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

// Positions on a track are anchors of the track, like the anchors of every CeTZ
// element, so they work for tracks in groups too: "track.2" and "group.track.2".
// In the short form a position is a whole number of steps of the grid along the
// track, also on diagonals. A dot separates the parts of a name, so a position with
// decimals needs the long form with a number: (name: "track", anchor: 1.5). Every
// other anchor is left to CeTZ.
//
// Every element can be placed on a position of a track this way, a signal for example.
#let track-anchors(original, name, pts, transform) = anchor => {
  // "track.2" gives the part after the name as an array of the parts between the
  // dots, so "track.1.5" is ("1", "5"). The long form gives the anchor as it is.
  let value = if type(anchor) != array or anchor.len() == 0 {
    anchor
  } else if anchor.len() == 1 {
    anchor.first()
  } else if anchor.all(part => type(part) == str) {
    anchor.join(".")
  } else {
    anchor
  }

  if is-decimal-short-form(value) {
    assert(
      false,
      message: "\"" + value + "\" is not a position on track \"" + name + "\". "
        + "In the short form a position is a whole number, because a dot separates the parts of a name. "
        + "For a position with decimals use the long form with a number: (name: \"" + name + "\", anchor: " + value
        + "), or (name: \"<group>\", anchor: (\"" + name + "\", " + value + ")) for a track in a group.",
    )
  }

  let position = if type(value) in (int, float, decimal) {
    value
  } else if is-whole-position(value) {
    float(value)
  } else {
    none
  }

  if position == none {
    return original(anchor)
  }

  // pts are in the frame of the track, an anchor is a point of the canvas
  cetz.util.apply-transform(transform, pos-on-track(pts, name, float(position)))
}

#let track-type(type-def, points, name: none, ..args) = {
  base-type(type-def)

  assert("name" in type-def.keys())
  assert("draw" in type-def.keys())

  assert(points.len() > 1, message: "track expects at least two points, got " + str(points.len()))

  cetz.draw.get-ctx(ctx => {
    let (ctx, ..pts) = resolve-rounded(ctx, ..points)
    let styles = resolve-styles(ctx, args.named(), type-def.name)

    cetz.draw.set-ctx(ctx => {
      let id = track-id(name, ctx.trackschematics.tracks.len())

      // Add the legs of the track to the turnouts that were placed before it
      ctx = link-track-to-turnouts(ctx, pts, id)

      // All tracks are kept by id, with the frame they were drawn in
      ctx.trackschematics.tracks.insert(id, (transform: ctx.transform, pts: pts))

      ctx
    })

    cetz.draw.get-ctx(ctx => draw-finished-turnouts(ctx))

    (type-def.draw)(pts, ..styles)

    // Positions on the track are anchors of the track
    if name != none {
      cetz.draw.set-ctx(ctx => {
        ctx.nodes.at(name).anchors = track-anchors(ctx.nodes.at(name).anchors, name, pts, ctx.transform)
        ctx
      })
    }
  })
}

#let turnout-type(type-def, point, name: none, strict: true, preferred: auto, ..args) = {
  base-type(type-def)

  assert("draw" in type-def.keys())
  assert(
    is-preferred-tracks(preferred),
    message: element-to-string("turnout", point, name)
      + "The parameter preferred has to be auto, the name of a track or a list of names, got "
      + repr(preferred),
  )

  cetz.draw.get-ctx(ctx => {
    let center-raw = point
    let (ctx, center) = resolve-rounded(ctx, center-raw)
    let styles = resolve-styles(ctx, args.named(), type-def.name)

    assert(
      ctx.trackschematics.turnouts.find(t => t.center == center) == none,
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

    let legs = ()

    // Loop over all tracks to check if turnout is on existing track
    for (id, track) in ctx.trackschematics.tracks {
      legs += track-legs(center, track-points-in-frame(track, ctx.transform), id)
    }

    // Save turnout so that it can be drawn when its legs are known
    cetz.draw.set-ctx(ctx => {
      ctx.trackschematics.turnouts.push(
        (
          center: center,
          styles: styles,
          legs: legs,
          legs-checked: 0,
          strict: strict,
          center-raw: center-raw,
          name: name,
          draw: type-def.draw,
          // Only a turnout that has preferred tracks keeps them: a field in every turnout
          // makes a plan with many turnouts compile slower
          ..if preferred != auto { (preferred: if type(preferred) == str { (preferred,) } else { preferred }) },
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
    let (ctx, point) = resolve-rounded(ctx, point)
    let styles = resolve-styles(ctx, args.named(), type-def.name)

    let dir
    for track in ctx.trackschematics.tracks.values() {
      let pts = track-points-in-frame(track, ctx.transform)

      if pts.at(0) == point {
        dir = cetz.vector.angle2(pts.at(1), point)
        break
      }

      if pts.at(-1) == point {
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
