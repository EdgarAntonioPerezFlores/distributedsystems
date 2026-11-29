import copy
import runpy
import unittest
from pathlib import Path

permitted = runpy.run_path(
    str(Path(__file__).resolve().parents[1] / "scripts/check-terraform-apply.py")
)["permitted"]

ENVIRONMENT = {
    "name": "catalog-apply",
    "can_admins_bypass": False,
    "protection_rules": [{"type": "required_reviewers", "reviewers": [{"type": "Team"}],
                          "prevent_self_review": True}],
    "deployment_branch_policy": {"protected_branches": True, "custom_branch_policies": False},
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
        environment = copy.deepcopy(ENVIRONMENT)
        environment["deployment_branch_policy"]["custom_branch_policies"] = True
        with self.assertRaises(ValueError):
            permitted("refs/heads/main", "true", environment)

    def test_admin_bypass_enabled_or_unverifiable(self):
        environment = dict(ENVIRONMENT)
        del environment["can_admins_bypass"]
        for candidate in ({**ENVIRONMENT, "can_admins_bypass": True}, environment):
            with self.subTest(environment=candidate), self.assertRaisesRegex(ValueError, "administradores"):
                permitted("refs/heads/main", "true", candidate)


if __name__ == "__main__":
    unittest.main()
