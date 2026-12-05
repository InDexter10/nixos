{ pkgs, lib, ... }:

let
  jsonFormat = pkgs.formats.json { };

  # Tek kaynak: hem managed-settings.json "env" bloguna hem de erken baslangic
  # (settings okunmadan onceki asama) icin wrapper'a uygulanir.
  # Not: settings.json icindeki tum env degerleri string olmak zorundadir.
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
    # Transkript gecmisini diske hic yazmamak istersen ac (--resume kapanir):
    # CLAUDE_CODE_SKIP_PROMPT_HISTORY = "1";
  };

  managedPolicy = {
    # Yalnizca managed-settings.json uzerinde gecerli katman kilitleri:
    # kullanici/proje dosyalarindaki allow, hook ve MCP kurallarinin birlesmesini engeller.
    allowManagedPermissionRulesOnly = true;
    allowManagedHooksOnly = true;
    allowManagedMcpServersOnly = true;
    strictKnownMarketplaces = [ ];

    permissions = {
      # Sandbox kapali oldugu icin manuel modda kilitli; Shift+Tab ile auto moda gecisi kapatir.
      # Auto mod icin asagidaki 3. bolumdeki sandbox bloguyla degistir.
      defaultMode = "default";
      disableAutoMode = "disable";
      disableBypassPermissionsMode = "disable";
      additionalDirectories = [ ];

      # Calisma dizini disindaki yerlesik dosya araclarini (Read/Edit/Write) keser.
      blockReadsOutsideWorkingDirectories = true;
      blockWritesOutsideWorkingDirectories = true;

      allow = [ ];

      deny = [
        # Hassas dosya ve kimlik bilgileri (Write yok sayilir; Read/Edit kullanilir)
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

        # Tum MCP araclari kapali (claude.ai konektorleri dahil)
        "mcp__*"

        # Ic ice / alt kabuk claude cagrilari
        "Bash(claude *)"

        # WebFetch ve Bash uzerinden dogrudan ag/dosya cekme araclari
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

        # Yetki yukseltme ve kritik komutlar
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

      # ask kurallari onay zorunlu kilar (auto mod acilirsa da gecerlidir).
      ask = [
        "WebSearch"
        "Bash(rm *)"
        "Bash(git push *)"
        "Bash(git reset --hard *)"
        "Bash(home-manager *)"
        "Bash(env *)"
        "Bash(printenv *)"
      ];
    };

    sandbox = {
      enabled = false;
    };

    disableAllHooks = true;
    enableAllProjectMcpServers = false;
    disableClaudeAiConnectors = true;
    skipWebFetchPreflight = true; # WebFetch ileride acilirsa bu satiri kaldir.
    cleanupPeriodDays = 3;

    env = telemetryEnv;
  };

  wrapperEnvFlags = lib.concatStringsSep " \\\n        " (
    lib.mapAttrsToList (k: v: "--set ${k} ${lib.escapeShellArg v}") telemetryEnv
  );

  # pkgs.unstable overlay'inin mevcut oldugu varsayilir.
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
  # mode = "0444" symlink yerine root:root sahipli gercek bir dosya kopyasi olusturur.
  environment.etc."claude-code/managed-settings.json" = {
    source = jsonFormat.generate "claude-code-managed-settings.json" managedPolicy;
    mode = "0444";
    user = "root";
    group = "root";
  };

  # Paketi dex11'in Home Manager'i yerine sistem tarafindan ver.
  users.users.dex11.packages = [ claude-code-wrapped ];
}
