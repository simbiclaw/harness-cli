#!/usr/bin/env bash
# Scaffold a spec-backed ExecPlan (docs/PLANS.md, "Spec-backed plans").
#
#   scripts/new-execplan.sh <app> <slug> [--number NNNN] [--checklist FILE]
#                           [--template FILE] [--no-activate] [--dry-run]
#
# Precondition: the qualified spec is already at docs/product-specs/<app>/<slug>.md.
# Creates:
#   docs/exec-plans/active/NNNN-<slug>.md        ExecPlan from the plan-template override
#   docs/exec-plans/active/NNNN-<slug>/          spec-kit feature directory
#       plan.md -> ../NNNN-<slug>.md             symlink (the ExecPlan is the spec-kit plan)
#       spec.md -> ../../../product-specs/<app>/<slug>.md   symlink (the product spec)
#       checklists/requirements.md               only when --checklist is given
#   .specify/feature.json                        points spec-kit at the directory (unless --no-activate)
#
# One spec, one plan: refuses if any plan already cites the spec. Never overwrites.

set -euo pipefail

usage() { sed -n '2,16p' "$0" | sed 's/^# \{0,1\}//'; exit "${1:-1}"; }
die() { echo "ERROR: $*" >&2; exit 1; }

APP="" SLUG="" NUM="" CHECKLIST="" TEMPLATE="" ACTIVATE=1 DRY=0
POS=0
while [ $# -gt 0 ]; do
  case "$1" in
    --number)      [ $# -ge 2 ] || usage; NUM="$2"; shift 2 ;;
    --checklist)   [ $# -ge 2 ] || usage; CHECKLIST="$2"; shift 2 ;;
    --template)    [ $# -ge 2 ] || usage; TEMPLATE="$2"; shift 2 ;;
    --no-activate) ACTIVATE=0; shift ;;
    --dry-run)     DRY=1; shift ;;
    -h|--help)     usage 0 ;;
    -*)            die "unknown option '$1'" ;;
    *)             POS=$((POS + 1))
                   if [ "$POS" -eq 1 ]; then APP="$1"; elif [ "$POS" -eq 2 ]; then SLUG="$1"; else usage; fi
                   shift ;;
  esac
done
[ -n "$APP" ] && [ -n "$SLUG" ] || usage

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PLANS="$ROOT/docs/exec-plans"
SPEC_REL="docs/product-specs/$APP/$SLUG.md"
TEMPLATE="${TEMPLATE:-$ROOT/.specify/templates/overrides/plan-template.md}"

echo "$SLUG" | grep -Eq '^[a-z0-9]+(-[a-z0-9]+)*$' || die "slug must be lowercase words joined by hyphens: '$SLUG'"
echo "$APP"  | grep -Eq '^[a-z0-9_-]+$'            || die "invalid app name '$APP'"
[ -f "$ROOT/$SPEC_REL" ] || die "spec not found at $SPEC_REL. Drop the qualified spec there first."
[ -f "$TEMPLATE" ]       || die "plan template not found at $TEMPLATE (install it, or pass --template)"
[ -z "$CHECKLIST" ] || [ -f "$CHECKLIST" ] || die "checklist file not found: $CHECKLIST"

# One spec, one plan: any plan in any lifecycle directory that already cites this spec blocks a second.
for d in active completed archived; do
  for p in "$PLANS/$d"/*.md; do
    [ -f "$p" ] || continue
    if grep -Eq "^\*\*Spec:\*\*.*product-specs/$APP/$SLUG\.md" "$p"; then
      die "$SPEC_REL already has a plan: ${p#"$ROOT"/}. Extend that plan's Milestones instead of creating a second one."
    fi
  done
done

# Next free four-digit number across active/completed/archived (numbers are never reused).
max=0
for d in active completed archived; do
  for p in "$PLANS/$d"/*; do
    [ -e "$p" ] || continue
    b="$(basename "$p")"
    case "$b" in
      [0-9][0-9][0-9][0-9]-*) n=$((10#${b:0:4})); [ "$n" -gt "$max" ] && max=$n ;;
    esac
  done
done
if [ -z "$NUM" ]; then
  NUM="$(printf '%04d' $((max + 1)))"
else
  echo "$NUM" | grep -Eq '^[0-9]{4}$' || die "--number must be four digits"
  for d in active completed archived; do
    for p in "$PLANS/$d"/"$NUM"-*; do
      [ -e "$p" ] && die "number $NUM is already used by ${p#"$ROOT"/}"
    done
  done
fi

PLAN_REL="docs/exec-plans/active/$NUM-$SLUG.md"
DIR_REL="docs/exec-plans/active/$NUM-$SLUG"
[ ! -e "$ROOT/$PLAN_REL" ] && [ ! -e "$ROOT/$DIR_REL" ] || die "$PLAN_REL or $DIR_REL already exists"

# Advisory checks. None of these block.
grep -q '^verification-status:' "$ROOT/$SPEC_REL" || echo "WARN: $SPEC_REL has no 'verification-status:' field (docs/product-specs/index.md requires it)" >&2
grep -q 'PRODUCT_SENSE' "$ROOT/$SPEC_REL"          || echo "WARN: $SPEC_REL does not link PRODUCT_SENSE.md (doc-gardener flags this)" >&2
[ -f "$ROOT/.specify/memory/constitution.md" ]     || echo "WARN: .specify/memory/constitution.md missing; run /speckit-constitution before /speckit-plan" >&2
[ -d "$ROOT/.specify/scripts" ]                    || echo "WARN: .specify/ not initialized; run 'specify init --here --force --integration claude' first" >&2
[ -n "$CHECKLIST" ]                                || echo "WARN: no --checklist given; add $DIR_REL/checklists/requirements.md and cite it under Spec qualification" >&2

echo "plan      $PLAN_REL"
echo "bundle    $DIR_REL/  (plan.md -> ../$NUM-$SLUG.md, spec.md -> ../../../product-specs/$APP/$SLUG.md)"
[ "$ACTIVATE" -eq 1 ] && echo "active    .specify/feature.json -> $DIR_REL"
if [ "$DRY" -eq 1 ]; then echo "(dry run: nothing written)"; exit 0; fi

mkdir -p "$ROOT/$DIR_REL"
sed -e "s|NNNN-<slug>|$NUM-$SLUG|g" -e "s|NNNN|$NUM|g" -e "s|<app>|$APP|g" -e "s|<slug>|$SLUG|g" \
  "$TEMPLATE" > "$ROOT/$PLAN_REL"
ln -s "../$NUM-$SLUG.md" "$ROOT/$DIR_REL/plan.md"
ln -s "../../../product-specs/$APP/$SLUG.md" "$ROOT/$DIR_REL/spec.md"
[ -e "$ROOT/$DIR_REL/plan.md" ] && [ -e "$ROOT/$DIR_REL/spec.md" ] || die "a symlink does not resolve; check $DIR_REL"

if [ -n "$CHECKLIST" ]; then
  mkdir -p "$ROOT/$DIR_REL/checklists"
  cp "$CHECKLIST" "$ROOT/$DIR_REL/checklists/requirements.md"
fi
if [ "$ACTIVATE" -eq 1 ] && [ -d "$ROOT/.specify" ]; then
  printf '{"feature_directory":"%s"}\n' "$DIR_REL" > "$ROOT/.specify/feature.json"
fi

echo
echo "Next: in your agent run /speckit-clarify (optional), then /speckit-plan."
