# NixOS Flake Layout

## Design principles

- **`flake.nix` only lists machines.** All build boilerplate lives in `mkHost`, in `lib/default.nix`.
- **Hosts and users are separate.** A host file describes one machine. A user file describes one person and follows them across machines.
- **Modules declare options and are imported everywhere.** Each is wrapped in `mkIf`, so nothing happens until something switches it on.
- **Profiles are bundles of switches.** They use `lib.mkDefault`, so a host can still override any of them.
- **Layer by whose fact it is.** Hardware and role belong to the host. Personal preferences belong to the user.

## Folders

```
.
├── flake.nix
├── flake.lock
├── lib/
│   └── default.nix                 # mkHost and other helpers
├── hosts/
│   └── <host>/
│       ├── default.nix             # facts about one machine
│       └── hardware-configuration.nix
├── users/
│   └── <user>.nix                  # home-manager settings per person
├── modules/
│   ├── nixos/                      # option-gated system modules
│   │   ├── default.nix             # lists every module
│   │   ├── display.nix             # options only: monitors
│   │   ├── theme.nix               # theme selector
│   │   └── ...
│   └── home/                       # option-gated home-manager modules
│       ├── default.nix             # lists every module
│       └── ...
├── profiles/
│   ├── desktop.nix                 # bundles of switches, imported per host
│   └── laptop.nix                  # desktop, plus laptop hardware
├── themes/
│   └── <theme>/                    # one folder per theme
│       ├── default.nix
│       └── ...                     # whatever the theme needs
├── docs/
└── pkgs/                           # packages built from this repo
```

## Where things live

| Kind of thing | Declared in | Set in |
|---|---|---|
| Machine facts (monitors, GPU, time zone, accounts) | `modules/nixos/` | `hosts/<host>/default.nix` |
| System features (audio, desktop) | `modules/nixos/` | `profiles/`, overridden in the host |
| Personal preferences (git, editor, wallpaper) | `modules/home/` | `users/<name>.nix` |
| Look and login screen | `themes/<name>/` | `custom.theme` in the host |

From lowest to highest priority: the option's `default`, `lib.mkDefault`, a plain assignment, `lib.mkForce`. Two plain assignments to one option are an error.

Home modules can read system options through `osConfig`.

## Modules

System and home modules have separate option trees, so `custom.hyprland` can exist in both.

To add one:

1. Create it in `modules/nixos/` or `modules/home/`.
2. Declare its options under `custom.<name>`, and put its settings under `config = lib.mkIf ...`.
3. List it in that folder's `default.nix`.
4. Switch it on in a profile, theme, host or user file.

Add an option only when a host or user needs a different value.

## Hosts

A host imports its hardware file and any profiles, sets `system.stateVersion`, and lists its users in `custom.users`. It also needs a line in `flake.nix`. `mkHost` sets the hostname from the folder name.

## Users

A user file sets `home.stateVersion` and that person's preferences. A host creates the account with `custom.users.<name>`, which also loads `users/<name>.nix`.

## Themes

A theme is chosen per machine, because it can pick the login screen. Each folder in `themes/` is a choice for `custom.theme`. With no theme, the machine boots to a TTY.
