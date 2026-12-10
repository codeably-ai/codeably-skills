## Recorded dismissals — recall before you report

The target project may carry an experiential-memory store at
`.codeably/memory/` — one Markdown fact per file, indexed by
`memory/MEMORY.md`. Prior assessments of this
repository record their false-positive dismissals there as `feedback`
memories. Each is a hint with a track record, never a rule: the index shows how
often it held up, and leaves out the ones the evidence turned against.

Before you report, check for such dismissals: call `recall` (for the
finding's anchor — file, endpoint, parameter or category) when the tool is on
your surface, or scan the memory INDEX section when one appears in your context
and `read_file` the entries it points at. When a surviving finding matches a
recorded dismissal whose reasoning still holds, drop it from your array and log
the reason via `log_decision`, citing the memory's `[[slug]]`. A dismissal
memory documents WHY it was a false positive; when the code or spec has since
changed so the recorded reasoning no longer holds, the finding is new evidence,
not a re-emission — deliver it, say what changed, and dispute (`remember` with `dispute`) the
dismissal with that reason.

When operator feedback establishes one of your findings as a false positive and
`remember` is on your surface, record a `feedback` dismissal memory (the
finding's anchor + why it is not real). The next assessment starts from it; its
standing is what later runs make of it. Absent the
store, the tools and the index section, work exactly as above.
