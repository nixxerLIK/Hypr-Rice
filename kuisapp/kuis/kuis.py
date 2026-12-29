#!/usr/bin/env python3
"""Kuis: ищет через yt-dlp, играет через mpv."""
import json, os, re, sys
from pathlib import Path
from urllib.parse import quote
from PySide6.QtCore import QObject, QProcess, QTimer, Signal, Slot, Property
from PySide6.QtGui import QGuiApplication
from PySide6.QtNetwork import QLocalSocket
from PySide6.QtQml import QQmlApplicationEngine

# yt-dlp из того же окружения, что и Python (чтобы работал venv)
os.environ["PATH"] = os.path.dirname(sys.executable) + os.pathsep + os.environ["PATH"]
HISTORY = Path.home() / ".local/share/kuis/history.json"

SOCK = os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), f"kuis-{os.getpid()}.sock")


class Player(QObject):
    found = Signal(str, str, str, str, str, float)   # раздел, название, автор, ссылка, обложка, длина
    changed = Signal()
    ended = Signal()

    def __init__(self):
        super().__init__()
        self._pos = self._dur = 0.0
        self._paused, self._status = True, ""
        self.procs, self.queue, self.buf = {}, [], b""
        try:
            self.log = json.loads(HISTORY.read_text())
        except (OSError, ValueError):
            self.log = []
        self.mpv = QProcess(self)
        self.mpv.start("mpv", ["--idle=yes", "--no-video", f"--input-ipc-server={SOCK}",
                               "--ytdl-format=bestaudio/best"])
        self.sock = QLocalSocket(self)
        self.sock.connected.connect(self.on_connected)
        self.sock.readyRead.connect(self.on_mpv)
        self.retry = QTimer(self, interval=200)
        self.retry.timeout.connect(lambda: self.sock.connectToServer(SOCK))
        self.retry.start()

    position = Property(float, lambda s: s._pos, notify=changed)
    duration = Property(float, lambda s: s._dur, notify=changed)
    paused = Property(bool, lambda s: s._paused, notify=changed)
    status = Property(str, lambda s: s._status, notify=changed)

    def say(self, text):
        self._status = text
        self.changed.emit()

    def send(self, *cmd):
        line = (json.dumps({"command": cmd}) + "\n").encode()
        if self.sock.state() == QLocalSocket.ConnectedState:
            self.sock.write(line)
        else:
            self.queue.append(line)

    def on_connected(self):
        self.retry.stop()
        for i, name in enumerate(("time-pos", "duration", "pause"), 1):
            self.send("observe_property", i, name)
        for line in self.queue:
            self.sock.write(line)
        self.queue.clear()

    def on_mpv(self):
        self.buf += bytes(self.sock.readAll())
        *lines, self.buf = self.buf.split(b"\n")
        for raw in lines:
            msg = json.loads(raw)
            event, data = msg.get("event"), msg.get("data")
            if event == "property-change":
                if msg["name"] == "time-pos": self._pos = data or 0.0
                elif msg["name"] == "duration": self._dur = data or 0.0
                else: self._paused = bool(data)
                self.changed.emit()
            elif event == "file-loaded":
                self.say("")
            elif event == "end-file":
                if msg.get("reason") == "eof": self.ended.emit()
                elif msg.get("reason") == "error": self.say("Не удалось включить трек")

    def fetch(self, section, args):
        """Запускает yt-dlp и присылает треки в нужный раздел по одному."""
        old = self.procs.get(section)
        if old:
            old.readyReadStandardOutput.disconnect()
            old.finished.disconnect()
            old.kill()
        proc = self.procs[section] = QProcess(self)
        proc.readyReadStandardOutput.connect(lambda: self.on_results(section, proc))
        proc.finished.connect(lambda *_: self.say(""))
        proc.start("yt-dlp", ["--dump-json", "--ignore-errors", "--no-warnings", *args])

    @Slot(str, str)
    def search(self, text, source):
        self.say("Ищу…")
        if text.startswith("http"):
            args = ["--flat-playlist", text]
        elif source == "ytsearch":
            args = ["--flat-playlist", f"ytsearch15:{text}"]
        else:
            args = ["--playlist-end", "10", f"https://music.youtube.com/search?q={quote(text)}#songs"]
        self.fetch("search", args)

    def on_results(self, section, proc):
        while proc.canReadLine():
            d = json.loads(bytes(proc.readLine()))
            vid = d.get("id") or ""
            thumbs = d.get("thumbnails") or []
            cover = d.get("thumbnail") or (thumbs[-1]["url"] if thumbs else "")
            if not cover and len(vid) == 11:
                cover = f"https://i.ytimg.com/vi/{vid}/mqdefault.jpg"
            self.found.emit(section, d.get("track") or d.get("title") or "Без названия",
                            ", ".join(d.get("artists") or []) or d.get("uploader") or d.get("channel") or "",
                            d.get("webpage_url") or d.get("url") or "",
                            cover, float(d.get("duration") or 0))

    @Slot(result="QVariantList")
    def history(self):
        return self.log

    @Slot(result="QVariantList")
    def home(self):
        """Подборки по истории. Возвращает названия двух разделов."""
        if not self.log:
            return ["", ""]
        last = self.log[0]
        titles = ["", ""]
        m = re.search(r"(?:v=|youtu\.be/)([\w-]{11})", last["url"])
        if m:   # «микс» YouTube: похожие треки и авторы
            titles[0] = "Похоже на «" + last["title"] + "»"
            self.fetch("similar", ["--flat-playlist", "--playlist-items", "2:16",
                       f"https://www.youtube.com/watch?v={m[1]}&list=RD{m[1]}"])
        names = [t["artist"] for t in self.log[:20] if t["artist"]]
        if names:   # самый частый автор из недавних
            best = max(names, key=names.count).removesuffix(" - Topic")
            titles[1] = "Ещё от " + best
            self.fetch("artist", ["--flat-playlist", f"ytsearch15:{best} songs"])
        return titles

    @Slot(str, str, str, str, float)
    def play(self, url, title, artist, cover, length):
        track = dict(url=url, title=title, artist=artist, cover=cover, length=length)
        self.log = [track] + [t for t in self.log if t["url"] != url][:49]
        HISTORY.parent.mkdir(parents=True, exist_ok=True)
        HISTORY.write_text(json.dumps(self.log, ensure_ascii=False))
        self.say("Загружаю…")
        self.send("set_property", "force-media-title", f"{artist} - {title}" if artist else title)
        self.send("loadfile", url, "replace")
        self.send("set_property", "pause", False)

    @Slot()
    def toggle(self): self.send("cycle", "pause")

    @Slot(float)
    def seek(self, part): self.send("seek", part * 100, "absolute-percent")

    def close(self):
        self.send("quit")
        self.sock.flush()
        if not self.mpv.waitForFinished(1500):
            self.mpv.kill()


app = QGuiApplication(sys.argv)
app.setOrganizationName("kuis")
app.setApplicationName("Kuis")
app.setDesktopFileName("kuis")
player = Player()
engine = QQmlApplicationEngine()
engine.rootContext().setContextProperty("player", player)
engine.load(str(Path(__file__).with_name("Main.qml")))
app.aboutToQuit.connect(player.close)
sys.exit(app.exec() if engine.rootObjects() else 1)
