#!/usr/bin/env python3
"""Sorts an incident's events and marks which came before its onset.
Standard library only."""

import argparse
import datetime
import re
import sys

LINE = re.compile(
    r"^\s*(?:(?P<date>\d{4}-\d{2}-\d{2})[ T])?(?P<time>\d{1,2}:\d{2}(?::\d{2})?)(?:\.\d+)?(?:Z|[+-]00:?00)?\s*\|\s*(?P<source>[^|]*?)\s*\|\s*(?P<event>.*?)\s*$"
)
CHANGE = re.compile(
    r"\b(deploy\w*|releas\w*|rollouts?|rolled|rollbacks?|config\w*|feature flags?|flag (?:on|off|flipped)|migrat\w*|upgrad\w*|downgrad\w*|scaled|pool_size|version)\b",
    re.I,
)


def when(date, time):
    fmt = "%Y-%m-%d %H:%M:%S" if time.count(":") == 2 else "%Y-%m-%d %H:%M"
    return datetime.datetime.strptime(f"{date} {time}", fmt)


def parse(lines, default_date):
    events, problems = [], []
    for n, line in enumerate(lines, 1):
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        m = LINE.match(line)
        if not m:
            problems.append(f"line {n}: not 'TIME | SOURCE | EVENT': {line.rstrip()}")
            continue
        date = m["date"] or default_date
        if not date:
            problems.append(f"line {n}: no date, and no --date given")
            continue
        try:
            at = when(date, m["time"])
        except ValueError as e:
            problems.append(f"line {n}: {e}")
            continue
        events.append((at, m["source"], m["event"]))
    events.sort(key=lambda e: e[0])
    return events, problems


def onset_of(text, default_date):
    text = re.sub(r"(\.\d+)?(Z|[+-]00:?00)?$", "", text.strip())
    if re.fullmatch(r"\d{1,2}:\d{2}(:\d{2})?", text):
        if not default_date:
            raise ValueError("--onset has no date, and no --date given")
        text = f"{default_date} {text}"
    date, _, time = text.replace("T", " ").partition(" ")
    return when(date, time)


def report(events, onset):
    out = []
    marked = False
    for at, source, event in events:
        if not marked and at >= onset:
            out.append(f"{onset:%Y-%m-%d %H:%M:%S}  <- onset")
            marked = True
        out.append(f"{at:%Y-%m-%d %H:%M:%S}  {event}  ({source})")
    if not marked:
        out.append(f"{onset:%Y-%m-%d %H:%M:%S}  <- onset")
    changes = [e for e in events if CHANGE.search(e[2]) or CHANGE.search(e[1])]
    before = [e for e in changes if e[0] < onset]
    after = [e for e in changes if e[0] >= onset]
    out.append("")
    out.append("Changes before the onset, newest first (candidates):")
    for at, source, event in reversed(before):
        gap = onset - at
        out.append(f"  {at:%Y-%m-%d %H:%M}  {gap_text(gap)} before  {event}  ({source})")
    if not before:
        out.append("  none found: look for a deploy, config change or traffic change you have not listed")
    for at, source, event in after:
        out.append(f"Not the cause, it began after the onset: {at:%Y-%m-%d %H:%M} {event} ({source})")
    return "\n".join(out)


def gap_text(gap):
    minutes = int(gap.total_seconds() // 60)
    if minutes < 60:
        return f"{minutes} min"
    hours, minutes = divmod(minutes, 60)
    return f"{hours} h {minutes} min" if minutes else f"{hours} h"


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("events", help="a file of 'TIME | SOURCE | EVENT' lines, or - for stdin")
    p.add_argument("--onset", required=True, help="when the symptom began, UTC")
    p.add_argument("--date", help="the date of lines that give only a time, YYYY-MM-DD")
    a = p.parse_args(argv)
    lines = sys.stdin.readlines() if a.events == "-" else open(a.events, encoding="utf-8").readlines()
    try:
        onset = onset_of(a.onset, a.date)
    except ValueError as e:
        print(f"timeline: {e}", file=sys.stderr)
        return 2
    events, problems = parse(lines, a.date)
    for problem in problems:
        print(f"timeline: skipped {problem}")
    if not events:
        print("timeline: no events", file=sys.stderr)
        return 1
    print(report(events, onset))
    return 0


if __name__ == "__main__":
    sys.exit(main())
