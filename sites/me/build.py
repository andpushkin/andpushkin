"""Render me.andpushkin.com from profile.yaml plus live GitHub data.

Usage: python build.py <output-dir>
Env:   GITHUB_TOKEN (optional) raises the GitHub API rate limit.
"""

import json
import os
import shutil
import sys
import urllib.request
from collections import Counter
from datetime import datetime, timezone
from pathlib import Path

import yaml
from jinja2 import Environment, FileSystemLoader, select_autoescape

HERE = Path(__file__).resolve().parent
API = "https://api.github.com"
SITE = "https://me.andpushkin.com/"

SITEMAP = """<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
  <url>
    <loc>{loc}</loc>
    <lastmod>{lastmod}</lastmod>
  </url>
</urlset>
"""


def gh(path):
    req = urllib.request.Request(API + path, headers={
        "Accept": "application/vnd.github+json",
        "User-Agent": "me-site-builder",
    })
    token = os.environ.get("GITHUB_TOKEN")
    if token:
        req.add_header("Authorization", f"Bearer {token}")
    with urllib.request.urlopen(req, timeout=30) as resp:
        return json.load(resp)


def fetch_github(cfg):
    user = cfg["user"]
    profile = gh(f"/users/{user}")
    repos = gh(f"/users/{user}/repos?per_page=100&type=owner&sort=pushed")
    exclude = set(cfg.get("exclude") or [])
    repos = [r for r in repos
             if r["name"] not in exclude
             and not r.get("archived")
             and (cfg.get("include_forks") or not r["fork"])]

    lang_bytes = Counter()
    for r in repos:
        langs = gh(f"/repos/{user}/{r['name']}/languages")
        lang_bytes.update(langs)
        r["languages"] = list(langs)[:3]

    total = sum(lang_bytes.values()) or 1
    languages = [{"name": n, "pct": round(100 * b / total, 1)}
                 for n, b in lang_bytes.most_common(8)]

    repos.sort(key=lambda r: (r["stargazers_count"], r["pushed_at"]), reverse=True)
    return {
        "profile": profile,
        "repos": repos[: cfg.get("max_repos", 12)],
        "languages": languages,
        "stars": sum(r["stargazers_count"] for r in repos),
        "repo_count": len(repos),
        # Last time the page's content could have changed: newest push or profile edit.
        "updated": max([profile["updated_at"]] + [r["pushed_at"] for r in repos])[:10],
    }


def main():
    out = Path(sys.argv[1] if len(sys.argv) > 1 else "dist")
    data = yaml.safe_load((HERE / "profile.yaml").read_text())
    github = fetch_github(data["github"])

    env = Environment(loader=FileSystemLoader(HERE / "templates"),
                      autoescape=select_autoescape())
    env.filters["date"] = lambda s: datetime.fromisoformat(
        s.replace("Z", "+00:00")).strftime("%b %Y")

    html = env.get_template("index.html.j2").render(
        p=data, gh=github,
        built=datetime.now(timezone.utc).strftime("%Y-%m-%d"))

    if out.exists():
        shutil.rmtree(out)
    shutil.copytree(HERE / "static", out)
    (out / "index.html").write_text(html)
    (out / "sitemap.xml").write_text(SITEMAP.format(loc=SITE, lastmod=github["updated"]))
    print(f"built {out}/index.html with {len(github['repos'])} repos")


if __name__ == "__main__":
    main()
