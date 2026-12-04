use std::io::Write;
use std::os::unix::fs::MetadataExt;
use std::process::{Command, Output};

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

pub fn run(args: &CommonArgs, cmd: &str, cmd_args: &[&str]) -> Result<Option<Output>> {
  let command = format!("{} {}", cmd, cmd_args.join(" "));
  let level = if args.dry_run { log::Level::Info } else { log::Level::Debug };

  if args.verbose || args.dry_run {
    log::log!(level, "Executing command '{}'", command);

    // Do not actually do anything when dry_run is specified.
    if args.dry_run {
      return Ok(None);
    }
  }

  let process = Command::new(cmd)
    .args(cmd_args)
    .output()
    .with_context(|| format!("Failed to run command '{}'", command))?;

  if args.verbose || !process.status.success() {
    // Remove any trailing new lines from the full output.
    // We will re-add them when writing out with `writeln!()``
    let stderr = str::from_utf8(&process.stderr)?
      .trim();
    let stdout = str::from_utf8(&process.stdout)?
      .trim();

    // Intentional two-space gap from the beginning to make it visually
    // distinct from the program's logging.
    for line in stderr.lines() {
      writeln!(std::io::stderr(), "  {}", line)?;
    }

    for line in stdout.lines() {
      writeln!(std::io::stdout(), "  {}", line)?;
    }
  }

  anyhow::ensure!(process.status.success(), "Command '{}' exited with status code {}", command, process.status);

  return Ok(Some(process));
}