# frozen_string_literal: true

require_relative "cross"
require_relative "sdl"

module SpinTopTool
  # An APK for 64-bit ARM phones, with SDL3 inside, made by the tools of the Android SDK and NDK without Gradle.
  # It is signed with a key made here, which is enough to install it and not enough for a store.
  class Android < Cross
    ABI = "arm64-v8a"
    OLDEST = 26
    KEY = %w[--ks-pass pass:android].freeze

    def output = File.join(directory, "#{name}.apk")

    def build
      refuse_spaces
      library
      super
      pack
      output
    end

    private

    def sdl = @sdl ||= Sdl.new(parent)

    def library
      sdl.library("libSDL3.so", "-DCMAKE_TOOLCHAIN_FILE=#{ndk}/build/cmake/android.toolchain.cmake", "-DANDROID_ABI=#{ABI}",
                  "-DANDROID_PLATFORM=android-#{OLDEST}")
    end

    def sdk
      @sdk ||= [ENV["ANDROID_HOME"], File.expand_path("~/Library/Android/sdk"), File.expand_path("~/Android/Sdk")]
               .compact.find { |path| File.directory?(path) } || raise(Error, "No Android SDK: set ANDROID_HOME to it")
    end

    # The newest of a part of the SDK.
    def part(folder)
      Dir[File.join(sdk, folder, "*")].max_by { |path| File.basename(path).scan(/\d+/).map(&:to_i) } ||
        raise(Error, "The Android SDK has no #{folder}")
    end

    def ndk = @ndk ||= part("ndk")
    def tool(file) = File.join(part("build-tools"), file)
    def platform_jar = File.join(part("platforms"), "android.jar")

    def cc = [Dir[File.join(ndk, "toolchains/llvm/prebuilt/*/bin/clang")].first, "--target=aarch64-linux-android#{OLDEST}"]

    # Java refuses to be called from a stack that is not its thread's, so Spinel must not make its own.
    def flags = ["-w", "-O2", "-fPIC", "-Dmain=SDL_main", "-DSP_MAIN_STACK_IN_PLACE", "-I#{sdl.include}"]

    # Android has no crypt, which a part of the runtime wants: --start-lib links only the parts a game uses.
    def link(made)
      kept, own = made.partition { |file, _| runtime.include?(file) }.map { |pairs| pairs.map(&:last).join(" ") }
      <<~MAKE
        libmain.so: #{made.values.join(" ")}
        \t$(CC) -shared #{own} -Wl,--start-lib #{kept} -Wl,--end-lib #{library} -Wl,--no-undefined -Wl,-z,max-page-size=16384 -lGLESv3 -llog -landroid -lm -o $@
      MAKE
    end

    def pack
      package = File.join(directory, "package")
      libraries = File.join(package, "lib", ABI)
      FileUtils.mkdir_p(libraries)
      FileUtils.cp([File.join(directory, "libmain.so"), library, classes], libraries)
      FileUtils.mv(File.join(libraries, "classes.dex"), package)
      strip = File.join(File.dirname(cc.first), "llvm-strip")
      Shell.run(strip, "--strip-unneeded", *Dir[File.join(libraries, "*.so")])

      plain = File.join(directory, "plain.apk")
      File.write(manifest, description)
      Shell.run(tool("aapt2"), "link", "-I", platform_jar, "--manifest", manifest, "-o", plain,
                "--min-sdk-version", OLDEST.to_s, "--target-sdk-version", File.basename(File.dirname(platform_jar))[/\d+/])
      Shell.run("env", "-C", package, "zip", "-q", "-r", plain, ".")
      Shell.run(tool("zipalign"), "-f", "-P", "16", "4", plain, output)
      Shell.run(tool("apksigner"), "sign", "--ks", key, *KEY, output)
    end

    # SDL's half of an app, in Java.
    def classes
      folder = File.join(sdl.directory, "java")
      path = File.join(folder, "classes.dex")
      return path if File.file?(path)

      FileUtils.mkdir_p(folder)
      Shell.run("javac", "-nowarn", "--release", "11", "-classpath", platform_jar, "-d", File.join(folder, "classes"),
                *Dir[File.join(sdl.source, "android-project/app/src/main/java/**/*.java")])
      Shell.run(tool("d8"), "--release", "--min-api", OLDEST.to_s, "--lib", platform_jar, "--output", folder,
                *Dir[File.join(folder, "classes/**/*.class")])
      path
    end

    def key
      File.join(parent, "debug.keystore").tap do |path|
        next if File.file?(path)

        Shell.run("keytool", "-genkeypair", "-keystore", path, "-storepass", "android", "-keypass", "android", "-alias", "debug",
                  "-keyalg", "RSA", "-keysize", "2048", "-validity", "10000", "-dname", "CN=Debug")
      end
    end

    def manifest = File.join(directory, "AndroidManifest.xml")

    def description
      <<~XML
        <?xml version="1.0" encoding="utf-8"?>
        <manifest xmlns:android="http://schemas.android.com/apk/res/android" package="spintop.game_#{name}"
            android:versionCode="1" android:versionName="0.1.0">
          <uses-feature android:glEsVersion="0x00030000" android:required="true"/>
          <uses-feature android:name="android.hardware.touchscreen" android:required="false"/>
          <uses-feature android:name="android.hardware.gamepad" android:required="false"/>
          <application android:label="#{name.capitalize}" android:theme="@android:style/Theme.NoTitleBar.Fullscreen">
            <activity android:name="org.libsdl.app.SDLActivity" android:exported="true" android:launchMode="singleInstance"
                android:alwaysRetainTaskState="true"
                android:configChanges="layoutDirection|locale|fontScale|orientation|uiMode|screenLayout|screenSize|smallestScreenSize|keyboard|keyboardHidden|navigation">
              <intent-filter>
                <action android:name="android.intent.action.MAIN"/>
                <category android:name="android.intent.category.LAUNCHER"/>
              </intent-filter>
            </activity>
          </application>
        </manifest>
      XML
    end
  end
end
