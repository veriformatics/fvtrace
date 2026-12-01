import Fvtrace.Json
import Tests.Harness
import Tests.Gen

namespace Tests.Json
open Tests Fvtrace.Json

def bytes (s : String) : ByteArray := s.toUTF8

def parses (name input : String) (want : Value) : TestM Unit :=
  match parse (bytes input) with
  | .ok v => check name (v == want) s!"got {repr v}"
  | .error e => check name false s!"error at {e.offset}: {e.message}"

def rejects (name input : String) (offset : Nat) (message : String) : TestM Unit :=
  match parse (bytes input) with
  | .ok v => check name false s!"accepted as {repr v}"
  | .error e =>
    check name (e.offset == offset && e.message == message) s!"error at {e.offset}: {e.message}"

def nested (n : Nat) : String := "".pushn '[' n ++ "".pushn ']' n

/-- `n` objects nested under key `a`. -/
def nestedObj (n : Nat) : String :=
  String.join (List.replicate (n - 1) "{\"a\":") ++ "{}" ++ "".pushn '}' (n - 1)

def tests : TestM Unit := do
  parses "json: literals" " [true, false, null] " (.arr [.bool true, .bool false, .null])
  parses "json: integers" "[0, -1, 123, -0]" (.arr [.num 0, .num (-1), .num 123, .num 0])
  rejects "json: leading zero" "01" 0 "leading zero in number"
  rejects "json: fraction" "[1.5]" 1 "non-integer number"
  rejects "json: exponent" "1e3" 0 "non-integer number"
  rejects "json: capital exponent" "1E3" 0 "non-integer number"
  rejects "json: bare minus" "-" 0 "invalid number"
  rejects "json: minus letter" "-a" 0 "invalid number"
  parses "json: escapes" "\"a\\\"b\\\\c\\/d\\b\\f\\n\\r\\t\""
    (.str "a\"b\\c/d\x08\x0c\n\r\t")
  parses "json: unicode escape" "\"\\u0041\\u00e9\"" (.str "Aé")
  parses "json: uppercase hex" "\"\\u00E9\"" (.str "é")
  parses "json: surrogate pair" "\"\\ud83d\\ude00\"" (.str "😀")
  parses "json: raw UTF-8" "\"é😀\"" (.str "é😀")
  rejects "json: lone high surrogate" "\"\\ud83d\"" 1 "unpaired surrogate in \\u escape"
  rejects "json: high surrogate + non-low" "\"\\ud83d\\u0041\"" 1 "unpaired surrogate in \\u escape"
  rejects "json: lone low surrogate" "\"\\ude00\"" 1 "unpaired surrogate in \\u escape"
  rejects "json: short unicode escape" "\"\\u00\"" 1 "invalid \\u escape"
  rejects "json: bad escape" "\"\\x\"" 1 "invalid escape"
  rejects "json: control char" "\"a\nb\"" 2 "control character in string"
  rejects "json: unterminated string" "\"abc" 0 "unterminated string"
  parses "json: nested" "{\"a\": [1, {\"b\": {}}], \"c\": []}"
    (.obj [("a", .arr [.num 1, .obj [("b", .obj [])]]), ("c", .arr [])])
  rejects "json: duplicate key" "{\"a\": 1, \"a\": 2}" 9 "duplicate key \"a\""
  rejects "json: the earliest repeat is reported" "{\"b\":1,\"a\":2,\"b\":3,\"a\":4}" 13
    "duplicate key \"b\""
  rejects "json: a later pair repeating first is reported first"
    "{\"x\":1,\"y\":2,\"y\":3,\"x\":4}" 13 "duplicate key \"y\""
  rejects "json: a key three times is reported at its second" "{\"a\":1,\"a\":2,\"a\":3}" 7
    "duplicate key \"a\""
  rejects "json: an inner repeat comes first" "{\"a\":{\"b\":1,\"b\":2},\"a\":3}" 12
    "duplicate key \"b\""
  parses "json: equal values under distinct keys" "{\"a\":1,\"b\":1}"
    (.obj [("a", .num 1), ("b", .num 1)])
  parses "json: integers of 20 digits" "[12345678901234567890, -99999999999999999999]"
    (.arr [.num 12345678901234567890, .num (-99999999999999999999)])
  rejects "json: an integer of 21 digits" "[123456789012345678901]" 1
    "integer longer than 20 digits"
  rejects "json: a negative integer of 21 digits" "-100000000000000000000" 0
    "integer longer than 20 digits"
  rejects "json: missing colon" "{\"a\" 1}" 5 "expected ':'"
  rejects "json: non-string key" "{1: 2}" 1 "expected a string key"
  rejects "json: trailing comma in array" "[1,]" 3 "unexpected character"
  rejects "json: trailing comma in object" "{\"a\":1,}" 7 "expected a string key"
  rejects "json: unclosed array" "[1 2]" 3 "expected ',' or ']'"
  rejects "json: unclosed object" "{\"a\":1 \"b\":2}" 7 "expected ',' or '}'"
  rejects "json: trailing characters" "{} x" 3 "trailing characters"
  rejects "json: empty input" "  " 2 "unexpected end of input"
  rejects "json: bad literal" "tru" 0 "invalid literal"
  rejects "json: stray character" "@" 0 "unexpected character"
  parses "json: depth 64 accepted" (nested 64) (Nat.repeat (fun v => .arr [v]) 63 (.arr []))
  rejects "json: depth 65 rejected" (nested 65) 64 "nesting deeper than 64"
  parses "json: object depth 64 accepted" (nestedObj 64)
    (Nat.repeat (fun v => .obj [("a", v)]) 63 (.obj []))
  rejects "json: object depth 65 rejected" (nestedObj 65) 320 "nesting deeper than 64"
  match parse (ByteArray.mk #[34, 0xff, 34]) with
  | .ok _ => check "json: invalid UTF-8 rejected" false "accepted"
  | .error e =>
    checkEq "json: invalid UTF-8 rejected" (e.offset, e.message) (0, "input is not UTF-8")
  checkEq "json: lineCol" (lineCol (bytes "ab\ncd") 4) (2, 2)
  checkEq "json: lineCol counts a leading newline" (lineCol (bytes "\nab") 2) (2, 2)
  parses "json: tab, CR + LF are whitespace" "\t[\r\n1\t]\r" (.arr [.num 1])
  parses "json: hex digit range ends" "\"\\u00af\\u00AF\\u0909\"" (.str "¯¯\u0909")
  rejects "json: ':' is no hex digit" "\"\\u00:0\"" 1 "invalid \\u escape"
  rejects "json: 'g' is no hex digit" "\"\\u00ag\"" 1 "invalid \\u escape"
  rejects "json: 'G' is no hex digit" "\"\\u00AG\"" 1 "invalid \\u escape"
  parses "json: surrogate range ends" "\"\\ud800\\udc00\\udbff\\udfff\\ue000\""
    (.str (String.ofList [Char.ofNat 0x10000, Char.ofNat 0x10FFFF, Char.ofNat 0xE000]))
  rejects "json: low surrogate first" "\"\\udc00\\udc00\"" 1 "unpaired surrogate in \\u escape"
  rejects "json: high surrogate + U+E000" "\"\\ud800\\ue000\"" 1
    "unpaired surrogate in \\u escape"
  parses "json: digits 0 + 9" "[90, 19]" (.arr [.num 90, .num 19])
  rejects "json: ':' is no digit" "[1:]" 2 "expected ',' or ']'"
  rejects "json: negative leading zero" "-01" 0 "leading zero in number"
  check "json: arrays differing in an element differ" (Value.arr [.num 1] != Value.arr [.num 2])
  check "json: objects differing in a key differ"
    (Value.obj [("a", .null)] != Value.obj [("b", .null)])
  check "json: objects differing in a value differ"
    (Value.obj [("a", .null)] != Value.obj [("a", .bool true)])
  check "json: different kinds differ" (Value.null != Value.bool false)
  checkEq "json: canonical keeps a space raw, escapes U+0010" (Value.str " \x10").canonical
    "\" \\u0010\""
  checkEq "json: printed JSON escapes DEL + C1 controls (a terminal acts on them)"
    (Value.obj [("k\x9b", .str "a\x7fb\x9bc\x85d")]).pretty
    "{\n  \"k\\u009b\": \"a\\u007fb\\u009bc\\u0085d\"\n}\n"
  -- A string whose one special byte is a backslash, a quote or (printed) DEL still takes the
  -- escaping path (`rewritesFrom` must flag each).
  checkEq "json: a lone backslash escapes" (Value.str "\\").canonical "\"\\\\\""
  checkEq "json: a lone quote escapes" (Value.str "\"").canonical "\"\\\"\""
  checkEq "json: printed JSON escapes a lone DEL" (Value.str "\x7f").pretty "\"\\u007f\"\n"
  checkEq "json: the digest form keeps them raw (JSON.stringify bytes)"
    (Value.str "a\x7fb\x9b").canonical "\"a\x7fb\x9b\""
  checkEq "json: printed JSON escapes bidirectional formatting"
    (Value.str "a\u202eb\u2066c\u061cd").pretty "\"a\\u202eb\\u2066c\\u061cd\"\n"
  checkEq "json: printed JSON escapes the C1 range to its end (U+009F)"
    (Value.str "\x9f\xa0").pretty "\"\\u009f\xa0\"\n"
  checkEq "json: the digest form keeps bidirectional formatting raw"
    (Value.str "a\u202eb").canonical "\"a\u202eb\""
  checkEq "json: pretty nests arrays" (Value.arr [.arr [.num 1]]).pretty "[\n  [\n    1\n  ]\n]\n"
  checkEq "json: lineCol start" (lineCol (bytes "ab\ncd") 0) (1, 1)
  checkEq "json: canonical sorts keys"
    (Value.obj [("b", .num 1), ("a", .arr [.bool false, .null]), ("ä", .str "x")]).canonical
    "{\"a\":[false,null],\"b\":1,\"ä\":\"x\"}"
  checkEq "json: canonical escapes"
    (Value.str "q\"b\\\x08\x0c\n\r\t\x01\x1f\x7fé").canonical
    "\"q\\\"b\\\\\\b\\f\\n\\r\\t\\u0001\\u001f\x7fé\""
  checkEq "json: canonical negative" (Value.num (-12)).canonical "-12"
  checkEq "json: pretty"
    (Value.obj [("z", .arr [.num 1, .num 2]), ("a", .obj []), ("e", .arr [])]).pretty
    "{\n  \"z\": [\n    1,\n    2\n  ],\n  \"a\": {},\n  \"e\": []\n}\n"
  let sample := "{\"x\":[1,-2,{\"y\":\"\\u0001é\"}],\"t\":true,\"n\":null}"
  match parse (bytes sample) with
  | .error e => check "json: canonical round-trips" false e.message
  | .ok v =>
    match parse (bytes v.canonical), parse (bytes v.pretty) with
    | .ok c, .ok p =>
      check "json: canonical round-trips" (c.canonical == v.canonical)
      check "json: pretty round-trips" (p == v)
    | _, _ => check "json: canonical round-trips" false "reparse failed"

/-! ## Properties (D-json + D-canon over generated values; `testing.md`: seed fixed + printed) -/

def seed : UInt64 := 0x4A534F4E

/-- A character from each class D-canon writes apart: `"`, `\`, `/`, the five short escapes, other
C0, printable ASCII, DEL + C1, 2-, 3- + 4-byte UTF-8 (a `Char` is never a surrogate). -/
def genChar : Gen Char := do
  match ← draw 9 with
  | 0 => pick ['"', '\\', '/']
  | 1 => pick ['\x08', '\x0c', '\n', '\r', '\t']
  | 2 => return Char.ofNat (← draw 32)
  | 3 => return Char.ofNat (32 + (← draw 95))
  | 4 => return Char.ofNat (0x7f + (← draw 0x21))
  | 5 => return Char.ofNat (0xa0 + (← draw 0x760))
  | 6 => return Char.ofNat (0x800 + (← draw (0xD800 - 0x800)))
  | 7 => return Char.ofNat (0xE000 + (← draw 0x2000))
  | _ => return Char.ofNat (0x10000 + (← draw 0x100000))

def genString : Gen String := do
  return String.ofList (← listOf (← draw 6) genChar)

/-- An integer of 1–20 digits (D-json), either sign. -/
def genInt : Gen Int := do
  let digits ← listOf (1 + (← draw 20)) (draw 10)
  let n : Int := digits.foldl (fun (acc : Int) (d : Nat) => acc * 10 + Int.ofNat d) 0
  return if (← draw 2) == 0 then n else -n

/-- A value of depth ≤ `depth`; object keys distinct (D-json rejects a repeat). -/
def genValue : Nat → Gen Value
  | 0 => do
    match ← draw 4 with
    | 0 => return .null
    | 1 => return .bool ((← draw 2) == 0)
    | 2 => return .num (← genInt)
    | _ => return .str (← genString)
  | depth + 1 => do
    match ← draw 6 with
    | 0 => return .arr (← listOf (← draw 4) (genValue depth))
    | 1 => do
      let kvs ← listOf (← draw 4) do return (← genString, ← genValue depth)
      return .obj (kvs.foldl (fun acc kv => if acc.any (·.1 == kv.1) then acc else acc ++ [kv]) [])
    | _ => genValue 0

/-- D-canon's member order, from the contract: keys sorted by code point, at every level. -/
partial def sortedDeep : Value → Value
  | .arr xs => .arr (xs.map sortedDeep)
  | .obj kvs => .obj ((kvs.map fun kv => (kv.1, sortedDeep kv.2)).mergeSort fun a b =>
      a.1.toList.map Char.toNat ≤ b.1.toList.map Char.toNat)
  | v => v

/-- D-canon's string escapes (ECMAScript `JSON.stringify`), from the contract's table. -/
def canonEscape (c : Char) : String :=
  match c with
  | '"' => "\\\"" | '\\' => "\\\\" | '\x08' => "\\b" | '\x0c' => "\\f" | '\n' => "\\n"
  | '\r' => "\\r" | '\t' => "\\t"
  | c => if c.toNat < 32 then
      "\\u00" ++ String.ofList [Nat.toDigits 16 (c.toNat / 16) |>.head!,
        Nat.toDigits 16 (c.toNat % 16) |>.head!]
    else String.singleton c

def propertyTests : TestM Unit := do
  let n := 400
  let values := sample seed (listOf n (genValue 4))
  let mut bad : List String := []
  for (v, i) in values.zipIdx do
    match parse (bytes v.canonical), parse (bytes v.pretty) with
    | .ok c, .ok p =>
      unless c == sortedDeep v do bad := s!"{i} canonical: {v.canonical}" :: bad
      unless p == v do bad := s!"{i} pretty: {v.pretty}" :: bad
    | _, _ => bad := s!"{i} unparsed: {v.canonical}" :: bad
  check s!"json property: canonical → parse = the value, keys sorted; pretty → parse = the value \
    (seed={seed}, {n} values)" bad.isEmpty (", ".intercalate (bad.take 3))
  let chars := sample (seed + 1) (listOf 2000 genChar)
  let wrong := chars.filter fun c =>
    (Value.str (String.singleton c)).canonical != "\"" ++ canonEscape c ++ "\""
  check s!"json property: canonical escapes each character as D-canon's table \
    (seed={seed + 1}, {chars.length} characters)" wrong.isEmpty
    s!"{repr (wrong.take 5)}"
  -- D-json numbers: an integer of ≤ 20 digits parses to its value, a longer one is refused.
  let numbers := sample (seed + 2) (listOf 300 do
    let len := 1 + (← draw 23)
    let digits ← listOf len (draw 10)
    let digits := if len > 1 && digits.head? == some 0 then 1 :: digits.tail else digits
    return ((← draw 2) == 0, digits))
  let misread := numbers.filter fun (neg, digits) =>
    let text := (if neg then "-" else "") ++ String.ofList (digits.map fun d => Char.ofNat (48 + d))
    let n : Int := digits.foldl (fun (acc : Int) (d : Nat) => acc * 10 + Int.ofNat d) 0
    match parse (bytes text) with
    | .ok v => digits.length > 20 || v != .num (if neg then -n else n)
    | .error _ => digits.length ≤ 20
  check s!"json property: integers of ≤ 20 digits parse to their value, longer ones are refused \
    (seed={seed + 2}, {numbers.length} numbers)" misread.isEmpty s!"{repr (misread.take 3)}"

/-! D-json syntax diagnostics: generated nested + truncated documents against a reference
scanner. -/

/-- The reference's state: what the next non-whitespace byte must be. -/
inductive Expect where
  | value | firstElem | firstKey | key | colon | next
  deriving BEq, Inhabited

/-- The first position at or after `i` whose byte fails `keep` (or the end). -/
def scanWhile (b : ByteArray) (keep : UInt8 → Bool) (i : Nat) : Nat :=
  if h : i < b.size then (if keep b[i] then scanWhile b keep (i + 1) else i) else i
termination_by b.size - i

/-- The D-json diagnostic `(offset, message)` of `b`, `none` = a valid document: an explicit-stack
scan written apart from `Json.parse` (no recursion, no fuel), the contract's rule per state, over
the generator's alphabet (`1`, `true`, `"…"` without escapes, brackets, `,`, `:`, whitespace,
a stray `x`). -/
def reference (b : ByteArray) : Option (Nat × String) := Id.run do
  let isWs (c : UInt8) := c == 32 || c == 9 || c == 10 || c == 13
  let mut i := 0
  let mut st := Expect.value
  let mut opened : List UInt8 := []
  for _ in [0:2 * b.size + 4] do
    i := scanWhile b isWs i
    let c := b[i]?
    match st with
    | .value =>
      match c with
      | none => return some (i, "unexpected end of input")
      | some c =>
        if c == 91 || c == 123 then
          if opened.length ≥ 64 then return some (i, "nesting deeper than 64")
          opened := (if c == 91 then 93 else 125) :: opened
          st := if c == 91 then .firstElem else .firstKey
          i := i + 1
        else if c == 49 then
          i := scanWhile b (· == 49) i
          st := .next
        else if c == 116 then
          i := i + 4
          st := .next
        else if c == 34 then
          i := scanWhile b (· != 34) (i + 1) + 1
          st := .next
        else return some (i, "unexpected character")
    | .firstElem =>
      if c == some 93 then
        opened := opened.drop 1
        i := i + 1
        st := .next
      else st := .value
    | .firstKey =>
      if c == some 125 then
        opened := opened.drop 1
        i := i + 1
        st := .next
      else st := .key
    | .key =>
      if c != some 34 then return some (i, "expected a string key")
      i := scanWhile b (· != 34) (i + 1) + 1
      st := .colon
    | .colon =>
      if c != some 58 then return some (i, "expected ':'")
      i := i + 1
      st := .value
    | .next =>
      match opened with
      | [] => return if c.isNone then none else some (i, "trailing characters")
      | close :: rest =>
        if c == some 44 then
          i := i + 1
          st := if close == 93 then .value else .key
        else if c == some close then
          opened := rest
          i := i + 1
        else
          return some (i, if close == 93 then "expected ',' or ']'" else "expected ',' or '}'")
  return some (i, "reference: no verdict")

/-- A leaf's tokens: a scalar or an empty container. -/
def leafTokens : Gen (List String) :=
  pick [["1"], ["true"], ["\"s\""], ["[", "]"], ["{", "}"]]

/-- A value's tokens nested `n` containers deep along one path, leaves around it at each level
when `siblings` (arrays or objects, keys distinct across the document). -/
def spineTokens (siblings : Bool) : Nat → Gen (List String)
  | 0 => leafTokens
  | n + 1 => do
    -- Dense (no siblings) = arrays alone: two calls per byte, the parser's costliest nesting.
    let obj := siblings && (← draw 2) == 0
    let nb ← draw 3
    let na ← draw 3
    let before ← listOf (if siblings then nb else 0) leafTokens
    let inner ← spineTokens siblings n
    let after ← listOf (if siblings then na else 0) leafTokens
    let kids := before ++ [inner] ++ after
    if obj then
      -- Keys unique per level: a stray `}` hands the later members to the parent object.
      let members := kids.zipIdx.map fun (v, k) => [s!"\"k{n}.{k}\"", ":"] ++ v
      return ["{"] ++ (members.intersperse [","]).flatten ++ ["}"]
    else
      return ["["] ++ (kids.intersperse [","]).flatten ++ ["]"]

/-- A document up to 66 levels deep (past 64 included), then kept whole, cut at a token boundary or
given a stray byte there; a third dense (one path, no whitespace: the most nesting per byte). -/
def genDoc : Gen String := do
  let dense := (← draw 3) == 0
  let toks ← spineTokens (!dense) (← draw 67)
  let mode ← draw 3
  let p ← draw (toks.length + 1)
  let stray ← pick ["x", "]", "}", ",", ":"]
  let toks := if mode == 1 then toks.take p
    else if mode == 2 then toks.take p ++ [stray] ++ toks.drop p
    else toks
  let mut out := ""
  for t in toks do
    let w ← pick ["", "", " ", "\n", "\t "]
    out := out ++ (if dense then "" else w) ++ t
  let w ← pick ["", " ", "\n"]
  return out ++ (if dense then "" else w)

/-- What `parse` says of a document, in the reference's terms. -/
def verdict (b : ByteArray) : Option (Nat × String) :=
  match parse b with
  | .ok _ => none
  | .error e => some (e.offset, e.message)

def diagnosticTests : TestM Unit := do
  rejects "json: a stray byte under 6 arrays" "[[[[[[x" 6 "unexpected character"
  rejects "json: 4 open arrays end early" "[[[[" 4 "unexpected end of input"
  rejects "json: 64 open arrays end early" ("".pushn '[' 64) 64 "unexpected end of input"
  rejects "json: a stray byte under 64 arrays" ("".pushn '[' 64 ++ "  x") 66
    "unexpected character"
  rejects "json: 64 open objects end early" (String.join (List.replicate 64 "{\"a\":")) 320
    "unexpected end of input"
  let docs := sample (seed + 3) (listOf 600 genDoc)
  let off := docs.filter fun d => verdict (bytes d) != reference (bytes d)
  check s!"json property: a syntax diagnostic names the first offending byte + its cause, as a \
    reference scanner does (seed={seed + 3}, {docs.length} nested + truncated documents)"
    off.isEmpty (", ".intercalate (off.take 2 |>.map fun d =>
      s!"{repr d}: parse {repr (verdict (bytes d))}, reference {repr (reference (bytes d))}"))

/-- Documents inside the 16 MiB bound that cost hours when parsing was quadratic (D-json: a trace
from someone else must not pin a core); native alone, a scale the interpreter would slow. -/
def scaleTests : TestM Unit := do
  let keys := (List.range 200000).map (s!"\"k{·}\":0")
  let wide := "{" ++ ",".intercalate keys ++ "}"
  match parse (bytes wide) with
  | .ok (.obj kvs) => checkEq "json: 200,000 distinct keys parse" kvs.length 200000
  | other => check "json: 200,000 distinct keys parse" false s!"{repr (other.map fun _ => ())}"
  let repeated := "{" ++ ",".intercalate keys ++ ",\"k0\":1}"
  rejects "json: a repeat among 200,000 keys is found" repeated (wide.utf8ByteSize)
    "duplicate key \"k0\""
  rejects "json: a number of a million digits stops at its 21st" ("".pushn '7' 1000000) 0
    "integer longer than 20 digits"

end Tests.Json
