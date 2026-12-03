#!/bin/bash
# Copyright 2026 The Wazo Authors  (see the AUTHORS file)
# SPDX-License-Identifier: GPL-3.0-or-later

set -e
set -u  # fail if variable is undefined
set -o pipefail  # fail if command before pipe fails

OLD_PLUGIN='wazoplatform/wazo-prometheus-exporter'
OLD_PACKAGE='wazo-plugind-wazo-prometheus-exporter-wazoplatform'
REPOSITORY='https://github.com/wazo-platform/wazo-prometheus-exporter-plugin'
TAG='v1.0.0'
# Kept until the install succeeds: a retry finds the old plugin already gone
MARKER="${WAZO_UPGRADE_ROOT:-}/var/lib/wazo-upgrade/prometheus-exporter-plugin-migration-pending"

if [ "$(dpkg-query -W -f '${Status}' "$OLD_PACKAGE" 2>/dev/null)" = 'install ok installed' ]; then
    touch "$MARKER"
    echo "Uninstalling the $OLD_PLUGIN plugin"
    wazo-plugind-cli uninstall "$OLD_PLUGIN"
fi

[ -f "$MARKER" ] || exit 0

echo 'Installing the official wazo-prometheus-exporter plugin'
wazo-plugind-cli install git "$REPOSITORY" --ref "$TAG"
rm "$MARKER"
