#!/usr/bin/env bash
# Checks one attempt of a pull request's workflow run and reruns its failed jobs
# when its only unsuccessful jobs are unclaimed macOS jobs: GitHub cancels a job
# that no hosted runner claims, and such a job has no steps. The
# rerun-unclaimed-macos-jobs workflow calls it for every failed CI run of a
# pull request from a branch of this repository.
#
# It does nothing when the run is not that attempt of a same-repository pull
# request run, when the pull request is closed or has a newer head commit, or
# when other jobs failed too. Exits 0 when it reran the jobs or had nothing to
# rerun, 1 when the run reached the attempt limit or a GitHub API call failed,
# and 2 on bad arguments.
#
# Usage: rerun-unclaimed-macos-jobs.sh [--dry-run] RUN_ID ATTEMPT PR_NUMBER
set -euo pipefail

readonly max_attempts=10

dry_run=false
repo=""

usage() {
  echo "usage: $0 [--dry-run] RUN_ID ATTEMPT PR_NUMBER" >&2
  exit 2
}

# Prints "ATTEMPT EVENT HEAD_REPO HEAD_SHA" for run $1.
describe_run() {
  gh api "repos/$repo/actions/runs/$1" \
    --jq '"\(.run_attempt) \(.event) \(.head_repository.full_name) \(.head_sha)"'
}

# Prints "STATE HEAD_SHA" for pull request $1.
describe_pr() {
  gh api "repos/$repo/pulls/$1" --jq '"\(.state) \(.head.sha)"'
}

# Prints "UNCLAIMED_MACOS OTHER_UNSUCCESSFUL" for attempt $2 of run $1, counting
# cancelled macOS jobs without steps and all other unsuccessful jobs. A macOS
# job that started and was then cancelled, for example by its timeout, counts
# as other unsuccessful.
summarize_jobs() {
  gh api "repos/$repo/actions/runs/$1/attempts/$2/jobs?per_page=100" --jq '
    def unclaimed_macos:
      .conclusion == "cancelled"
      and any(.labels[]; startswith("macos"))
      and (.steps | length) == 0;
    def ok: .conclusion == "success" or .conclusion == "skipped" or .conclusion == "neutral";
    [
      ([.jobs[] | select(unclaimed_macos)] | length),
      ([.jobs[] | select((ok or unclaimed_macos) | not)] | length)
    ] | @tsv'
}

# Exits 0 unless attempt $2 of run $1 is the latest attempt of a run for the
# open pull request $3's head commit, from a branch of this repository.
require_current_pr_run() {
  local run=$1 attempt=$2 pr=$3 run_details pr_details
  local latest_attempt event head_repo run_sha pr_state pr_sha
  run_details=$(describe_run "$run")
  read -r latest_attempt event head_repo run_sha <<<"$run_details"
  if [[ "$event" != "pull_request" || "$head_repo" != "$repo" ]]; then
    echo "Run $run is not a pull request run from a branch of $repo; skipping."
    exit 0
  fi
  if ((latest_attempt != attempt)); then
    echo "Run $run already has attempt $latest_attempt; skipping attempt $attempt."
    exit 0
  fi
  pr_details=$(describe_pr "$pr")
  read -r pr_state pr_sha <<<"$pr_details"
  if [[ "$pr_state" != "open" || "$pr_sha" != "$run_sha" ]]; then
    echo "PR #$pr is $pr_state at ${pr_sha:0:7}, run $run tested ${run_sha:0:7}; skipping."
    exit 0
  fi
}

main() {
  if [[ "${1:-}" == "--dry-run" ]]; then
    dry_run=true
    shift
  fi
  (($# == 3)) || usage
  local run=$1 attempt=$2 pr=$3 summary unclaimed_macos other_unsuccessful
  for number in "$run" "$attempt" "$pr"; do
    [[ "$number" =~ ^[0-9]+$ ]] || usage
  done
  repo=${GITHUB_REPOSITORY:-$(gh repo view --json nameWithOwner --jq .nameWithOwner)}

  require_current_pr_run "$run" "$attempt" "$pr"

  summary=$(summarize_jobs "$run" "$attempt")
  read -r unclaimed_macos other_unsuccessful <<<"$summary"
  if ((unclaimed_macos == 0)); then
    echo "Run $run attempt $attempt has no unclaimed macOS jobs."
    return
  fi
  if ((other_unsuccessful > 0)); then
    echo "NEEDS ATTENTION: run $run attempt $attempt has $other_unsuccessful other unsuccessful jobs; not rerunning."
    return
  fi
  if ((attempt >= max_attempts)); then
    echo "Run $run reached $max_attempts attempts with $unclaimed_macos unclaimed macOS jobs; giving up." >&2
    exit 1
  fi
  if $dry_run; then
    echo "Would rerun $unclaimed_macos unclaimed macOS jobs of run $run (attempt $attempt)."
  else
    gh run rerun "$run" --failed --repo "$repo"
    echo "Reran $unclaimed_macos unclaimed macOS jobs of run $run (attempt $attempt)."
  fi
}

main "$@"
