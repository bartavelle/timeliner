// Serpentine timeline infographic, driven by a YAML file.
//
//   typst compile timeline.typ out.svg --input data=example.yaml
//
// The data path is resolved relative to this file.

#let data = yaml(sys.inputs.at("data", default: "example.yaml"))

// ---------------------------------------------------------------- style ----

#let defaults = (
  width: 1024,          // page width (pt)
  height: none,         // page height (pt); none = computed from the rows
  background: "#ffffff",
  ink: "#111111",       // outlines, connector, text
  font: ("Inter", "DejaVu Sans"),
  title_size: 46,
  title_y: 85,          // vertical center of the title
  first_row_y: 191,     // vertical center of the first row of pills
  row_height: 187,      // distance between rows
  bottom_margin: 16,
  turn_margin: 40,      // distance between page edge and the vertical turns
  turn_radius: 22,
  line_width: 2.2,
  dash: (6, 4),         // dash, gap (pt); [] for a solid line
  arrow_size: 7,
  pill_size: 13,        // date font size
  pill_pad_x: 14,
  pill_pad_y: 10,
  pill_stroke: 1.5,
  label_size: 13,       // item title font size
  label_gap: 42,        // from pill center to top of the label
  text_size: 8.5,       // description font size
  text_gap: 16,         // between label and description
  card_inset: 25,       // horizontal space left on each side of a card
  palette: (
    "#d9cbf7", "#eec5f7", "#f9b4e0", "#fdd5c3",
    "#ffd966", "#a7e26b", "#86e0e8", "#90a8ec",
  ),
)

// An empty YAML key (`items:`) is null, so treat none like a missing key.
#let get(key, empty) = { let v = data.at(key, default: none); if v == none { empty } else { v } }
#let st = defaults + get("style", (:))
#let items = get("items", ())
#let col(c) = if type(c) == str { rgb(c) } else { c }
#let pt(v) = v * 1pt
#let P(x, y) = (pt(x), pt(y))

// --------------------------------------------------------------- layout ----

// Row sizes come from a pattern that repeats as long as there are items left:
// `per_row: 4` is the pattern [4], `rows: [4, 3]` gives 4, 3, 4, 3, ...
// The last row holds whatever remains (and is centered if shorter).
#let pattern = if "rows" in data { data.rows } else { (data.at("per_row", default: 4),) }
#if type(pattern) == int { pattern = (pattern,) }
#assert(
  pattern.len() > 0 and pattern.all(n => type(n) == int and n > 0),
  message: "rows / per_row must be positive integers",
)
#let row-sizes = {
  let sizes = ()
  let left = items.len()
  while left > 0 {
    let n = calc.min(pattern.at(calc.rem(sizes.len(), pattern.len())), left)
    sizes.push(n)
    left -= n
  }
  sizes
}

#let nrows = row-sizes.len()
// Column width follows the widest row of the pattern, so adding or removing
// items never rescales the others.
#let ncols = calc.max(..pattern)
#let W = st.width
#let H = if st.height != none { st.height } else {
  st.first_row_y + nrows * st.row_height + st.bottom_margin
}
#let col-w = (W - 2 * st.turn_margin) / ncols
#let row-y(r) = st.first_row_y + r * st.row_height
#let ltr(r) = calc.rem(r, 2) == 0

// Positions of every item: (x, y, index).
#let nodes = {
  let out = ()
  let i = 0
  for (r, k) in row-sizes.enumerate() {
    let offset = (ncols - k) * col-w / 2
    for j in range(k) {
      let slot = if ltr(r) { j } else { k - 1 - j }
      let x = st.turn_margin + offset + (slot + 0.5) * col-w
      out.push((x: x, y: row-y(r), i: i))
      i += 1
    }
  }
  out
}

// ------------------------------------------------------------- drawing ----

#set page(width: pt(W), height: pt(H), margin: 0pt, fill: col(st.background))
#set text(font: st.font, fill: col(st.ink))

#let line-stroke = (
  paint: col(st.ink),
  thickness: pt(st.line_width),
  dash: if st.dash.len() == 0 { none } else { st.dash.map(pt) },
  cap: "butt",
)

// Place `body` so that its center lands on (cx, cy).
#let at-center(cx, cy, body) = context {
  let s = measure(body)
  place(top + left, dx: pt(cx) - s.width / 2, dy: pt(cy) - s.height / 2, body)
}

// Connector: through every pill, with rounded U-turns between rows.
#let connector() = {
  if nodes.len() == 0 { return }
  let k = 0.5523 // cubic approximation of a quarter circle
  let R = st.turn_radius
  let segs = (curve.move(P(nodes.at(0).x, row-y(0))),)
  for r in range(nrows) {
    let y = row-y(r)
    let s = if ltr(r) { 1 } else { -1 }
    let xt = if ltr(r) { W - st.turn_margin } else { st.turn_margin }
    if r == nrows - 1 {
      segs.push(curve.line(P(xt, y)))
    } else {
      let y2 = row-y(r + 1)
      segs.push(curve.line(P(xt - s * R, y)))
      segs.push(curve.cubic(P(xt - s * R + s * k * R, y), P(xt, y + R - k * R), P(xt, y + R)))
      segs.push(curve.line(P(xt, y2 - R)))
      segs.push(curve.cubic(P(xt, y2 - R + k * R), P(xt - s * R + s * k * R, y2), P(xt - s * R, y2)))
    }
  }
  place(top + left, curve(stroke: line-stroke, ..segs))

  // Arrowhead at the end of the last row.
  let r = nrows - 1
  let y = row-y(r)
  let s = if ltr(r) { 1 } else { -1 }
  let xt = if ltr(r) { W - st.turn_margin } else { st.turn_margin }
  let a = st.arrow_size
  place(top + left, curve(
    stroke: (paint: col(st.ink), thickness: pt(st.line_width), cap: "round", join: "round"),
    curve.move(P(xt - s * a, y - a)),
    curve.line(P(xt, y)),
    curve.line(P(xt - s * a, y + a)),
  ))
}

#let item-color(it, i) = col(it.at("color", default: st.palette.at(calc.rem(i, st.palette.len()))))

#let pill(it, i) = box(
  fill: item-color(it, i),
  stroke: pt(st.pill_stroke) + col(st.ink),
  radius: 100pt, // clamped to half the height
  inset: (x: pt(st.pill_pad_x), y: pt(st.pill_pad_y)),
  text(size: pt(st.pill_size), weight: "bold", top-edge: "cap-height", bottom-edge: "baseline", str(it.date)),
)

#let card(it, i) = {
  let w = col-w - 2 * st.card_inset
  let label-fill = col(it.at("label_color", default: item-color(it, i)))
  block(width: pt(w), align(center, {
    if "title" in it {
      box(
        fill: label-fill,
        radius: 3pt,
        inset: (x: 5pt, y: 4pt),
        text(size: pt(st.label_size), weight: "bold", top-edge: "cap-height", bottom-edge: "baseline", it.title),
      )
    }
    if "text" in it {
      v(pt(st.text_gap), weak: true)
      set par(leading: 0.75em)
      text(size: pt(st.text_size), it.text)
    }
  }))
}

// Title.
#if "title" in data {
  at-center(W / 2, st.title_y, text(size: pt(st.title_size), weight: "bold", data.title))
}

#connector()

#for n in nodes {
  let it = items.at(n.i)
  at-center(n.x, n.y, pill(it, n.i))
  let w = col-w - 2 * st.card_inset
  place(top + left, dx: pt(n.x - w / 2), dy: pt(n.y + st.label_gap), card(it, n.i))
}
