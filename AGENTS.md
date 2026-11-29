# Repository contribution standards

Apply these instructions to all contributions, including automated changes.

## Repository communication

- Write professional, self-contained source comments, documentation, Markdown files, changelog entries, commit messages, issue descriptions, and pull requests.
- Never reproduce private development conversations, chat transcripts, prompts, assistant responses, personal commentary, or conversational exchanges in repository content, build artifacts, or published material.
- Summarize technical decisions and verified findings in neutral engineering language. Keep necessary rationale and reproducible evidence; omit the conversation that led to the decision.
- Do not present hypothetical defects, unverified fixes, or unmeasured performance improvements as established facts.

## Release notes

- Keep all release history in the single canonical `CHANGELOG.md`. The release builder generates GitHub and CurseForge notes from the matching version entry.
- Write concise, professional, player-facing descriptions of meaningful changes. Explain what changed and its practical benefit without exaggerating or underselling it.
- Organize changes under Improvements, Bug Fixes, and Compatibility headings where applicable. Omit empty categories.
- Keep internal development discussions, audit narratives, implementation minutiae, and extensive testing statistics out of public release notes. Retain relevant technical evidence in appropriate tests or technical records.
- Describe preventative maintenance as such, not as a confirmed gameplay fix.
- Review the exact generated GitHub and CurseForge release-note previews before approving publication. Correct the canonical changelog or release builder as needed.
- These contributor instructions are not release-note content. Do not copy them into the changelog, player documentation, release descriptions, or installable addon package.

## Release discipline

- Keep unapproved changes on a development branch. Require explicit approval before merging or publishing.
- Use a development version higher than the last stable release, with the beta suffix and sequence required by CI.
- Preserve existing safeguards and compatibility behavior. Verify proposed defects before changing behavior and run the relevant regression checks.
- Do not release solely to create version churn. A tested development branch may remain pending until there is a meaningful update.
