# Security

## Supply chain

New releases of anything this repo depends on are not adopted until they are at least 7 days old. The delay gives the community time to notice a bad release. It does not make an older release trustworthy, so changelogs still deserve a read.

| Where | How |
|---|---|
| CLI tools | `minimum_release_age = "7d"` in `mise.toml`. mise skips younger releases whenever it has to choose a version. |
| Python packages | `UV_EXCLUDE_NEWER = "7 days"` in `mise.toml`. uv skips younger packages when it resolves dependencies. |
| mise itself in CI | The `jdx/mise-action` step sets `minimum_release_age: 7d`. |

### Updating a tool

Choose the new version with mise instead of editing `mise.toml` by hand. Exact versions that are already pinned are not re-checked, so this is the step that applies the delay.

1. Find the newest eligible release: `mise latest <tool>`.
2. Set that version in `mise.toml`.
3. Run `mise install`, then `mise run validate`.

### Security fixes

A fix for a published advisory or an actively exploited issue can be adopted before it is 7 days old.

1. Confirm the advisory, and that the fixed release is the smallest change that addresses it.
2. Read the release notes or diff before adopting it.
3. Adopt it the narrowest way:
   - Pin the exact fixed version in `mise.toml`. Exact versions skip the delay.
   - Or lift the delay for one command: `mise upgrade --minimum-release-age 0s <tool>`.
   - For a Python tool, also lift uv's delay for that command: `MISE_MINIMUM_RELEASE_AGE=0s UV_EXCLUDE_NEWER=false mise install`.
   - A per-tool `minimum_release_age = "0s"` option, or an entry in `minimum_release_age_excludes`, lifts the delay until it is removed. Remove it again once the release is 7 days old.
4. Record the reason, a link to the advisory and the date in the pull request description.
5. `mise run validate` and `mise run scan` must still pass.
