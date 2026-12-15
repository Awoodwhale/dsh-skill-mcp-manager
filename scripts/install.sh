#!/usr/bin/env bash
# Install @awoodwhale/dsh-skill-mcp-manager into a DSH profile.
#
#   bash scripts/install.sh                    # published package, profile "web"
#   bash scripts/install.sh my-profile         # another profile
#   bash scripts/install.sh web .              # this checkout (development)
#   bash scripts/install.sh web @awoodwhale/dsh-skill-mcp-manager@0.1.0   # a pinned version
set -euo pipefail

PROFILE="${1:-web}"
PLUGIN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# pnpm 默认跳过刚发布不久的版本（minimumReleaseAge），不写版本号会解析到上一个版本，
# 那个版本会被 0.3.0 的宿主拒绝，所以这里带上这个检出自己的版本号。
PACKAGE_VERSION="$(node -e "try{process.stdout.write(require('${PLUGIN_DIR}/package.json').version)}catch{process.stdout.write('')}" 2>/dev/null || true)"
TARGET="${2:-@awoodwhale/dsh-skill-mcp-manager${PACKAGE_VERSION:+@${PACKAGE_VERSION}}}"

if ! command -v dsh >/dev/null 2>&1; then
  echo "dsh not found on PATH — install DeepSeek Harness first." >&2
  exit 1
fi

if [ "${TARGET}" = "." ] || [ "${TARGET}" = "${PLUGIN_DIR}" ]; then
  TARGET="${PLUGIN_DIR}"
fi

# A path target is checked before it reaches the CLI: `dsh plugin add <path>` writes a link: dependency for
# whatever it is given, including a path that does not exist, so a typo becomes a broken profile entry.
case "${TARGET}" in
  /*|.*)
    if [ ! -d "${TARGET}" ]; then
      echo "no such directory: ${TARGET}" >&2
      exit 1
    fi
    if [ ! -f "${TARGET}/package.json" ]; then
      echo "${TARGET} is not a plugin package (no package.json)." >&2
      exit 1
    fi
    ;;
esac

# Installing a checkout means installing its built half. A checkout that never ran `npm install` has no lib/,
# and the host would fail to load it.
if [ ! -f "${PLUGIN_DIR}/lib/index.js" ] || [ ! -f "${PLUGIN_DIR}/lib/client.js" ]; then
  if [ "${TARGET}" = "${PLUGIN_DIR}" ]; then
    echo "lib/ is missing — run 'npm install' in ${PLUGIN_DIR} first (its prepare step builds both halves)." >&2
    exit 1
  fi
fi

echo "==> dsh plugin --profile ${PROFILE} add ${TARGET}"
dsh plugin --profile "${PROFILE}" add "${TARGET}"

VERSION="$(node -e "try{process.stdout.write(require('${PLUGIN_DIR}/package.json').version)}catch{process.stdout.write('?')}" 2>/dev/null || echo '?')"
STATE="${DSH_HOME:-$HOME/.dsh}/dsh-skill-mcp-manager/state.json"

cat <<TIP

Installed into profile "${PROFILE}" (this checkout is v${VERSION}).

dsh.profile.bundles is read at STARTUP, so restart the host now:

    dsh web            # or stop the running one and start it again

Then check it loaded:

    cat "${STATE}"
    # 设置 → SKILL管理 / MCP管理      两个管理页

Skills and MCP servers live in one file, shared by every profile unless you override config.storePath:

    ${DSH_HOME:-$HOME/.dsh}/dsh-skill-mcp-manager/store.json

Later, from the same profile:

    dsh plugin --profile ${PROFILE} add @awoodwhale/dsh-skill-mcp-manager@<version>   # upgrade
    dsh plugin --profile ${PROFILE} remove @awoodwhale/dsh-skill-mcp-manager    # uninstall (the record stays)
TIP
