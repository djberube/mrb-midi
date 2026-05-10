# MIDI file reader for mRuby
# Parses Standard MIDI Files (SMF) per https://ccrma.stanford.edu/~craig/14q/midifile/MidiFileFormat.html

class MidiReader
  CHANNEL_EVENT_SIZES = {
    0x80 => 2, # Note Off
    0x90 => 2, # Note On
    0xA0 => 2, # Aftertouch
    0xB0 => 2, # Control Change
    0xC0 => 1, # Program Change
    0xD0 => 1, # Channel Pressure
    0xE0 => 2, # Pitch Bend
  }
end
