# Contributing to Ink

Ink helps apps choose readable colors. A useful contribution starts with
a concrete example, such as finding a shade of blue that stands out against
the original blue, or adapting a red foreground to a blue background.

## Code of Conduct

Keep issues, reviews and discussions respectful and welcoming. Explain how to
reproduce a problem and give contributors room to ask questions.

## How to Report Issues

### GitHub Issues (Ink Bugs)

[Search existing issues](https://github.com/Aeastr/Garnish/issues?q=is%3Aissue)
before opening a [bug report](https://github.com/Aeastr/Garnish/issues/new?template=bug_report.yml).
Include the package tag or resolved commit, Xcode and Swift versions, OS and
device. Give the smallest Swift example that reproduces the problem. Include
input colors, color space, appearance, target ratio, expected result and actual
result where relevant. Logs and screenshots can help with dynamic colors.

Bug reports start with `bug` and `triage`. Maintainers can ask for a smaller
reproduction, link duplicates and remove `triage` after the initial review.
Use `backlog` for accepted work awaiting scheduling and `not planned` for
requests outside the current scope. Explain the decision when closing a report.

### Apple Feedback Assistant (Swift/Xcode Bugs)

Try reproducing compiler crashes and SDK issues in a project without Ink.
Check [Swift issues](https://github.com/swiftlang/swift/issues) and the
[Apple Developer Forums](https://developer.apple.com/forums/). File a minimal
example through [Apple Feedback Assistant](https://feedbackassistant.apple.com).
Include toolchain and platform versions, the build destination, reproduction
steps, diagnostics and any workaround.

If the issue affects Ink, open a bug report with the feedback ID and
workaround. Maintainers can add `upstream-bug`. Reference the feedback ID in
code comments so the workaround can be revisited.

## How to Propose Features

Search [Discussions](https://github.com/Aeastr/Garnish/discussions) and
existing issues. Open a [feature request](https://github.com/Aeastr/Garnish/issues/new?template=feature_request.yml)
with the use case, proposed solution, Swift API sketch, alternatives and
impact on current callers. The form adds `enhancement`. Discuss larger API
changes before implementing them.

## Getting Started

1. [Fork Ink](https://github.com/Aeastr/Garnish/fork) and clone your fork.
2. Choose a [base branch](#branch-strategy) and create a focused working branch.
   For a compatible fix, replace `YOUR-USERNAME` below with your GitHub login.

   ```bash
   git clone https://github.com/YOUR-USERNAME/Garnish.git
   cd Garnish
   git remote add upstream https://github.com/Aeastr/Garnish.git
   git fetch upstream
   git switch --no-track -c fix/contrast-rounding upstream/main
   ```

3. Make the change, run the relevant checks and commit with a clear message
   such as `fix(contrast): preserve precision at the AA threshold`.
4. Run `git push -u origin HEAD` and open a pull request against the base
   branch in `Aeastr/Garnish`. Use a draft while the work is in progress.

## Development Setup

Open [Package.swift](Package.swift) in Xcode. The manifest specifies Swift
tools 5.9 and the deployment targets. Use a toolchain with XCTest
for the test suite. Install SwiftLint with `brew install swiftlint`.

## Coding Guidelines

- Keep public types under `Ink` and prefix view modifiers with `ink`. Leave
  static color names on `ShapeStyle` free for app-defined assets.
- Keep the numerical engine independent of the SwiftUI environment. Verify
  every suggested color after gamut mapping and RGB rounding.

- Let Ink calculate colors and contrast. Callers choose their background,
  apply colors and control layout.
- Keep public APIs small and use names that describe the calculation. Delegate
  convenience extensions to shared implementations. Keep WCAG luminance and
  contrast calculations consistent across platforms.
- Document parameters, results and failure cases. Preserve the API's error
  or optional return contract. Avoid silent fallback colors.
- Mark deprecated APIs with `@available`, explain the replacement and show a
  before-and-after example. Document breaking changes in the release notes.

### Code Style

Run `swiftlint lint --config .swiftlint.yml` at the repository root. The
[configuration](.swiftlint.yml) covers Sources and Tests. Warnings are advisory.
Errors fail the check. For automatic fixes, run
`swiftlint lint --fix --config .swiftlint.yml` and review the diff.

## Running Tests

Run `swift test` on macOS. Add regression cases under [Tests](Tests/) for
public behavior, invalid inputs and values on either side of a contrast
threshold. Test color relationships and ratios across appearances. For
platform-specific changes, build for the affected destinations in Xcode and
exercise the [playground](Playground/) in light and dark mode.

## Documentation

Update API comments, [guides](docs/), [README examples](README.md#usage)
and the playground when the behavior they describe changes. Include migration
steps for existing clients when needed.

## Pull Request Process

### Branch Strategy

| Change | Start from and target | Working branch example |
| --- | --- | --- |
| Compatible feature or fix | `main` | `feat/palette-contrast`, `fix/contrast-rounding` |
| Documentation or maintenance | The branch the change applies to | `docs/color-examples`, `chore/update-ci` |
| Work for a coordinated major release | Active `version/<major>` branch | `feat/color-space-selection` |

Use short-lived branches with lowercase, hyphenated descriptions. For a
major release, create a temporary branch such as `version/2` from `main` when
the cycle starts. Merge related PRs there and port applicable fixes from
`main` through separate PRs. When ready, open a release PR from `version/2`
to `main`, validate the merged revision, tag it and retire the version branch.

`main` requires a pull request with zero required approvals. Both `main` and
`dev` block deletion and force pushes.

### Testing with dev

Use the [SwiftPM branch dependency](README.md#installation) to test multiple
changes together. Keep PRs pointed at `main` or the active version branch.
A branch pushed to this repository can reach `dev` before its PR is reviewed,
even if the PR is a draft. Branches that exist only in forks are excluded.

[Sync dev](https://github.com/Aeastr/Garnish/actions/workflows/sync-dev.yml)
merges `main` first and then the other published branches into the existing
`dev` history. It runs on pushes outside `dev` and checks twice an hour for
older branches that lack the workflow. Maintainers can also run it manually.

The workflow pushes once, after every merge succeeds. On conflict, the
published `dev` stays unchanged. Inspect the failed run for the conflicting
branch and files. In a clean checkout, fetch the latest refs, start from
`origin/dev`, merge `origin/main` and replay the branches shown in the log.
Resolve and test the merge, push the result to `dev` without force and rerun
Sync dev. Deleting a branch leaves its changes in `dev`. Revert them
explicitly when necessary.

### Standard Pull Requests

Use the [PR template](.github/PULL_REQUEST_TEMPLATE.md). Link the issue,
explain the behavior change, list checks and results, and describe compatibility
or migration impact. Keep each PR focused and respond to review feedback.
Use `type(scope): description` for the squash title. Mark breaking changes
with `!` before the colon and include `BREAKING CHANGE:` in the squash body.

### Development Snapshots

After a PR merges into `version/<major>`, [Version Snapshot](https://github.com/Aeastr/Garnish/actions/workflows/pre-release.yml)
publishes a prerelease at the merge revision and comments on the PR with
the SwiftPM dependency. Tags follow `version-<major>-YYYYMMDD-HHMMSS-sha`
using UTC. Replace the example tag below with the one from the PR.

```swift
.package(url: "https://github.com/Aeastr/Garnish.git", revision: "version-2-20261211-143022-a1b2c3d")
```

### Choosing a Release Version

Compare the changes since the last stable tag and choose the largest required
bump. Reset all digits to its right to zero.

| Bump | Example starting at 1.0.0 |
| --- | --- |
| Major | 2.0.0 removes a public API or raises a deployment requirement. |
| Minor | 1.1.0 adds a compatible contrast calculation. |
| Patch | 1.0.1 restores documented rounding behavior. |

Docs, tests, examples and CI changes can wait for the next package release.

### Official Releases

1. Include the proposed version and compatibility impact in the PR to `main`.
2. Validate tests, supported deployment targets, the playground, documentation
   and migration steps. Complete review and merge.
3. Validate the merged revision on `main`. Tag that commit and draft a
   [GitHub release](https://github.com/Aeastr/Garnish/releases) manually.
   Summarize features, fixes, breaking changes and upgrade steps.

## Continuous Integration

Keep work in a **draft PR** to pause automatic checks. When you mark it
**Ready for review**, GitHub runs the relevant checks against `main` or
`version/*`. Further pushes to a ready PR cancel superseded runs. Convert the
PR back to a draft to pause again. Branch pushes without a PR still sync to
`dev` and do not start the PR checks.

- [Build and Tests](https://github.com/Aeastr/Garnish/actions/workflows/build.yml)
  builds and tests package changes on one iPhone simulator. Failed runs save
  the Xcode result bundle for seven days when available.
- [SwiftLint](https://github.com/Aeastr/Garnish/actions/workflows/swift-lint.yml)
  checks changes to Swift sources, tests and lint configuration.

Documentation-only changes skip both checks. Each workflow also checks changes
to its own file. For an early check, choose **Run workflow** in Actions and
select the branch. Record local checks on each PR.

Maintainers can enable Claude mentions on issues and reviews by configuring
the `CLAUDE_CODE_OAUTH_TOKEN` Actions secret.

### Snapshot Recovery

If snapshot creation fails, check the workflow logs, remote tag and release
before retrying. If only the comment failed, share the existing release link.
Keep published tags immutable.

### Hotfix Releases

Branch from `main` with `fix/<description>`, open a PR to `main` and publish
a patch after validation. Port the fix to any affected version branch.

### Recovery

Revert incorrect merges through a new PR to the affected branch. Correct a
published release with a new version and a new tag.
