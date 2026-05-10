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
