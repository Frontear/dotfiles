import enum
import subprocess

class COMMIT_TYPE(enum.Enum):
  MAJOR = enum.auto(),
  MINOR = enum.auto(),
  PATCH = enum.auto(),

def get_commit_type(c_title: str) -> COMMIT_TYPE:
  tag, _, _ = c_title.partition(":")

  # TODO: error handling?
  return {
    "feat!": COMMIT_TYPE.MAJOR,
    "feat": COMMIT_TYPE.MINOR,
    "fix": COMMIT_TYPE.PATCH,
    # TODO: better categorization?
    "refactor": COMMIT_TYPE.PATCH,
    "test": COMMIT_TYPE.PATCH,
    "docs": COMMIT_TYPE.PATCH,
    "chore": COMMIT_TYPE.PATCH,
  }[tag]

def parse_commits() -> list[tuple[str, str]]:
  log = subprocess.run(
    [ "git", "log", "--format=%H %s", "--left-right", "staging...main", "--reverse" ],
    capture_output=True,
    text=True
  )

  stdout = log.stdout.strip()
  commits = []

  for commit in stdout.split("\n"):
    c_hash, _, c_title = commit.partition(" ")
    commits.append((c_hash, c_title))

  return commits

def create_changelog(commits: list[tuple[str, str]]) -> str:
  section_major = [ "## Breaking Changes" ]
  section_minor = [ "## New Features" ]
  section_patch = [ "## Fixes / Minor Changes" ]

  for (c_hash, c_title) in commits:
    c_type = get_commit_type(c_title)
    section = {
      COMMIT_TYPE.MAJOR: section_major,
      COMMIT_TYPE.MINOR: section_minor,
      COMMIT_TYPE.PATCH: section_patch
    }[c_type]

    section.append(f"- {c_title} ({c_hash})")

  return "\n".join(section_major + section_minor + section_patch)

def main() -> None:
  commits = parse_commits()
  changelog = create_changelog(commits)

  with open("CHANGELOG.md", "w") as f:
    f.write(changelog)