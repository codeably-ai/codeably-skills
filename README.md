# agentsmith-skills

Versioned skill and pattern definitions for [agent-smith](https://github.com/holgerleichsenring/agent-smith).

## Layout

```
agentsmith-skills/
├── skills/
│   ├── _masters/                   # Every skill agent-smith dispatches
│   │   └── <master>/
│   │       └── SKILL.md            # Required — frontmatter + body
│   ├── _clients/                   # Skills a connected agent loads (never dispatched)
│   │   └── <name>/SKILL.md         # name, description, version
│   ├── concept-vocabulary.yaml     # Shared vocabulary for activation keys
│   └── description-cap.txt         # The description cap both gates enforce
├── references/                     # Documents masters inline via {{ref:<slug>}}
├── principles/                     # Universal coding principles (not a skill)
│   ├── core.md                     # Intent only — no mechanism words
│   ├── DELTA-FORMAT.md
│   └── deltas/<language>.md        # Additions + Overrides per language
└── patterns/                       # Regex pattern definitions for the static scanner
    ├── ai-security.yaml
    ├── api-auth.yaml
    ├── auth.yaml
    ├── compliance.yaml
    ├── config.yaml
    ├── injection.yaml
    ├── secrets.yaml
    └── ssrf.yaml
```

## Masters

Every skill in this catalog lives under `skills/_masters/`. There are no role
categories, no per-category index and no triage step that assigns roles: a
pipeline names a master, the master runs one agentic loop, and it fans out to
sub-agents itself when it needs to. That is the whole model.

Frontmatter each master declares:

| Field           | Meaning                                                                   |
|-----------------|---------------------------------------------------------------------------|
| `name`          | Must equal the directory name                                             |
| `description`   | A single-line scalar, at or under the cap in `skills/description-cap.txt` |
| `role`          | `master` for loop bodies, `producer` for framework-dispatched producers   |
| `version`       | Semver, bumped when the body changes                                      |
| `output_schema` | Declared when the framework parses structured output (e.g. `observation`) |
| `activates_when`| Optional guard over `concept-vocabulary.yaml` keys                        |

`scripts/validate-skills.sh` enforces the required fields, the name/directory
match, the description cap and the principles templates. Run it before opening
a PR — CI runs the same script.

## Client skills

`skills/_clients/<name>/SKILL.md` holds skills for an agent connected to codeably
over MCP, such as `codeably-operator`. They carry `name` (the directory name), a
single-line `description` under the cap, and `version`; agent-smith serves them
as text at `GET /api/catalog/skills/<name>` and never runs or renders them.

`principles/` is content, not a skill: `core.md` states intent with no mechanism
words, and each `deltas/<language>.md` carries the language-specific Additions
and Overrides. agent-smith composes them per detected language.

Claude Sonnet 4.6 is the primary tuning target. Other providers
(Claude Haiku/Opus, OpenAI, Gemini, Ollama) are supported best-effort. A skill
may ship a `SKILL.<provider>.md` override (e.g. `SKILL.openai.md`) to tune
for a specific provider; if absent, the base `SKILL.md` is used.

## How agent-smith consumes this

The agent-smith server resolves content at boot via `SkillsBootstrapHostedService`,
driven by the `skills:` section in `agentsmith.yaml`:

```yaml
skills:
  source: default      # default | path | url
  version: v1.0.0      # default-source: which release to pull
  cacheDir: /var/lib/agentsmith/skills  # where to extract
  # path: /opt/skills          # path source: pre-mounted directory
  # url: https://...           # url source: explicit tarball URL
  # sha256: <hex>              # url source: SHA256 verification
```

The `agentsmith skills pull` CLI command runs the same download/verify/extract
path standalone — see [docs/skills/source-modes.md](https://github.com/holgerleichsenring/agent-smith/blob/main/docs/skills/source-modes.md).

## Releases

Each tag of the form `vX.Y.Z` produces:

- `agentsmith-skills-vX.Y.Z.tar.gz` — deterministic tarball of `skills/` (and from
  v2.0.0 onwards, also `patterns/`)
- `agentsmith-skills-vX.Y.Z.tar.gz.sha256` — SHA256 sidecar

The tarball is reproducible: any rebuild of the same commit produces a byte-equal
archive. See [scripts/package.sh](scripts/package.sh).

The `edge` tag tracks `main` and is republished on every push.

## Air-gap installs

Pre-download a release in a connected environment, then point the server at it:

```bash
agentsmith skills pull --version v1.0.0 --output /var/lib/agentsmith/skills
# or in airgap, copy the tarball + sha256 across the boundary, then:
agentsmith skills pull --url file:///path/to/agentsmith-skills-v1.0.0.tar.gz \
                      --sha256 $(cat agentsmith-skills-v1.0.0.tar.gz.sha256)
```

Or override the default repository URL without changing config:

```bash
export AGENTSMITH_SKILLS_REPOSITORY_URL=https://internal.mirror/agentsmith-skills
```

## Contributing

- New skill: add `<category>/<role>/SKILL.md` with the required frontmatter.
- New pattern: add an entry to one of `patterns/*.yaml` or create a new file there.
  Pattern IDs are opaque — see the
  [custom-patterns docs](https://github.com/holgerleichsenring/agent-smith/blob/main/docs/security/custom-patterns.md).
- Bumping the catalog: edit `CHANGELOG.md`, tag `vX.Y.Z`, push the tag.

## License

See [LICENSE](LICENSE).
