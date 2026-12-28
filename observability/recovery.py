"""Operator-approved Azure sandbox exercise. Preflight is the default."""
import argparse
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import time
from datetime import datetime, timezone

HERE = Path(__file__).resolve().parent
VNET = "vnet-aiops-dev-eus-001"
SUBNET = "snet-remediation-test"
NSG = "nsg-remediation-test-dev-eus-001"
DENY = dict(name="Deny-All-Inbound", priority=4000, direction="Inbound", access="Deny",
            protocol="*", sourcePortRange="*", destinationPortRange="*",
            sourceAddressPrefix="*", destinationAddressPrefix="*", provisioningState="Succeeded")


def utc():
    return datetime.now(timezone.utc).isoformat(timespec="milliseconds")


def require(condition, message):
    if not condition:
        raise RuntimeError(message)


def command(args, allowed=(0,)):
    result = subprocess.run(args, cwd=HERE, capture_output=True, text=True, timeout=120)
    require(result.returncode in allowed, f"{' '.join(args[:3])} failed (exit {result.returncode})")
    return result.returncode, result.stdout


class Drill:
    def __init__(self, mode):
        self.mode = mode
        self.folder = Path(tempfile.mkdtemp(prefix="aiops-recovery-", dir=Path.home()))
        self.events = self.folder / "events.jsonl"
        self.report = dict(mode=mode, subnet=SUBNET, network=VNET, nsg=NSG, started=utc(),
                           outcome="stopped", restore_attempts=0, manual_interventions=None,
                           detection_seconds=None, remediation_seconds=None, total_seconds=None,
                           verified_success=None)
        self.exposed = False
        self.phase = "select sandbox"

    def record(self, event, **fields):
        with self.events.open("a") as log:
            print(json.dumps(dict(time=utc(), event=event, **fields)), file=log, flush=True)
            os.fsync(log.fileno())
        print(event, flush=True)

    def select(self):
        _, target = command(["bash", "-ec",
            'source ../terraform/sandbox.sh >&2; echo "$lab_id $group"'])
        subscription, group = target.split()
        require(re.fullmatch(r"[0-9a-fA-F-]{36}", subscription) and
                re.fullmatch(r"[0-9]+-[a-f0-9]{8}-playground-sandbox", group),
                "Unrecognized sandbox identity")
        self.scope = ["--subscription", subscription, "--resource-group", group]
        self.group = group
        os.environ.update(ARM_SUBSCRIPTION_ID=subscription, TF_VAR_resource_group_name=group)
        base = f"/subscriptions/{subscription}/resourceGroups/{group}/providers/Microsoft.Network"
        self.nsg_id = f"{base}/networkSecurityGroups/{NSG}"
        self.subnet_id = f"{base}/virtualNetworks/{VNET}/subnets/{SUBNET}"
        self.report["group"] = group
        self.report["subscription"] = subscription
        self.record("Sandbox selected", group=group, subscription=subscription)
        print(f"{subscription} / {group} / {VNET} / {SUBNET} / {NSG}")

    def network(self, *args, write=False):
        _, data = command(["az", "network", *args, *self.scope, "--output", "none" if write else "json"])
        if not write:
            return json.loads(data)

    def guard(self, missing):
        nsg = self.network("nsg", "show", "--name", NSG)
        require(nsg["id"].lower() == self.nsg_id.lower() and nsg["location"] == "eastus"
                and nsg["provisioningState"] == "Succeeded"
                and nsg["tags"]["ManagedBy"] == "Terraform" and nsg["tags"]["ComplianceScope"] == "Lab",
                "Unexpected NSG identity, state or tags")
        rules = nsg["securityRules"]
        require(len(rules) == 1 and all(rules[0].get(k) == v for k, v in DENY.items()),
                "Expected only the lab deny rule")
        subnet = self.network("vnet", "subnet", "show", "--vnet-name", VNET, "--name", SUBNET)
        require(subnet["id"].lower() == self.subnet_id.lower() and subnet["provisioningState"] == "Succeeded"
                and (subnet.get("addressPrefixes") or [subnet.get("addressPrefix")]) == ["10.20.4.0/24"],
                "Unexpected subnet identity, prefix or state")
        links = ("ipConfigurations", "ipConfigurationProfiles", "applicationGatewayIPConfigurations",
                 "privateEndpoints", "delegations", "resourceNavigationLinks", "serviceAssociationLinks",
                 "ipAllocations", "serviceEndpoints", "serviceEndpointPolicies")
        require(all(subnet.get(k) in (None, []) for k in links)
                and all(subnet.get(k) is None for k in ("natGateway", "routeTable", "purpose")), "Subnet in use or unexpected configuration")
        current = subnet.get("networkSecurityGroup")
        if missing:
            require(current is None, "Refusing to replace an existing association")
        else:
            require(current and current["id"].lower() == self.nsg_id.lower(), "Expected NSG is not attached")

    def scan(self, missing):
        code, data = command(["bash", "drift.sh", "standard", "--json"], (0, 2))
        result = json.loads(data)
        require(result["mode"] == "LIVE" and result["vnet"] == VNET and len(result["checks"]) == 5,
                "Invalid detector response")
        findings = [(row["subnet"], row["status"], row["severity"]) for row in result["findings"]]
        expected = [(SUBNET, "MISSING_NSG", "SEV3")] if missing else []
        require(findings == expected and code == (2 if missing else 0)
                and result["result"] == ("drift" if missing else "match"), "Unexpected drift or no confirmed fault")
        return result["checks"]

    def update(self, target):
        self.network("vnet", "subnet", "update", "--vnet-name", VNET, "--name", SUBNET,
                     "--network-security-group", target, write=True)

    def run(self):
        self.select()
        repair = self.mode == "repair"
        self.phase = "preflight"
        baseline = self.scan(repair)
        self.guard(repair)
        self.record("Preflight passed", checks=baseline)
        self.report["preflight_passed"] = True
        if self.mode == "check":
            self.report["outcome"] = "ready"
            return
        self.phase = "approval"
        phrase = f"{self.mode.upper()} {self.group} {SUBNET}"
        print("REPAIR ONLY: reattach the expected NSG." if repair else
              "LIVE: detach the NSG, detect drift and attempt one restoration. Keep this session open.")
        require(sys.stdin.isatty() and input(f"Type exactly {phrase} to approve: ") == phrase,
                "Approval absent or declined")
        self.record("Operator approved", mode=self.mode)
        self.exposed = repair
        self.phase = "repeat preflight"
        self.scan(repair)
        if not repair:
            self.guard(False)
            self.phase = "detach"
            self.record("Detach requested")
            self.exposed = True
            start = time.monotonic()
            self.update("null")
            self.phase = "detect"
            checks = self.scan(True)
            detected = time.monotonic()
            self.report["detection_seconds"] = round(detected - start, 3)
            self.record("SEV3 missing test association confirmed", checks=checks)
        else:
            self.exposed = True
            detected = time.monotonic()
        self.phase = "restore safety check"
        self.guard(True)
        self.phase = "restore"
        self.record("Restore requested")
        self.report["restore_attempts"] = 1
        self.update(self.nsg_id)
        self.phase = "independent verification"
        self.guard(False)
        checks = self.scan(False)
        end = time.monotonic()
        self.record("Verified expected NSG and five matching associations", checks=checks)
        self.exposed = False
        self.report.update(outcome="verified", verified_success=True,
                           manual_interventions=int(repair), remediation_seconds=round(end-detected, 3))
        if not repair:
            self.report["total_seconds"] = round(end-start, 3)

    def execute(self):
        print(f"Private evidence: {self.folder}", flush=True)
        try:
            self.run()
            return 0
        except (Exception, KeyboardInterrupt) as exc:
            message = f"STOP during {self.phase}: {type(exc).__name__}"
            if isinstance(exc, RuntimeError):
                message += f" - {exc}"
            print(message, file=sys.stderr)
            if self.exposed or self.mode == "repair":
                self.report.update(outcome="escalate", verified_success=False)
                print("ESCALATE: association uncertain. Inspect live drift immediately. Do not repeat run.",
                      file=sys.stderr)
            self.report["stopped_at"] = self.phase
            self.record("Stopped", phase=self.phase)
            return 1
        finally:
            self.report["finished"] = utc()
            content = json.dumps(self.report, indent=2)
            (self.folder / "incident.json").write_text(content + "\n")
            print(content)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    parser.add_argument("mode", choices=["check", "run", "repair"], nargs="?", default="check")
    os.umask(0o077)
    sys.exit(Drill(parser.parse_args().mode).execute())
