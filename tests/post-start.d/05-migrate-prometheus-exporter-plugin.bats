#!/usr/bin/env bats
# Copyright 2026 The Wazo Authors  (see the AUTHORS file)
# SPDX-License-Identifier: GPL-3.0-or-later

load ../test_helper

OLD_PACKAGE='wazo-plugind-wazo-prometheus-exporter-wazoplatform'

setup() {
	fake_root_setup
	stub_path_setup
	SCRIPT="$REPO_ROOT/post-start.d/05-migrate-prometheus-exporter-plugin.sh"
	MARKER="$WAZO_UPGRADE_ROOT/var/lib/wazo-upgrade/prometheus-exporter-plugin-migration-pending"
	stub wazo-plugind-cli 0
}

old_plugin_installed() {
	stub dpkg-query 0 'install ok installed'
}

old_plugin_not_installed() {
	stub dpkg-query 1
}

@test "replaces the wazoplatform plugin by the official one" {
	old_plugin_installed

	run "$SCRIPT"

	[ "$status" -eq 0 ]
	grep -q "dpkg-query -W -f \${Status} $OLD_PACKAGE" "$STUB_DIR/dpkg-query.calls"
	[ "$(sed -n 1p "$STUB_DIR/wazo-plugind-cli.calls" | cut -d' ' -f2-)" = \
		'uninstall wazoplatform/wazo-prometheus-exporter' ]
	[ "$(sed -n 2p "$STUB_DIR/wazo-plugind-cli.calls" | cut -d' ' -f2-)" = \
		'install git https://github.com/wazo-platform/wazo-prometheus-exporter-plugin --ref v1.0.0' ]
	[ ! -f "$MARKER" ]
}

@test "does nothing without the wazoplatform plugin" {
	old_plugin_not_installed

	run "$SCRIPT"

	[ "$status" -eq 0 ]
	[ "$(stub_call_count wazo-plugind-cli)" -eq 0 ]
	[ ! -f "$MARKER" ]
}

@test "fails without installing when the uninstall fails" {
	old_plugin_installed
	stub wazo-plugind-cli 1

	run "$SCRIPT"

	[ "$status" -ne 0 ]
	[ "$(stub_call_count wazo-plugind-cli)" -eq 1 ]
}

@test "keeps the marker when the install fails" {
	old_plugin_not_installed
	touch "$MARKER"
	stub wazo-plugind-cli 1

	run "$SCRIPT"

	[ "$status" -ne 0 ]
	[ -f "$MARKER" ]
}

@test "retries the install once the wazoplatform plugin is gone" {
	old_plugin_not_installed
	touch "$MARKER"

	run "$SCRIPT"

	[ "$status" -eq 0 ]
	[ "$(stub_call_count wazo-plugind-cli)" -eq 1 ]
	grep -q 'install git ' "$STUB_DIR/wazo-plugind-cli.calls"
	[ ! -f "$MARKER" ]
}
