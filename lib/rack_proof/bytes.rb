# frozen_string_literal: true

module RackProof
  # Lossless handling of octet strings. Wire data is never assumed to be text.
  module Bytes
    module_function

    def hex(bytes)
      bytes.b.unpack1("H*")
    end

    def unhex(hex)
      [hex].pack("H*")
    end

    # A printable rendering for reports: ASCII as is, everything else escaped.
    def show(bytes)
      bytes.b.gsub(/[^\x20-\x7e]|\\/n) do |c|
        case c
        when "\r" then "\\r"
        when "\n" then "\\n"
        when "\t" then "\\t"
        when "\\" then "\\\\"
        else format("\\x%02x", c.ord)
        end
      end
    end
  end
end
