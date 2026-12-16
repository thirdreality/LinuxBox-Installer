#!/bin/bash
# =============================================================================
# otbr-agent-configure.sh -- apply the runtime feature switches the build
# leaves off.
#
# Runs as otbr-agent.service's ExecStartPost, so it is re-applied on every agent
# start (including the automatic restarts from Restart=on-failure), not just at
# boot from the hubv3 master switch.
#
# Why this is needed: we build with -DOTBR_FEATURE_FLAGS=ON (copied from the HA
# app's build flags), and with feature flags enabled RcpHost::Init() no longer
# turns NAT64 and upstream DNS on by itself --
#
#     #if !OTBR_ENABLE_FEATURE_FLAGS
#         otNat64SetEnabled(mInstance, true);
#         otDnssdUpstreamQuerySetEnabled(mInstance, true);
#     #endif
#
# -- and instead expects a FeatureFlagList through RcpHost::ApplyFeatureFlagList().
# Upstream's only call site is the D-Bus server, which we do not build
# (-DOTBR_DBUS=OFF). Init() also explicitly disables TREL, because a
# default-constructed FeatureFlagList has enable_trel=false and Init() feeds that
# straight to otTrelSetEnabled().
#
# Net effect on the shipped 2026.11.0 package: NAT64 and TREL were compiled in,
# otbr-firewall.sh installed the NAT64 masquerade rules, and the translator
# behind them was never enabled. TREL was off too.
#
# The HA app has exactly the same build flags and covers this with its s6
# script otbr-agent-configure.sh, which runs these ot-ctl commands after the
# agent is up. Keep this in sync with:
#   rootfs/etc/s6-overlay/scripts/otbr-agent-configure.sh
#
# Always exits 0: a feature-switch failure must not take the agent down with it
# (ExecStartPost failure marks the unit failed). Problems are logged instead.
# =============================================================================
set -u

[ -r /etc/default/otbr-agent ] && . /etc/default/otbr-agent

OTCTL="/usr/sbin/ot-ctl"
TREL="${OTBR_TREL:-1}"
NAT64="${OTBR_NAT64:-1}"
rc=0

log() { echo "[otbr-agent-configure] $1"; }

if [ ! -x "${OTCTL}" ]; then
    log "${OTCTL} not found, skipping runtime feature configuration"
    exit 0
fi

# ot-ctl talks to /run/openthread-<thread if>.sock; -I in OTBR_AGENT_OPTS decides
# that name. The agent has only just been forked, so give the socket a moment.
for _ in $(seq 1 20); do
    if "${OTCTL}" state >/dev/null 2>&1; then
        break
    fi
    sleep 1
done

otctl_do() {
    local out
    if ! out=$("${OTCTL}" "$@" 2>&1); then
        log "ot-ctl $* failed: ${out}"
        rc=1
        return 1
    fi
    case "${out}" in
        *Done*) ;;
        *) log "ot-ctl $* did not report Done: ${out}" ;;
    esac
    return 0
}

# TREL over the infrastructure interface (the trel:// URL in OTBR_AGENT_OPTS).
if [ "${TREL}" = "1" ]; then
    otctl_do trel enable
fi

# NAT64: the translator plus upstream DNS. otbr-firewall.sh installs the
# masquerade rules whenever OTBR_NAT64=1, so leaving the translator off means
# the firewall forwards packets that nothing translates.
if [ "${NAT64}" = "1" ]; then
    otctl_do nat64 enable
    otctl_do dns server upstream enable
fi

if [ "${rc}" = "0" ]; then
    log "runtime features applied (trel=${TREL} nat64=${NAT64})"
else
    log "[WARN] runtime feature configuration incomplete; Thread works but TREL/NAT64 may be off"
fi

# Never fail ExecStartPost.
exit 0
