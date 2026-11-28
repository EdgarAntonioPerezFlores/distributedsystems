#!/usr/bin/env python3
"""Smoke test funcional de ingesta y persistencia para el HelmRelease aislado."""
import json
import sys
import time
from urllib.parse import urlencode
from urllib.request import Request, urlopen

TRACE = "791dd1f05b5e45839b1a31d23d8643a1"
METRIC = "helm_lab_persist"
SAMPLE = "helm-lab-persistence-marker"
ATTR = {"attributes": [{"key": "service.name", "value": {"stringValue": "helm-lab"}}]}


def http(port, path, data=None, params=None):
    url = f"http://127.0.0.1:{port}{path}"
    if params:
        url += "?" + urlencode(params)
    req = Request(url, data=None if data is None else json.dumps(data).encode(),
                  headers={"Content-Type": "application/json"})
    with urlopen(req, timeout=5) as response:
        raw = response.read()
        return json.loads(raw) if raw else {}


def send():
    now = time.time_ns()
    timestamps = {"timeUnixNano": str(now)}
    http(19418, "/v1/logs", {"resourceLogs": [{"resource": ATTR, "scopeLogs": [
        {"logRecords": [{**timestamps, "body": {"stringValue": SAMPLE}}]}]}]})
    http(19418, "/v1/traces", {"resourceSpans": [{"resource": ATTR, "scopeSpans": [
        {"spans": [{"traceId": TRACE, "spanId": "7de95ca2ed42d062", "name": SAMPLE,
                    "startTimeUnixNano": str(now), "endTimeUnixNano": str(now + 1000000)}]}]}]})
    http(19418, "/v1/metrics", {"resourceMetrics": [{"resource": ATTR, "scopeMetrics": [
        {"metrics": [{"name": METRIC, "gauge": {
            "dataPoints": [{**timestamps, "asInt": "49"}]}}]}]}]})
    print("PASS OTLP aceptó logs, trazas y métrica")


def verify():
    assert http(19300, "/api/health")["database"] == "ok"
    assert SAMPLE in json.dumps(http(19320, f"/api/traces/{TRACE}"))
    logs = http(19310, "/loki/api/v1/query_range", params={
        "query": '{service_name="helm-lab"} |= "' + SAMPLE + '"',
        "start": time.time_ns() - 600_000_000_000})
    assert SAMPLE in json.dumps(logs["data"]["result"])
    vectors = http(19909, "/prometheus/api/v1/query", params={"query": METRIC})["data"]["result"]
    assert any(float(series["value"][1]) == 49 for series in vectors)


if sys.argv[1:] == ["send"]:
    send()
else:
    for attempt in range(22):
        try:
            verify()
            print("PASS Grafana sano, Tempo y Loki recuperan la muestra y Mimir devuelve 49")
            break
        except (OSError, AssertionError) as exc:
            if attempt == 21:
                raise
            print(f"Esperando backends: {type(exc).__name__}", flush=True)
            time.sleep(4)
