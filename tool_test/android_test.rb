# frozen_string_literal: true

require_relative "helper"

class AndroidTest < Minitest::Test
  include FakeSpinel

  def with_sdk(*folders)
    with_spinel do |root|
      folders.each { |folder| FileUtils.mkdir_p(File.join(root, folder)) }
      kept = ENV["ANDROID_HOME"]
      ENV["ANDROID_HOME"] = root
      game = File.expand_path("../examples/hello.rb", __dir__)
      yield SpinTopTool::Android.new(game, spinel: SpinTopTool::Spinel.new(root: root), build: root)
    ensure
      ENV["ANDROID_HOME"] = kept
    end
  end

  def test_takes_the_newest_tools
    with_sdk("build-tools/9.0.0", "build-tools/36.1.0", "build-tools/36.0.0") do |android|
      assert_includes android.send(:tool, "aapt2"), "/build-tools/36.1.0/aapt2"
    end
  end

  def test_names_what_the_sdk_lacks
    with_sdk do |android|
      error = assert_raises(SpinTopTool::Error) { android.send(:ndk) }
      assert_equal "The Android SDK has no ndk", error.message
    end
  end
end
