# timeliner

Serpentine timeline infographics from a YAML file, rendered with [Typst](https://typst.app).

```sh
cargo install --locked typst-cli     # once

typst compile timeline.typ out.svg                                # renders example.yaml
typst compile timeline.typ out.png --ppi 200 --input data=my.yaml
typst compile timeline.typ out.pdf --input data=my.yaml
typst watch   timeline.typ out.png --input data=my.yaml           # live preview while editing
```

The `data` path is resolved relative to `timeline.typ`.

## YAML format

```yaml
title: Timeline          # optional
per_row: 4               # items per row (default 4), or:
rows: [4, 3]             # a pattern repeated as needed: 4, 3, 4, 3, ...
style:                   # optional overrides, see `defaults` in timeline.typ
  width: 1024
  palette: ["#d9cbf7", "#eec5f7", "#f9b4e0"]
items:
  - date: 2000           # shown in the pill
    title: First steps   # optional colored label
    text: Lorem ipsum…   # optional description, wrapped automatically
    color: "#d9cbf7"     # optional, otherwise cycles through the palette
    label_color: "#eee"  # optional, defaults to `color`
```

Any number of items works: the last row takes whatever is left, and shorter
rows are centered. Column width comes from the widest row in the pattern, so
adding or removing items doesn't resize the others.

Rows alternate direction (left→right, then right→left, …) and are joined by
rounded U-turns; the last row ends with an arrow.

Note: in inline YAML mappings (`{date: 1, text: ...}`) a comma ends the value —
quote texts that contain commas.
