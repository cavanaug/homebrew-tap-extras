# typed: true
# frozen_string_literal: true

class CopilotApi < Formula
  desc "Turn GitHub Copilot into an OpenAI/Anthropic-compatible API server"
  homepage "https://github.com/caozhiyuan/copilot-api"
  url "https://registry.npmjs.org/@jeffreycao/copilot-api/-/copilot-api-2.9.26.tgz"
  sha256 "948429538b6b2d627f380b9a443dd21ec1320e75fed000c080039e98315138b1"
  license "MIT"

  livecheck do
    url "https://registry.npmjs.org/@jeffreycao/copilot-api/latest"
    regex(/["']version["']:\s*["'](\d+(?:\.\d+)+)["']/i)
  end

  depends_on "node"

  def install
    system "npm", "install", *std_npm_args
    bin.install_symlink libexec.glob("bin/*")

    (share/"copilot-api").mkpath
    (share/"copilot-api/copilot-api.service").write <<~EOS
      [Unit]
      Description=copilot-api — GitHub Copilot OpenAI/Anthropic-compatible proxy
      After=network-online.target
      Wants=network-online.target

      [Service]
      Type=simple
      EnvironmentFile=-%h/.config/copilot-api/env
      ExecStart=#{bin}/copilot-api start
      Restart=on-failure
      RestartSec=5

      [Install]
      WantedBy=default.target
    EOS
  end

  post_install_steps do
    # Restart the user systemd service only if it is both enabled and currently running,
    # so the new binary is picked up without affecting stopped or disabled installs.
    run "/bin/sh", args: ["-c", <<~EOS], print_stdout: true
      if [ "$(uname -s)" = Linux ] && \
         systemctl --user is-enabled --quiet copilot-api 2>/dev/null && \
         systemctl --user is-active --quiet copilot-api 2>/dev/null; then
          echo "Restarting copilot-api user service..."
          systemctl --user restart copilot-api
      fi
    EOS
  end

  test do
    assert_match "copilot-api", shell_output("#{bin}/copilot-api --help 2>&1")
  end
end
