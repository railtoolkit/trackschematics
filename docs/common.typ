#import "@preview/tidy:0.4.3"
#import "@preview/cetz:0.5.2"

#import "/src/lib.typ" as railtoolkit-trackschematics

// What the manual and the implementation manual have in common

#let package = toml("/typst.toml").package

// The settings of a document: its metadata, the footer, the numbering of the headings
// and the look of the headings and of the terms. Use it as `#show: setup.with(title: [...])`.
#let setup(title: none, body) = {
  set document(
    title: title,
    author: package.authors,
    description: package.description,
    keywords: package.keywords,
  )

  // The footer has the name and version of the package and the page number, except on the title page
  set page(footer: context {
    if counter(page).get().first() > 1 {
      set text(size: 0.85em, fill: luma(100))
      grid(
        columns: (1fr, auto),
        [#package.name #package.version], counter(page).display(),
      )
    }
  })

  // Chapters and sections are numbered. Deeper headings, such as the parameters of an element,
  // and headings left out of the table of contents, such as its title, are not.
  show heading.where(level: 1, outlined: true): set heading(numbering: "1.1")
  show heading.where(level: 2, outlined: true): set heading(numbering: "1.1")

  // Every chapter starts on a new page. The title of the table of contents is not a chapter.
  show heading.where(level: 1, outlined: true): it => {
    pagebreak(weak: true)
    it
  }

  // In a definition list, the description follows its term after a space, and its further
  // lines are indented
  set terms(separator: [ ], hanging-indent: 1.2em)

  // Typst sets the term of a definition list as strong. Here it gets a light box like the
  // types of the elements instead, so that it does not look like a heading.
  show terms: it => {
    show strong: term => box(fill: luma(235), inset: (x: 3pt), outset: (y: 3pt), radius: 2pt, term.body)
    it
  }

  body
}

#let wrap-code(code) = {
  let c = (">>> cetz.canvas({ import railtoolkit-trackschematics.draw: *; import cetz.draw: *\n", code, "\n>>> })")
  c.fold(raw(""), (acc, code) => if type(code) == str { raw(acc.text + code) } else { raw(acc.text + code.text) })
}

// An example does not break across pages
#let example(code) = block(breakable: false, tidy.show-example.show-example(
  wrap-code(code),
  scope: (
    cetz: cetz,
    railtoolkit-trackschematics: railtoolkit-trackschematics,
  ),
  mode: "code",
  code-block: block.with(radius: 3pt, stroke: .5pt + luma(200)),
  preview-block: block.with(radius: 3pt, fill: rgb("#e4e5ea")),
))
