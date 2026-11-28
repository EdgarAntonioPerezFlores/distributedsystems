import copy
import runpy
import unittest
from pathlib import Path

permitted = runpy.run_path(
    str(Path(__file__).resolve().parents[1] / "scripts/check-terraform-apply.py")
)["permitted"]

ENVIRONMENT = {
    "name": "catalog-apply",
    "protection_rules": [{"type": "required_reviewers", "reviewers": [{"type": "Team"}],
                          "prevent_self_review": True}],
    "deployment_branch_policy": {"protected_branches": True},
}


class TerraformGateTest(unittest.TestCase):
    def test_protected_main_and_reviewers(self):
        permitted("refs/heads/main", "true", ENVIRONMENT)

    def test_unprotected_or_alternative_ref(self):
        for ref, protected in (("refs/heads/main", "false"), ("refs/heads/dev", "true"),
                               ("refs/tags/main", "true")):
            with self.subTest(ref=ref, protected=protected), self.assertRaises(ValueError):
                permitted(ref, protected, ENVIRONMENT)

    def test_environment_missing_or_without_reviewers(self):
        for environment in ({}, {**ENVIRONMENT, "protection_rules": []}):
            with self.subTest(environment=environment), self.assertRaises(ValueError):
                permitted("refs/heads/main", "true", environment)

    def test_self_review_and_open_deployment_branches(self):
        environment = copy.deepcopy(ENVIRONMENT)
        environment["protection_rules"][0]["prevent_self_review"] = False
        with self.assertRaises(ValueError):
            permitted("refs/heads/main", "true", environment)
        with self.assertRaises(ValueError):
            permitted("refs/heads/main", "true", {**ENVIRONMENT, "deployment_branch_policy": None})


if __name__ == "__main__":
    unittest.main()
