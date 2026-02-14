#!/bin/bash
# ============================================================
# Fix: Remove broken Landing import/route from App.tsx
# ============================================================
# Run this in your Lovable project if you get a build error like:
#   Cannot find module '@/pages/Landing'
#
# This removes the Landing import and /landing route from App.tsx
# since the /gate page already serves as the landing entry point.
# ============================================================

set -e

if [ ! -f src/App.tsx ]; then
  echo "ERROR: src/App.tsx not found. Run this from your project root."
  exit 1
fi

echo "==> Fixing build error in src/App.tsx..."

# Remove the Landing import line
if grep -q 'import Landing from' src/App.tsx; then
  sed -i '/import Landing from/d' src/App.tsx
  echo "    Removed Landing import"
else
  echo "    No Landing import found (already clean)"
fi

# Remove the /landing route line
if grep -q 'path="/landing"' src/App.tsx; then
  sed -i '/path="\/landing"/d' src/App.tsx
  echo "    Removed /landing route"
else
  echo "    No /landing route found (already clean)"
fi

# Remove src/pages/Landing.tsx if it exists but is empty or broken
if [ -f src/pages/Landing.tsx ]; then
  echo "    Note: src/pages/Landing.tsx exists — keeping it in case it's needed"
fi

echo ""
echo "============================================================"
echo "  FIXED! Build error should be resolved."
echo ""
echo "  Push the fix:"
echo ""
echo "    git add . && git commit -m \"Fix: remove broken Landing import\" && git push"
echo "============================================================"
