"""No credentials or network. Exercise the real detector against a stateful CLI stub."""
import contextlib
import io
import json
import os
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import recovery as r

GROUP = "1-1234abcd-playground-sandbox"
SUB = "00000000-0000-0000-0000-000000000000"
BASE = f"/subscriptions/{SUB}/resourceGroups/{GROUP}/providers/Microsoft.Network"
EXPECTED = f"{BASE}/networkSecurityGroups/{r.NSG}"


class RecoveryTests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        env = patch.dict(os.environ, {"HOME":folder.name, "PATH":folder.name+":"+os.environ["PATH"],
                                       "ARM_SUBSCRIPTION_ID": SUB, "TF_VAR_resource_group_name":GROUP})
        env.start()
        self.addCleanup(env.stop)

        self.state = self.root / "state"
        self.state.write_text(EXPECTED)
        mock = self.root / "az"
        mock.write_text("""#!/usr/bin/env bash
set -eu
case "$*" in
  "account show "*) echo '{"name":"P9-Real Hands-On Labs","state":"Enabled","id":"00000000-0000-0000-0000-000000000000"}' ;;
  "group list "*) echo 1-1234abcd-playground-sandbox ;;
  "network vnet show "*)
    jq --arg id "$(cat "$HOME/state")" '(.subnets[] | select(.name=="snet-remediation-test").networkSecurityGroup) = (if $id=="null" then null else {id:$id} end)' "$HOME/vnet" ;;
  *) exit 88 ;;
esac
""")
        mock.chmod(0o700)
        vnet = dict(id=f"{BASE}/virtualNetworks/{r.VNET}", provisioningState="Succeeded", location="eastus",
                    addressSpace={"addressPrefixes":["10.20.0.0/16"]}, subnets=[])
        for tier in ("management","data","application","remediation-test","aks"):
            vnet["subnets"].append(dict(name="snet-"+tier, provisioningState="Succeeded",
                networkSecurityGroup=None if tier=="aks" else
                dict(id=f"{BASE}/networkSecurityGroups/nsg-{tier}-dev-eus-001")))
        (self.root / "vnet").write_text(json.dumps(vnet))
        self.nsg = dict(id=EXPECTED, location="eastus", provisioningState="Succeeded",
                        securityRules=[r.DENY.copy()], tags={"ComplianceScope":"Lab","ManagedBy":"Terraform"})
        self.subnet = dict(id=vnet["id"]+"/subnets/"+r.SUBNET, provisioningState="Succeeded",
                           addressPrefix="10.20.4.0/24")
        self.updates = []
        self.fault = None

    def network(self, *args, write=False):
        if args[:2]==("nsg","show"):
            return self.nsg
        if args[:3]==("vnet","subnet","show"):
            value = self.state.read_text()
            if self.fault=="conflict" and value=="null":
                value = "other"
            return dict(self.subnet, networkSecurityGroup=None if value=="null" else {"id":value})
        if not write or args[:-1]!=("vnet","subnet","update","--vnet-name",r.VNET,"--name",r.SUBNET,
                                      "--network-security-group"):
            raise AssertionError(args)
        self.updates.append(args[-1])
        if self.fault=="restore" and len(self.updates)==2:
            raise RuntimeError("restore denied")
        if self.fault!="unverified" or len(self.updates)==1:
            self.state.write_text(args[-1])

    def exercise(self, mode, approval=True):
        trial = r.Drill(mode)
        trial.network = self.network
        phrase = f"{mode.upper()} {GROUP} {r.SUBNET}" if approval else "yes"
        with patch("sys.stdin.isatty",return_value=True), patch("builtins.input",return_value=phrase), \
             contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
            status = trial.execute()
        report = json.loads((trial.folder/"incident.json").read_text())
        self.assertEqual(status, 0 if report["outcome"] in ("verified","ready") else 1)
        self.assertEqual(trial.folder.stat().st_mode & 0o077, 0)
        return report

    def test_round_trip(self):
        self.assertEqual(self.exercise("check")["outcome"],"ready")
        self.assertEqual(self.updates,[])
        report = self.exercise("run")
        self.assertEqual(self.updates,["null",EXPECTED])
        self.assertTrue(report["verified_success"])
        self.assertGreaterEqual(report["total_seconds"],report["detection_seconds"])
        self.assertEqual(report["manual_interventions"],0)

    def test_declined_or_occupied(self):
        self.assertEqual(self.exercise("run",False)["stopped_at"],"approval")
        for field in ("ipConfigurations","delegations","privateEndpoints","serviceAssociationLinks"):
            self.subnet[field] = [{}]
            self.assertEqual(self.exercise("run")["stopped_at"],"preflight")
            del self.subnet[field]
        self.nsg["securityRules"][0]["access"]="Allow"
        self.assertEqual(self.exercise("run")["stopped_at"],"preflight")
        self.assertEqual(self.updates,[])

    def test_intervening_attachment(self):
        self.fault="conflict"
        self.assertEqual(self.exercise("run")["outcome"],"escalate")
        self.assertEqual(self.updates,["null"])

    def test_one_attempt_then_separate_repair(self):
        self.fault="restore"
        report=self.exercise("run")
        self.assertEqual(report["outcome"],"escalate")
        self.assertFalse(report["verified_success"])
        self.assertEqual(self.updates,["null",EXPECTED])
        self.fault=None
        self.assertEqual(self.exercise("repair")["manual_interventions"],1)
        self.assertEqual(self.updates,["null",EXPECTED,EXPECTED])
        self.assertEqual(self.exercise("repair")["stopped_at"],"preflight")

    def test_interrupted_after_detach(self):
        original = self.network
        def interrupt(*args, **kwargs):
            original(*args, **kwargs)
            raise KeyboardInterrupt
        with patch.object(r.Drill, "update", side_effect=lambda target: interrupt(
                "vnet", "subnet", "update", "--vnet-name", r.VNET, "--name", r.SUBNET,
                "--network-security-group", target, write=True)):
            self.assertEqual(self.exercise("run")["outcome"], "escalate")
        self.assertEqual(self.updates, ["null"])
        self.assertEqual(self.exercise("repair", False)["outcome"], "escalate")
        self.assertEqual(self.updates, ["null"])

    def test_wrong_target(self):
        self.subnet["addressPrefix"] = "10.20.3.0/24"
        self.assertEqual(self.exercise("run")["stopped_at"], "preflight")
        self.assertEqual(self.updates, [])

    def test_unverified(self):
        self.fault="unverified"
        self.assertEqual(self.exercise("run")["stopped_at"],"independent verification")
        self.assertEqual(self.updates,["null",EXPECTED])


if __name__=="__main__":
    unittest.main()
