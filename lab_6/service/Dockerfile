FROM python:3.12-alpine
WORKDIR /app
# отдельный слой с apk: на постоянном сборщике он берётся из кэша
RUN apk add --no-cache curl
COPY app.py .
USER nobody
EXPOSE 8000
HEALTHCHECK CMD curl -fs http://127.0.0.1:8000/health || exit 1
CMD ["python", "app.py"]
