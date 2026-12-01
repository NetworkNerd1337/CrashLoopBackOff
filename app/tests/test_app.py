"""Tests for crashloop-app. Run with: pytest app/tests -v

These tests run the Flask app in-process with a temporary data
directory — no Docker, no cluster, no network. They prove the app
itself is sound, so when a lab breaks, you know the break is in the
Kubernetes configuration, not the code.
"""

import os
import sys

import pytest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))

import app as app_module


@pytest.fixture
def client(tmp_path, monkeypatch):
    monkeypatch.setenv("APP_GREETING", "Hello from the tests!")
    monkeypatch.setenv("DATA_DIR", str(tmp_path))
    monkeypatch.setenv("APP_VERSION", "1.0.0-test")
    flask_app = app_module.create_app()
    flask_app.config["TESTING"] = True
    with flask_app.test_client() as test_client:
        yield test_client


def test_index_returns_greeting_version_and_pod(client):
    response = client.get("/")
    assert response.status_code == 200
    body = response.get_json()
    assert body["app"] == "crashloop-app"
    assert body["version"] == "1.0.0-test"
    assert body["greeting"] == "Hello from the tests!"
    assert body["visits"] == 0


def test_health_is_always_ok(client):
    response = client.get("/health")
    assert response.status_code == 200
    assert response.get_json() == {"status": "ok"}


def test_ready_is_200_when_data_dir_is_writable(client):
    response = client.get("/ready")
    assert response.status_code == 200
    assert response.get_json()["status"] == "ready"


def test_ready_is_503_when_data_dir_is_missing(client, tmp_path, monkeypatch):
    # Point the app at a directory that does not exist and cannot be
    # created (its parent is a file, not a directory).
    blocker = tmp_path / "blocker"
    blocker.write_text("not a directory")
    monkeypatch.setenv("DATA_DIR", str(blocker / "data"))
    flask_app = app_module.create_app()
    flask_app.config["TESTING"] = True
    with flask_app.test_client() as test_client:
        response = test_client.get("/ready")
    assert response.status_code == 503
    assert response.get_json()["status"] == "not ready"


def test_visits_counter_persists_across_requests(client, tmp_path):
    first = client.get("/visits").get_json()
    second = client.get("/visits").get_json()
    assert first["visits"] == 1
    assert second["visits"] == 2
    # And the count is on disk, not just in memory.
    assert (tmp_path / "visits.txt").read_text() == "2"


def test_info_reports_config_without_secrets(client, monkeypatch):
    monkeypatch.setenv("API_KEY", "super-secret-value")
    response = client.get("/info")
    assert response.status_code == 200
    body = response.get_json()
    assert body["api_key_set"] is True
    assert body["greeting_source"] == "environment"
    # The secret value itself never appears in any response.
    assert "super-secret-value" not in response.get_data(as_text=True)


def test_info_reports_configmap_source_when_file_exists(client, tmp_path, monkeypatch):
    config_file = tmp_path / "greeting.txt"
    config_file.write_text("Hello from a ConfigMap!\n")
    monkeypatch.setenv("CONFIG_FILE", str(config_file))
    response = client.get("/info")
    assert response.get_json()["greeting_source"] == "configmap"
    assert client.get("/").get_json()["greeting"] == "Hello from a ConfigMap!"


def test_eat_allocates_memory(client):
    response = client.get("/eat?mb=1")
    assert response.status_code == 200
    assert response.get_json()["allocated_mb"] == 1


def test_eat_rejects_bad_input(client):
    assert client.get("/eat?mb=banana").status_code == 400
    assert client.get("/eat?mb=0").status_code == 400
    assert client.get("/eat?mb=-5").status_code == 400


def test_missing_greeting_crashes_at_startup(tmp_path, monkeypatch):
    # The app must fail hard when APP_GREETING is absent — this is
    # the behaviour Lab 02 relies on. No greeting, no app.
    monkeypatch.delenv("APP_GREETING", raising=False)
    monkeypatch.setenv("DATA_DIR", str(tmp_path))
    monkeypatch.setenv("CONFIG_FILE", str(tmp_path / "no-such-file.txt"))
    with pytest.raises(KeyError):
        app_module.create_app()
