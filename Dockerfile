# Container image for luzcast: runs the forecast pipeline and serves the static site.
#
#   docker build -t luzcast .
#   docker run --rm -p 8000:8000 luzcast            # forecast, then serve the site on :8000
#   docker run --rm luzcast forecast                # only run the pipeline (batch job)
#   docker run --rm luzcast forecast --offline      # use the CSV baked into the image, no download
#   docker run --rm luzcast test                    # run the test suite inside the image

ARG BASE_IMAGE=python:3.12-slim
FROM ${BASE_IMAGE}

# No .pyc files, unbuffered logs (so `docker logs` shows output immediately), no pip cache.
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PORT=8000

WORKDIR /app

# Dependencies first: this layer is cached and only rebuilt when requirements.txt changes.
COPY requirements.txt .
RUN pip install -r requirements.txt pytest

# Application code, tests, historical data and the static site.
COPY pyproject.toml ./
COPY luzcast/ luzcast/
COPY tests/ tests/
COPY data/ data/
COPY site/ site/
COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh

# Run as a non-root user (least privilege); it owns the folders the pipeline writes to.
RUN chmod +x /usr/local/bin/docker-entrypoint.sh \
    && useradd --create-home --uid 1000 app \
    && chown -R app:app /app/data /app/site
USER app

EXPOSE 8000

# Health check: the site must answer with the forecast JSON.
HEALTHCHECK --interval=30s --timeout=5s --start-period=120s --retries=3 \
    CMD python -c "import os, urllib.request; urllib.request.urlopen(f'http://localhost:{os.environ[\"PORT\"]}/data/forecast.json', timeout=4)"

ENTRYPOINT ["docker-entrypoint.sh"]
CMD ["serve"]
