#!/usr/bin/env python3
"""Impide apply si no se puede confirmar la protección en GitHub."""
import json
import os
from urllib.error import URLError
from urllib.request import Request, urlopen


def permitted(ref, protected, environment):
    if ref != "refs/heads/main" or protected != "true":
        raise ValueError("apply requiere main protegida")
    reviewers = any(rule.get("type") == "required_reviewers" and rule.get("reviewers")
                    and rule.get("prevent_self_review") is True
                    for rule in environment.get("protection_rules", []))
    branches = environment.get("deployment_branch_policy") or {}
    if environment.get("name") != "catalog-apply" or not reviewers:
        raise ValueError("catalog-apply requiere revisores y evitar autoaprobación")
    if environment.get("can_admins_bypass") is not False:
        raise ValueError("catalog-apply debe impedir que administradores omitan revisión")
    if (branches.get("protected_branches") is not True
            or branches.get("custom_branch_policies") is not False):
        raise ValueError("catalog-apply debe admitir únicamente ramas protegidas")


def main():
    ref = os.environ.get("GITHUB_REF")
    protected = os.environ.get("GITHUB_REF_PROTECTED")
    if ref != "refs/heads/main" or protected != "true":
        raise SystemExit("apply requiere main protegida")
    url = (f'{os.environ["GITHUB_API_URL"]}/repos/{os.environ["GITHUB_REPOSITORY"]}'
           "/environments/catalog-apply")
    req = Request(url, headers={"Accept": "application/vnd.github+json",
                                "Authorization": f'Bearer {os.environ["GH_TOKEN"]}'})
    try:
        with urlopen(req, timeout=10) as response:
            environment = json.load(response)
        permitted(ref, protected, environment)
    except (URLError, ValueError) as error:
        raise SystemExit(f"apply detenido: {error}") from None
    print("PASS protección de rama y revisores de catalog-apply confirmados")


if __name__ == "__main__":
    main()
