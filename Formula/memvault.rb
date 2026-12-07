class Memvault < Formula
  desc "Shared memory layer for every AI agent you run (CLI + MCP server)"
  homepage "https://github.com/dreamor/MemVault"
  # Shipped as the @dreamor/memvault-bin npm tarball and pulled from the npm
  # China mirror, which serves it at multi-MB/s where the same archive from
  # github.com crawls. npmjs.org serves byte-identical bytes, so it is a
  # checksum-compatible fallback.
  url "https://registry.npmmirror.com/@dreamor/memvault-bin/-/memvault-bin-0.7.18.tgz"
  mirror "https://registry.npmjs.org/@dreamor/memvault-bin/-/memvault-bin-0.7.18.tgz"
  sha256 "2cd39c799e4e57b24ce65a851ca11a7d1581a3f6e35331afb4711d158ea4351f"
  version "0.7.18"
  license "MIT"

  # Intel Macs are not shipped as prebuilt binaries (no x86_64-apple-darwin
  # ONNX Runtime); Intel users install from source.
  #
  # Note: `only_arm64` is NOT valid Homebrew DSL and hard-fails formula
  # parsing (observed live: undefined local variable). `depends_on arch:`
  # is the supported way to express an Apple Silicon-only formula.
  depends_on arch: :arm64

  # The archive is an npm package, so every file sits under `package/`.
  # Homebrew's tarball strategy enters that lone top-level directory itself.
  def install
    bin.install "memvault-cli"
    bin.install "memvault-mcp"
    bin.install "memvault-proxy"
  end

  # `brew services start memvault` (or `brew services restart memvault`)
  # runs the REST backend that hosts the embedded Web Dashboard, and starts
  # it again at login (LaunchAgent on macOS / systemd user unit on Linux).
  # --auto-port adopts a same/newer MemVault instance, but replaces a strictly
  # older build first. That takeover is what keeps an upgrade from exiting 0
  # while the previous detached process keeps serving unsupervised. Only a
  # successful adoption exits 0; a failed takeover is an error, so launchd
  # retries instead of leaving the managed service stopped.
  service do
    # The Web Dashboard is embedded in the binary — no --serve-web needed.
    run [opt_bin/"memvault-mcp", "--transport", "http", "--port", "3777", "--auto-port"]
    keep_alive successful_exit: false
    log_path var/"log/memvault.log"
    error_log_path var/"log/memvault-error.log"
  end

  def caveats
    <<~EOS
      After a fresh install, start the local REST server with:
        brew services start memvault

      After an upgrade, restart a running Homebrew service to load the new binary:
        brew services restart memvault

      Dashboard: http://127.0.0.1:3777

      Check the running server or open the Dashboard:
        memvault-cli server status
        memvault-cli dashboard
    EOS
  end

  test do
    system "#{bin}/memvault-cli", "--version"
  end
end
