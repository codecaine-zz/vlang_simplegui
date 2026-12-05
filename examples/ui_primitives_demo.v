module main

import os
import simplegui

fn synthetic_telemetry_row(row_idx int) []string {
	services := ['svc-gateway', 'svc-billing', 'svc-indexer', 'svc-stream', 'svc-cache', 'svc-metrics']
	regions := ['region-north', 'region-east', 'region-west', 'region-central']
	statuses := ['Healthy', 'Healthy', 'Healthy', 'Degraded', 'Warming']

	row_num := row_idx + 1
	svc := services[row_idx % services.len]
	reg := regions[(row_idx / 3) % regions.len]
	latency_tenths := 85 + ((row_idx * 17) % 420)
	latency := '${latency_tenths / 10}.${latency_tenths % 10} ms'
	status := statuses[(row_idx / 7) % statuses.len]

	return ['#${row_num:06d}', svc, reg, latency, status]
}

fn append_console_line(mut w simplegui.SimpleWindow, line string) {
	mut items := w.get_list_items('ide_console')
	items << line
	if items.len > 40 {
		items = items[items.len - 40..].clone()
	}
	w.set_list_items('ide_console', items)
	w.set_list_selected('ide_console', items.len - 1)
}

fn open_filter_popover(mut w simplegui.SimpleWindow) {
	w.open_popover('quick_filter', 'Quick Row Filter & Jump', 360, 270, fn (mut pop simplegui.SimpleWindow) {
		pop.add_label('pop_hint', 'Jump directly to any slice of 100,000 rows:')
		pop.add_input('pop_row_input', '50000')
		pop.set_placeholder('pop_row_input', 'Row index (1..100000)')
		pop.add_combo_box('pop_preset_combo', ['Row 1 (Start)', 'Row 25,000', 'Row 50,000 (Mid)',
			'Row 99,980 (End)'], 'Row 50,000 (Mid)')
		pop.begin_row('pop_actions')
		pop.add_button('pop_apply_btn', 'Jump to Row')
		pop.add_button('pop_cancel_btn', 'Cancel')
		pop.end_row()
	})

	if mut pop := w.get_popover('quick_filter') {
		parent := unsafe { &simplegui.SimpleWindow(w) }
		pop.on_change('pop_preset_combo', fn (mut pw simplegui.SimpleWindow, val string) {
			if val.contains('25,000') {
				pw.set_text('pop_row_input', '25000')
			} else if val.contains('50,000') {
				pw.set_text('pop_row_input', '50000')
			} else if val.contains('99,980') {
				pw.set_text('pop_row_input', '99980')
			} else {
				pw.set_text('pop_row_input', '1')
			}
		})
		pop.on_click('pop_apply_btn', fn [parent] (mut pw simplegui.SimpleWindow) {
			raw := pw.get_text('pop_row_input').trim_space().replace(',', '')
			row_num := if raw.int() >= 1 { raw.int() } else { 1 }
			pw.close()
			unsafe {
				mut mw := &simplegui.SimpleWindow(parent)
				mw.virtual_table_jump_to_row('telemetry_table', row_num - 1)
				append_console_line(mut mw, '[Popover] Jumped virtual table to row #${row_num}')
				mw.set_status('Jumped virtual table to row #${row_num} of 100,000')
			}
		})
		pop.on_click('pop_cancel_btn', fn (mut pw simplegui.SimpleWindow) {
			pw.close()
		})
	}
}

fn open_export_sheet(mut w simplegui.SimpleWindow) {
	w.open_sheet('export_sheet', 'Workspace Export & Layout Sheet', 480, 320, fn (mut sheet simplegui.SimpleWindow) {
		sheet.add_badge('sheet_badge', 'MODAL SHEET // COMPOSABLE LAYOUT', 'info')
		sheet.add_label('sheet_desc', 'Configure telemetry snapshot export and dock layout options:')
		sheet.add_form_field('Bundle Name', 'sheet_bundle_name', 'telemetry-snapshot-v1')
		sheet.add_combo_box('sheet_format', ['JSON Slice', 'CSV Page', 'Markdown Summary'],
			'JSON Slice')
		sheet.add_checkbox('sheet_include_layout', 'Include Dock Workspace layout snapshot',
			true)
		sheet.add_checkbox('sheet_compact_mode', 'Compact metrics encoding', false)
		sheet.begin_row('sheet_buttons')
		sheet.add_button('sheet_confirm_btn', 'Export Snapshot')
		sheet.add_button('sheet_close_btn', 'Close Sheet')
		sheet.end_row()
	})

	if mut sheet := w.get_sheet('export_sheet') {
		parent := unsafe { &simplegui.SimpleWindow(w) }
		sheet.on_click('sheet_confirm_btn', fn [parent] (mut sw simplegui.SimpleWindow) {
			bundle := sw.get_text('sheet_bundle_name')
			fmt := sw.get_text('sheet_format')
			sw.close()
			unsafe {
				mut mw := &simplegui.SimpleWindow(parent)
				append_console_line(mut mw, '[Sheet] Prepared "${bundle}" (${fmt})')
				mw.set_status('Export sheet confirmed: ${bundle} [${fmt}]')
			}
		})
		sheet.on_click('sheet_close_btn', fn (mut sw simplegui.SimpleWindow) {
			sw.close()
		})
	}
}

fn main() {
	mut win := simplegui.new_simple_window('SimpleGUI — UI Primitives IDE Studio', 1240,
		780)
	win.auto_save_state = false
	win.set_padding(14)
	win.set_spacing(8)
	win.set_theme('Apple Dark')

	// Top IDE Toolbar
	win.begin_row('demo_toolbar')
	win.add_badge('demo_badge', 'UI PRIMITIVES STUDIO', 'info')
	win.add_button('btn_toggle_left', 'Toggle Explorer')
	win.add_button('btn_toggle_right', 'Toggle Inspector')
	win.add_button('btn_toggle_bottom', 'Toggle Console')
	win.add_button('btn_save_layout', 'Save Layout')
	win.add_button('btn_restore_layout', 'Restore Layout')
	win.add_button('btn_open_popover', 'Popover')
	win.add_button('btn_open_sheet', 'Sheet')
	win.add_button('btn_cmd_palette', 'Cmd+K Palette')
	win.add_hotkey_badge('hdr_cmdk_badge', '⌘K', 'Command Palette')
	win.end_row()

	// 4-Pane Dockable IDE Workspace hosting the 100k-row Virtual Table
	win.create_dock_workspace('ide', simplegui.DockWorkspaceConfig{
		left_title:     'Project Explorer'
		center_title:   'Telemetry Stream (100,000 Virtual Rows)'
		right_title:    'Inspector & Overlays'
		bottom_title:   'Workspace Console'
		show_left:      true
		show_center:    true
		show_right:     true
		show_bottom:    true
		height:         430
		bottom_height:  145
		left_ratio:     0.20
		right_ratio:    0.72
		left_builder:   fn (mut w simplegui.SimpleWindow) {
			w.add_list_box('ide_files', [
				'app/main.v',
				'ui/primitives.v',
				'ui/dock_layout.v',
				'data/virtual_table.v',
				'palettes/cmd_k.v',
				'tests/primitives_test.v',
			])
			w.set_control_width('ide_files', 190)
			w.set_control_height('ide_files', 310)
			w.add_label('ide_files_hint', '6 workspace modules')
		}
		center_builder: fn (mut w simplegui.SimpleWindow) {
			w.add_virtual_table_with_config(simplegui.VirtualTableConfig{
				name:       'telemetry_table'
				columns:    ['Row #', 'Service', 'Region', 'Latency', 'Status']
				total_rows: 100_000
				page_size:  10
				width:      575
				height:     295
				provider:   synthetic_telemetry_row
			})
		}
		right_builder:  fn (mut w simplegui.SimpleWindow) {
			w.add_badge('insp_badge', 'SELECTION', 'success')
			w.add_label('insp_row', 'Row: #000001')
			w.add_label('insp_service', 'Service: svc-gateway')
			w.add_label('insp_region', 'Region: region-north')
			w.add_label('insp_latency', 'Latency: 8.5 ms')
			w.add_label('insp_status', 'Status: Healthy')
			w.add_separator()
			w.add_button('insp_popover_btn', 'Quick Jump Popover')
			w.add_button('insp_sheet_btn', 'Export Config Sheet')
		}
		bottom_builder: fn (mut w simplegui.SimpleWindow) {
			w.add_list_box('ide_console', [
				'[System] Dockable IDE Workspace initialized (left, center, right, bottom)',
				'[VirtualTable] Mounted 100,000 rows with 10-row constant-memory slice windowing',
				'[CommandPalette] Bound Cmd+K fuzzy command search across 9 registered commands',
			])
			w.set_control_width('ide_console', 1140)
			w.set_control_height('ide_console', 92)
		}
	})

	// Register Commands & Enable Cmd+K Palette
	win.register_command('jump_50k', 'Jump Table to Row 50,000', 'cmd+5', 'Jump virtualized table directly to midpoint row 50,000',
		fn (mut w simplegui.SimpleWindow) {
			w.virtual_table_jump_to_row('telemetry_table', 49_999)
			append_console_line(mut w, '[Command] Jumped to row #50,000')
		})
	win.register_command('jump_first', 'Jump Table to Row 1', 'cmd+1', 'Return virtualized table to page 1',
		fn (mut w simplegui.SimpleWindow) {
			w.virtual_table_jump_to_row('telemetry_table', 0)
			append_console_line(mut w, '[Command] Jumped to row #1')
		})
	win.register_command('toggle_left', 'Toggle Explorer Pane', 'cmd+b', 'Show or hide the left Project Explorer dock pane',
		fn (mut w simplegui.SimpleWindow) {
			w.toggle_dock_pane('ide', 'left')
			vis := w.is_dock_pane_visible('ide', 'left')
			append_console_line(mut w, '[Dock] Explorer pane visible=${vis}')
		})
	win.register_command('toggle_right', 'Toggle Inspector Pane', 'cmd+i', 'Show or hide the right Inspector dock pane',
		fn (mut w simplegui.SimpleWindow) {
			w.toggle_dock_pane('ide', 'right')
			vis := w.is_dock_pane_visible('ide', 'right')
			append_console_line(mut w, '[Dock] Inspector pane visible=${vis}')
		})
	win.register_command('toggle_bottom', 'Toggle Console Pane', 'cmd+j', 'Show or hide the bottom Console dock pane',
		fn (mut w simplegui.SimpleWindow) {
			w.toggle_dock_pane('ide', 'bottom')
			vis := w.is_dock_pane_visible('ide', 'bottom')
			append_console_line(mut w, '[Dock] Console pane visible=${vis}')
		})
	win.register_command('save_layout', 'Save Dock Layout', 'cmd+s', 'Persist dock pane visibility to state_store',
		fn (mut w simplegui.SimpleWindow) {
			w.save_dock_layout('ide')
			append_console_line(mut w, '[State] Saved dock layout to state_store')
		})
	win.register_command('restore_layout', 'Restore Dock Layout', 'cmd+r', 'Restore dock pane visibility from state_store',
		fn (mut w simplegui.SimpleWindow) {
			w.restore_dock_layout('ide')
			append_console_line(mut w, '[State] Restored dock layout from state_store')
		})
	win.register_command('open_popover', 'Open Quick Jump Popover', 'cmd+p', 'Open composable floating popover container',
		fn (mut w simplegui.SimpleWindow) {
			open_filter_popover(mut w)
		})
	win.register_command('open_sheet', 'Open Export Config Sheet', 'cmd+e', 'Open composable modal sheet container',
		fn (mut w simplegui.SimpleWindow) {
			open_export_sheet(mut w)
		})
	win.enable_command_palette()

	// Wire Toolbar & Interactive Pane Events
	win.on_click('btn_toggle_left', fn (mut w simplegui.SimpleWindow) {
		w.execute_command('toggle_left')
	})
	win.on_click('btn_toggle_right', fn (mut w simplegui.SimpleWindow) {
		w.execute_command('toggle_right')
	})
	win.on_click('btn_toggle_bottom', fn (mut w simplegui.SimpleWindow) {
		w.execute_command('toggle_bottom')
	})
	win.on_click('btn_save_layout', fn (mut w simplegui.SimpleWindow) {
		w.execute_command('save_layout')
		w.set_status('Dock workspace layout saved to state_store')
	})
	win.on_click('btn_restore_layout', fn (mut w simplegui.SimpleWindow) {
		w.execute_command('restore_layout')
		w.set_status('Dock workspace layout restored from state_store')
	})
	win.on_click('btn_open_popover', fn (mut w simplegui.SimpleWindow) {
		open_filter_popover(mut w)
	})
	win.on_click('insp_popover_btn', fn (mut w simplegui.SimpleWindow) {
		open_filter_popover(mut w)
	})
	win.on_click('btn_open_sheet', fn (mut w simplegui.SimpleWindow) {
		open_export_sheet(mut w)
	})
	win.on_click('insp_sheet_btn', fn (mut w simplegui.SimpleWindow) {
		open_export_sheet(mut w)
	})
	win.on_click('btn_cmd_palette', fn (mut w simplegui.SimpleWindow) {
		w.open_command_palette()
	})

	win.on_change('ide_files', fn (mut w simplegui.SimpleWindow, _ string) {
		sel := w.get_list_selected_text('ide_files')
		if sel != '' {
			append_console_line(mut w, '[Explorer] Selected module: ${sel}')
			w.set_status('Active module: ${sel}')
		}
	})

	win.on_table_select('telemetry_table', fn (mut w simplegui.SimpleWindow, idx_str string) {
		local_idx := idx_str.int()
		rows := w.get_table_rows('telemetry_table')
		if local_idx >= 0 && local_idx < rows.len {
			r := rows[local_idx]
			if r.len >= 5 {
				w.set_text('insp_row', 'Row: ${r[0]}')
				w.set_text('insp_service', 'Service: ${r[1]}')
				w.set_text('insp_region', 'Region: ${r[2]}')
				w.set_text('insp_latency', 'Latency: ${r[3]}')
				w.set_text('insp_status', 'Status: ${r[4]}')
			}
		}
	})

	// Jump to an interesting midpoint slice when capturing screenshot
	win.set_status('UI Primitives Ready | 100,000 Virtual Rows | Dockable 4-Pane IDE | Cmd+K Palette')

	capture_path := os.getenv('SIMPLEGUI_CAPTURE')
	if capture_path != '' {
		win.virtual_table_jump_to_row('telemetry_table', 42_000)
		win.after(1000, fn [capture_path] (mut w simplegui.SimpleWindow) {
			w.capture_screenshot(capture_path)
			w.after(250, fn (mut w2 simplegui.SimpleWindow) {
				w2.close()
				exit(0)
			})
		})
	}

	win.run()
}
