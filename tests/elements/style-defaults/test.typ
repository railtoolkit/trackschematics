#import "/src/lib.typ" as railtoolkit-trackschematics
#import "/tests/util.typ": cetz

// The default styles of an element are added to the styles that the user has set for it
// before its first use: what the user has set stays, what is missing is added, at every
// depth. The styles are the same when the element is used again.

#let thickness(stroke) = stroke.at("thickness", default: none)
#let paint(stroke) = stroke.at("paint", default: none)

// Sets the styles `user` (or none), draws the element twice and checks its styles with `check`
#let check-styles(name, user, check) = cetz.canvas({
  import cetz.draw: *
  import railtoolkit-trackschematics.draw: *

  // The element number `i`, drawn above the one before
  let elements = (
    track: i => track((0, i), (east: 4)),
    turnout: i => {
      track((0, i), (east: 4), name: "tr-" + str(i))
      turnout("tr-" + str(i) + ".2")
    },
    buffer-stop: i => {
      track((0, i), (east: 4))
      buffer-stop((4, i))
    },
  )

  if user != none {
    set-style(..user)
  }

  for i in range(2) {
    (elements.at(name))(i)
    get-ctx(ctx => check(ctx.style.at(name)))
  }
})

// Defaults of track: stroke 1pt, and main tracks stroke 2pt
#check-styles("track", none, s => {
  assert.eq(thickness(s.stroke), 1pt)
  assert.eq(thickness(s.main.stroke), 2pt)
})

// Some of the keys: the others are added
#check-styles("track", (track: (stroke: red)), s => {
  assert.eq(paint(s.stroke), red)
  assert.eq(thickness(s.stroke), 1pt)
  assert.eq(thickness(s.main.stroke), 2pt)
})

// All of the keys, with part of their values: the rest of the values is added
#check-styles("track", (track: (stroke: red, main: (stroke: blue))), s => {
  assert.eq(paint(s.stroke), red)
  assert.eq(thickness(s.stroke), 1pt)
  assert.eq(paint(s.main.stroke), blue)
  assert.eq(thickness(s.main.stroke), 2pt)
})

// A key below another key that is not set at all
#check-styles("track", (track: (main: (dash: "dashed"))), s => {
  assert.eq(s.main.dash, "dashed")
  assert.eq(thickness(s.stroke), 1pt)
  assert.eq(thickness(s.main.stroke), 2pt)
})

// A value of the user wins over the default, also if the default is a different kind of value
#check-styles("track", (track: (stroke: 3pt, main: (stroke: 5pt))), s => {
  assert.eq(thickness(s.stroke), 3pt)
  assert.eq(thickness(s.main.stroke), 5pt)
})

// Defaults of turnout: filled like the stroke of the plan (auto), no stroke
#check-styles("turnout", none, s => {
  assert.eq(s.fill, auto)
  assert.eq(s.stroke, none)
})

#check-styles("turnout", (turnout: (fill: red)), s => {
  assert.eq(s.fill, red)
  assert.eq(s.stroke, none)
})

#check-styles("turnout", (turnout: (stroke: blue)), s => {
  assert.eq(s.fill, auto)
  assert.eq(paint(s.stroke), blue)
})

#check-styles("turnout", (turnout: (fill: red, stroke: blue)), s => {
  assert.eq(s.fill, red)
  assert.eq(paint(s.stroke), blue)
})

// Defaults of buffer-stop: stroke 1.25pt
#check-styles("buffer-stop", none, s => assert.eq(thickness(s.stroke), 1.25pt))

#check-styles("buffer-stop", (buffer-stop: (stroke: red)), s => {
  assert.eq(paint(s.stroke), red)
  assert.eq(thickness(s.stroke), 1.25pt)
})

// The styles of one element do not change another one: a track gets its defaults whatever is set
// for the turnout that is drawn with it
#cetz.canvas({
  import cetz.draw: *
  import railtoolkit-trackschematics.draw: *

  set-style(turnout: (fill: red))
  track((0, 0), (east: 4), name: "tr")
  turnout("tr.2")

  get-ctx(ctx => {
    assert.eq(thickness(ctx.style.track.stroke), 1pt)
    assert.eq(ctx.style.turnout.fill, red)
  })
})
