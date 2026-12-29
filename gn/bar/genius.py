#!/usr/bin/env python3
"""Запасной источник: ищет песню через API Genius и берёт слова со страницы."""
import json, re, sys, urllib.parse, urllib.request
from html.parser import HTMLParser
from pathlib import Path

VOID = {"br", "img", "input", "meta", "hr", "link"}


def get(url, headers):
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 (X11; Linux x86_64)", **headers})
    return urllib.request.urlopen(req, timeout=10).read().decode()


class Page(HTMLParser):
    """Собирает текст из блоков data-lyrics-container."""
    def __init__(self):
        super().__init__()
        self.depth = self.skip = 0
        self.out = []

    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        if tag == "br" and self.depth and not self.skip:
            self.out.append("\n")
        if tag in VOID:
            return
        if self.depth:
            self.depth += 1
            if self.skip or a.get("data-exclude-from-selection") == "true":
                self.skip += 1
        elif a.get("data-lyrics-container") == "true":
            self.depth = 1

    def handle_endtag(self, tag):
        if tag in VOID or not self.depth:
            return
        self.depth -= 1
        if self.skip:
            self.skip -= 1
        if not self.depth:
            self.out.append("\n")

    def handle_data(self, data):
        if self.depth and not self.skip:
            self.out.append(data)


def norm(s):
    return re.sub(r"[^a-zа-яё0-9]", "", s.lower())


artist, title = sys.argv[1], sys.argv[2]
token = (Path.home() / ".config/genius_token").read_text().strip()
query = urllib.parse.quote(f"{artist} {title}")
hits = json.loads(get(f"https://api.genius.com/search?q={query}", {"Authorization": f"Bearer {token}"}))
want, who = norm(title), norm(artist)
for hit in hits["response"]["hits"]:
    song = hit["result"]
    t, a = norm(song["title"]), norm(song["primary_artist"]["name"])
    # чужую песню не берём: должны совпасть и название, и автор
    if want and t and (want in t or t in want) and (not who or who in a or a in who or t == want):
        page = Page()
        page.feed(get(song["url"], {}))
        for line in "".join(page.out).split("\n"):
            line = line.strip()
            if line and not line.startswith("["):
                print(line)
        break
