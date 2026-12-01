# crashloop-app — the demo app for the CrashLoopBackOff labs.
# Python 3.12, Flask, gunicorn. Runs as a non-root user.
FROM python:3.12-slim

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY app.py .

# The data directory is where the visit counter lives (Lab 05).
# It must be writable by the app user even before any volume is
# mounted on it.
RUN mkdir -p /data /config \
    && groupadd -r app && useradd -r -g app app \
    && chown -R app:app /app /data /config

USER app

EXPOSE 5000

# Two gunicorn workers: enough to serve, small enough that the
# memory limits in the labs mean something.
CMD ["gunicorn", "--bind", "0.0.0.0:5000", "--workers", "2", "app:create_app()"]
