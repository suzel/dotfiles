// Handy transcription hook: splits dictated text into paragraphs and lines.
// Reads text on stdin, writes it to stdout with a blank line after every
// maxSentences sentences, or sooner once a paragraph reaches maxChars, and
// wraps lines at the last space before maxColumns characters.
// Words are never changed; only spaces are replaced with line breaks.
// Text that already has line breaks (AI post-processed) keeps its paragraphs
// and is only wrapped. Line breaks at the end are dropped.
//
// Build: swiftc -O -o transcription paragraphs.swift

import Darwin

let maxSentences = 3
let maxChars = 240
let maxColumns = 100

var input: [UInt8] = []
var chunk = [UInt8](repeating: 0, count: 16384)
while true {
  let n = read(0, &chunk, chunk.count)
  if n <= 0 { break }
  input.append(contentsOf: chunk[0..<n])
}
while input.last == 0x0A { input.removeLast() }

let split = !input.contains(0x0A)
let n = input.count
var out: [UInt8] = []
out.reserveCapacity(n + 64)
var sentences = 0
var chars = 0
var column = 0
var lastSpace = -1  // index in out of the last space on the current line
var spaceColumn = 0  // column of that space
var i = 0
while i < n {
  let b = input[i]
  out.append(b)
  i += 1
  if b == 0x0A {
    column = 0
    lastSpace = -1
    continue
  }
  if b & 0xC0 != 0x80 {
    chars += 1
    column += 1
    if b == 0x20 {
      lastSpace = out.count - 1
      spaceColumn = column
    } else if column > maxColumns && lastSpace >= 0 {
      out[lastSpace] = 0x0A
      column -= spaceColumn
      lastSpace = -1
    }
  }
  guard split else { continue }
  // . ? ! or … (E2 80 A6), followed by a space
  let isEnd = b == 0x2E || b == 0x3F || b == 0x21
    || (b == 0xA6 && i >= 3 && input[i - 2] == 0x80 && input[i - 3] == 0xE2)
  guard isEnd, i < n, input[i] == 0x20 else { continue }
  sentences += 1
  guard sentences >= maxSentences || chars >= maxChars else { continue }
  while i < n && input[i] == 0x20 { i += 1 }
  if i < n {
    out.append(0x0A)
    out.append(0x0A)
    sentences = 0
    chars = 0
    column = 0
    lastSpace = -1
  }
}

var written = 0
while written < out.count {
  let w = out.withUnsafeBytes { write(1, $0.baseAddress! + written, out.count - written) }
  if w <= 0 { exit(1) }
  written += w
}
