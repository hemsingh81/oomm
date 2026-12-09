#!/usr/bin/env bash
# Builds the Oomm demo: a small to-do API whose four-person team works with Oomm, with work at different
# stages on its branches. Everything is made through oomm.sh, as each person, so the history, approvals and
# documents are what a real team would have. The people are fictional (example.com addresses).
#
#   bash demo/make-demo.sh <new folder> [--approver <github-handle>]
#
# --approver adds you to the team as product owner and tech lead, so you can approve the demo's pull
# requests with /oomm approve comments once it is on GitHub. Needs bash, git, jq and perl; node 18+ runs the
# app's tests.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
OOMM=$(cd "$HERE/.." && pwd)
D=${1:-}; shift || true
APPROVER=""
while [ $# -gt 0 ]; do
  case "$1" in
    --approver) APPROVER=${2:-}; shift 2 ;;
    *) echo "usage: make-demo.sh <new folder> [--approver <github-handle>]" >&2; exit 1 ;;
  esac
done
[ -n "$D" ] || { echo "usage: make-demo.sh <new folder> [--approver <github-handle>]" >&2; exit 1; }
if [ -e "$D" ] && [ -n "$(ls -A "$D" 2>/dev/null)" ]; then echo "$D isn't empty" >&2; exit 1; fi
mkdir -p "$D"; D=$(cd "$D" && pwd); cd "$D"

as() { git config user.name "$1"; git config user.email "$2"; }
asha() { as "Asha Rao" asha@example.com; }        # product owner
ben() { as "Ben Okafor" ben@example.com; }        # tech lead
chen() { as "Chen Wei" chen@example.com; }        # developer
dana() { as "Dana Silva" dana@example.com; }      # QA
O() { local out; out=$(bash .oomm/oomm.sh "$@" 2>&1) || { printf 'oomm.sh %s failed:\n%s\n' "$*" "$out" >&2; exit 1; }; }
ho() {   # ID "next step": what a person or their assistant writes in the Handoff before stopping
  local f="docs/work/$1/work.md" tmp
  tmp=$(mktemp); sed "s|<fill in before stopping>|$2|" "$f" >"$tmp" && cat "$tmp" >"$f"; rm -f "$tmp"
}
commit() { git add -A; git diff --cached --quiet || git commit -qm "$1"; }
# Each step is committed by whoever did it, so an approval is always committed by its approver (the pull
# request check compares the two).
approve() { O approve "$1" "$2" --quote "$3"; commit "$1: $2 approved"; }
adv() { O advance "$1" "$2"; commit "$1: $2"; }

# ---------------------------------------------------------------- the app, before Oomm
git init -q -b main
chen
mkdir -p src test
cat >package.json <<'EOF'
{
  "name": "todo-api",
  "version": "0.1.0",
  "description": "A small to-do API: the Oomm demo project",
  "private": true,
  "type": "module",
  "scripts": {
    "start": "node src/server.js",
    "test": "node --test"
  },
  "engines": { "node": ">=18" }
}
EOF
cat >src/store.js <<'EOF'
// In-memory to-do store. Each to-do: { id, title, done }.
export function createStore() {
  const todos = new Map();
  let next = 1;
  return {
    list({ done } = {}) {
      const all = [...todos.values()];
      return done === undefined ? all : all.filter((t) => t.done === done);
    },
    add({ title }) {
      const todo = { id: next++, title: String(title ?? ''), done: false };
      todos.set(todo.id, todo);
      return todo;
    },
    update(id, changes) {
      const todo = todos.get(id);
      if (!todo) return null;
      if (changes.title !== undefined) todo.title = String(changes.title);
      if (changes.done !== undefined) todo.done = Boolean(changes.done);
      return todo;
    },
    remove(id) {
      return todos.delete(id);
    },
  };
}
EOF
cat >src/server.js <<'EOF'
import { createServer } from 'node:http';
import { createStore } from './store.js';

const store = createStore();

function send(res, status, body) {
  res.writeHead(status, { 'content-type': 'application/json' });
  res.end(body === undefined ? '' : JSON.stringify(body));
}

async function readJson(req) {
  let raw = '';
  for await (const chunk of req) raw += chunk;
  return raw ? JSON.parse(raw) : {};
}

export const server = createServer(async (req, res) => {
  const url = new URL(req.url, 'http://localhost');
  const match = url.pathname.match(/^\/todos(?:\/(\d+))?$/);
  if (!match) return send(res, 404, { error: 'not found' });
  const id = match[1] ? Number(match[1]) : null;
  try {
    if (req.method === 'GET' && id === null) {
      const done = url.searchParams.get('done');
      return send(res, 200, store.list(done === null ? {} : { done: done === 'true' }));
    }
    if (req.method === 'POST' && id === null) {
      const result = store.add(await readJson(req));
      return result.error ? send(res, 400, result) : send(res, 201, result);
    }
    if (req.method === 'PATCH' && id !== null) {
      const todo = store.update(id, await readJson(req));
      return todo ? send(res, 200, todo) : send(res, 404, { error: 'not found' });
    }
    if (req.method === 'DELETE' && id !== null) {
      return store.remove(id) ? send(res, 204) : send(res, 404, { error: 'not found' });
    }
    return send(res, 405, { error: 'method not allowed' });
  } catch {
    return send(res, 400, { error: 'invalid JSON' });
  }
});

if (import.meta.url === `file://${process.argv[1]}`) {
  server.listen(process.env.PORT || 3000, () => console.log('to-do API on port', server.address().port));
}
EOF
cat >test/store.test.js <<'EOF'
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createStore } from '../src/store.js';

test('adds and lists to-dos', () => {
  const s = createStore();
  s.add({ title: 'Buy milk' });
  assert.deepEqual(s.list(), [{ id: 1, title: 'Buy milk', done: false }]);
});

test('filters by done', () => {
  const s = createStore();
  s.add({ title: 'a' });
  const b = s.add({ title: 'b' });
  s.update(b.id, { done: true });
  assert.deepEqual(s.list({ done: true }).map((t) => t.title), ['b']);
});

test('removes a to-do', () => {
  const s = createStore();
  const a = s.add({ title: 'a' });
  assert.equal(s.remove(a.id), true);
  assert.deepEqual(s.list(), []);
});
EOF
cat >README.md <<'EOF'
# To-do API

A small HTTP API for to-do lists, built by a four-person team as the demo project for
[Oomm](https://github.com/hemsingh81/oomm). Every change goes through Oomm's process: look in
`docs/work/` for the work items, and at the open pull requests for work in progress.

    npm test      # run the tests
    npm start     # the API on port 3000: GET/POST /todos, PATCH/DELETE /todos/:id

## Endpoints

| Method | Path | What it does |
|--------|------|--------------|
| GET | `/todos?done=true` | list to-dos, optionaly only done or not done |
| POST | `/todos` | add one: `{"title": "Buy milk"}` |
| PATCH | `/todos/:id` | change its title or mark it done |
| DELETE | `/todos/:id` | remove it |
EOF
printf 'node_modules/\n' >.gitignore
commit "To-do API: list, add, update and remove to-dos"

# ---------------------------------------------------------------- the team adopts Oomm
ben
bash "$OOMM/install.sh" . --tools claude >/dev/null
members='[{"name":"Asha Rao","email":"asha@example.com","roles":["product-owner"]},
          {"name":"Ben Okafor","email":"ben@example.com","roles":["tech-lead"]},
          {"name":"Chen Wei","email":"chen@example.com","roles":["developer"]},
          {"name":"Dana Silva","email":"dana@example.com","roles":["qa"]}]'
if [ -n "$APPROVER" ]; then
  members=$(jq --arg g "${APPROVER#@}" '. + [{"name": "Demo Maintainer", "email": "maintainer@example.com", "github": $g, "roles": ["product-owner", "tech-lead"]}]' <<<"$members")
fi
jq --argjson m "$members" '
  .initialized = true
  | .project = {name: "todo-api", description: "A small HTTP API for to-do lists (the Oomm demo)", type: "api", stack: "Node.js", codebase: "existing"}
  | .team.mode = "team" | .team.members = $m
  | .commands.test = "npm test"
  | .dashboard.pages = true' .oomm/config.json >.oomm/config.json.new
mv .oomm/config.json.new .oomm/config.json
# AGENTS.md's project block, as oomm-init writes it
awk '$0 == "<!-- oomm:project -->" { print; print "# todo-api"; print ""; print "A small HTTP API for to-do lists (the Oomm demo)."; skip = 1; next }
  $0 == "<!-- /oomm:project -->" { skip = 0 } !skip' AGENTS.md >AGENTS.md.new && mv AGENTS.md.new AGENTS.md
O validate
commit "Adopt the Oomm development process"

# ---------------------------------------------------------------- TRIV-1: a trivial change, finished and merged
chen; git switch -qc fix/readme-typo
O new TRIV-1 trivial "Fix a typo in the README"
sed 's/optionaly/optionally/' README.md >README.md.new && mv README.md.new README.md
adv TRIV-1 "Typo fixed"
ben
cat >docs/work/TRIV-1/review.md <<'EOF'
# Review: TRIV-1 Fix a typo in the README

**Verdict:** approve. One word in the endpoints table; no behaviour change, so trivial is the right tier.
EOF
adv TRIV-1 "Reviewed: approve"
chen
cat >docs/work/TRIV-1/release.md <<'EOF'
# Release: TRIV-1 Fix a typo in the README

- Definition of Done: the README reads correctly; nothing else changed.
- Rollout: merge. Rollback: revert the commit.
EOF
ben; approve TRIV-1 release "Fine to merge."
ho TRIV-1 "None: done."
commit "TRIV-1: done"
git switch -q main; git merge -q --no-ff fix/readme-typo -m "Merge TRIV-1: fix a typo in the README"
git branch -qd fix/readme-typo

# ---------------------------------------------------------------- DUE-1: a feature, waiting for review
asha; git switch -qc feature/due-dates
O new DUE-1 feature "Due dates on to-dos"
cat >docs/work/DUE-1/requirement.md <<'EOF'
# Requirement: DUE-1 Due dates on to-dos

**Request (Asha, product owner):** customers keep asking to see what is due soon. Let a to-do have an
optional due date, and let clients ask for the ones that are overdue.

**Why:** the most requested feature in support tickets this quarter.

**Out of scope:** reminders and notifications.
EOF
adv DUE-1 "Request written down with Asha"
cat >docs/work/DUE-1/spec.md <<'EOF'
# Spec: DUE-1 Due dates on to-dos

## Behaviour
- A to-do may have `due`, a calendar date (`YYYY-MM-DD`). Without one it has `"due": null`.
- `POST /todos` and `PATCH /todos/:id` accept `due`; an invalid date is refused with 400.
- `GET /todos?overdue=true` lists to-dos that aren't done and whose due date is before today.

## Acceptance criteria
1. Adding `{"title": "Pay rent", "due": "2026-01-31"}` returns it with that due date.
2. Adding with `"due": "31/01/2026"` returns 400 and adds nothing.
3. A done to-do is never overdue.
4. Existing clients that send no `due` see no change apart from the new `"due": null` field.
EOF
approve DUE-1 spec "Yes, that's what customers asked for. Approved."
ben
cat >docs/work/DUE-1/plan.md <<'EOF'
# Plan: DUE-1 Due dates on to-dos

- **Store:** add `due` (string or null) to each to-do; validate with a `YYYY-MM-DD` pattern and a real date.
- **Overdue:** computed on read by comparing with today's date (UTC), so nothing needs updating at midnight.
- **API:** `?overdue=true` on `GET /todos`; validation errors return `{ "error": … }` with 400.
- **Risk:** low. In-memory store, no migration.
EOF
approve DUE-1 plan "Plan is good: compute overdue on read."
chen
cat >docs/work/DUE-1/implementation-plan.md <<'EOF'
# Implementation plan: DUE-1 Due dates on to-dos

1. `src/store.js`: `due` on add and update, with validation; `list({ overdue })`. Tests: criteria 1-4.
2. `src/server.js`: pass `?overdue=true` through; 400 for an invalid date.
3. README: document `due` and `?overdue=true`.
EOF
ben; approve DUE-1 impl-plan "Go ahead."
chen
cat >src/store.js <<'EOF'
// In-memory to-do store. Each to-do: { id, title, done, due } where due is "YYYY-MM-DD" or null.
const DATE = /^\d{4}-\d{2}-\d{2}$/;

export function validDate(s) {
  return DATE.test(s) && !Number.isNaN(Date.parse(s)) && new Date(s).toISOString().startsWith(s);
}

export function createStore({ today = () => new Date().toISOString().slice(0, 10) } = {}) {
  const todos = new Map();
  let next = 1;
  const checkDue = (due) => (due === undefined || due === null || validDate(due) ? null : { error: 'due must be a date (YYYY-MM-DD)' });
  return {
    list({ done, overdue } = {}) {
      let all = [...todos.values()];
      if (done !== undefined) all = all.filter((t) => t.done === done);
      if (overdue) all = all.filter((t) => !t.done && t.due !== null && t.due < today());
      return all;
    },
    add({ title, due }) {
      const bad = checkDue(due);
      if (bad) return bad;
      const todo = { id: next++, title: String(title ?? ''), done: false, due: due ?? null };
      todos.set(todo.id, todo);
      return todo;
    },
    update(id, changes) {
      const todo = todos.get(id);
      if (!todo) return null;
      const bad = checkDue(changes.due);
      if (bad) return bad;
      if (changes.title !== undefined) todo.title = String(changes.title);
      if (changes.done !== undefined) todo.done = Boolean(changes.done);
      if (changes.due !== undefined) todo.due = changes.due;
      return todo;
    },
    remove(id) {
      return todos.delete(id);
    },
  };
}
EOF
perl -0pi -e "s/store\.list\(done === null \? \{\} : \{ done: done === 'true' \}\)/store.list({ ...(done === null ? {} : { done: done === 'true' }), overdue: url.searchParams.get('overdue') === 'true' })/" src/server.js
perl -0pi -e "s/return todo \? send\(res, 200, todo\) : send\(res, 404, \{ error: 'not found' \}\);/if (!todo) return send(res, 404, { error: 'not found' });\n      return todo.error ? send(res, 400, todo) : send(res, 200, todo);/" src/server.js
cat >test/due.test.js <<'EOF'
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createStore } from '../src/store.js';

const store = () => createStore({ today: () => '2026-02-01' });

test('a to-do keeps its due date (criterion 1)', () => {
  assert.equal(store().add({ title: 'Pay rent', due: '2026-01-31' }).due, '2026-01-31');
});

test('an invalid due date is refused and nothing is added (criterion 2)', () => {
  const s = store();
  assert.deepEqual(s.add({ title: 'x', due: '31/01/2026' }), { error: 'due must be a date (YYYY-MM-DD)' });
  assert.deepEqual(s.list(), []);
});

test('only open to-dos past their date are overdue (criterion 3)', () => {
  const s = store();
  s.add({ title: 'late', due: '2026-01-31' });
  const done = s.add({ title: 'late but done', due: '2026-01-30' });
  s.update(done.id, { done: true });
  s.add({ title: 'later', due: '2026-03-01' });
  assert.deepEqual(s.list({ overdue: true }).map((t) => t.title), ['late']);
});

test('without a due date it is null (criterion 4)', () => {
  assert.equal(store().add({ title: 'a' }).due, null);
});
EOF
sed -i.bak "s/\[{ id: 1, title: 'Buy milk', done: false }\]/[{ id: 1, title: 'Buy milk', done: false, due: null }]/" test/store.test.js; rm -f test/store.test.js.bak
cat >>README.md <<'EOF'

To-dos may have a due date: `{"title": "Pay rent", "due": "2026-01-31"}`. `GET /todos?overdue=true` lists
the open ones past their date.
EOF
adv DUE-1 "Implemented with tests for every acceptance criterion"
ho DUE-1 "Ben: review the pull request (oomm-review)."
O wait DUE-1 "tech-lead: review"
commit "DUE-1: hand over for review"

# ---------------------------------------------------------------- BUG-2: a bug, in QA
git switch -q main; dana; git switch -qc bug/blank-titles
O new BUG-2 bug "Blank titles are accepted"
cat >docs/work/BUG-2/requirement.md <<'EOF'
# Bug: BUG-2 Blank titles are accepted

**Reproduce:** `curl -X POST localhost:3000/todos -d '{"title": "   "}'` returns 201 and an empty to-do.
**Expected:** 400, and nothing added. **Found by:** Dana, exploratory testing.
EOF
adv BUG-2 "Reproduced"
ben
cat >docs/work/BUG-2/plan.md <<'EOF'
# Plan: BUG-2 Blank titles are accepted

**Root cause:** `add` and `update` convert any title to a string without checking it.
**Fix:** trim the title; refuse an empty one with `{ "error": "title is required" }` (400).
EOF
approve BUG-2 plan "Right cause. Approved."
chen
cat >docs/work/BUG-2/implementation-plan.md <<'EOF'
# Implementation plan: BUG-2 Blank titles are accepted

1. `src/store.js`: trim and refuse a blank title in `add` and `update`. Test first: blank, spaces only, missing.
2. `src/server.js`: return 400 for the error.
EOF
approve BUG-2 impl-plan "Small and clear, go."
perl -0pi -e "s/      const todo = \{ id: next\+\+, title: String\(title \?\? ''\), done: false \};/      const clean = String(title ?? '').trim();\n      if (!clean) return { error: 'title is required' };\n      const todo = { id: next++, title: clean, done: false };/" src/store.js
cat >test/blank.test.js <<'EOF'
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createStore } from '../src/store.js';

for (const title of ['', '   ', undefined]) {
  test(`refuses the title ${JSON.stringify(title)}`, () => {
    const s = createStore();
    assert.deepEqual(s.add({ title }), { error: 'title is required' });
    assert.deepEqual(s.list(), []);
  });
}

test('trims a title', () => {
  assert.equal(createStore().add({ title: '  Buy milk ' }).title, 'Buy milk');
});
EOF
adv BUG-2 "Fixed, test first"
ben
cat >docs/work/BUG-2/review.md <<'EOF'
# Review: BUG-2 Blank titles are accepted

**Verdict:** approve. The check sits in the store, so every route gets it; tests cover blank, spaces and
missing titles. Note for later: `update` doesn't check the title yet (logged as a follow-up in QA).
EOF
adv BUG-2 "Review: approve"
cat >docs/work/BUG-2/security.md <<'EOF'
# Security: BUG-2 Blank titles are accepted

No new input paths; the change narrows what is accepted. No findings.
EOF
adv BUG-2 "Security: no findings"
dana
ho BUG-2 "Dana: finish QA against the bug's steps and the new tests."
O wait BUG-2 "qa: verify the fix"
commit "BUG-2: hand over to QA"

# ---------------------------------------------------------------- SHARE-1: an initiative, waiting for go / no-go
git switch -q main; asha; git switch -qc initiative/shared-lists
O new SHARE-1 initiative "Shared to-do lists"
cat >docs/work/SHARE-1/discovery.md <<'EOF'
# Discovery: SHARE-1 Shared to-do lists

**Problem:** families and small teams keep one list in a chat thread because the API has no sharing.
**Users:** households and teams of 2-10 people.
**Value:** the second most requested feature; it would bring in team plans.
**Success metrics:** 20% of active users share a list within three months.
**Options:** (a) share whole lists by link, (b) invite named people with roles, (c) don't build it yet.
**Recommendation:** go, with option (b), after DUE-1 ships.
EOF
ho SHARE-1 "Asha: decide go / no-go on the discovery."
O wait SHARE-1 "product-owner: approve discovery"
commit "SHARE-1: discovery for shared lists"

git switch -q main
bash .oomm/oomm.sh status --html "$D/dashboard.html" >/dev/null
echo "Built the Oomm demo in $D"
echo "  main: the app, Oomm, and TRIV-1 (done)"
echo "  feature/due-dates: DUE-1 waiting for review · bug/blank-titles: BUG-2 in QA · initiative/shared-lists: SHARE-1 waiting for go / no-go"
echo "  dashboard: $D/dashboard.html"
