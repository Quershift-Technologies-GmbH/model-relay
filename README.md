# model-relay

Spiegelt HuggingFace-Modellgewichte nach GHCR, damit Cluster hinter restriktiven
Proxies sie ziehen können.

## Warum

Der UDE-Sophos-Proxy fährt eine **Allowlist**, keine Blocklist: `huggingface.co`,
`modelscope.cn`, `registry.ollama.ai`, sämtliche Cloud-Speicher (Drive, OneDrive,
Dropbox, S3, Azure, R2) und selbst `example.com` liefern `307 → cat=29`.

Offen sind nur:

| | |
|---|---|
| GitHub | `github.com`, `api.github.com`, `codeload`, `objects.githubusercontent.com` |
| Registries | `ghcr.io`, `docker.io` |
| Paket-Repos | `registry.npmjs.org`, `files.pythonhosted.org`, `archive.ubuntu.com` |

GHCR ist damit der einzige gangbare Weg für große Artefakte — und der dafür
vorgesehene Mechanismus.

## Benutzung

Actions → **relay-model-to-ghcr** → *Run workflow*, HF-Repo und Paketnamen angeben.

Der Workflow lädt **eine Datei pro Runner**: GitHub-Runner haben ~14 GB freie
Platte, ein 52-GB-Modell passt nicht am Stück. Jede Datei landet als eigener
OCI-Tag, dazu ein `:index`-Tag mit der Dateiliste.

Gated Modelle brauchen ein Repo-Secret `HF_TOKEN`.

## Auf dem Cluster ziehen

```bash
./scripts/pull-from-ghcr.sh <paketname> <zielverzeichnis>
# z.B. ./scripts/pull-from-ghcr.sh qwen38-27b /mnt/ssd1/qwen38-27b
```

Das Skript liest den `:index`-Tag, zieht jede Datei einzeln und prüft die
mitgelieferte SHA256. Abbrüche sind unkritisch — vorhandene und korrekte Dateien
werden übersprungen.

## Lizenz der gespiegelten Gewichte

Dieses Repo enthält keine Gewichte. Gespiegelt wird nur, was die Lizenz des
jeweiligen Modells erlaubt — Qwen3.8-27B steht unter Apache-2.0.
