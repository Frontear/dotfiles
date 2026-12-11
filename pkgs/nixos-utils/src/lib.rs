use clap::{ ArgAction, Args };

pub mod applet;
pub mod utils;

#[derive(Debug, Args)]
#[command(
  disable_help_flag = true,
  help_template = "{usage-heading} {usage}\n{about-with-newline}\n{all-args}{after-help}",
)]
pub struct CommonArgs {
  /// show what would be done without doing it
  #[arg(short, long)]
  dry_run: bool,

  /// increase verbosity of diagnostic messages
  #[arg(short, long)]
  verbose: bool,

  /// display this help and exit
  #[arg(short, long, action = ArgAction::Help)]
  help: Option<bool>,
}