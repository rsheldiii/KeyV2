// layouts from keyboard-layout-editor.com, parsed in plain OpenSCAD
//
// give kle_layout() either the text of the "raw data" tab or a downloaded JSON
// file, as a string. It places its children once per key and sets $kle_legend,
// $kle_w, $kle_h, $kle_w2 and $kle_row (counted from 0) for them. It does not
// choose profiles, rows or stabilizers. See examples/kle_layout.scad
//
// pasting into the Customizer's text box avoids having to escape the quotes

// ---- parser: each step returns [value, next index] ----
function kle_blank(c) = c == " " || c == "," || c == "\n" || c == "\r" || c == "\t";
function kle_skip(s, i) = i < len(s) && kle_blank(s[i]) ? kle_skip(s, i + 1) : i;

function kle_value(s, i) =
  let(i = kle_skip(s, i), c = s[i])
  c == "[" ? kle_list(s, i + 1) :
  c == "{" ? kle_object(s, i + 1) :
  c == "\"" ? kle_string(s, i + 1) :
  kle_word(s, i);

function kle_list(s, i, acc = []) =
  let(i = kle_skip(s, i))
  i >= len(s) || s[i] == "]" ? [acc, i + 1] :
  let(v = kle_value(s, i))
  kle_list(s, v[1], concat(acc, [v[0]]));

// objects become ["{", [key, value], ...]
function kle_object(s, i, acc = ["{"]) =
  let(i = kle_skip(s, i))
  i >= len(s) || s[i] == "}" ? [acc, i + 1] :
  let(
    k = kle_value(s, i),
    colon = kle_skip(s, k[1]),
    v = kle_value(s, colon + 1)
  )
  kle_object(s, v[1], concat(acc, [[k[0], v[0]]]));

function kle_string(s, i, acc = "") =
  i >= len(s) || s[i] == "\"" ? [acc, i + 1] :
  s[i] == "\\" ? kle_string(s, i + 2, str(acc, s[i + 1] == "n" ? "\n" : s[i + 1])) :
  kle_string(s, i + 1, str(acc, s[i]));

// bare words: unquoted keys, numbers, booleans
function kle_word(s, i, acc = "") =
  let(c = s[i])
  i >= len(s) || kle_blank(c) || c == ":" || c == "]" || c == "}" ?
    [kle_scalar(acc), i] :
    kle_word(s, i + 1, str(acc, c));

function kle_scalar(w) =
  w == "true" ? true :
  w == "false" ? false :
  w[0] == "-" || w[0] == "." || (ord(w[0]) >= 48 && ord(w[0]) <= 57) ? kle_number(w) :
  w;

function kle_number(w, i = 0, n = 0, scale = 0, sign = 1) =
  i >= len(w) ? sign * n / (scale == 0 ? 1 : scale) :
  w[i] == "-" ? kle_number(w, i + 1, n, scale, -1) :
  w[i] == "." ? kle_number(w, i + 1, n, 1, sign) :
  kle_number(w, i + 1, n * 10 + ord(w[i]) - 48, scale * 10, sign);

// works on the raw data tab (no outer brackets) and the downloaded JSON
function kle_rows(s) =
  let(top = kle_list(s, 0)[0])
  len(top) == 1 && kle_has_rows(top[0]) ? top[0] : top;

// a row holds only strings and objects, so a list with lists in it that are not
// objects is the whole document, wrapped in the JSON file's outer brackets
function kle_has_rows(x) =
  is_list(x) && len([for (item = x) if (is_list(item) && item[0] != "{") 1]) > 0;

// ---- layout: rows -> [legend, x, y, w, h, angle, rx, ry, w2, row] ----
function kle_get(obj, name, default) =
  let(hit = [for (i = [1:1:len(obj) - 1]) if (obj[i][0] == name) obj[i][1]])
  len(hit) == 0 ? default : hit[len(hit) - 1];

// state: [x, y, w, h, angle, rx, ry, w2, decal]
function kle_apply(st, o) =
  let(
    rx = kle_get(o, "rx", st[5]),
    ry = kle_get(o, "ry", st[6]),
    moved = kle_get(o, "rx", undef) != undef || kle_get(o, "ry", undef) != undef,
    w = kle_get(o, "w", st[2])
  )
  [
    (moved ? rx : st[0]) + kle_get(o, "x", 0),
    (moved ? ry : st[1]) + kle_get(o, "y", 0),
    w,
    kle_get(o, "h", st[3]),
    kle_get(o, "r", st[4]),
    rx, ry,
    kle_get(o, "w2", st[7]),
    kle_get(o, "d", st[8])
  ];

function kle_keys(rows, r = 0, i = 0, st = [0, 0, 1, 1, 0, 0, 0, 0, false], acc = [], row = 0) =
  r >= len(rows) ? acc :
  // keyboard metadata is an object, not a row
  !is_list(rows[r]) || rows[r][0] == "{" ? kle_keys(rows, r + 1, 0, st, acc, row) :
  i >= len(rows[r]) ?
    kle_keys(rows, r + 1, 0, [st[5], st[1] + 1, 1, 1, st[4], st[5], st[6], 0, false], acc, row + 1) :
  is_string(rows[r][i]) ?
    kle_keys(rows, r, i + 1,
      [st[0] + st[2], st[1], 1, 1, st[4], st[5], st[6], 0, false],
      st[8] ? acc : concat(acc, [[rows[r][i], st[0], st[1], st[2], st[3], st[4], st[5], st[6], st[7], row]]),
      row) :
    kle_keys(rows, r, i + 1, kle_apply(st, rows[r][i]), acc, row);

// ---- placement: children() is called once per key with $kle_* set ----
module kle_layout(data) {
  for (k = kle_keys(kle_rows(data))) {
    $kle_legend = k[0];
    $kle_w = k[3];
    $kle_h = k[4];
    $kle_w2 = k[8];
    $kle_row = k[9];
    // kle's y points down and its angles are clockwise
    translate([k[6] * $unit, -k[7] * $unit, 0])
      rotate([0, 0, -k[5]])
        translate([(k[1] + k[3] / 2 - k[6]) * $unit, -(k[2] + k[4] / 2 - k[7]) * $unit, 0])
          children();
  }
}
