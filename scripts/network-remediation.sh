#!/usr/bin/env bash

# Azure Intelligent Operations Platform
# Automated Network Security Remediation
# Author: Steve Marshall

RG="${RG:?Set resource group}"
VNET="${VNET:?Set virtual network}"
TEST_SUBNET="snet-remediation-test"
TEST_NSG="nsg-remediation-test"

create_security_rule () 
{ 
    local NSG="$1";
    local NAME="$2";
    local PRIORITY="$3";
    local SOURCE="$4";
    local DESTINATION="$5";
    local PORT="$6";
    local PROTOCOL="$7";
    local ACTION="$8";
    echo "Deploying $NAME to $NSG";
    az network nsg rule create --resource-group "$RG" --nsg-name "$NSG" --name "$NAME" --priority "$PRIORITY" --direction Inbound --access "$ACTION" --protocol "$PROTOCOL" --source-address-prefixes "$SOURCE" --source-port-ranges '*' --destination-address-prefixes "$DESTINATION" --destination-port-ranges "$PORT" --output none
}

repair_test_subnet () 
{ 
    local START_TIME=$SECONDS;
    local EXPECTED_ID;
    local CURRENT_ID;
    local VERIFIED_ID;
    echo "====================================";
    echo " Azure Automated Remediation";
    echo "====================================";
    echo "Timestamp: $(date -u)";
    echo "Target: $TEST_SUBNET";
    EXPECTED_ID=$(az network nsg show --resource-group "$RG" --name "$TEST_NSG" --query id --output tsv) || return 1;
    [[ -n "$EXPECTED_ID" ]] || return 1;
    CURRENT_ID=$(az network vnet subnet show --resource-group "$RG" --vnet-name "$VNET" --name "$TEST_SUBNET" --query networkSecurityGroup.id --output tsv) || return 1;
    if [[ "${CURRENT_ID,,}" == "${EXPECTED_ID,,}" ]]; then
        echo "COMPLIANT: No action required.";
        return 0;
    fi;
    if [[ -n "$CURRENT_ID" ]]; then
        echo "ESCALATE: Unexpected NSG detected.";
        echo "Manual review required.";
        return 1;
    fi;
    echo "ALERT: Missing NSG association.";
    echo "STATUS: Noncompliant";
    echo "ACTION: Initiating automatic remediation.";
    az network vnet subnet update --resource-group "$RG" --vnet-name "$VNET" --name "$TEST_SUBNET" --network-security-group "$EXPECTED_ID" --output none || { 
        echo "ERROR: Remediation failed.";
        return 1
    };
    echo "Verifying remediation...";
    VERIFIED_ID=$(az network vnet subnet show --resource-group "$RG" --vnet-name "$VNET" --name "$TEST_SUBNET" --query networkSecurityGroup.id --output tsv) || return 1;
    if [[ "${VERIFIED_ID,,}" == "${EXPECTED_ID,,}" ]]; then
        echo "SUCCESS: Configuration restored.";
        echo "STATUS: Compliant";
        echo "Elapsed time: $((SECONDS-START_TIME)) seconds";
    else
        echo "CRITICAL: Verification failed.";
        echo "ESCALATION REQUIRED";
        return 1;
    fi
}

repair_test_subnet
