require "fileutils"
require "open3"
require "rbconfig"
$LOAD_PATH.unshift(File.expand_path("../../lib", __dir__)) unless $LOAD_PATH.include?(File.expand_path("../../lib", __dir__))
require_relative "replay"
require_relative "report"

module ClockworkBloom
  # Builds Spinel runtimes outside timing, verifies replay parity, and measures median FPS.
  class Runner
    ROOT = File.expand_path("../..", __dir__)
    WORKER = File.join(ROOT, "bench/clockwork_bloom/worker.rb")
    BUILD_DIR = File.join(ROOT, "build/bench/clockwork_bloom")

    def initialize(options)
      @ruby_bin = options[:ruby_bin] || RbConfig.ruby
      @fork_root = options[:fork_root]
      @upstream_root = options[:upstream_root]
      @warmup = options[:warmup] || 1
      @runs = options[:runs] || 5
      @mode = options[:mode] || :bench
    end

    def run
      FileUtils.mkdir_p(BUILD_DIR)
      rows = specs.map { |spec| evaluate(spec) }
      print_report(rows)
      rows
    end

    private

    def specs
      [
        { id: :cruby, label: "CRuby (JIT off)", kind: :cruby, flag: "--disable-yjit", expected_jit: :off },
        { id: :yjit, label: "CRuby (YJIT)", kind: :cruby, flag: "--yjit", expected_jit: :yjit },
        { id: :zjit, label: "CRuby (ZJIT)", kind: :cruby, flag: "--zjit", expected_jit: :zjit, optional_jit: true },
        { id: :fork, label: "Spinel (rubyspins/spinel)", kind: :spinel, root: @fork_root },
        { id: :upstream, label: "Spinel (matz/spinel)", kind: :spinel, root: @upstream_root }
      ]
    end

    def evaluate(spec)
      return evaluate_cruby(spec) if spec[:kind] == :cruby

      evaluate_spinel(spec)
    end

    def evaluate_cruby(spec)
      cmd = [@ruby_bin, spec[:flag], "--enable-frozen-string-literal", "-I", File.join(ROOT, "lib"), WORKER]
      verify_and_time(spec, cmd, nil)
    end

    def evaluate_spinel(spec)
      root = spec[:root]
      return unavailable_row(spec, "set SPINEL_#{spec[:id].to_s.upcase}_ROOT") if root.nil? || root.empty?

      binary = File.join(File.expand_path(root), "bin/spinel")
      return unavailable_row(spec, "missing #{binary}") unless File.executable?(binary)

      provenance = spinel_provenance(File.expand_path(root), binary)
      out_bin = File.join(BUILD_DIR, spec[:id].to_s)
      build_err = compile_spinel(binary, out_bin)
      return failed_row(spec, "build failed", provenance, build_err) if build_err

      verify_and_time(spec, [out_bin], provenance)
    end

    def compile_spinel(binary, out_bin)
      cmd = [binary, "--strict-require", "-I", File.join(ROOT, "lib"), WORKER, "-o", out_bin]
      out, err, status = Open3.capture3(*cmd, chdir: ROOT)
      return nil if status.success?

      first_line(err.empty? ? out : err)
    end

    def verify_and_time(spec, base_cmd, provenance)
      out, err, status = Open3.capture3(*base_cmd, "verify", chdir: ROOT)
      return unavailable_row(spec, first_line(err)) if unavailable_jit?(spec, status, err)

      data = Report.parse_kv(out)
      error = verify_error(spec, data, err, status)
      return invalid_row(spec, data, provenance, error) if error
      return ok_row(spec, data, provenance, nil) if @mode == :verify_only

      measure_runtime(spec, base_cmd, data, provenance)
    end

    def unavailable_jit?(spec, status, err)
      return false unless spec[:optional_jit] && !status.success?

      err.include?("invalid option") || err.include?("ZJIT") || err.include?("not enabled")
    end

    def verify_error(spec, data, err, status)
      return ["unavailable", "jit=#{spec[:expected_jit]} unavailable"] if spec[:optional_jit] && data[spec[:expected_jit].to_s] == "unavailable"

      jit_err = Report.validate_jit(spec[:expected_jit], data["yjit"], data["zjit"])
      return ["invalid", jit_err] if jit_err
      return ["mismatch", data["mismatch"] || "replay verification failed"] if data["status"] == "mismatch"
      return ["failed", first_line(err)] unless status.success? && data["status"] == "ok"

      nil
    end

    def measure_runtime(spec, base_cmd, verify_data, provenance)
      out, err, status = Open3.capture3(*base_cmd, "bench", @warmup.to_s, @runs.to_s, chdir: ROOT)
      data = Report.parse_kv(out)
      return failed_row(spec, "bench failed", provenance, first_line(err)) unless status.success? && data["median_fps"]

      jit_err = Report.validate_jit(spec[:expected_jit], data["yjit"], data["zjit"])
      return invalid_row(spec, data, provenance, ["invalid", jit_err]) if jit_err

      ok_row(spec, verify_data, provenance, data["median_fps"].to_f)
    end

    def spinel_provenance(root, binary)
      remote = capture_line("git", "-C", root, "remote", "get-url", "origin")
      sha = capture_line("git", "-C", root, "rev-parse", "--short=10", "HEAD")
      version = capture_line(binary, "--version")
      { repo: Report.normalize_repo(remote), sha: sha || "unknown", version: version || "unknown" }
    end

    def capture_line(*cmd)
      out, _err, status = Open3.capture3(*cmd)
      status.success? ? first_line(out) : nil
    rescue Errno::ENOENT
      nil
    end

    def first_line(text) = text.to_s.lines.map(&:strip).find { |line| !line.empty? } || "no output"
    def unavailable_row(spec, detail) = { id: spec[:id], label: spec[:label], kind: spec[:kind], status: "unavailable", detail: }
    def failed_row(spec, status, provenance, detail) = { id: spec[:id], label: spec[:label], kind: spec[:kind], status:, provenance:, detail: }

    def invalid_row(spec, data, provenance, error)
      {
        id: spec[:id],
        label: spec[:label],
        kind: spec[:kind],
        status: error[0],
        jit: spec[:kind] == :spinel ? "n/a" : Report.jit_label(data["yjit"], data["zjit"]),
        description: data["ruby_description"],
        provenance:,
        detail: error[1]
      }
    end

    def ok_row(spec, data, provenance, median_fps)
      {
        id: spec[:id],
        label: spec[:label],
        kind: spec[:kind],
        status: "ok",
        jit: spec[:kind] == :spinel ? "n/a" : Report.jit_label(data["yjit"], data["zjit"]),
        description: data["ruby_description"],
        provenance:,
        median_fps:
      }
    end

    def print_report(rows)
      puts "Clockwork Bloom replay v#{Replay::VERSION}: #{Replay::EXPECTED_FRAMES} frames, " \
           "victory=#{Replay::EXPECTED_VICTORY_FRAME}, phases=#{Replay::EXPECTED_PHASE_FRAMES.inspect}, " \
           "score=#{Replay::EXPECTED_SCORE}, graze=#{Replay::EXPECTED_GRAZE}, checksum=#{Replay::EXPECTED_CHECKSUM}"
      puts "Config: warmup=#{@warmup}, runs=#{@runs} (median FPS, checksum checked separately)"
      puts ""
      puts Report.format_table(rows)
      puts ""
      puts Report.format_provenance(rows)
    end
  end
end
