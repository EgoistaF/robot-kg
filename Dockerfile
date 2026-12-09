# Образ Robot.KG: Django + gunicorn. Статику и медиа отдаёт nginx-контейнер
# (см. deploy/docker/docker-compose.yml).
FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

WORKDIR /app

COPY requirements.txt .
RUN pip install -r requirements.txt

COPY . .

# Статика собирается при сборке образа; SECRET_KEY здесь фиктивный и нигде не используется.
RUN DJANGO_DEBUG=0 DJANGO_SECRET_KEY=build-only python manage.py collectstatic --noinput

# Процесс работает не от root. /data — SQLite, /app/media — загрузки (volumes).
RUN useradd --system --uid 10001 --home /app robotkg \
    && mkdir -p /data /app/media \
    && chown -R robotkg /data /app/media
USER robotkg

EXPOSE 8000

# 2 воркера: SQLite плохо переносит много одновременных писателей.
CMD ["gunicorn", "config.wsgi:application", \
     "--bind", "0.0.0.0:8000", \
     "--workers", "2", \
     "--timeout", "30", \
     "--access-logfile", "-", \
     "--error-logfile", "-"]
