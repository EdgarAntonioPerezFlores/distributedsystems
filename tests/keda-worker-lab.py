#!/usr/bin/env python3
"""Prueba QueueLength con RabbitMQ real y un worker desechable en k3d."""
import json
import secrets
import subprocess
import time
from base64 import b64encode
from pathlib import Path
from urllib.request import Request, urlopen

ROOT = Path(__file__).resolve().parents[1]
CONTEXT = "k3d-catalog-keda49"
NAMESPACE = "keda-worker-lab"


def kube(*args, data=None):
    return subprocess.run(["kubectl", "--context", CONTEXT, "-n", NAMESPACE, *args],
                          input=data, text=True, capture_output=True, check=True).stdout


def deployment(name, image, env, **container):
    metadata = {"name": name}
    labels = {"app": name}
    return {
        "apiVersion": "apps/v1", "kind": "Deployment", "metadata": metadata,
        "spec": {"replicas": 1, "selector": {"matchLabels": labels},
                 "template": {"metadata": {"labels": labels},
                              "spec": {"automountServiceAccountToken": False,
                                       "containers": [{"name": name, "image": image,
                                                       "env": env, **container}]}}},
    }


def field(selector, name):
    return kube("get", selector, name, "-o", "json")


def wait_replicas(expected, description):
    for _ in range(36):
        status = json.loads(field("deployment", "worker"))["status"]
        if status.get("readyReplicas") == expected:
            print(f"PASS {description}: {expected} réplicas Ready", flush=True)
            return
        time.sleep(3)
    raise RuntimeError(f"{description}: no alcanzó {expected} réplicas")


def main():
    current = subprocess.check_output(["kubectl", "config", "current-context"], text=True).strip()
    if current != CONTEXT:
        raise SystemExit(f"Solo se admite el contexto aislado {CONTEXT}")
    kube("create", "namespace", NAMESPACE)
    password = secrets.token_hex(16)
    credential = b64encode(f"fixture:{password}".encode()).decode()
    secret = {"apiVersion": "v1", "kind": "Secret", "metadata": {"name": "fixture"},
              "stringData": {"password": password,
                             "url": f"amqp://fixture:{password}@broker.{NAMESPACE}.svc.cluster.local:5672/%2F"}}

    def env_secret(name, key):
        return {"name": name, "valueFrom": {"secretKeyRef": {"name": "fixture", "key": key}}}

    rabbit = deployment("broker", "rabbitmq:4.0.5-management",
                        [{"name": "RABBITMQ_DEFAULT_USER", "value": "fixture"},
                         env_secret("RABBITMQ_DEFAULT_PASS", "password")],
                        readinessProbe={"tcpSocket": {"port": 15672}},
                        resources={"limits": {"memory": "512Mi", "cpu": "500m"}})
    worker = deployment("worker", "busybox:1.37.0", [env_secret("AMQP_URL", "url")],
                        command=["sleep", "600"], resources={"limits": {"memory": "16Mi", "cpu": "50m"}})
    service = {"apiVersion": "v1", "kind": "Service", "metadata": {"name": "broker"},
               "spec": {"selector": {"app": "broker"}, "ports": [
                   {"name": "mq", "port": 5672}, {"name": "management", "port": 15672}]}}
    kube("apply", "-f", "-", data=json.dumps({
        "apiVersion": "v1", "kind": "List", "items": [secret, rabbit, worker, service]}))
    kube("rollout", "status", "deployment/broker", "--timeout=180s")
    wait_replicas(1, "cola vacía inicial")

    def rabbit_api(method, path, payload=None):
        req = Request("http://127.0.0.1:18659/api/" + path,
                      data=None if payload is None else json.dumps(payload).encode(),
                      method=method, headers={"Authorization": "Basic " + credential,
                                              "Content-Type": "application/json"})
        with urlopen(req, timeout=4) as response:
            return json.loads(raw) if (raw := response.read()) else None

    args = ["kubectl", "--context", CONTEXT, "-n", NAMESPACE, "port-forward",
            "svc/broker", "18659:15672"]
    with subprocess.Popen(args, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL) as tunnel:
        try:
            for attempt in range(15):
                try:
                    rabbit_api("GET", "overview")
                    break
                except OSError:
                    if attempt == 14:
                        raise
                    time.sleep(1)
            for queue in ("reviews.created", "catalog.changed", "catalog.refresh"):
                rabbit_api("PUT", f"queues/%2F/{queue}", {"durable": True})
            kube("apply", "-f", str(ROOT / "deploy/experiments/keda-worker/scaledobject.yaml"))
            try:
                kube("wait", "--for=condition=Ready", "scaledobject/worker-queues", "--timeout=60s")
            except subprocess.CalledProcessError as error:
                state = json.loads(field("scaledobject", "worker-queues"))["status"]
                print("ScaledObject:", [(c["type"], c["status"], c.get("reason"))
                                        for c in state.get("conditions", [])], flush=True)
                raise RuntimeError("El ScaledObject no quedó Ready") from error
            for index in range(12):
                published = rabbit_api("POST", "exchanges/%2F/amq.default/publish",
                                       {"properties": {}, "routing_key": "reviews.created",
                                        "payload": str(index), "payload_encoding": "string"})
                if not published["routed"]:
                    raise RuntimeError("Mensaje fuera de la cola esperada")
            print("PASS 12 mensajes enrutados a reviews.created", flush=True)
            wait_replicas(3, "cola con mensajes")
            consumed = rabbit_api("POST", "queues/%2F/reviews.created/get",
                                  {"count": 12, "ackmode": "ack_requeue_false", "encoding": "auto"})
            if {msg["payload"] for msg in consumed} != set(map(str, range(12))):
                raise RuntimeError("Los mensajes drenados no coinciden")
            print("PASS 12 mensajes verificados y drenados por el comprobador", flush=True)
            wait_replicas(1, "cola drenada")
            print("PASS KEDA QueueLength 1 → 3 → 1 en k3d; worker de sonda", flush=True)
        finally:
            tunnel.terminate()


if __name__ == "__main__":
    main()
