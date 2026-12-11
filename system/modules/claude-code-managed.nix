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
  # Not: Read/Edit deny kurallari sandbox disindaki bu sureclere uygulanmaz.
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
  # Yalnizca allow'da olmamak auto modda onay garantisi vermez (siniflandirici
  # karar verir); bu yuzden ask listesine de eklenir. Argumansiz bicim de kapsanir.
  nixPrompted = [
    "nix flake lock *"
    "nix flake update *"
    "nix develop *"
    "nix shell *"
    "nix run *"
    "nix fmt *"
  ];

  # GPU ile render: sandbox /dev/dri'yi gostermez, bu komutlar sandbox disinda
  # calisir ve her cagri onay ister. Sinir: dex11 Unix yetkisi + nftables
  # dex11-egress (yalnizca 443). Sandbox disinda proje kodu ve npm paketleri
  # dex11'in dosyalarini (Claude girisi, API anahtarlari) okuyabilir; risk kabul
  # edildi. Onay verirken komutun sonuna eklenmis baska bir sey olmadigina bakin.
  # YouTube projesinin giris betikleri (Chrome'u bunlar baslatir). Betik icerigi
  # Claude tarafindan duzenlenebilir; onay, o anki betik icerigini calistirir.
  renderScripts = [
    "render-tam"
    "render"
    "kontrol"
    "taslak"
    "gpu-test"
  ];

  renderPrompted = lib.concatMap (s: [
    "scripts/${s} *"
    "./scripts/${s} *"
  ]) renderScripts;

  promptedAsk = lib.concatMap (c: [
    "Bash(${c})"
    "Bash(${lib.removeSuffix " *" c})"
  ]);

  nixPromptedAsk = promptedAsk nixPrompted;
  renderPromptedAsk = promptedAsk renderPrompted;

  managedPolicy = {
    # false: izin isteminde verilen "bir daha sorma" onaylari kaydedilir ve gecerli
    # olur (proje .claude/settings.local.json). Buradaki deny ve ask kurallari yine
    # de her zaman kazanir: deny > ask > allow, kaynaga bakilmaksizin. Claude bu
    # ayar dosyalarini kendisi yazamaz (sandbox + korumali yol).
    allowManagedPermissionRulesOnly = false;
    allowManagedHooksOnly = true;
    allowManagedMcpServersOnly = true;
    strictKnownMarketplaces = [ ];

    permissions = {
      # Calisma dizini (ve alt dizinleri) icindeki dosya duzenlemeleri onaysiz.
      # deny listesindeki yollar engelli, ask listesindekiler (or. flake.nix) yine sorar.
      defaultMode = "acceptEdits";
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
        "Read(~/.config/claude-code/secrets/**)"
        "Edit(~/.config/claude-code/secrets/**)"
        "Read(~/.local/share/keyrings/**)"
        "Edit(~/.local/share/keyrings/**)"
        # Flatpak uygulama verileri (tarayici profili, cerezler, oturumlar).
        "Read(~/.var/**)"
        "Edit(~/.var/**)"
        "Read(~/.config/chromium/**)"
        "Read(~/.config/chromium-headless/**)"
        "Read(~/.netrc)"
        "Edit(~/.netrc)"
        "Edit(**/.git)"
        "Edit(**/.git/**)"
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

        # Flake input'lari (or. "path:/home/dex11/...") sandbox disindaki nix
        # komutlarinin neyi okuyup store'a kopyalayacagini belirler; komut satiri
        # kaliplari dosya icerigini goremez. Dosya araclariyla yapilan degisiklik
        # her zaman onaya duser. (Sandbox icindeki bash ile yazma bunu kapsamaz.)
        "Edit(**/flake.nix)"
        "Edit(**/flake.lock)"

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

        # nix her ayari "--<ayar>" / "--no-<ayar>" / "--extra-<ayar>" bayragi olarak
        # kabul eder: "--no-pure-eval" == "--impure". --expr ile yol kaliplari
        # (/. + "home/...") metin eslesmesini atlatir.
        "Bash(nix* *pure-eval*)"
        "Bash(nix* *restrict-eval*)"
        "Bash(nix* *allowed-uris*)"
        "Bash(nix* *--extra-*)"
        "Bash(nix* *--expr*)"
        "Bash(nix* *--include*)"
        "Bash(nix* * -I *)"
        "Bash(nix* *--override-input*)"
        "Bash(nix* *lock-file*)"
        "Bash(nix* *--store*)"
        "Bash(nix* *--eval-store*)"
      ]
      ++ nixPromptedAsk
      ++ renderPromptedAsk;
    };

    sandbox = {
      enabled = true;
      failIfUnavailable = true;
      allowUnsandboxedCommands = false;
      # Sandbox icinde ag kapali, yazma yalnizca calisma dizininde; deny/ask kurallari
      # (or. rm, git push) gecerliligini korur.
      autoAllowBashIfSandboxed = true;
      excludedCommands = nixAutoAllowed ++ nixPrompted ++ renderPrompted;
      network = {
        # npm install ve postinstall betikleri sandbox icinde kalir; sandbox sirlari
        # okuyamadigi icin kotu niyetli bir paket yalnizca proje dosyalarini gorur.
        # Fontlar yerel tutulur (Google Fonts kapali). Chromium icin Unix socket
        # acmak (allowAllUnixSockets) gerekmez: nix ile paketlenen Chrome for Testing
        # headless-shell sandbox icinde --no-sandbox ile calisir (test edildi).
        allowedDomains = [
          "registry.npmjs.org"
          # ElevenLabs API (REST + websocket streaming). Key wrapper'dan gelir.
          "api.elevenlabs.io"
        ];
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

  # API anahtarlari: ~/.config/claude-code/secrets/<AD> dosyasi varsa (ve degisken
  # zaten tanimli degilse) claude baslarken <AD> ortam degiskenine yuklenir; sandbox
  # icindeki komutlar bunu miras alir. .env dosyalari sandbox'a kapali oldugundan
  # (deny **/.env) projeler anahtari ortamdan okumalidir. Dosyanin kendisi sandbox'tan
  # okunamaz (/home/dex11 calisma dizini disi), ancak degisken Claude'a gorunur;
  # sizinti siniri sandbox.network.allowedDomains'tir.
  secretEnvNames = [ "ELEVENLABS_API_KEY" ];

  secretLoader = lib.concatMapStrings (name: ''
    if [ -z "''${${name}:-}" ] && [ -r "$secretDir/${name}" ]; then
      ${name}=$(${pkgs.coreutils}/bin/tr -d '\r\n' < "$secretDir/${name}")
      export ${name}
    fi
  '') secretEnvNames;

  secretLoaderScript = ''
    secretDir="''${XDG_CONFIG_HOME:-$HOME/.config}/claude-code/secrets"
    ${secretLoader}
    unset secretDir
  '';

  claude-code-wrapped = pkgs.symlinkJoin {
    name = "claude-code-hardened";
    paths = [ pkgs.unstable.claude-code ];
    nativeBuildInputs = [ pkgs.makeWrapper ];

    postBuild = ''
      wrapProgram $out/bin/claude \
        ${wrapperEnvFlags} \
        --run ${lib.escapeShellArg secretLoaderScript}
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

  # pam su.requireWheel polkit'i kapsamaz: polkit kendi PAM servisini kullanir ve
  # yonetici (wheel = dex00) parolasi ister. dex11'in polkit istekleri parola
  # sorulmadan reddedilir. Oturum icin gerekli eylemler varsayilan politikaya
  # birakilir (guc/oturum, ag, ses icin rtkit, cikarilabilir disk baglama).
  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
      if (subject.user != "dex11") {
        return polkit.Result.NOT_HANDLED;
      }
      var passthrough = [
        "org.freedesktop.login1.",
        "org.freedesktop.NetworkManager.",
        "org.freedesktop.RealtimeKit1.",
        "org.freedesktop.UPower.",
        "org.freedesktop.udisks2.filesystem-mount",
        "org.freedesktop.udisks2.eject-media",
        "org.freedesktop.udisks2.power-off-drive"
      ];
      // Varsayilani yonetici parolasi olan eylemler gecis listesinden cikarilir.
      var adminOnly = ["-system", "-other-", "multiple-sessions", "ignore-inhibit"];
      for (var j = 0; j < adminOnly.length; j++) {
        if (action.id.indexOf(adminOnly[j]) != -1) {
          return polkit.Result.NO;
        }
      }
      for (var i = 0; i < passthrough.length; i++) {
        if (action.id.indexOf(passthrough[i]) == 0) {
          return polkit.Result.NOT_HANDLED;
        }
      }
      return polkit.Result.NO;
    });
  '';
}
