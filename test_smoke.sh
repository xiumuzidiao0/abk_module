#!/usr/bin/env bash
set -euo pipefail

module_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

cp "$module_dir/setup.sh" "$tmp/setup.sh"

printf 'CONFIG_FOO=y\n' > "$tmp/defconfig"
(
  cd "$tmp"
  DEFCONFIG="$tmp/defconfig" CUSTOM_EXTERNAL_MODULE_STAGE=before_build bash setup.sh
  DEFCONFIG="$tmp/defconfig" CUSTOM_EXTERNAL_MODULE_STAGE=before_build bash setup.sh
)

expected_configs=(
  CONFIG_CGROUP_PIDS=y
  CONFIG_CFS_BANDWIDTH=y
  CONFIG_BLK_DEV_THROTTLING=y
  CONFIG_BRIDGE_NETFILTER=y
)

for cfg in "${expected_configs[@]}"; do
  count="$(grep -c "^${cfg}=y$" "$tmp/defconfig")"
  if [ "$count" != "1" ]; then
    echo "expected one ${cfg}=y after repeated runs, got $count"
    exit 1
  fi
done

printf '# CONFIG_USER_NS is not set\n' > "$tmp/defconfig"
(
  cd "$tmp"
  DEFCONFIG="$tmp/defconfig" CUSTOM_EXTERNAL_MODULE_STAGE=before_build bash setup.sh
)

if ! grep -qxF 'CONFIG_USER_NS=y' "$tmp/defconfig"; then
  echo "expected disabled CONFIG_USER_NS line to be replaced"
  exit 1
fi

echo "smoke test passed"
