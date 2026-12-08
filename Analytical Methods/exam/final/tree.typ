#let ok = rgb("#1d7a3a")
#let dcol = rgb("#a8321f")
#let _leaves(n) = { let ch = n.at("ch", default: ()); if ch.len() == 0 { 1 } else { ch.map(c => _leaves(c.n)).sum() } }
#let _depth(n) = { let ch = n.at("ch", default: ()); if ch.len() == 0 { 0 } else { 1 + calc.max(..ch.map(c => _depth(c.n))) } }
#let tree(root, colw: 3.3cm, rowh: 0.95cm, leafw: 2.2cm, size: 7.5pt) = {
  let rec(n, d, r0) = {
    let x = d * colw
    let ch = n.at("ch", default: ())
    if ch.len() == 0 {
      let y = (r0 + 0.5) * rowh
      return ((place(top + left, dx: x + 3pt, dy: y - 0.5em, text(size, weight: "bold")[#n.v]),), y)
    }
    let els = ()
    let r = r0
    let ys = ()
    for c in ch {
      let (e, y) = rec(c.n, d + 1, r)
      els += e
      ys.push(y)
      r += _leaves(c.n)
    }
    let y = (ys.first() + ys.last()) / 2
    let elb = 0.18 * colw
    for (i, c) in ch.enumerate() {
      let yi = ys.at(i)
      els.push(place(top + left, line(start: (x, y), end: (x + elb, yi), stroke: 0.6pt)))
      els.push(place(top + left, line(start: (x + elb, yi), end: (x + colw, yi), stroke: 0.6pt)))
      els.push(place(top + left, dx: x + elb + 2pt, dy: yi - 1.25em, text(size * 0.95)[#c.l]))
      if c.at("cut", default: false) {
        els.push(place(top + left, dx: x + elb + (colw - elb) * 0.75, dy: yi - 0.55em, text(size, weight: "bold", fill: dcol, "//")))
      }
    }
    let s = 9pt
    if n.t == "d" {
      els.push(place(top + left, dx: x - s / 2, dy: y - s / 2, rect(width: s, height: s, fill: rgb("#dbe7f7"), stroke: 0.7pt)))
    } else {
      els.push(place(top + left, dx: x - s / 2, dy: y - s / 2, circle(radius: s / 2, fill: rgb("#f7e3db"), stroke: 0.7pt)))
    }
    if n.at("v", default: none) != none {
      els.push(place(top + left, dx: x - 1.6cm - 6pt, dy: y - 1.35em, box(width: 1.6cm, align(right, text(size, fill: ok, weight: "bold")[#n.v]))))
    }
    (els, y)
  }
  let (els, _) = rec(root, 0, 0)
  align(center, box(width: _depth(root) * colw + leafw + 1.7cm, height: _leaves(root) * rowh + 4pt, inset: (left: 1.7cm), {
    for e in els { e }
  }))
}
