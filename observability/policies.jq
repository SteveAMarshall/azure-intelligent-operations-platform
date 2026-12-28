# Allowlist four built-ins observed in the lab. Preserve other IDs for manual review.
def policy_name:
  {
    "b6e2945c-0b7b-40f5-9233-7a5323b5cdc6":"Network Watcher should be enabled",
    "a7aca53f-2ed4-4466-a25e-0b45ade68efd":"DDoS Protection should be enabled for virtual networks",
    "6edd7eda-6dd8-40f7-810d-67160c639cd9":"Storage accounts should use private link",
    "2a1a9cdf-e04d-429a-8416-3bfb72a1b26f":"Storage accounts should restrict network access using virtual network rules"
  }[(. // "" | ascii_downcase)];
