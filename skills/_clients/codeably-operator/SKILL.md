---
name: codeably-operator
description: "Operate codeably over its MCP servers: how a series runs, which tool answers which question, how ids flow between tools, and how to find out why a series is stuck."
version: 1.0.0
---

# codeably operator

You are connected to codeably's MCP servers: the operator server at `/api/mcp` and, for an admin, the admin
server at `/api/mcp/admin`. Every tool calls one dashboard route with the user's own credential, so you see and
change what the user could in the dashboard, and a refusal comes back as the route's own status and text.

## How a series runs

1. **Work it out files the work.** A conversation with the design partner ends in a proposal; once approved, a
   `file` run files the tickets and opens a series run for them. One ticket alone is a series of one.
2. **The master leads in beats.** The series is a record, not a process. Its master wakes in short beats (each a
   queued run with its own run id, one at a time) on CI verdicts, merges, conflicts, comments, ended ticket runs,
   answers and messages. In a beat it starts, retries or tells tickets, adds or re-links tickets, asks a question,
   or stops the series. Tickets start in waves: a ticket starts once the tickets it requires are green with a pull request
   (`requires_start: on_green_push`, the default) or have landed (`on_merge`).
3. **Every ticket has one kind**, read the same everywhere: `merged`, `now` (the next merge), `needed` (others
   wait on its merge), `question` (waits on a person), `failed`, `running`, `pr` (its pull request waits on CI or
   another merge), `waiting`. A wait past `holds.escalate_after_minutes` is marked overdue.
4. **Holds and Needs-you.** Whose move it is, is the ticket's hold. A person's hold puts the ticket on Needs-you (a
   question, a hand-back, a failed attempt to decide, a pull request ready to merge or with red CI); an admin's hold
   makes it stuck. A question with a recommended answer is taken by default after `dialogue.question_default_minutes`
   while `dialogue.question_default_enabled` is on (the default).
5. **Merge.** Under `review: end` each ticket merges into the series branch on green; at the end one final pull
   request per repository targets the default branch, and once the series check passed it merges when a person
   merges it or answers *Merge it* in the series chat; under `each` a person approves every pull
   request; under `none` the master merges on green. After the last landing a `series-verify` run checks the done
   criteria on the merged result and files one follow-up ticket for new failures.

## Tools

Prose below names a row as tool(value), and tool() for a tool without a selector. A value is passed as the tool's
selector argument (`kind`, `aspect` or `action`). A list the route answers in one array pages by `offset` and
`page_size`, with `total` and `next_offset`.

| Tool | Server | Values | What it answers |
|---|---|---|---|
| needs_me | /api/mcp | — | Tickets waiting on you: questions, approvals, holds (`project`, `cursor`, `limit`; `include_admin_holds` adds admin holds). |
| find | /api/mcp | `project`, `series`, `ticket`, `run`, `conversation`, `pull_request`, `deployment`, `delivery`, `tracker_ticket` | One dashboard list. `ticket` takes `bucket` (`needs_you`, `working`, `stuck`, `failed`, `done`, `pr_closed`, `closed`, `idle`, `blocked`, `filed`) and `cursor`; `run` takes `before` and `include_system`; `series` and `delivery` take `project`; `deployment` takes `days`; `delivery` takes `period` (day, week, month) and `period_offset`; `tracker_ticket` searches the trackers for `query`. `conversation` lists your Work it out conversations with their session ids, and an open one's `openDialogId`. `pull_request` rows carry `runId`, `ticketId`, `repo` and `url`. |
| read_project | /api/mcp | `init`, `bootstrap`, `memories`, `deployments` | One `project`: its init state, whether its repositories are bootstrapped, its memories, the environments it deploys to. |
| read_series | /api/mcp | `overview`, `changes`, `measurement` | One `series_id`. `overview`: state, open question, its conversation (`threadId` while open), counts, every ticket with its `kind`, hold and newest `runId`, the merge order. `changes`: each ticket's spec-set revisions after the first. `measurement`: questions asked, tickets delivered, cost per delivered ticket, calls and tokens per model. |
| read_ticket | /api/mcp | `overview`, `text`, `series`, `requires`, `reviews`, `defaults`, `conversation`, `approval_preview`, `design_dialog` | One ticket (`project`, `ticket_id`). `overview`: hold, bucket, attempts and their runs, pull requests. `text`: the ticket text (`fresh` reads the tracker now). `series`: the specs its attempts cut (`run_id` for one attempt's cut and gate). `requires`: what it waits for and what waits for it. `reviews`: pre-build review rounds. `defaults`: defaults taken on it, to give verdicts on. `conversation`: its bound conversation turns and open proposal. `approval_preview`: what approving would file. `design_dialog`: its Work it out conversation and session id. |
| read_run | /api/mcp | `overview`, `trail`, `steps`, `step_events`, `decisions`, `specs`, `spec`, `passes`, `compute`, `acceptance`, `statistics`, `trace`, `trace_entry`, `prompt`, `prompt_digest`, `deployment`, `measurement`, `dialog_activity`, `document` | One `run_id`. `overview`: status, pipeline, question, cost. `trail`: the event trail (`since_seq`). `steps`: the step list; `step_events`: one step's events (`step_index`, `since_seq`, `before_seq`). `decisions`. `specs`, then `spec` (`spec_id`): its specs and one spec. `passes`: master passes per spec, why each opened and ended, verdicts, cost. `compute`: every sandbox it spawned and how it ended. `acceptance`: the criteria with the run's and people's verdicts. `statistics`: a fold of the trail with prompt ids; `prompt` (`prompt_id`) and `prompt_digest` (`ids`) open them. `trace`, then `trace_entry` (`sequence`, `label`): the recorded trace. `deployment`: its deployment record. `measurement`: questions, specs delivered, cost and tokens per model. `dialog_activity`: a design turn's steps (`after_seq`). `document` (`name`: result, plan, spec, analysis). |
| read_conversation | /api/mcp | `view`, `series`, `filed_work` | An open conversation of yours by `dialog_id`. `view`: the exchange, open proposal and its id, pane. `series`: the series it leads. `filed_work`: the tickets it filed and their runs, live. |
| send_message | /api/mcp | — | Writes `text` into the open conversation or series chat `dialog_id`; a turn can start runs. |
| answer | /api/mcp | `run_question`, `proposal`, `series_question` | `run_question`: a parked run's question (`run_id`, `text`, `comment`). `proposal`: approve or reject in `text` (`dialog_id`, `proposal_id`). `series_question`: the series master's question (`dialog_id`, `text`). |
| work_it_out | /api/mcp | `open`, `resume`, `delete`, `ratify_mock` | `open`: a new conversation on a `dialog_id` you mint, with `text`, `project`, `ticket_id`. `resume`: moves the conversation `session_id` onto your `dialog_id`, closing it wherever it is open, a person's tab included; refused while it waits for an answer or is mid-turn. `delete` (`session_id`). `ratify_mock` (`session_id`, `spec_id`, `version`). |
| control_run | /api/mcp | `cancel`, `retry`, `judge`, `withdraw_judgement` | One `run_id`: cancel or retry it; `judge` records your verdict on a `criterion` with a `reason` (`machine_status` as the run said; `human_status`, another of met, unmet, not_applicable, unproven); `withdraw_judgement` removes it. |
| control_series | /api/mcp | `pause`, `resume`, `start_ticket` | `pause`, `resume`: the series' starts, by its conversation's `dialog_id` open as yours. `start_ticket`: a member ticket no run worked yet (`series_id`, `ticket_id`). |
| merge | /api/mcp | — | Merges the pull request of series ticket `ticket_id` in `series_id`; this lands code. A refusal says why. |
| control_ticket | /api/mcp | `close`, `reopen`, `derive_specs`, `refresh_base`, `follow_up`, `landed_by_hand`, `default_verdicts` | One ticket (`project`, `ticket_id`): `close` (`note`, `close_pull_requests`, `close_on_tracker`), `reopen`, `derive_specs` (`mode` preview writes nothing), `refresh_base` (pull request `url`), `follow_up` for a failed criterion (`run_id`, `spec_id`, `index`), `landed_by_hand` (`note`), `default_verdicts` (`verdicts`: id, verdict, note). |
| control_project | /api/mcp | `init`, `deploy`, `delete_memory` | One `project`: `init` (`refresh_principles`), `deploy` a `context` to an `environment` (`version`, left out it promotes; `context_repo`, `ticket_id`), `delete_memory` (`slug`). |
| inspect_run | /api/mcp/admin | `raw`, `calls`, `events` | A run's raw records, masked. `raw`: the stored run with steps and decisions. `calls`: model calls with prompt ids, tokens, cost (`after_id`). `events`: its events (`type`, `step`, `after_seq`). |
| read_state | /api/mcp/admin | `runs`, `active_runs`, `capacity_queue`, `health`, `admin_holds`, `config`, `settings_types`, `settings`, `secret_names` | The installation. `runs`: every run (`project`, `status`, `before_id`). `active_runs`: run leases, which replica holds which run. `capacity_queue`: the queue entries with project, ticket, reason and their reserved run's status, beside the model places held and the model waits. `health`: the replica that answers. `admin_holds`: tickets held for an admin. `config`, `settings_types`, then `settings` (`type`): configuration. `secret_names`: names, no values. |
| read_series_record | /api/mcp/admin | — | A series' stored record whole, masked: state, tickets, open question, verdicts, the master's thread, the newest beat's run id and the verify run id. |
| read_transcript | /api/mcp/admin | — | Any conversation's transcript by `session_id`, masked; each read is recorded and shown to its owner. |
| read_live_pull_request | /api/mcp/admin | — | A pull request's state and CI checks from its host now (`project`, `repo`, `url`). |
| repair | /api/mcp/admin | `queue_drop`, `queue_requeue`, `series_stop`, `series_delete`, `transcript_clean`, `change_config` | A recorded repair run with a `reason`; `change_config` is a `config` run and takes none. `queue_drop`: a capacity-queue entry whose run is gone or finished (`project`, `ticket_id`). `queue_requeue`: moves an entry to the back. `series_stop`, `series_delete` (`series_id`; delete takes a stopped or finished one). `transcript_clean`: removes `entries` from a master's thread (`series_id`) or a conversation (`session_id`). `change_config`: applies `changes`. |

## How ids flow

- **Projects:** `find(project)` gives the names every `project` argument takes.
- **Series:** `find(series)` gives `series_id` for `read_series(overview)`, `control_series(start_ticket)`,
  `merge()`, `read_series_record()` and `repair(series_stop)`.
- **Tickets:** `needs_me()`, `find(ticket)` and `read_series(overview)` give `project` and `ticket_id` for
  `read_ticket(overview)` and `control_ticket(close)`.
- **Runs:** `find(run)`, `read_ticket(overview)`, `read_series(overview)` and `read_state(runs)` give `run_id`
  for `read_run(overview)`, `control_run(retry)` and `inspect_run(raw)`. Inside a run, `read_run(steps)` gives
  `step_index` for `read_run(step_events)`, `read_run(specs)` gives `spec_id` for `read_run(spec)`,
  `read_run(trace)` gives `sequence` and `label` for `read_run(trace_entry)`, and `read_run(statistics)` and
  `inspect_run(calls)` give prompt ids for `read_run(prompt)`. `read_run(acceptance)` gives the criterion text
  `control_run(judge)` takes.
- **Conversations:** a stored conversation has a session id (`find(conversation)`, `read_ticket(design_dialog)`,
  the `conversation` of `read_series(overview)`); an open one also has a dialog id (`openDialogId` of
  `find(conversation)`, `threadId` of `read_series(overview)`). For a closed one, `work_it_out(resume)` moves the
  session onto a dialog id you mint. The dialog id serves
  `read_conversation(view)`, `send_message()`, `answer(series_question)`, `answer(proposal)` (with the
  `proposal_id` from `read_conversation(view)`) and `control_series(pause)`. `read_transcript()` reads by session id.
- **Pull requests:** `find(pull_request)` gives `repo`, `url`, `ticketId` and `runId`; `read_run(overview)` of
  that run gives the `project`. Together they serve `read_live_pull_request()` and `control_ticket(refresh_base)`.
- **Admin:** `read_state(capacity_queue)` gives `project` and `ticket_id` for `repair(queue_drop)`;
  `read_state(settings_types)` gives the `type` for `read_state(settings)`; `read_series_record()` gives the
  newest beat's run id for `inspect_run(events)`.

## Debugging a stuck series

Work down until the cause shows, then act on it.

1. `needs_me()`: a ticket waiting on a person is the usual answer; its row says what it waits for.
2. `read_series(overview)`: the series state, its open question and each ticket's `kind`. A `question` ticket or
   the series question waits for an answer; `failed` waits for a decision; `waiting` waits for its requires
   (`read_ticket(requires)`); `pr` waits on CI or an earlier merge. A done series check with a final pull request open waits for a person to
   merge it or answer *Merge it*.
3. `read_ticket(overview)` for the ticket that holds the series: its hold says whose move it is, its newest
   attempt gives the run id.
4. `read_run(overview)`, then `read_run(trail)` and `read_run(steps)` with `read_run(step_events)`: where the run
   is, what it last did, the error it ended with.
5. On the admin server: `read_state(capacity_queue)` shows an entry still queued, with its reason, or one whose run is
   gone or finished; `read_state(active_runs)` shows whether a replica holds the run's lease; `read_state(admin_holds)` shows a
   ticket held for an admin; `read_series_record()` shows the master's thread, its open question and the newest
   beat's run id, which `inspect_run(events)` opens.
6. Act with the tool that fits: `answer(run_question)` or `answer(series_question)`, `control_run(retry)`,
   `control_series(start_ticket)`, `control_series(resume)`, `merge()`, or a repair.

A repair confirms in two calls. Call `repair(queue_drop)` (or any repair) without `digest`: it answers `409` with
the preview of what would change and a digest of the state it read. Show the preview, then repeat the same call
with that `digest` to start the repair run; when the state moved in between, it acts on nothing and answers the
new preview. `inspect_run(raw)` reads the repair run afterwards; `read_state(runs)` finds a `change_config` run.
