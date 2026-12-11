use anyhow::Result;
use clap::{ CommandFactory, FromArgMatches, Parser };

use nixos_utils::*;

type AppletFn = fn(&CommonArgs) -> Result<()>;

#[derive(Debug, Parser)]
#[command(multicall = true)]
enum AppletArgs {
  #[command(
    name = "nixos-clean",
    about = concat!(
      "Clean up old NixOS generations when applicable.",
    ),
  )]
  NixOSClean(CommonArgs),

  #[command(
    name = "nixos-rollback",
    about = concat!(
      "Configure NixOS to boot the current generation instead of the latest.",
      "\n",
      "This program will have no effect unless run from an older generation.",
    ),
  )]
  NixOSRollback(CommonArgs),
}

fn main() -> Result<()> {
  let matches = AppletArgs::command()
    .get_matches();
  let name = matches.subcommand_name()
    .unwrap();
  let args = AppletArgs::from_arg_matches(&matches)
    .unwrap_or_else(|err| err.exit());

  let (args, applet): (CommonArgs, AppletFn) = match args {
    AppletArgs::NixOSClean(args) => (args, applet::clean::main),
    AppletArgs::NixOSRollback(args) => (args, applet::rollback::main),
  };

  utils::init(String::from(name), &args);

  let result = if utils::is_root() { applet(&args) } else {
    Err(anyhow::anyhow!("Please run this program as root"))
  };

  if let Err(x) = result {
    log::error!("{:#}", x);

    std::process::exit(1);
  }

  return Ok(());
}