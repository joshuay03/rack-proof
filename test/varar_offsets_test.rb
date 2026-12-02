# frozen_string_literal: true

require_relative "test_helper"
require_relative "varar_offsets"

# The indexed offset conversions of test/varar_offsets.rb must give exactly
# the answers of the ones they replace.
class VararOffsetsTest < Minitest::Test
  OFFSETS = Varar::Core::Offsets

  def original(name) = OFFSETS.singleton_class.instance_method(name).super_method.bind(OFFSETS)

  def assert_agrees(source, offsets)
    offsets.each do |u16|
      %i[cp_index_for_utf16 line_col].each do |name|
        assert_equal original(name).call(source, u16), OFFSETS.public_send(name, source, u16),
                     "#{name}(#{source[0, 20].inspect}..., #{u16})"
      end
    end
  end

  def test_agrees_on_every_offset_of_mixed_text
    source = "a\r\n😀b\n\néx😀😀\nend"
    assert_agrees(source, (-1..(OFFSETS.utf16_len(source) + 2)).to_a)
    assert_agrees("", [-1, 0, 1])
    assert_agrees("\n", [0, 1, 2])
  end

  def test_agrees_on_a_documentation_page
    source = File.read(File.join(RackProof::ROOT, "docs", "first-request.md"), encoding: "UTF-8")
    length = OFFSETS.utf16_len(source)
    assert_agrees(source, (0..length).step(37).to_a + [length, length + 1])
  end
end
