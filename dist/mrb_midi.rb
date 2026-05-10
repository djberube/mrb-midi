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

class MidiReader
  def initialize(data)
    @data = data
    @pos = 0
  end

  def self.parse(data)
    new(data).parse
  end

  def parse
    header = read_header
    tracks = []
    header[:track_count].times do
      tracks << read_track
    end
    { header: header, tracks: tracks }
  end

  private

  def read_bytes(n)
    bytes = @data[@pos, n]
    @pos += n
    bytes
  end

  def read_uint32
    b = read_bytes(4)
    (b[0].ord << 24) | (b[1].ord << 16) | (b[2].ord << 8) | b[3].ord
  end

  def read_uint16
    b = read_bytes(2)
    (b[0].ord << 8) | b[1].ord
  end

  def read_byte
    b = @data[@pos].ord
    @pos += 1
    b
  end

  def read_vlq
    value = 0
    loop do
      b = read_byte
      value = (value << 7) | (b & 0x7F)
      break if (b & 0x80) == 0
    end
    value
  end
end

class MidiReader
  private

  def read_header
    id = read_bytes(4)
    raise "Not a MIDI file: expected MThd, got #{id.inspect}" unless id == "MThd"
    length = read_uint32
    raise "Unexpected header length #{length}" unless length == 6
    format = read_uint16
    track_count = read_uint16
    division = read_uint16

    timing = if (division & 0x8000) != 0
      fps = -(division >> 8).to_i | ~0x7F  # two's complement for SMPTE fps
      ticks_per_frame = division & 0xFF
      { type: :smpte, fps: fps, ticks_per_frame: ticks_per_frame }
    else
      { type: :ticks_per_beat, value: division }
    end

    { format: format, track_count: track_count, division: division, timing: timing }
  end
end

class MidiReader
  private

  def read_track
    id = read_bytes(4)
    raise "Expected MTrk, got #{id.inspect}" unless id == "MTrk"
    length = read_uint32
    end_pos = @pos + length

    events = []
    running_status = nil

    while @pos < end_pos
      delta = read_vlq
      event = read_event(running_status)
      running_status = event[:running_status] if event.key?(:running_status)
      event.delete(:running_status)
      event[:delta] = delta
      events << event
    end

    { events: events }
  end

  def read_event(running_status)
    status = @data[@pos].ord

    if status == 0xFF
      read_meta_event
    elsif status == 0xF0 || status == 0xF7
      read_sysex_event
    elsif status >= 0x80
      @pos += 1
      running_status = status
      read_channel_event(status)
    else
      # Running status: reuse previous status byte, don't advance pos
      raise "No running status available" unless running_status
      event = read_channel_event(running_status)
      event[:running_status] = running_status
      event
    end
  end
end

class MidiReader
  private

  def read_channel_event(status)
    type = status & 0xF0
    channel = status & 0x0F
    param_count = CHANNEL_EVENT_SIZES[type] || 0

    data = []
    param_count.times { data << read_byte }

    case type
    when 0x80
      { type: :note_off, channel: channel, note: data[0], velocity: data[1] }
    when 0x90
      # Note On with velocity 0 is treated as Note Off by convention
      { type: data[1] == 0 ? :note_off : :note_on, channel: channel, note: data[0], velocity: data[1] }
    when 0xA0
      { type: :aftertouch, channel: channel, note: data[0], pressure: data[1] }
    when 0xB0
      { type: :control_change, channel: channel, controller: data[0], value: data[1] }
    when 0xC0
      { type: :program_change, channel: channel, program: data[0] }
    when 0xD0
      { type: :channel_pressure, channel: channel, pressure: data[0] }
    when 0xE0
      # Pitch bend: 14-bit signed value, LSB first
      { type: :pitch_bend, channel: channel, value: data[0] | (data[1] << 7) }
    else
      { type: :unknown_channel, status: status, data: data }
    end
  end
end

class MidiReader
  private

  def read_meta_event
    @pos += 1  # skip 0xFF
    meta_type = read_byte
    length = read_vlq
    data = read_bytes(length)

    case meta_type
    when 0x00
      { type: :sequence_number, number: (data[0].ord << 8) | data[1].ord }
    when 0x01
      { type: :text, text: data }
    when 0x02
      { type: :copyright, text: data }
    when 0x03
      { type: :track_name, name: data }
    when 0x04
      { type: :instrument_name, name: data }
    when 0x05
      { type: :lyric, text: data }
    when 0x06
      { type: :marker, text: data }
    when 0x07
      { type: :cue_point, text: data }
    when 0x20
      { type: :midi_channel_prefix, channel: data[0].ord }
    when 0x2F
      { type: :end_of_track }
    when 0x51
      # 3-byte tempo in microseconds per quarter note
      us = (data[0].ord << 16) | (data[1].ord << 8) | data[2].ord
      { type: :set_tempo, us_per_beat: us, bpm: 60_000_000.0 / us }
    when 0x54
      { type: :smpte_offset,
        hours: data[0].ord, minutes: data[1].ord, seconds: data[2].ord,
        frames: data[3].ord, subframes: data[4].ord }
    when 0x58
      { type: :time_signature,
        numerator: data[0].ord,
        denominator: 2 ** data[1].ord,
        clocks_per_click: data[2].ord,
        notes_per_quarter: data[3].ord }
    when 0x59
      # Key signature: first byte is -7..7 (flats/sharps), second is 0=major/1=minor
      key = data[0].ord
      key = key - 256 if key > 127  # sign extend
      { type: :key_signature, key: key, scale: data[1].ord == 0 ? :major : :minor }
    when 0x7F
      { type: :sequencer_specific, data: data }
    else
      { type: :unknown_meta, meta_type: meta_type, data: data }
    end
  end
end

class MidiReader
  private

  def read_sysex_event
    type = read_byte
    length = read_vlq
    data = read_bytes(length)
    { type: type == 0xF0 ? :sysex : :sysex_continuation, data: data }
  end
end

