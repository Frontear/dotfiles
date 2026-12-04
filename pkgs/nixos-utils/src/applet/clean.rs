use std::fs;
use std::io::Write;
use std::process::Command;

use anyhow::{ Context, Result };
use log::{ debug, info };

use crate::CommonArgs;
use crate::utils;

const NIX_PROFILES: &str = "/nix/var/nix/profiles";

pub fn main(args: &CommonArgs) -> Result<()> {
  if fs::exists("/etc/NIXOS")
    .context("Failed to check for the existence of /etc/NIXOS")? {
    clean_generations(args)?;
  }

  clean_store(args)?;

  return Ok(());
}

fn clean_generations(args: &CommonArgs) -> Result<()> {
  info!("Cleaning up NixOS generations");

  let system_profile = format!("{}/system", NIX_PROFILES);

  // Find the current generation that's linked to the system profile.
  // This isn't necessarily the newest one, that's why we say "current".
  debug!("Found current NixOS generation at '{}'", fs::read_link(&system_profile)?.display());

  // `fs::read_link` only jumps one symlink. We intentionally used it above so
  // that the logging reports `system-*-link` as the path, which is easier to
  // read. However for the purposes of comparing generations, we need the full
  // path into the store. Hence, here we use `fs::canonicalize` instead.
  let latest = fs::canonicalize(&system_profile)
    .context("Failed to read the system profile")?;

  let profiles = fs::read_dir(NIX_PROFILES)
    .context("Failed to read the Nix profiles directory")?
    .flatten()
    .map(|x| x.path())
    .filter(|x|
      x.file_name()
        .and_then(|x| x.to_str())
        // Only match on `system-*-link` paths
        .is_some_and(|x| x.starts_with("system-") && x.ends_with("-link"))
    )
    .inspect(|x| debug!("Found system profile at '{}'", x.display()))
    .filter(|x|
      fs::canonicalize(x)
        .is_ok_and(|x| x != latest)
    );

  // If `-d/--dry-run` is set, then we want to promote the logging so that
  // the user can actually see what would happen. This matches the behavior
  // and expectation of what dry_run did in the bash script.
  let level = if args.dry_run { log::Level::Info } else { log::Level::Debug };

  for profile in profiles {
    log::log!(level, "Deleting system profile at '{}'", profile.display());

    if !args.dry_run {
      fs::remove_file(&profile)
        .with_context(|| format!("Failed to delete system profile at '{}'", &profile.display()))?;
    }
  }

  // We re-use the system profile path rather than `/run/current-system` because
  // the latter can be linked to a temporary generation that was setup using
  // `nixos-rebuild test`. We don't want to accidentally set that generation up
  // as part of the boot loader, so for safety we use whatever the system
  // profile is pointing to, which should always be the latest entry that was
  // set via `nixos-rebuild boot`.
  info!("Refreshing boot entries");
  utils::run(args, &format!(
    "{}/bin/switch-to-configuration", system_profile
  ), &[ "boot" ])?;

  return Ok(());
}

fn clean_store(args: &CommonArgs) -> Result<()> {
  info!("Cleaning up the Nix store");

  // TODO: de-duplicate from utils::run
  if args.dry_run {
    println!("$ nix-collect-garbage -d");

    return Ok(());
  }

  let process = Command::new("nix-collect-garbage")
    .arg("-d")
    .output()
    .context("Failed to run 'nix-collect-garbage -d'")?;

  if args.verbose || !process.status.success() {
    std::io::stderr().write_all(&process.stderr)?;
    std::io::stdout().write_all(&process.stdout)?;
  }

  anyhow::ensure!(process.status.success(), "Command 'nix-collect-garbage -d' exited with status code {}", process.status);

  let report = str::from_utf8(&process.stderr)?
    .lines()
    .rev()
    .find(|x| x.contains("store paths deleted"))
    .context("Failed to parse 'store paths deleted' line from `nix-collect-garbage -d`")?
    // Full line from Nix is formatted as follows:
    //
    // <num> store paths deleted, <size> freed
    .split_once(", ")
    .context("Failed to parse size line from `nix-collect-garbage -d`")?
    .1
    .strip_suffix(" freed")
    .context("Failed to extract size from `nix-collect-garbage -d`")?
    // The matches from before should already be removing all the
    // surrounding whitespace, but just in case, let's do it explicitly.
    .trim();

  info!("Freed {}", report);

  return Ok(());
}