require_relative "helper"
require_relative "../bench/clockwork_bloom/report"

class ClockworkBloomBenchTest < Minitest::Test
  def test_parses_worker_key_values
    parsed = ClockworkBloom::Report.parse_kv("mode=bench\nmedian_fps=5123.45\nyjit=disabled\nzjit=enabled\n")
    assert_equal "bench", parsed["mode"]
    assert_equal "5123.45", parsed["median_fps"]
    assert_equal "disabled", parsed["yjit"]
    assert_equal "enabled", parsed["zjit"]
  end

  def test_normalizes_github_remote_urls
    assert_equal "rubyspins/spinel", ClockworkBloom::Report.normalize_repo("git@github.com:rubyspins/spinel.git")
    assert_equal "matz/spinel", ClockworkBloom::Report.normalize_repo("https://github.com/matz/spinel.git")
    assert_equal "unknown", ClockworkBloom::Report.normalize_repo(nil)
  end

  def test_enforces_expected_jit_state
    assert_nil ClockworkBloom::Report.validate_jit(:off, "disabled", "disabled")
    assert_nil ClockworkBloom::Report.validate_jit(:off, "disabled", "unavailable")
    assert_nil ClockworkBloom::Report.validate_jit(:yjit, "enabled", "disabled")
    assert_nil ClockworkBloom::Report.validate_jit(:zjit, "disabled", "enabled")
    assert_match(/expected jit=yjit/, ClockworkBloom::Report.validate_jit(:yjit, "disabled", "disabled"))
    assert_match(/expected jit=zjit/, ClockworkBloom::Report.validate_jit(:zjit, "disabled", "disabled"))
    assert_match(/expected jit=off/, ClockworkBloom::Report.validate_jit(:off, "disabled", "enabled"))
  end

  def test_table_computes_speedups_and_hides_scores_for_failures
    rows = [
      { id: :cruby, label: "CRuby (JIT off)", kind: :cruby, status: "ok", jit: "off", median_fps: 5000.0 },
      { id: :yjit, label: "CRuby (YJIT)", kind: :cruby, status: "ok", jit: "yjit", median_fps: 15_000.0 },
      { id: :zjit, label: "CRuby (ZJIT)", kind: :cruby, status: "ok", jit: "zjit", median_fps: 20_000.0 },
      { id: :fork, label: "Spinel (rubyspins/spinel)", kind: :spinel, status: "mismatch", jit: "n/a", median_fps: 50_000.0 },
      { id: :upstream, label: "Spinel (matz/spinel)", kind: :spinel, status: "build failed" }
    ]
    table = ClockworkBloom::Report.format_table(rows)
    assert_includes table, "| CRuby (JIT off) | ok | off | 5000.00 | 1.00x |"
    assert_includes table, "| CRuby (YJIT) | ok | yjit | 15000.00 | 3.00x |"
    assert_includes table, "| CRuby (ZJIT) | ok | zjit | 20000.00 | 4.00x |"
    assert_includes table, "| Spinel (rubyspins/spinel) | mismatch | n/a | - | - |"
    assert_includes table, "| Spinel (matz/spinel) | build failed | - | - | - |"
  end

  def test_warns_when_spinel_provenance_is_identical
    same = { repo: "matz/spinel", sha: "3789bc7b0d", version: "spinel 1" }
    distinct = { repo: "rubyspins/spinel", sha: "d0ddee02ac", version: "spinel 2" }
    dup_rows = [
      { kind: :spinel, provenance: same },
      { kind: :spinel, provenance: same }
    ]
    ok_rows = [
      { kind: :spinel, provenance: distinct },
      { kind: :spinel, provenance: same }
    ]
    assert_match(/same revision/, ClockworkBloom::Report.distinct_spinel_warning(dup_rows))
    assert_nil ClockworkBloom::Report.distinct_spinel_warning(ok_rows)
  end
end
