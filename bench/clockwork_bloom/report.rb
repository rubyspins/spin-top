module ClockworkBloom
  # Pure parsing, validation and formatting for Clockwork Bloom benchmark reports.
  module Report
    def self.parse_kv(output)
      data = {}
      output.each_line do |line|
        key, value = line.chomp.split("=", 2)
        next unless key && value

        data[key] = value
      end
      data
    end

    def self.normalize_repo(remote_url)
      return "unknown" if remote_url.nil? || remote_url.empty?

      url = remote_url.strip.delete_suffix(".git")
      match = url.match(%r{github\.com[:/]([^/]+/[^/]+)\z})
      match ? match[1] : url
    end

    def self.jit_label(yjit, zjit)
      return "yjit+zjit" if yjit == "enabled" && zjit == "enabled"
      return "yjit" if yjit == "enabled"
      return "zjit" if zjit == "enabled"

      "off"
    end

    def self.validate_jit(expected, yjit, zjit)
      return nil if expected.nil?

      actual = jit_label(yjit, zjit)
      return nil if expected.to_s == actual

      "expected jit=#{expected}, got yjit=#{yjit || "missing"} zjit=#{zjit || "missing"}"
    end

    def self.distinct_spinel_warning(rows)
      spinels = rows.select { |row| row[:kind] == :spinel && row[:provenance] }
      return nil if spinels.length < 2

      sigs = spinels.map { |row| [row[:provenance][:repo], row[:provenance][:sha]] }
      return nil if sigs.uniq.length == sigs.length

      "WARNING: both Spinel runtimes point to the same revision (#{sigs.first.join("@")})"
    end

    def self.speedup(fps, baseline_fps)
      return nil unless fps && baseline_fps && baseline_fps > 0.0

      fps / baseline_fps
    end

    def self.format_table(rows)
      baseline = baseline_fps(rows)
      lines = [
        "| Runtime | Status | JIT | Median FPS | Speedup |",
        "| --- | --- | --- | --- | --- |"
      ]
      rows.each { |row| lines << format_row(row, baseline) }
      lines.join("\n")
    end

    def self.format_provenance(rows)
      lines = ["Provenance:"]
      rows.each { |row| lines << provenance_line(row) }
      warning = distinct_spinel_warning(rows)
      lines << warning if warning
      lines.join("\n")
    end

    def self.baseline_fps(rows)
      base = rows.find { |row| row[:id] == :cruby && row[:status] == "ok" }
      base ? base[:median_fps] : nil
    end

    def self.format_row(row, baseline)
      valid = row[:status] == "ok" && row[:median_fps]
      fps_text = valid ? format("%.2f", row[:median_fps]) : "-"
      ratio = valid ? speedup(row[:median_fps], baseline) : nil
      speed_text = ratio ? format("%.2fx", ratio) : "-"
      jit_text = row[:jit] || "-"
      "| #{row[:label]} | #{row[:status]} | #{jit_text} | #{fps_text} | #{speed_text} |"
    end

    def self.provenance_line(row)
      detail = row[:detail] ? " (#{row[:detail]})" : ""
      info = provenance_summary(row)
      "- #{row[:label]}: #{info}#{detail}"
    end

    def self.provenance_summary(row)
      prov = row[:provenance]
      return row[:description] || "unavailable" unless prov

      parts = [prov[:repo], prov[:sha], prov[:version]].compact
      parts.empty? ? "unknown" : parts.join(" ")
    end

    private_class_method :baseline_fps, :format_row, :provenance_line, :provenance_summary
  end
end
