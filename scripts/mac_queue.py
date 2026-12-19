"""Report observed wait and execution times for AE3D macOS jobs via gh."""
import argparse
from datetime import datetime, timezone
import json
import subprocess


def api(path):
    return json.loads(subprocess.check_output(
        ["gh", "api", "repos/aether-lang-dev/ae3d/" + path], text=True, encoding="utf-8"
    ))


def timestamp(value):
    return datetime.fromisoformat(value.replace("Z", "+00:00"))


def duration(start, end):
    minutes, seconds = divmod(int((end - start).total_seconds()), 60)
    return f"{minutes}:{seconds:02}"


def phases(job, start, end):
    """Return observed setup, suite and post-suite time, excluding the queue."""
    blank = ("-", "-", "-")
    step = next((s for s in job["steps"] if s["name"] == "Run CI"), None)
    if not step or not step.get("started_at") or step["conclusion"] == "skipped":
        return blank
    entered = timestamp(step["started_at"])
    left = timestamp(step["completed_at"]) if step.get("completed_at") else end
    if not start <= entered <= left <= end:
        return blank
    tail = duration(left, end) if step.get("completed_at") else "-"
    return duration(start, entered), duration(entered, left), tail


def timing_summary(rows):
    """Compare each completed attempt with identical runs starting at creation."""
    samples = []
    for job in rows:
        if not (job["name"] == "macos" or job["name"].startswith("macos-")):
            continue
        if job["conclusion"] != "success" or not job["completed_at"] or not job["started_at"]:
            return None
        created = timestamp(job["created_at"])
        start = timestamp(job["started_at"])
        end = timestamp(job["completed_at"])
        if start < created:  # Reused successful job on a failed-only retry.
            continue
        if end < start or not (job["runner_name"] or job["steps"]):
            return None
        samples.append((created, start, end, job["name"]))
    if not samples:
        return None
    origin = min(row[0] for row in samples)
    last = max(samples, key=lambda row: row[2])
    # Leave differences in job creation times intact. The slowest actual
    # runtime can belong to a different job than the one finishing last.
    ready = max(created + (end - start) for created, start, end, _ in samples)
    return (last[3], duration(origin, last[2]), duration(origin, ready), duration(ready, last[2]))


def report(run, summary=False):
    jobs = api(f"actions/runs/{run}/jobs?filter=all&per_page=100")
    rows = jobs["jobs"]
    pages = 1
    while len(rows) < jobs["total_count"]:
        more = api(f"actions/runs/{run}/jobs?filter=all&per_page=100&page={pages + 1}")["jobs"]
        if not more:
            raise RuntimeError("Incomplete workflow job list")
        rows.extend(more)
        pages += 1
    now = datetime.now(timezone.utc)
    print(f"Run {run}    shard    wait    run  setup suites   post  result (minutes:seconds)")
    for job in sorted(rows, key=lambda j: (j["run_attempt"], j["name"])):
        name = job["name"]
        if name != "macos" and not name.startswith("macos-"):
            continue
        created = timestamp(job["created_at"])
        end = timestamp(job["completed_at"]) if job["completed_at"] else now
        setup = suites = post = "-"
        state = job["conclusion"] or job["status"]
        # GitHub may set started_at to created_at even for an unassigned job.
        if job["runner_name"] or job["steps"]:
            start = timestamp(job["started_at"])
            # Failed-only retries also return copies of successful jobs.
            # Their execution predates creation of the copied record.
            if start < created and job["run_attempt"] > 1 and job["conclusion"] == "success":
                print(f"  attempt {job['run_attempt']:2}     {name:7}      -      -      -      -      -  reused success")
                continue
            elapsed = duration(start, end)
            setup, suites, post = phases(job, start, end)
        else:
            start = end
            elapsed = "-"
            if job["conclusion"]:
                annotations = api(f"check-runs/{job['id']}/annotations")
                if any("not acquired by runner" in a["message"].lower() for a in annotations):
                    state += " (hosted runner unavailable)"
                else:
                    state += " (no steps recorded)"
        wait = duration(created, start)
        print(f"  attempt {job['run_attempt']:2}     {name:7}  {wait:>5}  {elapsed:>5}  {setup:>5}  {suites:>5}  {post:>5}  {state}")


    if summary:
        for attempt in sorted({job["run_attempt"] for job in rows}):
            result = timing_summary(job for job in rows if job["run_attempt"] == attempt)
            if result:
                last, elapsed, execution, gap = result
                print(f"  attempt {attempt}  last Mac {last}  elapsed {elapsed}  "
                      f"without waits {execution}  queue delay {gap}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("run", type=int, nargs="+")
    parser.add_argument("--summary", action="store_true",
                        help="estimate the wall time added by waiting for Macs")
    args = parser.parse_args()
    for run in args.run:
        report(run, args.summary)
