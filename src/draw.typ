// What this file is for
//
// draw.typ holds the elements that the user draws, with their documentation, their
// parameters and their symbols. It is the place to add further symbols and aliases that
// refer to them.
//
// The draw function of an element only draws what it is given, together with the styles
// for it. The type in types.typ places and turns it. Finding out what to draw, matching
// and rounding angles, keeping track of the elements and other calculations are done in
// types.typ and utils/, not here. What stays here is how a symbol looks: its shape and
// its size.
//
// Documenting an element
//
// An element is a function with documentation for tidy in front of it and in front of
// each of its parameters: a one-line summary, a few sentences, an example and, for every
// parameter, a description and a type after the arrow. Lines that start with >>> are run
// in the example, but not shown. For a marker on a track:
//
//   /// Draws a marker on a track.
//   ///
//   /// The marker is a small circle at the given position.
//   ///
//   /// ```examplec
//   /// >>> cetz.canvas({
//   /// >>> import rts.draw: *
//   /// track((), (east: 3), name: "tr-1")
//   /// marker("tr-1.2")
//   /// >>> })
//   /// ```
//   #let marker(
//     /// Position on the track.
//     /// -> coordinate
//     point,
//
//     /// How to stroke the marker.
//     /// -> auto | stroke
//     stroke: auto,
//   ) = {
//     ...
//   }
//
// The manual builds without a description or a type, so look at the entry in the manual.
// Doc comments are Typst markup: text in angle brackets is a label and does not show.
//
// The manual is built from the documentation in this file with tidy. Documentation is
// written with three slashes, so this header uses two to stay out of it.

#import "/src/types.typ": cetz, end-of-track-type, set-style-to, track-type, turnout-type
#import "/src/utils/turnouts.typ": point-on-leg

/// Draws a buffer stop
///
/// The direction is inferred from the track.
/// Buffer stops must be drawn at the start or the end of a track.
///
/// ```examplec
/// >>> cetz.canvas({
/// >>> import rts.draw: *
/// track((), (east: 4), (north-east: 2), name: "tr-1")
/// buffer-stop(())
/// buffer-stop("tr-1.start")
/// >>> })
/// ```
///
/// Buffer stops can also be added directly to a track with the start and end parameter.
/// ```examplec
/// >>> cetz.canvas({
/// >>> import rts.draw: *
/// track(
///   (),  (east: 4), (north-east: 2),
///   start: buffer-stop,
///   end: buffer-stop,
///   name: "tr-1"
/// )
/// >>> })
/// ```
#let buffer-stop(
  /// Positional coordinate to draw the buffer stop.
  /// -> coordinate
  point,

  /// How to stroke the buffer stop. See #link("https://typst.app/docs/reference/visualize/line/#parameters-stroke")[Typst's line documentation] for more details.
  /// -> auto | none | length | color | gradient | stroke | tiling | dictionary
  stroke: auto,
) = {
  let type-def = (
    name: "buffer-stop",
    default-styles: (stroke: 1.25pt),
    draw: (..styles) => {
      let h = .25
      let w = .1

      cetz.draw.translate(x: -styles.named().stroke.thickness / 2)
      cetz.draw.line(
        (-w, -h / 2),
        (0, -h / 2),
        (0, h / 2),
        (-w, h / 2),
        ..styles,
      )
    },
  )

  end-of-track-type(type-def, point, stroke: stroke)
}

/// Draws a track
///
///
/// ```examplec
/// >>> cetz.canvas({
/// >>> import rts.draw: *
/// track((), (east: 3), (north-east: 2), (east: 4))
/// >>> })
/// ```
#let track(
  /// Positional two or more coordinates to draw tracks.
  /// -> coordinate
  ..points,

  /// Kind of track. Can be either `"main"` or `"secondary"`.
  ///
  /// ```examplec
  /// >>> cetz.canvas({
  /// >>> import rts.draw: *
  /// track((), (east: 7))
  /// >>> })
  /// ```
  ///
  /// ```examplec
  /// >>> cetz.canvas({
  /// >>> import rts.draw: *
  /// track((), (east: 7), kind: "secondary")
  /// >>> })
  /// ```
  ///
  /// -> str
  kind: "main",

  /// How to stroke the track. See #link("https://typst.app/docs/reference/visualize/line/#parameters-stroke")[Typst's line documentation] for more details.
  /// -> none | length | color | gradient | stroke | tiling | dictionary
  stroke: auto,

  /// Element at start of track e.g. `buffer-stop`
  ///```examplec
  /// >>> cetz.canvas({
  /// >>> import rts.draw: *
  /// track(
  ///   (),  (east: 2),
  ///   start: buffer-stop,
  ///   name: "tr-1"
  /// )
  /// >>> })
  /// ```
  /// Elements at the end of track are aliased:
  /// - "\]" #sym.arrow `buffer-stop`
  ///
  /// ```examplec
  /// >>> cetz.canvas({
  /// >>> import rts.draw: *
  /// track(
  ///   (),  (east: 2),
  ///   start: "]",
  ///   name: "tr-1"
  /// )
  /// >>> })
  /// ```
  ///
  /// -> none | function
  start: none,

  /// Element at end of track e.g. `buffer-stop`
  ///```examplec
  /// >>> cetz.canvas({
  /// >>> import rts.draw: *
  /// track(
  ///   (),  (east: 2),
  ///   end: buffer-stop,
  ///   name: "tr-1"
  /// )
  /// >>> })
  /// ```
  ///
  /// Aliases can also be used. See start attribute.
  ///
  /// -> none | function
  end: none,

  /// Anchor name.
  /// -> none | str
  name: none,
) = {
  let aliases = (
    "]": buffer-stop,
  )

  let type-def = (
    name: "track",
    default-styles: (stroke: 1pt, main: (stroke: 2pt)),
    draw: (pts, ..styles) => {
      if kind == "main" {
        styles = set-style-to(styles, "main")
      }

      cetz.draw.line(..pts, ..styles, name: name)

      if type(start) == function {
        (start)(pts.first())
      }

      if type(end) == function {
        (end)(pts.last())
      }

      if type(start) == str {
        assert(start in aliases, message: "Alias for start can not be found: " + start)
        (aliases.at(start))(pts.first())
      }

      if type(end) == str {
        assert(end in aliases, message: "Alias for end can not be found: " + end)
        (aliases.at(end))(pts.last())
      }
    },
  )

  track-type(type-def, points.pos(), stroke: stroke, name: name)
}


/// Draws a turnout.
///
/// Connecting tracks are automatically detected and a turnout is drawn as soon as the turnout is connected on all three sides.
/// The tracks at the turnout give its legs. A leg is the part of a track that leads away from the turnout:
/// a track that ends or starts at the turnout gives one leg, a track that runs through or bends at it gives two.
/// The tracks can be drawn before or after the turnout, in any order.
/// Two tracks on top of each other count twice.
/// The symbol is automatically placed in the correct orientation.
///
/// Turnouts are only drawn if the legs match one of these angle patterns:
///
/// - simple turnout: straight + 45° diverging branch
/// - symmetric turnout: two 45° diverging branches
/// - three-way turnout: straight + a 45° diverging branch on each side
/// - slip: two straight tracks crossing at 45°
///
/// ```examplec
/// >>> cetz.canvas({
/// >>> import rts.draw: *
/// track((), (east: 3), name: "tr-1")
/// turnout("tr-1.1")
/// track((), (north-east: 1), (east: 1))
///
/// track(
///   (4,0), (east:1), (north-east:1), (east:1),
///   name: "tr-2"
/// )
/// turnout("tr-2.1")
/// track((), (south-east: 1), (east:1))
/// >>> })
/// ```
///
/// #block(sticky: true)[Three way switches are supported]
///
/// ```examplec
/// >>> cetz.canvas({
/// >>> import rts.draw: *
/// track((), (east: 4), name: "tr-1")
/// turnout("tr-1.1", name: "to-1")
/// track("to-1", (south-east: 1), (east: 2))
/// track("to-1", (north-east: 1), (east: 2))
/// >>> })
/// ```
///
/// #block(sticky: true)[With four connections the switch converts to a slip switch]
///
/// ```examplec
/// >>> cetz.canvas({
/// >>> import rts.draw: *
/// track((), (east: 8), name: "tr-1")
/// track((0,-1), (east:1), (north-east: 2), (east: 5))
/// turnout("tr-1.2")
/// >>> })
/// ```
///
/// A turnout with fewer than three legs is not drawn and nothing says so.
/// A turnout with legs that match none of the patterns is an error, unless a track that is drawn later can still add the missing leg.
/// With `strict: false` it is left out without a message.
///
/// A turnout is drawn each time that its legs fit one of these patterns. One that is placed before its tracks
/// is drawn with the legs it has so far, and again when a later track adds a leg, so a three-way turnout may
/// first be drawn as a simple turnout. Tracks that are drawn later lie on top of it.
///
/// A turnout knows the tracks of its group and the tracks that were drawn before the group, but not the tracks of other groups.
/// A turnout outside of a group does not see the tracks in the group, so legs that come from them are missing.
///
#let turnout(
  /// Positional coordinate to draw the turnout.
  /// -> coordinate
  point,

  /// How to fill the turnout.
  /// -> auto | none | color | gradient | tiling
  fill: auto,

  /// How to stroke the turnout. See #link("https://typst.app/docs/reference/visualize/line/#parameters-stroke")[Typst's line documentation] for more details.
  /// -> auto | none | length | color | gradient | stroke | tiling | dictionary
  stroke: auto,

  /// Size of the triangle that marks the turnout: the length of its side on a horizontal track, in grid units.
  /// On a diagonal the side is longer by a factor of $sqrt(2)$, so that its end stays on the edge of a square around the turnout.
  ///
  /// ```examplec
  /// >>> cetz.canvas({
  /// >>> import rts.draw: *
  /// track((), (east: 3), name: "tr-1")
  /// turnout("tr-1.1", size: 0.8)
  /// track((), (north-east: 1), (east: 1))
  /// >>> })
  /// ```
  /// -> int | float
  size: 0.4,

  /// Anchor name.
  /// -> none | str
  name: none,

  /// Raise an error if the legs of the turnout fit no turnout that can be drawn.
  /// A turnout is only reported when no track that is drawn later can still add a
  /// missing leg. With `false` such a turnout is left out without a message.
  /// -> bool
  strict: true,

  /// The track or tracks whose legs are preferred, specified by name.
  /// Each pair of legs bounding a short gap has one preferred leg and one alternative leg. Symbols can use these roles to distinguish between the two legs.
  /// If exactly one leg belongs to a track named in `preferred`, that leg is preferred.
  /// Otherwise, the leg that continues straight through the turnout is preferred. If both or neither do, the leg belonging to the track drawn first is preferred.
  /// If `preferred` is omitted, these rules determine the preferred leg of each pair.
  /// See "Turnout symbol" in the implementation manual for the terminology.
  /// -> auto | str | array
  preferred: auto,
) = {
  assert(
    type(size) in (int, float) and size > 0,
    message: "The size of a turnout has to be a number greater than zero, got " + repr(size),
  )

  let type-def = (
    name: "turnout",
    default-styles: (fill: auto, stroke: none),
    // A triangle in every short gap, from the center to a point on each of its two legs
    draw: (turnout, ..styles) => {
      for gap in turnout.short-gaps {
        let (leg1, leg2) = gap.legs
        cetz.draw.line((0, 0), point-on-leg(leg1.angle, size), point-on-leg(leg2.angle, size), ..styles)
      }
    },
  )

  turnout-type(type-def, point, fill: fill, stroke: stroke, name: name, strict: strict, preferred: preferred)
}



