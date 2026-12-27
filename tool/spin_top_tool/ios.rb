# frozen_string_literal: true

require_relative "cross"
require_relative "sdl"

module SpinTopTool
  # An app for the iOS simulator, with SDL3 inside. A real iPhone also needs a signature from Apple's tools.
  class Ios < Cross
    SDK = "iphonesimulator"
    OLDEST = "15.0"
    FRAMEWORKS = %w[AVFoundation AudioToolbox CoreAudio CoreBluetooth CoreGraphics CoreHaptics CoreMedia CoreMotion CoreVideo
                    Foundation GameController Metal OpenGLES QuartzCore UIKit].freeze

    def output = File.join(directory, "#{name.capitalize}.app")

    def build
      refuse_spaces
      library
      FileUtils.mkdir_p(output)
      File.write(File.join(output, "Info.plist"), information)
      super
    end

    private

    def sdl = @sdl ||= Sdl.new(parent)

    def library
      sdl.library("libSDL3.a", "-DCMAKE_SYSTEM_NAME=iOS", "-DCMAKE_OSX_SYSROOT=#{SDK}", "-DCMAKE_OSX_ARCHITECTURES=arm64",
                  "-DCMAKE_OSX_DEPLOYMENT_TARGET=#{OLDEST}")
    end

    def cc = ["xcrun", "--sdk", SDK, "clang", "-target", "arm64-apple-ios#{OLDEST}-simulator"]

    # SDL has the real main: it starts the app, and then the game.
    def flags = ["-w", "-O2", "-Dmain=SDL_main", "-I#{sdl.include}"]
    def extra = [File.join(ROOT, "native/ios_main.c")]

    def link(made)
      program = File.join(File.basename(output), name)
      <<~MAKE
        #{program}: #{made.values.join(" ")}
        \t$(CC) $^ #{library} #{FRAMEWORKS.map { |framework| "-framework #{framework}" }.join(" ")} -lm -o $@
        \tcodesign --force --sign - #{File.basename(output)}
      MAKE
    end

    def information
      <<~XML
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0"><dict>
          <key>CFBundleIdentifier</key><string>spintop.#{name.tr("_", "-")}</string>
          <key>CFBundleExecutable</key><string>#{name}</string>
          <key>CFBundleName</key><string>#{name.capitalize}</string>
          <key>CFBundlePackageType</key><string>APPL</string>
          <key>CFBundleShortVersionString</key><string>0.1.0</string>
          <key>CFBundleVersion</key><string>1</string>
          <key>CFBundleSupportedPlatforms</key><array><string>iPhoneSimulator</string></array>
          <key>MinimumOSVersion</key><string>#{OLDEST}</string>
          <key>UIDeviceFamily</key><array><integer>1</integer><integer>2</integer></array>
          <key>UILaunchScreen</key><dict/>
          <key>UIRequiresFullScreen</key><true/>
          <key>UIStatusBarHidden</key><true/>
          <key>UISupportedInterfaceOrientations</key><array>
            <string>UIInterfaceOrientationPortrait</string>
            <string>UIInterfaceOrientationLandscapeLeft</string>
            <string>UIInterfaceOrientationLandscapeRight</string>
          </array>
        </dict></plist>
      XML
    end
  end
end
