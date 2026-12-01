"""crashloop-app — the demo app for the CrashLoopBackOff labs.

A tiny Flask service with just enough surface area to break in
interesting ways:

- ``/``         — greeting, pod name, version, visit count.
- ``/health``   — liveness: always 200 while the process is alive.
- ``/ready``    — readiness: 200 only when the data directory is
                  writable, 503 otherwise.
- ``/visits``   — increments a counter stored in the data directory,
                  so persistence (or its absence) is visible.
- ``/info``     — what the app can see: greeting source, data
                  directory, whether the API key is set (never the
                  value itself).
- ``/eat?mb=N`` — allocates N MB and holds it, for memory-pressure
                  experiments. Never call this against a machine you
                  care about.

Configuration comes from the environment, on purpose — the labs
break the app by breaking its configuration:

- ``APP_GREETING`` (required) — the greeting shown on ``/``.
  Missing it crashes the app at startup. That is Lab 02.
- ``APP_VERSION`` (default ``1.0.0``) — shown on ``/`` and ``/info``.
- ``DATA_DIR`` (default ``/data``) — where the visit counter lives.
- ``ALLOCATE_MB`` (default ``0``) — megabytes to allocate at
  startup. Set it above the pod's memory limit and the kernel
  OOM-killer ends the container. That is also Lab 02.
- ``API_KEY`` (optional) — a secret, wired in Lab 03. ``/info``
  reports only whether it is set, never its value.
- ``CONFIG_FILE`` (default ``/config/greeting.txt``) — if this file
  exists, its contents override ``APP_GREETING``. Lab 03 mounts a
  ConfigMap here.
"""

import os

from flask import Flask, jsonify, request

_HELD_MEMORY = []


def _allocate(megabytes):
    """Allocate memory and hold it, so the OOM-killer can find it."""
    _HELD_MEMORY.append(bytearray(megabytes * 1024 * 1024))


def _greeting():
    """The greeting: ConfigMap file wins, environment is the fallback."""
    config_file = os.environ.get("CONFIG_FILE", "/config/greeting.txt")
    try:
        with open(config_file) as f:
            text = f.read().strip()
            if text:
                return text, "configmap"
    except OSError:
        pass
    return os.environ["APP_GREETING"], "environment"


def _data_dir():
    return os.environ.get("DATA_DIR", "/data")


def _counter_path():
    return os.path.join(_data_dir(), "visits.txt")


def _read_visits():
    try:
        with open(_counter_path()) as f:
            return int(f.read().strip())
    except (OSError, ValueError):
        return 0


def _write_visits(count):
    os.makedirs(_data_dir(), exist_ok=True)
    with open(_counter_path(), "w") as f:
        f.write(str(count))


def create_app():
    # Deliberately a hard failure: if no greeting is available from
    # either source, the app must crash at startup, not serve a
    # default. Lab 02 breaks the app by removing the variable, and
    # the crash is the lesson.
    #
    # The greeting itself is resolved fresh on every request, not
    # cached here: a ConfigMap file mounted as a volume updates
    # while the app runs (Lab 03), and the app should show the new
    # value without a restart. Only the *absence* of any greeting
    # is a startup failure.
    _greeting()

    app = Flask(__name__)

    @app.get("/")
    def index():
        greeting, _source = _greeting()
        return jsonify(
            app="crashloop-app",
            version=os.environ.get("APP_VERSION", "1.0.0"),
            greeting=greeting,
            pod=os.environ.get("HOSTNAME", "localhost"),
            visits=_read_visits(),
        )

    @app.get("/health")
    def health():
        # Liveness: if this process answers, it is alive.
        return jsonify(status="ok")

    @app.get("/ready")
    def ready():
        # Readiness: the app is only useful if it can write where
        # it is supposed to. Try it, do not guess.
        try:
            with open(os.path.join(_data_dir(), ".ready-probe"), "w") as f:
                f.write("ready")
            os.remove(os.path.join(_data_dir(), ".ready-probe"))
        except OSError:
            return jsonify(status="not ready", reason="data dir not writable"), 503
        return jsonify(status="ready")

    @app.get("/visits")
    def visits():
        try:
            count = _read_visits() + 1
            _write_visits(count)
        except OSError as exc:
            return jsonify(status="error", reason=str(exc)), 500
        return jsonify(visits=count)

    @app.get("/info")
    def info():
        _text, source = _greeting()
        return jsonify(
            app="crashloop-app",
            version=os.environ.get("APP_VERSION", "1.0.0"),
            greeting_source=source,
            data_dir=_data_dir(),
            api_key_set=bool(os.environ.get("API_KEY")),
            pod=os.environ.get("HOSTNAME", "localhost"),
        )

    @app.get("/eat")
    def eat():
        try:
            megabytes = int(request.args.get("mb", "0"))
        except ValueError:
            return jsonify(status="error", reason="mb must be a number"), 400
        if megabytes <= 0:
            return jsonify(status="error", reason="mb must be positive"), 400
        _allocate(megabytes)
        return jsonify(status="ok", allocated_mb=megabytes)

    return app


def main():
    # Startup allocation happens before the server starts, so a
    # limit below it kills the container while it is still booting.
    allocate_mb = int(os.environ.get("ALLOCATE_MB", "0"))
    if allocate_mb > 0:
        _allocate(allocate_mb)

    app = create_app()
    port = int(os.environ.get("PORT", "5000"))
    app.run(host="0.0.0.0", port=port)


if __name__ == "__main__":
    main()
