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
