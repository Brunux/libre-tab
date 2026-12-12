# Song format

Libre Tab stores every song as **ChordPro** text. It shows songs the way players
expect, with chords above the lyrics, and imports that same layout from pasted
text, `.txt` files and (later) photos.

- Spec: <https://www.chordpro.org/chordpro/>. Open, free format.
- Why ChordPro: see [TECH_STACK.md § 4](TECH_STACK.md#4-song-format-decision).
- Decision accepted: 2026-09-22.

## Example

```chordpro
{title: Amazing Grace}
{artist: John Newton}
{key: G}
{capo: 0}

{start_of_verse}
A-[G]mazing [G7]grace, how [C]sweet the [G]sound
That [G]saved a wretch like [D]me
{end_of_verse}
```

Displayed as:

```
  G      G7         C         G
A-mazing grace, how sweet the sound
     G                   D
That saved a wretch like me
```

## Supported subset (v1)

Anything outside this list is kept in the stored text untouched (so round-trips
are lossless) but is ignored when rendering.

### Metadata directives

| Directive | Short form | Meaning |
|---|---|---|
| `{title: …}` | `{t: …}` | Song title (required; import asks for one if missing) |
| `{artist: …}` | `{a: …}` | Artist |
| `{key: …}` | | Key of the chords as written, e.g. `G`, `Am` |
| `{capo: n}` | | The chords are the shapes played with a capo on fret *n* (the song sounds *n* semitones higher) |
| `{tempo: n}` | | BPM, used as the default auto-scroll hint |

### Section directives

| Directive | Short form | Rendering |
|---|---|---|
| `{start_of_verse}` … `{end_of_verse}` | `{sov}` … `{eov}` | Normal block |
| `{start_of_chorus}` … `{end_of_chorus}` | `{soc}` … `{eoc}` | Indented with a side bar |
| `{start_of_bridge}` … `{end_of_bridge}` | `{sob}` … `{eob}` | Normal block, labelled "Bridge" |
| `{chorus}` | | Repeats the last chorus |
| `{start_of_tab}` … `{end_of_tab}` | `{sot}` … `{eot}` | Monospace, no wrapping, horizontal scroll |
| `{comment: …}` | `{c: …}` | Highlighted note, e.g. "Intro x2"; allowed inside a section |

A section directive may carry a label: `{start_of_verse: Verse 2}`.
A section with no end directive ends at the next section or the end of the song.
Lines outside any section form loose stanzas, separated by blank lines.

### Chords

- Written inline in square brackets, just before the syllable where they're played:
  `A-[G]mazing`.
- A chord with no lyric after it (e.g. at the end of a line or an instrumental
  bar) is rendered as a chord on its own: `[G] [C] [D]`.
- Chord grammar the app understands (for transpose and diagrams):

  ```
  root     = A–G, optional # or b
  quality  = m | min | maj | dim | aug | sus2 | sus4 | add  (optional)
  ext      = 6 | 7 | 9 | 11 | 13 (optional, may follow quality, e.g. maj7, m7, add9)
  bass     = "/" root (optional slash chord, e.g. D/F#)
  ```

  Anything that doesn't match (e.g. `[N.C.]`, `[x2]`) is shown as-is and never
  transposed.

### Comments and blank lines

- Lines starting with `#` are ChordPro comments: stored, not shown.
- Blank lines separate stanzas.

## Transposing

Transposing changes only how the song is shown. The stored text keeps the
original chords unless the user explicitly chooses "Save in this key".

- Sharps vs flats follow the target key (e.g. transposing to F uses `Bb`, to E uses `F#`).
  Flat keys: F, Bb, Eb, Ab, Db and Dm, Gm, Cm, Fm, Bbm, Ebm; all others use
  sharps (so the six-accidental keys are F# major and Ebm).
- With no `{key}`, the key is guessed from the first chord.
- When the shift is zero (or a whole octave) chords are shown exactly as written.
- Capo: written chords are the shapes for the song's own `{capo}` (0 if
  none). The song opens with the capo control at that fret, showing the chords
  exactly as written. With the capo on fret *c* and the song moved *t*
  semitones, shown shapes are shifted by `{capo} + t − c`. Example: `{key: C}`
  `{capo: 2}` sounds in D; taking the capo off shows D shapes, capo 4 shows Bb
  shapes.

## Importing chords-over-lyrics

Input like this (pasted text or a `.txt` file):

```
  G      G7         C         G
A-mazing grace, how sweet the sound
```

is converted to ChordPro:

1. **Classify each line.** A line is a *chord line* if every whitespace-separated
   token matches the chord grammar (or is `|`, `N.C.`, `xN`) and at least one
   is a real chord. A chord followed by a single `.` counts as the chord: the
   iPhone keyboard turns a double space into ". " while typing (`G  C` →
   `G. C`), and the period is dropped. Section labels on their own line — bracketed (`[Chorus]`,
   `[Solo]`) or alone with an optional number, repeat or colon (`Verse 1:`,
   `Coro x2`, `Intro`) — become sections; chorus/coro/estribillo become
   `{start_of_chorus}`, the rest `{start_of_verse: <label>}`. Lyrics that just
   start with such a word ("Solo tú…") stay lyrics. Blank lines immediately
   after a label are skipped. If tab comes next, the label goes on the tab
   itself (`{start_of_tab: Intro}`). Tab rows (`e|--0--|`) can have a sharp
   or flat string name (`F#`, `Eb`) and a note separated by whitespace after
   the closing bar (`D|--0--| *let ring`). Consecutive rows stay in one block.
2. **Pair lines.** A chord line followed by a lyric line is merged. A chord line
   followed by a blank line, another chord line or the end of the song stays a
   chords-only line.
3. **Align.** Each chord is inserted into the lyric at the character under the
   chord's starting column. If the chord is past the end of the lyric, the lyric
   is padded with spaces.
4. **Review.** The result opens in the editor with a live preview; nothing is
   saved until the user confirms.

For camera import, step 3 uses each word's x position (in pixels) from text
recognition instead of character columns: the lyric's letters share their
word's box, and each chord goes over the letter under its left edge. The scan
is then written out as chords-over-lyrics text and steps 1, 2 and 4 are the
same. Also from the photo: a clearly bigger first line becomes the title, a
smaller line right under it the artist, and a gap of about a line starts a
new section.

## Files

| Extension | Handling |
|---|---|
| `.cho`, `.chopro`, `.chordpro`, `.crd` | Parsed as ChordPro |
| `.txt` | Treated as ChordPro if it contains `{…}` directives or `[Chord]` markup; otherwise run through the chords-over-lyrics importer |

Export writes one `.cho` per song, or a `.zip` of them for the whole songbook
(`<title>.cho`; same titles get " (2)", " (3)"…). Import takes such a `.zip`
or a single song file and adds every song in it: `.txt` goes through the
importer, a song without `{title}` is named after its file, songs whose text
is already in the songbook are skipped (importing the same backup twice adds
nothing), and macOS `__MACOSX/` / `._` entries are ignored.
Text encoding is always UTF-8.

### Opening files from other apps

The app registers these extensions with the system, so a downloaded or
received song file can be sent straight to it. It opens in **Add song**,
exactly as if picked with "Open file"; nothing is saved until Save.

- **iOS:** `.cho`, `.chopro`, `.chordpro` and `.crd` are declared as the
  type `org.chordpro.chordpro` (plain text), with Libre Tab as their owner, so
  Files, Safari, Mail and chat apps offer "Open in Libre Tab". Plain `.txt`
  files list Libre Tab as an alternative. (`ios/Runner/Info.plist`,
  `AppDelegate.swift`)
- **Android:** "Open with" and "Share to" for `text/plain`,
  `text/x-chordpro`, `application/x-chordpro` and `application/octet-stream`
  (downloads are often labelled that way); the file name decides whether it's
  a song. Text shared from a web page opens as a `.txt`. (`AndroidManifest.xml`,
  `MainActivity.kt`)
- Other files show "That file isn't a song". Files over 5 MB are ignored.
