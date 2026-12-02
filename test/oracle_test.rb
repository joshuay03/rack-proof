# frozen_string_literal: true

require_relative "test_helper"

class OracleTest < Minitest::Test
  include RackProofTest

  def test_first_vertical_slice
    verdict = oracle.judge(crlf("GET /hello?name=world HTTP/1.1\nHost: example.com\n\n"))

    assert_predicate verdict, :accept?
    assert_equal 53, verdict.consumed
    env = verdict.env.to_h { |e| [e.key, e.values] }
    assert_equal ["GET"], env["REQUEST_METHOD"]
    assert_equal [""], env["SCRIPT_NAME"]
    assert_equal ["/hello"], env["PATH_INFO"]
    assert_equal ["name=world"], env["QUERY_STRING"]
    assert_equal ["HTTP/1.1"], env["SERVER_PROTOCOL"]
    assert_equal ["example.com"], env["HTTP_HOST"]
    assert_equal ["HTTP_HOST"], verdict.http_keys
  end

  def test_consumed_stops_at_the_end_of_the_head
    head = crlf("GET / HTTP/1.1\nHost: a\n\n")
    verdict = oracle.judge("#{head}GET /next HTTP/1.1\r\n")

    assert_predicate verdict, :accept?
    assert_equal head.bytesize, verdict.consumed
  end

  def test_repeated_fields_permit_both_separators
    verdict = oracle.judge(crlf("GET / HTTP/1.1\nHost: a\nAccept: x\naccept: y\n\n"))
    accept = verdict.env.find { |e| e.key == "HTTP_ACCEPT" }

    assert_equal ["x,y", "x, y"], accept.values
  end

  def test_octets_survive_the_protocol
    value = "\xE9\xFF\x80".b
    verdict = oracle.judge("GET / HTTP/1.1\r\nHost: a\r\nX-Bin: ".b + value + "\r\n\r\n".b)

    assert_equal [value], verdict.env.find { |e| e.key == "HTTP_X_BIN" }.values
  end

  def test_fragmentation_does_not_change_the_verdict
    input = crlf("GET /a?b HTTP/1.1\nHost: h\nX: 1\n\n")
    whole = oracle.judge(input).raw.except("id")

    [[1], [5, 20], [input.bytesize - 1], (1...input.bytesize).to_a].each do |splits|
      chunks = RackProof::Scenario.new(id: "t", input: input, splits: splits).chunks
      assert_equal whole, oracle.judge_chunks(chunks).raw.except("id"), "splits #{splits}"
    end
  end

  def test_rejections_cite_a_requirement
    verdict = oracle.judge(crlf("GET / HTTP/1.1\nHost : a\n\n"))

    assert_predicate verdict, :reject?
    assert_equal "HTTP-FIELD-WS-BEFORE-COLON", verdict.requirement
    assert_equal "status-400", verdict.response
    assert_equal :http, oracle.requirements.fetch(verdict.requirement).category
  end

  def test_every_requirement_has_a_citation
    refute_empty oracle.requirements
    oracle.requirements.each_value do |requirement|
      assert_includes %i[http rack security], requirement.category, requirement.id
      assert_includes %i[must should], requirement.level, requirement.id
      refute_empty requirement.source, requirement.id
      refute_empty requirement.text, requirement.id
    end
  end

  def test_security_policy_is_never_presented_as_a_standard
    oracle.requirements.each_value do |requirement|
      policy = requirement.source.start_with?("Rack Proof Security Policy")
      assert_equal requirement.category == :security, policy, requirement.id
    end
  end

  # Hand-authored scenarios pin the kind of verdict they were written to
  # exercise, so a change to the specification that moves one is noticed.
  RackProofTest::AUTHORED.each do |scenario|
    define_method("test_pinned_verdict_#{scenario.id.gsub(/\W/, "_")}") do
      refute_nil scenario.expect, "#{scenario.id} has no expect pin"
      assert_equal scenario.expect, oracle.judge(scenario.input).kind
    end
  end

  def test_authored_scenario_ids_are_unique
    ids = AUTHORED.map(&:id)

    assert_equal ids.uniq, ids
  end

  def test_generated_scenarios_reach_every_kind_of_verdict
    kinds = GENERATED.map { |s| oracle.judge(s.input).kind }.tally

    %i[accept reject incomplete choice].each do |kind|
      assert_operator kinds.fetch(kind, 0), :>, 0, "no generated scenario is judged #{kind}"
    end
    assert_operator kinds.fetch(:accept), :>, GENERATED.length / 3
    assert_operator kinds.fetch(:unsupported, 0), :<, GENERATED.length / 20
  end

  def test_generated_scenarios_exercise_every_mandatory_requirement
    verdicts = GENERATED.flat_map { |s| oracle.judge(s.input).then { |v| [v, *v.flatten] } }
    cited = verdicts.flat_map do |v|
      [v.requirement, *(v.accept? ? v.env.map(&:requirement) + [v.body_requirement, v.invoke_requirement] : [])]
    end.compact.uniq
    mandatory = oracle.requirements.values.select { |r| r.level == :must }.map(&:id)

    assert_empty mandatory - cited - %w[RACK-ENV-NO-HTTP-CONTENT RACK-RESPONSE-DELIVERED]
  end

  def test_alternatives_are_listed_where_the_standards_permit_them
    verdict = oracle.judge(crlf("GET / HTTP/1.1\nHost: a\nX-Folded: one\n  two\n\n"))

    assert_predicate verdict, :choice?
    assert_equal "HTTP-OBS-FOLD", verdict.requirement
    reject, deliver = verdict.alternatives
    assert_equal "status-400", reject.response
    folded = deliver.env.find { |e| e.key == "HTTP_X_FOLDED" }
    assert folded.permits?("one two")
    assert folded.permits?("one   two")
    refute folded.permits?("onetwo")
    refute folded.permits?("one\ttwo")
  end

  def test_bodies_are_framed
    by_length = oracle.judge(crlf("POST / HTTP/1.1\nHost: a\nContent-Length: 5\n\n") + "helloNEXT")
    chunked = oracle.judge(crlf("POST / HTTP/1.1\nHost: a\nTransfer-Encoding: chunked\n\n3\nhel\n2;x\nlo\n0\n\n") + "NEXT")

    assert_equal "hello", by_length.body
    assert_equal by_length.raw.fetch("head_length") + 5, by_length.consumed
    assert_equal "hello", chunked.body
    assert_equal chunked.raw.fetch("head_length") + 22, chunked.consumed
    assert_equal ["5"], chunked.env.find { |e| e.key == "CONTENT_LENGTH" }.values
  end

  def test_an_incomplete_body_is_unsupported_not_accepted
    verdict = oracle.judge(crlf("POST / HTTP/1.1\nHost: a\nContent-Length: 5\n\n") + "hel")

    assert_predicate verdict, :unsupported?
  end

  def test_generation_is_reproducible
    again = RackProof::Generator.new(seed: SEED).take(GENERATED.length)

    assert_equal GENERATED, again
    refute_equal GENERATED.first(20), RackProof::Generator.new(seed: SEED + 1).take(20)
  end
end
