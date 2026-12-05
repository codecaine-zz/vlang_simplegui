module main

import simplegui

struct CommandExecTracker {
mut:
	executed []string
}

struct ProviderCallCounter {
mut:
	calls int
}

fn test_fuzzy_match_command_scoring_and_filtering() {
	cmd_save := simplegui.CommandEntry{
		id:          'save_layout'
		title:       'Save Dock Layout'
		shortcut:    'cmd+s'
		description: 'Persist current pane layout'
	}
	cmd_jump := simplegui.CommandEntry{
		id:          'jump_row'
		title:       'Jump to Virtual Row'
		shortcut:    'cmd+j'
		description: 'Navigate 100k table slice'
	}
	cmd_theme := simplegui.CommandEntry{
		id:          'switch_theme'
		title:       'Switch Color Theme'
		shortcut:    'cmd+shift+t'
		description: 'Cycle studio palette'
	}

	ok_subseq, score_subseq := simplegui.fuzzy_match_command('sdl', cmd_save)
	assert ok_subseq
	assert score_subseq > 0

	ok_exact, score_exact := simplegui.fuzzy_match_command('Save Dock Layout', cmd_save)
	assert ok_exact
	assert score_exact > score_subseq

	ok_desc, _ := simplegui.fuzzy_match_command('100k', cmd_jump)
	assert ok_desc

	ok_miss, _ := simplegui.fuzzy_match_command('zzzz', cmd_theme)
	assert !ok_miss

	assert simplegui.format_shortcut_badge('cmd+k') == '⌘K'
	assert simplegui.format_shortcut_badge('cmd+shift+t') == '⌘⇧T'
	assert simplegui.format_shortcut_badge('') == '—'
}

fn test_command_palette_bind_filter_and_execution() {
	mut tracker := &CommandExecTracker{}
	mut win := simplegui.SimpleWindow{}
	win.state_store = map[string]string{}

	win.register_command('open_settings', 'Open Preferences', 'cmd+,', 'Edit app settings',
		fn [mut tracker] (mut w simplegui.SimpleWindow) {
			tracker.executed << 'open_settings'
			w.set_status('Preferences opened')
		})
	win.register_command('export_csv', 'Export Table Slice', 'cmd+e', 'Save active page as CSV',
		fn [mut tracker] (mut w simplegui.SimpleWindow) {
			tracker.executed << 'export_csv'
			w.set_status('Exported')
		})
	win.enable_command_palette()

	// Cmd+K should open the palette cleanly
	assert win.dispatch_event('window', 'key', 'cmd+k')
	pal := win.get_command_palette_window() or {
		assert false, 'expected command palette window to be created'
		return
	}
	assert pal.has_control('cmd_pal_search')
	assert pal.has_control('cmd_pal_results')
	assert pal.get_table_row_count('cmd_pal_results') == 2

	// Live fuzzy filter narrows table rows
	filtered := win.filter_command_palette('exp')
	assert filtered.len == 1
	assert filtered[0].id == 'export_csv'
	assert pal.get_table_row_count('cmd_pal_results') == 1

	// Pressing Enter executes the top matched command
	pal.dispatch_event('cmd_pal_search', 'enter', 'exp')
	assert tracker.executed == ['export_csv']
	assert win.get_status() == 'Exported'
}

fn test_virtual_table_100k_slicing_and_pagination() {
	// Pure slice windowing verification for 100,000 rows
	mut counter := &ProviderCallCounter{}
	provider := fn [mut counter] (row_idx int) []string {
		counter.calls++
		return ['#${row_idx + 1}', 'svc-${row_idx % 5}', 'OK']
	}

	page0 := simplegui.slice_virtual_table_rows(100_000, 25, 0, 3, provider)
	assert page0.len == 25
	assert page0[0] == ['#1', 'svc-0', 'OK']
	assert page0[24] == ['#25', 'svc-4', 'OK']
	assert counter.calls == 25

	// Last page clamping and partial final page check
	_, total_pages, start_last, end_last := simplegui.compute_virtual_page_range(100_005,
		25, 99999)
	assert total_pages == 4001
	assert start_last == 100_000
	assert end_last == 100_005

	mut win := simplegui.SimpleWindow{}
	win.state_store = map[string]string{}

	counter.calls = 0
	win.add_virtual_table('big_tbl', ['Row', 'Service', 'Status'], 100_000, 50, provider)

	// Constant memory: only 50 rows materialized in table_rows despite 100,000 total_rows
	assert counter.calls == 50
	assert win.get_table_row_count('big_tbl') == 50
	assert win.get_table_cell('big_tbl', 0, 0) == '#1'

	// Next / Prev pagination
	win.virtual_table_next_page('big_tbl')
	assert counter.calls == 100
	assert win.get_table_row_count('big_tbl') == 50
	assert win.get_table_cell('big_tbl', 0, 0) == '#51'

	win.virtual_table_prev_page('big_tbl')
	assert win.get_table_cell('big_tbl', 0, 0) == '#1'

	// Jump to row 50,000 (0-based 49,999 -> page 999, rows 49,951..50,000)
	win.virtual_table_jump_to_row('big_tbl', 49_999)
	st := win.virtual_table_get_state('big_tbl') or {
		assert false, 'missing virtual table state'
		return
	}
	assert st.current_page == 999
	assert st.start_row == 49_950
	assert st.end_row == 50_000
	assert win.get_table_row_count('big_tbl') == 50
	assert win.get_table_cell('big_tbl', 49, 0) == '#50000'
	assert win.get_table_selected('big_tbl') == 49
}

fn test_dock_workspace_toggle_and_state_store_persistence() {
	mut win := simplegui.SimpleWindow{}
	win.state_store = map[string]string{}

	win.create_dock_workspace('ide', simplegui.DockWorkspaceConfig{
		left_title:   'Files'
		right_title:  'Properties'
		bottom_title: 'Output'
		show_left:    true
		show_right:   true
		show_bottom:  false
	})

	assert win.is_dock_pane_visible('ide', 'left') == true
	assert win.is_dock_pane_visible('ide', 'right') == true
	assert win.is_dock_pane_visible('ide', 'bottom') == false

	win.toggle_dock_pane('ide', 'left')
	win.toggle_dock_pane('ide', 'bottom')
	assert win.is_dock_pane_visible('ide', 'left') == false
	assert win.is_dock_pane_visible('ide', 'bottom') == true

	win.save_dock_layout('ide')
	assert win.has_state('dock_layout_ide')
	assert win.get_state_bool('dock.ide.left') == false
	assert win.get_state_bool('dock.ide.bottom') == true

	// Mutate visibility, then restore from state_store
	win.set_dock_pane_visible('ide', 'left', true)
	win.set_dock_pane_visible('ide', 'right', false)
	win.set_dock_pane_visible('ide', 'bottom', false)
	assert win.is_dock_pane_visible('ide', 'left') == true
	assert win.is_dock_pane_visible('ide', 'right') == false

	win.restore_dock_layout('ide')
	assert win.is_dock_pane_visible('ide', 'left') == false
	assert win.is_dock_pane_visible('ide', 'right') == true
	assert win.is_dock_pane_visible('ide', 'bottom') == true

	// Verify restoring into a fresh SimpleWindow carrying the persisted state_store
	mut win2 := simplegui.SimpleWindow{}
	win2.state_store = win.state_store.clone()
	win2.create_dock_workspace('ide', simplegui.DockWorkspaceConfig{
		show_left:   true
		show_right:  false
		show_bottom: false
	})
	win2.restore_dock_layout('ide')
	assert win2.is_dock_pane_visible('ide', 'left') == false
	assert win2.is_dock_pane_visible('ide', 'right') == true
	assert win2.is_dock_pane_visible('ide', 'bottom') == true
}

fn test_composable_popover_and_sheet_containers() {
	mut win := simplegui.SimpleWindow{}
	win.state_store = map[string]string{}

	pop := win.open_popover('filter_pop', 'Filter Options', 340, 240, fn (mut p simplegui.SimpleWindow) {
		p.add_input('pop_query', 'status:healthy')
		p.add_button('pop_apply', 'Apply')
	})
	assert pop.has_control('pop_query')
	assert pop.has_control('pop_apply')
	assert pop.get_text('pop_query') == 'status:healthy'
	if found_pop := win.get_popover('filter_pop') {
		assert found_pop.get_title() == 'Filter Options'
	} else {
		assert false, 'expected popover to be registered'
	}
	win.close_popover('filter_pop')
	assert win.get_popover('filter_pop') == none

	sheet := win.open_sheet('export_modal', 'Export Data', 460, 300, fn (mut s simplegui.SimpleWindow) {
		s.add_checkbox('include_headers', 'Include CSV headers', true)
		s.add_button('sheet_ok', 'Done')
	})
	assert sheet.has_control('include_headers')
	assert sheet.get_checked('include_headers') == true
	assert sheet.has_control('sheet_ok')
	win.close_sheet('export_modal')
	assert win.get_sheet('export_modal') == none
}
