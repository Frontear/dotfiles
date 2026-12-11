use std::fs;
use std::path::{ Path, PathBuf };

use anyhow::{ Context, Result };
use log::{ debug, info, warn };

use crate::CommonArgs;
use crate::utils;

const NIX_PROFILES: &str = "/nix/var/nix/profiles";
const SYSTEM_PROFILE: &str = "/nix/var/nix/profiles/system";
const BOOTED_GENERATION: &str = "/run/booted-system";

pub fn main(args: &CommonArgs) -> Result<()> {
  if is_generation_latest()? {
    warn!("System profile already points to booted generation, nothing to do");

    return Ok(());
  }

  let (num, system_profile) = find_booted_profile()?;
  debug!("Found booted system profile at '{}'", system_profile.display());

  info!("Reverting system profile to generation {}", num);
  utils::run(args, "nix-env", &[
    "-p",
    SYSTEM_PROFILE,
    "--switch-generation",
    &num.to_string(),
  ])?;

  info!("Changing boot loader default to generation {}", num);
  utils::run(args, &format!("{}/bin/switch-to-configuration", SYSTEM_PROFILE), &[ "boot" ])?;

  return Ok(());
}

fn is_generation_latest() -> Result<bool> {
  let system_profile = fs::canonicalize(SYSTEM_PROFILE)
    .context("Failed to read the system profile")?;
  let booted_generation = fs::canonicalize(BOOTED_GENERATION)
    .context("Failed to find the booted generation closure")?;

  return Ok(contains_closure(&system_profile, &booted_generation));
}

// NixOS links its closures in a pretty simple way. If you are not using
// specialisations, then `/run/booted-system` usually corresponds to one of
// the symlinks in `/nix/var/nix/profiles/system-*-link`.
//
// If you are using specialisations however, you'll find that none of them
// match. This is because NixOS considers specialisations to be a part of
// the main closure. Essentially, this means that at least one of the symlinks
// in `/nix/var/nix/profiles/system-*-link` contains a symlink in their
// `specialisation` directory that points to `/run/booted-system`.
//
// We can use this property to find the main system closure irrespective of
// whether `/run/booted-system` is a specialisation or not, by simply checking
// for both. Either way, we get the main closure.
fn find_booted_profile() -> Result<(u32, PathBuf)> {
  let booted = fs::canonicalize(BOOTED_GENERATION)
    .context("Failed to find the booted generation closure")?;

  return fs::read_dir(NIX_PROFILES)
    .context("Failed to read the Nix profiles directory")?
    .flatten()
    .map(|x| x.path())
    .filter(|x|
      x.file_name()
        .and_then(|x| x.to_str())
        .is_some_and(|x| x.starts_with("system-") && x.ends_with("-link"))
    )
    .inspect(|x| debug!("Found system profile at '{}'", x.display()))
    .filter(|x| contains_closure(x, &booted))
    .filter_map(|x| Some((generation_number(&x).ok()?, x)))
    // If multiple system profiles are referencing the booted closure, we will
    // pick the oldest one. This is just preferential.
    //
    // This is a pretty rare thing, but it technically "can" happen.
    // Easy repro steps:
    // 1. `nh os boot`
    // 2. Make minor change, `nh os boot`
    // 3. Revert change, `nh os boot`
    // 4. Make minor change, `nh os boot`
    //
    // Steps 1 and 3 produced new system profiles that are identical.
    // Attempting a rollback while booted on either one would match against
    // both paths.
    .min_by_key(|(num, _)| *num)
    .with_context(|| format!("Could not find any system profiles that reference '{}'", &booted.display()));
}

fn contains_closure(profile: &Path, closure: &Path) -> bool {
  if fs::canonicalize(profile)
    .is_ok_and(|x| x == closure) {
    return true;
  }

  let Ok(specialisations) = fs::read_dir(profile.join("specialisation")) else {
    return false;
  };

  return specialisations
    .filter_map(|x| x.ok())
    // This recursion is safe because specialisations do not contain
    // specialisations within themselves. At worst, this only recurses
    // one time. At best, never because the above condition passed.
    .any(|x| contains_closure(&x.path(), closure));
}

fn generation_number(profile: &Path) -> Result<u32> {
  return profile.file_name()
    .and_then(|x| x.to_str())
    .and_then(|x| x.strip_prefix("system-"))
    .and_then(|x| x.strip_suffix("-link"))
    .and_then(|x| x.parse().ok())
    .with_context(|| format!("Profile '{}' is not of format 'system-<num>-link'", profile.display()));
}