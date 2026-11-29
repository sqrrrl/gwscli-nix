# gwscli-nix

A Nix flake for the [Google Workspace CLI (`gwscli`)](https://developers.google.com/workspace/guides/workspace-cli), providing command-line access to Google Workspace services (Calendar, Chat, Docs, Drive, Gmail, People, Sheets, Slides, Tasks).

Pre-built upstream binaries are fetched directly from `dl.google.com/workspace-cli` and wrapped in a Filesystem Hierarchy Standard (`buildFHSEnv`) environment on Linux. A nightly GitHub Actions workflow automatically checks for new upstream binary releases and updates [`sources.json`](./sources.json).

## Upstream Documentation

* **Official Guide**: [Google Workspace CLI Guide](https://developers.google.com/workspace/guides/workspace-cli)
* **Install Prompt**: [`https://dl.google.com/workspace-cli/INSTALL_PROMPT.md`](https://dl.google.com/workspace-cli/INSTALL_PROMPT.md)
* **Bundled Upstream Docs**: Installed into `$out/share/doc/gwscli/README.md` and `$out/share/doc/gwscli/NOTICES.txt`.

## Supported Platforms

| Nix System | Upstream Target | Wrapping |
| :--- | :--- | :--- |
| `x86_64-linux` | `linux/gwscli` | `pkgs.buildFHSEnv` (`gwscli-unwrapped` also available) |
| `aarch64-linux` | `linux_arm64/gwscli` | `pkgs.buildFHSEnv` (`gwscli-unwrapped` also available) |
| `aarch64-darwin` | `macos_silicon/gwscli` | Native Mach-O binary |

---

## Usage

### On-Demand (`nix run` & `nix shell`)

Run `gwscli` directly without installing it permanently:

```bash
# Check version
nix run github:sqrrrl/gwscli-nix -- version

# View available commands
nix run github:sqrrrl/gwscli-nix -- --help
```

Or drop into an ephemeral shell with `gwscli` on your `$PATH`:

```bash
nix shell github:sqrrrl/gwscli-nix
gwscli version
```

---

### NixOS Configuration

Add `gwscli-nix` to your `flake.nix` inputs and either enable the NixOS module or install the package directly.

#### Option 1: Using the NixOS Module

```nix
# flake.nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    gwscli.url = "github:sqrrrl/gwscli-nix";
    gwscli.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { self, nixpkgs, gwscli, ... }: {
    nixosConfigurations.my-host = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        gwscli.nixosModules.default
        {
          programs.gwscli.enable = true;
        }
      ];
    };
  };
}
```

#### Option 2: Adding to `environment.systemPackages` (or via Overlay)

```nix
# Inside a NixOS module receiving `inputs`:
{ pkgs, inputs, ... }:
{
  environment.systemPackages = [
    inputs.gwscli.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];
}
```

Or using `gwscli.overlays.default`:

```nix
{ pkgs, inputs, ... }:
{
  nixpkgs.overlays = [ inputs.gwscli.overlays.default ];
  environment.systemPackages = [ pkgs.gwscli ];
}
```

---

### Home Manager

You can import `gwscli.homeManagerModules.default` in your Home Manager configuration:

```nix
{
  imports = [ inputs.gwscli.homeManagerModules.default ];

  programs.gwscli.enable = true;
}
```

Or add `inputs.gwscli.packages.${pkgs.stdenv.hostPlatform.system}.default` directly to `home.packages`.

---

## Authentication & Agent Skills Setup

Per the [official Google Workspace CLI guide](https://developers.google.com/workspace/guides/workspace-cli), `gwscli` ships without a bundled Google OAuth client, so you must configure your own OAuth credentials or pass `--oauth_token`:

```bash
# Interactive setup and browser sign-in
gwscli auth setup
gwscli auth login
```

To install the packaged AI agent skills into your local agent discovery directory:

```bash
gwscli skills install --dir ~/.agents/skills
```

To read the full bundled upstream user guide at any time:

```bash
cat "$(nix build github:sqrrrl/gwscli-nix --no-link --print-out-paths)/share/doc/gwscli/README.md"
```

---

## Updating Manually

A GitHub Actions workflow ([`.github/workflows/update.yml`](./.github/workflows/update.yml)) runs nightly at `04:00 UTC` to check `dl.google.com` for updated binaries and commits any new hashes/versions to [`sources.json`](./sources.json).

To run the update script locally:

```bash
./scripts/update.sh
```
