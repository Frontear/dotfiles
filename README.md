# Frontear's Dotfiles

Declarative and reproducible configuration for my systems, powered by NixOS ❄️.

## Installation

1. Build the latest ISO image through Nix:

    ```console
    $ nix build github:Frontear/dotfiles#ISO-3DT4F02.config.system.build.isoImage
    ```

    Then, copy it to a USB drive and boot from it. Make sure to **disable** Secure Boot, you will re-enable it later.

2. Automatically create, format, and mount the partitions via [Disko](https://github.com/nix-community/disko):
    ```console
    $ sudo disko --mode destroy,format,mount --flake ".#<HOST>"
    ```

    During this step, Disko will automatically ask you for a LUKS password.

3. Remount the `/mnt` partition to increase the `tmpfs` size:

    ```console
    $ sudo mount -o remount,size=1G /mnt
    ```

4. Install configuration to target root in `/mnt`:

   ```console
   $ sudo nixos-install --flake "github:Frontear/dotfiles#<HOST>" --no-channel-copy --no-root-password
   ```

   You can now exit the Live ISO, but don't boot into the system just yet.

5. Re-enable Secure Boot by following the [Lanzaboote guide](https://nix-community.github.io/lanzaboote/getting-started/enable-secure-boot.html).

   Then, enroll the LUKS unlock to the TPM device, on PCRS 7:

   ```console
   $ systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7 /dev/disk/by-partlabel/nix
   ```

   You will need to re-run this on firmware updates, especially ones that modify the Secure Boot database.

<!--
## Usage

## Contributing
-->

## License

[GNU AGPL v3 or later](LICENSE)