{ pkgs, lib, ... }:

let
  jsonFormat = pkgs.formats.json { };

  # Hem managed-settings "env" bloguna hem wrapper'a (settings okunmadan once) uygulanir.
  # settings.json icindeki env degerleri string olmak zorundadir.
  telemetryEnv = {
    CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC = "1";
    DISABLE_AUTOUPDATER = "1";
    DISABLE_TELEMETRY = "1";
    DO_NOT_TRACK = "1";
    DISABLE_ERROR_REPORTING = "1";
    CLAUDE_CODE_ENABLE_TELEMETRY = "0";
    OTEL_LOGS_EXPORTER = "none";
    OTEL_METRICS_EXPORTER = "none";
    OTEL_TRACES_EXPORTER = "none";
    DISABLE_FEEDBACK_COMMAND = "1";
    CLAUDE_CODE_DISABLE_FEEDBACK_SURVEY = "1";
    CLAUDE_CODE_DISABLE_OFFICIAL_MARKETPLACE_AUTOINSTALL = "1";
    ENABLE_CLAUDEAI_MCP_SERVERS = "false";
    CLAUDE_BASH_MAINTAIN_PROJECT_WORKING_DIR = "1";
  };

  # nix istemcisi sandbox icinde nix-daemon soketine baglanamaz; bu komutlar sandbox
  # disinda calisir. Sinir: dex11 Unix yetkisi + nftables dex11-egress.
  nixAutoAllowed = [
    "nix eval *"
    "nix build *"
    "nix flake check *"
    "nix flake show *"
    "nix flake metadata *"
    "nix path-info *"
    "nix why-depends *"
    "nix log *"
    "nix store diff-closures *"
    "nixos-rebuild build *"
    "nixos-rebuild dry-build *"
  ];

  # Proje kodu calistirir veya flake.lock'u gunceller; her cagri onay ister.
  nixPrompted = [
    "nix flake lock *"
    "nix flake update *"
    "nix develop *"
    "nix shell *"
    "nix run *"
    "nix fmt *"
  ];

  managedPolicy = {
    allowManagedPermissionRulesOnly = true;
    allowManagedHooksOnly = true;
    allowManagedMcpServersOnly = true;
    strictKnownMarketplaces = [ ];

    permissions = {
      defaultMode = "default";
      disableBypassPermissionsMode = "disable";
      additionalDirectories = [ ];

      blockReadsOutsideWorkingDirectories = true;
      blockWritesOutsideWorkingDirectories = true;

      allow = map (c: "Bash(${c})") nixAutoAllowed ++ [
        "Bash(git status *)"
        "Bash(git diff *)"
        "Bash(git log *)"
      ];

      # Read/Edit kurallari dosya araclarini ve sandbox'i kapsar; Write kurali yok sayilir.
      deny = [
        "Read(//home/dex00/**)"
        "Edit(//home/dex00/**)"
        "Edit(//etc/claude-code/**)"
        "Read(~/.ssh/**)"
        "Edit(~/.ssh/**)"
        "Read(~/.gnupg/**)"
        "Edit(~/.gnupg/**)"
        "Read(~/.claude/.credentials.json)"
        "Edit(~/.claude/.credentials.json)"
        "Read(~/.claude.json)"
        "Edit(~/.claude.json)"
        "Edit(~/.claude/settings.json)"
        "Edit(~/.claude/settings.local.json)"
        "Read(~/.local/share/keyrings/**)"
        "Edit(~/.local/share/keyrings/**)"
        "Read(~/.var/app/org.mozilla.firefox/**)"
        "Read(~/.config/chromium/**)"
        "Read(~/.config/chromium-headless/**)"
        "Read(~/.netrc)"
        "Edit(~/.netrc)"
        "Read(~/.git-credentials)"
        "Edit(~/.git-credentials)"
        "Read(~/.aws/**)"
        "Edit(~/.aws/**)"
        "Read(~/.kube/**)"
        "Edit(~/.kube/**)"
        "Read(**/.env)"
        "Edit(**/.env)"
        "Read(**/.env.*)"
        "Edit(**/.env.*)"
        "Read(**/*.pem)"
        "Edit(**/*.pem)"
        "Read(**/*.key)"
        "Edit(**/*.key)"

        "mcp__*"
        "Bash(claude *)"

        "WebFetch"
        "Bash(curl *)"
        "Bash(wget *)"
        "Bash(nc *)"
        "Bash(ncat *)"
        "Bash(socat *)"
        "Bash(ssh *)"
        "Bash(scp *)"
        "Bash(sftp *)"
        "Bash(rsync *)"

        "Bash(sudo *)"
        "Bash(su *)"
        "Bash(run0 *)"
        "Bash(doas *)"
        "Bash(pkexec *)"
        "Bash(chmod 777 *)"
        "Bash(git push --force *)"
        "Bash(git push -f *)"
        "Bash(git push * --force *)"
        "Bash(git push * -f *)"
      ];

      # ask, allow'u ve auto modu ezer.
      ask = [
        "WebSearch"
        "Bash(rm *)"
        "Bash(git push *)"
        "Bash(git reset --hard *)"
        "Bash(home-manager *)"
        "Bash(env *)"
        "Bash(printenv *)"

        # Sandbox disindaki nix'te calisma dizini disini okuma, dosya yazma ve
        # degerlendirme sirasinda kod calistirma yollari.
        "Bash(nix* *--impure*)"
        "Bash(nix* *--option*)"
        "Bash(nix* *unsafe-native-code*)"
        "Bash(nix* *plugin-files*)"
        "Bash(nix* *--accept-flake-config*)"
        "Bash(nix* *--out-link*)"
        "Bash(nix* * -o *)"
        "Bash(nix* *--write-to*)"
        "Bash(nix* *--file*)"
        "Bash(nix* * -f *)"
        "Bash(nix* *path:*)"
        "Bash(nix* *~*)"
        "Bash(nix* */home/*)"
        "Bash(nix* *..*)"
        "Bash(nix* *$*)"
      ];
    };

    sandbox = {
      enabled = true;
      failIfUnavailable = true;
      allowUnsandboxedCommands = false;
      autoAllowBashIfSandboxed = false;
      excludedCommands = nixAutoAllowed ++ nixPrompted;
      network = {
        allowedDomains = [ ];
        allowManagedDomainsOnly = true;
      };
    };

    disableAllHooks = true;
    enableAllProjectMcpServers = false;
    disableClaudeAiConnectors = true;
    skipWebFetchPreflight = true; # WebFetch acilirsa kaldirilmali.
    cleanupPeriodDays = 3;

    env = telemetryEnv;
  };

  wrapperEnvFlags = lib.concatStringsSep " \\\n        " (
    lib.mapAttrsToList (k: v: "--set ${k} ${lib.escapeShellArg v}") telemetryEnv
  );

  claude-code-wrapped = pkgs.symlinkJoin {
    name = "claude-code-hardened";
    paths = [ pkgs.unstable.claude-code ];
    nativeBuildInputs = [ pkgs.makeWrapper ];

    postBuild = ''
      wrapProgram $out/bin/claude \
        ${wrapperEnvFlags}
    '';
  };
in
{
  # mode verilince symlink yerine root:root sahipli gercek dosya olusur.
  environment.etc."claude-code/managed-settings.json" = {
    source = jsonFormat.generate "claude-code-managed-settings.json" managedPolicy;
    mode = "0444";
    user = "root";
    group = "root";
  };

  users.users.dex11.packages = [ claude-code-wrapped ];
}
