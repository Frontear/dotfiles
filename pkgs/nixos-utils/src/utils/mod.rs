use std::io::Write;
use std::os::unix::fs::MetadataExt;
use std::process::Command;

use anyhow::{Context, Result};
use env_logger::Builder;
use log::LevelFilter;

use crate::CommonArgs;

pub fn init(name: String, args: &CommonArgs) {
  Builder::new()
    .filter_level(if args.verbose { LevelFilter::Debug } else { LevelFilter::Info })
    .format(move |buf, record| {
      return writeln!(buf, "[{name}/{}]: {}", record.level(), record.args());
    })
    .init();
}

pub fn is_root() -> bool {
  // Checking EUID via std::env::var() didn't work.
  return std::fs::metadata("/proc/self")
    .is_ok_and(|x| x.uid() == 0);
}

pub fn run(args: &CommonArgs, cmd: &str, cmd_args: &[&str]) -> Result<()> {
  let command = format!("{} {}", cmd, cmd_args.join(" "));

  if args.dry_run {
    println!("$ {}", command);

    return Ok(());
  }

  let process = Command::new(cmd)
    .args(cmd_args)
    .output()
    .with_context(|| format!("Failed to run command '{}'", command))?;

  if args.verbose || !process.status.success() {
    std::io::stderr().write_all(&process.stderr)?;
    std::io::stdout().write_all(&process.stdout)?;
  }

  anyhow::ensure!(process.status.success(), "Command '{}' exited with status code {}", command, process.status);

  return Ok(());
}