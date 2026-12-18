#import "/src/utils/track.typ": is-decimal-short-form, is-whole-position

// The text of an anchor of a track, the part after the name in "track.2" or
// "track.1.5": which texts are a position in the short form, and which are a number with
// decimals, which the short form cannot have.

// A whole number of steps: also negative, with leading zeros, and large
#for s in ("0", "2", "12", "007", "-1", "-0", "123456789012") {
  assert(is-whole-position(s), message: repr(s))
  assert(not is-decimal-short-form(s), message: repr(s))
}

// A number with decimals: also negative, with trailing zeros, and without a digit before
// the dot
#for s in ("1.5", ".5", "0.0", "10.25", "1.50", "-0.25", "-.5") {
  assert(is-decimal-short-form(s), message: repr(s))
  assert(not is-whole-position(s), message: repr(s))
}

// Only the digits 0 to 9 count, not the digits of other scripts, which float() cannot read:
// Arabic-Indic, fullwidth, and mixed with the digits 0 to 9
#for s in ("٢", "-٣", "１２", "٢.٥", "１.５", "1.٥", "２.5") {
  assert(not is-whole-position(s), message: repr(s))
  assert(not is-decimal-short-form(s), message: repr(s))
}

// Every other anchor is left to CeTZ: the names of its anchors, numbers that are not
// finished or are written in another way, a unit or a sign or a space or a line break
// next to a number, and an empty text
#for s in (
  "start", "end", "mid", "north-east", "a1", "1a", "1.", ".", "-", "-.", "--1", "+2", "1,5", "1e5", "1.5e3", "0x10",
  "1.5.2", "1..5", "..5", "2cm", " 2", "2 ", "2\n", "",
) {
  assert(not is-whole-position(s), message: repr(s))
  assert(not is-decimal-short-form(s), message: repr(s))
}

// Not a text: a position in the long form is a number, and CeTZ also has anchors that are
// arrays or dictionaries
#for value in (2, 1.5, -1, none, true, (), ("1", "5"), (name: "1")) {
  assert(not is-whole-position(value), message: repr(value))
  assert(not is-decimal-short-form(value), message: repr(value))
}
