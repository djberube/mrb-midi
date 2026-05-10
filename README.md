# mrb-midi

A MIDI file parser library written for [mRuby](https://mruby.org/), the lightweight embedded Ruby implementation. Reads and parses Standard MIDI Files (SMF), extracting all event data and metadata into a structured format.

## Features

- **Complete SMF support** — formats 0, 1, and 2
- **All event types** — channel events, meta events, and system exclusive
- **Running status** — correctly handles MIDI's status byte compression
- **Variable Length Quantities** — proper delta time decoding
- **Timing mode detection** — ticks-per-beat and SMPTE frame-based timing
- **No external dependencies** — pure Ruby, mRuby compatible

## Usage

```ruby
require_relative 'midi_reader'

data = File.read('song.mid', mode: 'rb')
result = MidiReader.parse(data)

header = result[:header]   # format, track count, timing info
tracks = result[:tracks]   # array of tracks, each with an array of events
```

### Header fields

| Key | Description |
|-----|-------------|
| `:format` | SMF format (0, 1, or 2) |
| `:track_count` | Number of tracks |
| `:timing` | Timing hash — `{ type: :ticks_per_beat, value: N }` or `{ type: :smpte, fps: N, ticks_per_frame: N }` |

### Event structure

Each event in a track has at minimum a `:delta` (ticks since previous event) and a `:type`. Channel events also include `:channel`. Meta events include a `:meta_type` and their associated data fields.

## Running the tests

The test suite parses all `.mid` files in the `music/` directory and reports results:

```bash
mruby test_midi.rb
```

## Development environment

This project uses [devenv](https://devenv.sh/) with Nix for a reproducible environment. With devenv installed:

```bash
devenv shell
mruby test_midi.rb
```

The only runtime dependency is `mruby`.

## MIDI event types supported

**Channel events:** Note On, Note Off, Aftertouch, Control Change, Program Change, Channel Pressure, Pitch Bend

**Meta events:** Sequence Number, Text, Copyright, Track Name, Instrument Name, Lyrics, Marker, Cue Point, Tempo, SMPTE Offset, Time Signature, Key Signature, End of Track

**System exclusive:** SysEx start (`F0`) and escape (`F7`) events
